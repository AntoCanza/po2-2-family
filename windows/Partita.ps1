#requires -Version 7.0
<#
.SYNOPSIS
Verifica o avvia la partita tramite la voce di PoE 2 aggiunta a Steam.
.DESCRIPTION
Senza opzioni effettua solo controlli. -CreaCollegamento prepara il desktop.
-Avvia applica il profilo Salotto prima di passare il controllo a Steam.
Controlla la posizione dopo l'avvio. Se il gioco è già aperto, limita
l'intervento al desktop HDMI e alla posizione della finestra.
#>
[CmdletBinding(SupportsShouldProcess,DefaultParameterSetName='Controlla')]
param(
    [Parameter(Mandatory,ParameterSetName='Installa')][switch]$CreaCollegamento,
    [Parameter(Mandatory,ParameterSetName='Gioca')][switch]$Avvia,
    [Parameter(ParameterSetName='Gioca')][switch]$DaDesktop
)
$ErrorActionPreference='Stop'
$nome='PoE 2 - Salotto'

function Get-EsilioGiocoSteam([string]$Steam) {
    if (!$Steam -or !(Test-Path -LiteralPath (Join-Path $Steam 'steam.exe') -PathType Leaf)) {
        throw 'Apri Steam e accedi al tuo profilo prima di riprovare.'
    }
    # In shortcuts.vdf appid è un intero little-endian e le stringhe terminano con NUL.
    # La proiezione Latin1 mantiene la corrispondenza tra indici e byte originali.
    $pattern='(?is)\x02appid\x00(?<id>.{4})\x01appname\x00Path of Exile 2\x00\x01exe\x00(?<exe>[^\x00]+)\x00'
    $utenti=Get-ChildItem -LiteralPath (Join-Path $Steam 'userdata') -Directory | Where-Object Name -Match '^\d+$'
    $trovati=@(foreach($utente in $utenti) {
        $file=Join-Path $utente.FullName 'config/shortcuts.vdf'
        if (!(Test-Path -LiteralPath $file -PathType Leaf)) {continue}
        $bytes=[IO.File]::ReadAllBytes($file)
        foreach($m in [regex]::Matches([Text.Encoding]::Latin1.GetString($bytes),$pattern)) {
            $exe=$m.Groups['exe']
            $path=[Text.Encoding]::UTF8.GetString($bytes,$exe.Index,$exe.Length).Trim('"')
            if ([IO.Path]::GetFileName($path) -ne 'PathOfExile.exe' -or
                $path -notmatch '^[A-Za-z]:[\\/]' -or !(Test-Path -LiteralPath $path -PathType Leaf)) {continue}
            $id=[BitConverter]::ToUInt32($bytes,$m.Groups['id'].Index)
            if ($id -lt 2147483648) {continue}
            $gioco=([uint64]$id -shl 32) -bor [uint64]0x02000000
            [pscustomobject]@{Uri="steam://rungameid/$gioco"; Icona=$path}
        }
    })
    $unici=@($trovati | Sort-Object Uri,Icona -Unique)
    if ($unici.Count -ne 1) {
        throw 'Controlla in Steam che ci sia una sola voce «Path of Exile 2» per il gioco aggiunto alla libreria.'
    }
    return $unici[0]
}

function New-EsilioCollegamento([string]$Icona) {
    $file=Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) "$nome.lnk"
    $pwsh=Join-Path ([Environment]::GetFolderPath('ProgramFiles')) 'PowerShell\7\pwsh.exe'
    if (!(Test-Path -LiteralPath $pwsh -PathType Leaf)) {$pwsh=Join-Path $PSHOME 'pwsh.exe'}
    $arg='-NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -File "' + $PSCommandPath + '" -Avvia -DaDesktop'
    $shell=New-Object -ComObject WScript.Shell
    $link=$shell.CreateShortcut($file)
    $descrizione='Path of Exile 2 tramite Steam sul monitor HDMI del salotto a 1440p'
    if (Test-Path -LiteralPath $file) {
        if ($link.TargetPath -ne $pwsh -or $link.Arguments -cne $arg) {
            throw "Esiste già un altro collegamento chiamato $nome. Rinominalo e riprova."
        }
        if ($link.Description -eq $descrizione) {return "Collegamento $nome già presente."}
        $link.Description=$descrizione
        $link.Save()
        return "Collegamento $nome aggiornato."
    }
    $link.TargetPath=$pwsh
    $link.Arguments=$arg
    $link.WorkingDirectory=Split-Path -Parent $PSScriptRoot
    $link.Description=$descrizione
    $link.IconLocation="$Icona,0"
    $link.WindowStyle=7
    $link.Save()
    $check=$shell.CreateShortcut($file)
    if ($check.TargetPath -ne $pwsh -or $check.Arguments -cne $arg) {throw 'Verifica collegamento non riuscita.'}
    "Collegamento $nome creato sul desktop."
}

try {
    $steam=(Get-ItemProperty -LiteralPath 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    $voce=Get-EsilioGiocoSteam $steam
    $profilo=Join-Path $PSScriptRoot 'Salotto.ps1'
    if ($CreaCollegamento) {
        if ($PSCmdlet.ShouldProcess($nome,'Crea collegamento sul desktop')) {New-EsilioCollegamento $voce.Icona}
    } elseif ($Avvia) {
        $aperti=@(Get-Process 'PathOfExile*' -ErrorAction SilentlyContinue)
        if ($aperti.Count -and ($aperti.Count -ne 1 -or $aperti[0].Path -ne $voce.Icona)) {
            throw 'Path of Exile 2 è già aperto con un altro eseguibile o si sta aggiornando. Riprova tra poco.'
        }
        $azione=if ($aperti.Count) {'Allinea la partita aperta al monitor HDMI a 1440p'} else {'Avvia PoE 2 da Steam sul monitor HDMI a 1440p'}
        if ($PSCmdlet.ShouldProcess($nome,$azione)) {
            . (Join-Path $PSScriptRoot 'PosizioneGioco.ps1')
            if ($aperti.Count) {
                $uscita=& $profilo -SoloDesktop -Confirm:$false
            } else {
                $uscita=& $profilo -Applica -RestituisciSchermo -Confirm:$false
                Start-Process -FilePath $voce.Uri -ErrorAction Stop
            }
            Set-EsilioPosizioneGioco -Eseguibile $voce.Icona -Modello $uscita.Modello
        }
    } else {
        'Collegamento di Path of Exile 2 in Steam verificato.'
        & $profilo
    }
} catch {
    if (!$DaDesktop) {throw}
    Add-Type -AssemblyName System.Windows.Forms
    $null=[System.Windows.Forms.MessageBox]::Show($_.Exception.Message,$nome,'OK','Warning')
    exit 1
}
