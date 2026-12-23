#requires -Version 7.0
<#
.SYNOPSIS
Prepara Sunshine portatile per il secondo schermo HDMI di Esilio.
.DESCRIPTION
Al primo avvio scarica la versione indicata, verifica i file e avvia per pochi
secondi una sonda locale separata. Il profilo definitivo resta spento.
Non modifica profili esistenti, servizi, driver, schermi o regole del firewall.
.PARAMETER Verifica
Controlla i file e lo schermo in sola lettura. Non scarica né avvia nulla.
Se disponibile, confronta l'uscita configurata con l'ultimo elenco nel log.
.PARAMETER ScaricaMoonlight
Scarica e verifica anche l'APK Android ufficiale senza installarlo.
In combinazione con -Verifica controlla solo la copia locale.
.EXAMPLE
.\windows\PreparaTV.ps1 -ScaricaMoonlight
.EXAMPLE
.\windows\PreparaTV.ps1 -Verifica
#>
[CmdletBinding()]
param(
    [ValidatePattern('^[\p{L}\d][\p{L}\d ._()+-]{0,62}\z')][string]$Modello = '28E850',
    [switch]$Verifica,
    [switch]$ScaricaMoonlight
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Esegui questo script sul PC Windows che ospita il gioco.' }

$versione = 'v2026.914.233613'
$base = Join-Path (Split-Path -Parent $PSScriptRoot) '.run'
$archivio = Join-Path $base "Sunshine-$versione.zip"
$destinazione = Join-Path $base "Sunshine-$versione"
$apk = Join-Path $base 'Moonlight-v12.2.apk'
$hashExe = 'A8DDF74E93297529CA5AA9C59234A7043B94587E8D11EA24C521FA69D6F59FD3'
$controllo = Join-Path $PSScriptRoot 'VerificaTV.ps1'
$pwsh = Join-Path $PSHOME 'pwsh.exe'
$schermo = & $controllo -Modello $Modello

function Assert-EsilioHash([string]$File, [string]$Atteso) {
    $nome = Split-Path -Leaf $File
    if (!(Test-Path -LiteralPath $File -PathType Leaf)) { throw "File assente. Verifica $nome." }
    if ((Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash -ne $Atteso) {
        throw "SHA-256 inatteso per $nome. Preparazione interrotta."
    }
}

function Get-EsilioPacchetto([string]$Uri, [string]$File, [string]$Atteso) {
    if (!$Verifica -and !(Test-Path -LiteralPath $File)) {
        $temporaneo = "$File.$([guid]::NewGuid().ToString('N')).part"
        try {
            Invoke-WebRequest -Uri $Uri -OutFile $temporaneo -TimeoutSec 300
            Assert-EsilioHash $temporaneo $Atteso
            [IO.File]::Move($temporaneo, $File)
        } finally {
            if (Test-Path -LiteralPath $temporaneo -PathType Leaf) { Remove-Item -LiteralPath $temporaneo }
        }
    }
    Assert-EsilioHash $File $Atteso
}

# I valori valgono anche per la sonda. Solo la sonda è vincolata al loopback.
$impostazioni = [ordered]@{
    sunshine_name = 'Esilio'
    origin_web_ui_allowed = 'pc'
    upnp = 'disabled'
    address_family = 'ipv4'
    system_tray = 'disabled'
    dd_configuration_option = 'disabled'
    dd_resolution_option = 'disabled'
    dd_refresh_rate_option = 'disabled'
    dd_hdr_option = 'disabled'
    capture = 'ddx'
    encoder = 'amdvce'
    controller = 'disabled'
    mouse = 'disabled'
    keyboard = 'disabled'
    native_pen_touch = 'disabled'
    install_steam_audio_drivers = 'disabled'
    stream_audio = 'enabled'
    lan_encryption_mode = '1'
    wan_encryption_mode = '2'
}
$righe = @($impostazioni.GetEnumerator() | ForEach-Object { '{0} = {1}' -f $_.Key, $_.Value })
$comando = '"{0}" -NoLogo -NoProfile -NonInteractive -File "{1}" -Modello "{2}"' -f $pwsh, $controllo, $Modello
$profilo = [ordered]@{
    env = @{}
    apps = @([ordered]@{
        'prep-cmd' = @([ordered]@{ elevated = $false; do = $comando; undo = '' })
        'image-path' = 'desktop.png'
        name = 'Esilio - PoE 2'
    })
}

function Get-EsilioIdSchermo([string]$Log) {
    if (!(Test-Path -LiteralPath $Log -PathType Leaf)) { return }
    $testo = (Get-Content -LiteralPath $Log -Raw -Encoding utf8) -replace '\r',''
    $blocchi = [regex]::Matches($testo, '(?ms)Currently available display devices:\s*(\[.*?^\])')
    if (!$blocchi.Count) { return }
    try {
        $elenco = ConvertFrom-Json -InputObject $blocchi[-1].Groups[1].Value
    } catch { throw 'Elenco degli schermi di Sunshine illeggibile.' }
    $attivi = @($elenco | Where-Object {
        $_.friendly_name -eq $Modello -and $_.display_name -and $_.info.primary -eq $false
    })
    $id = [guid]::Empty
    if ($attivi.Count -ne 1 -or ![guid]::TryParseExact($attivi[0].device_id, 'B', [ref]$id) -or $id -eq [guid]::Empty) {
        throw 'Sunshine non identifica un solo schermo secondario attivo del modello richiesto.'
    }
    $id.ToString('B')
}

function Invoke-EsilioSonda([string]$Radice) {
    if (Get-Process -Name sunshine -ErrorAction SilentlyContinue) {
        throw 'Sunshine è già attivo. Chiudilo prima della prima preparazione oppure usa -Verifica sul profilo esistente.'
    }
    $cartella = Join-Path $Radice 'Sunshine'
    $eseguibile = Join-Path $cartella 'sunshine.exe'
    Assert-EsilioHash $eseguibile $hashExe
    $log = Join-Path $cartella 'config/sunshine.log'
    $argomenti = @('-1','bind_address=127.0.0.1') + @($righe -replace ' = ','=')
    $sonda = Start-Process -FilePath $eseguibile -WorkingDirectory $cartella -ArgumentList $argomenti -WindowStyle Hidden -PassThru
    try {
        if ($sonda.WaitForExit(8000)) { throw 'La sonda Sunshine si è chiusa prima della lettura degli schermi.' }
        for ($i = 0; $i -le 12; $i++) {
            $id = Get-EsilioIdSchermo $log
            if ($id) { return $id }
            if ($i -eq 12 -or $sonda.WaitForExit(1000)) { break }
        }
        throw 'Sunshine non ha fornito un elenco completo degli schermi entro 20 secondi.'
    } finally {
        if (!$sonda.HasExited) { $sonda.Kill(); $sonda.WaitForExit() }
        $sonda.Dispose()
    }
}

function Test-EsilioProfilo([string]$Radice) {
    Assert-EsilioHash (Join-Path $Radice 'Sunshine/sunshine.exe') $hashExe
    $config = Join-Path $Radice 'Sunshine/config'
    $valori = @{}
    foreach ($riga in Get-Content -LiteralPath (Join-Path $config 'sunshine.conf')) {
        if ($riga -match '^\s*(#|$)') { continue }
        if ($riga -notmatch '^\s*(\w+)\s*=\s*(.+?)\s*$' -or $valori.ContainsKey($Matches[1])) {
            throw 'Configurazione Sunshine incompleta o duplicata. File lasciato invariato.'
        }
        $valori[$Matches[1]] = $Matches[2]
    }
    foreach ($chiave in $impostazioni.Keys) {
        if ($valori[$chiave] -cne $impostazioni[$chiave]) {
            throw "Impostazione Sunshine diversa per $chiave. Profilo lasciato invariato."
        }
    }
    $id = [guid]::Empty
    if ($valori.Count -ne ($impostazioni.Count + 1) -or
        ![guid]::TryParseExact($valori.output_name, 'B', [ref]$id) -or $id -eq [guid]::Empty) {
        throw 'Uscita video mancante o configurazione aggiuntiva. Profilo lasciato invariato.'
    }
    $idLog = Get-EsilioIdSchermo (Join-Path $config 'sunshine.log')
    if ($idLog -and $idLog -ne $valori.output_name) { throw 'Lo schermo configurato è diverso da quello rilevato da Sunshine.' }
    try {
        $app = Get-Content -LiteralPath (Join-Path $config 'apps.json') -Raw | ConvertFrom-Json
    } catch { throw 'Elenco applicazioni assente o illeggibile. Profilo lasciato invariato.' }
    if (($app | ConvertTo-Json -Depth 8 -Compress) -cne ($profilo | ConvertTo-Json -Depth 8 -Compress)) {
        throw 'Voce Esilio o comando di verifica HDMI diverso dal previsto. Profilo lasciato invariato.'
    }
    [bool]$idLog
}

if (!$Verifica) { [void][IO.Directory]::CreateDirectory($base) }
Get-EsilioPacchetto "https://github.com/SunshineStream/Sunshine/releases/download/$versione/Sunshine-Windows-AMD64-lite.zip" $archivio '233008e46f4c0e501a586cbfd6c4fd4a4c0d414a0b5fc7f13c070eb92ec3824b'
if ($ScaricaMoonlight) {
    Get-EsilioPacchetto 'https://github.com/moonlight-stream/moonlight-android/releases/download/v12.2/app-nonRoot-release.apk' $apk 'a871f6190365386ef3ac5722a016d4da015ee1555631ec257f6e5dc3f4a45fe0'
}

if (!$Verifica -and !(Test-Path -LiteralPath $destinazione)) {
    # La sonda usa una copia distinta per non lasciare stato temporaneo nel profilo.
    $nome = 'sonda-' + [guid]::NewGuid().ToString('N')
    $temp = Join-Path $base $nome
    [void](New-Item -ItemType Directory -Path $temp)
    try {
        $sondaDir = Join-Path $temp 'sonda'
        [IO.Compression.ZipFile]::ExtractToDirectory($archivio, $sondaDir)
        $identificativo = Invoke-EsilioSonda $sondaDir
        $schermo = & $controllo -Modello $Modello

        $nuovo = Join-Path $temp 'pronto'
        [IO.Compression.ZipFile]::ExtractToDirectory($archivio, $nuovo)
        $config = Join-Path $nuovo 'Sunshine/config'
        [void][IO.Directory]::CreateDirectory($config)
        $righe + "output_name = $identificativo" | Set-Content -LiteralPath (Join-Path $config 'sunshine.conf') -Encoding utf8NoBOM
        $profilo | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $config 'apps.json') -Encoding utf8NoBOM
        [void](Test-EsilioProfilo $nuovo)
        # Directory.Move rifiuta una destinazione già esistente anche in caso di esecuzioni concorrenti.
        [IO.Directory]::Move($nuovo, $destinazione)
    } finally {
        $cartella = Get-Item -LiteralPath $temp -Force
        if (!$cartella.LinkType -and $cartella.Parent.FullName -eq $base -and $cartella.Name -eq $nome) {
            Remove-Item -LiteralPath $cartella.FullName -Force -Recurse
        }
    }
    $idVerificato = $true
} else {
    $idVerificato = Test-EsilioProfilo $destinazione
}

[pscustomobject]@{
    Sunshine = $versione
    Modello = $schermo.Modello
    Desktop = $schermo.Desktop
    FrequenzaHz = $schermo.FrequenzaHz
    IdConfrontato = $idVerificato
    ApkVerificato = [bool]$ScaricaMoonlight
}
