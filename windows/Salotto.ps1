#requires -Version 7.0
<#
.SYNOPSIS
Controlla il profilo 1440p. Con -Applica prepara Windows e PoE 2 a gioco chiuso.
.DESCRIPTION
Le preferenze di Steam Link si impostano sulla TV. -Applica prepara il desktop
per la sessione corrente. -SoloDesktop imposta solo l'HDMI, anche a gioco aperto.
-MemorizzaSoloHdmi salva in Windows il desktop a
1440p già verificato quando l'unico schermo è l'HDMI previsto. Non scrive
nel gioco. -Ripristina rimette le opzioni del gioco precedenti.
#>
[CmdletBinding(SupportsShouldProcess,DefaultParameterSetName='Verifica')]
param(
    [Parameter(ParameterSetName='Verifica')][switch]$Applica,
    [Parameter(ParameterSetName='Verifica')][switch]$RestituisciSchermo,
    [Parameter(Mandatory,ParameterSetName='Desktop')][switch]$SoloDesktop,
    [Parameter(ParameterSetName='Verifica')][ValidateNotNullOrEmpty()][string]$Modello,
    [Parameter(ParameterSetName='Verifica')][ValidateRange(0,9)][int]$Uscita,
    [Parameter(Mandatory,ParameterSetName='SalvaHdmi')][switch]$MemorizzaSoloHdmi,
    [Parameter(Mandatory,ParameterSetName='Ripristina')][switch]$Ripristina
)
$ErrorActionPreference='Stop'
if (!$IsWindows) {throw 'Usa PowerShell 7 sul PC Windows del gioco.'}
. (Join-Path $PSScriptRoot 'ProfiloGioco.ps1')
$radice=Split-Path -Parent $PSScriptRoot
$profilo=Import-PowerShellDataFile (Join-Path $radice 'config/Salotto.psd1')
if (!$Modello) {$Modello=$profilo.Monitor}
if (!$Ripristina -and !('Esilio.Schermi' -as [type])) {Add-Type -Path (Join-Path $PSScriptRoot 'Schermi.cs')}
if ($MemorizzaSoloHdmi) {
    if (![Esilio.Schermi]::MemorizzaSoloHdmi($Modello,$false)) {
        'Desktop 1440p già memorizzato per il solo HDMI.'
    } elseif ($PSCmdlet.ShouldProcess($Modello,'Memorizza in Windows il desktop 1440p già attivo con il solo HDMI')) {
        $null=[Esilio.Schermi]::MemorizzaSoloHdmi($Modello,$true)
        'Desktop 1440p memorizzato per il solo HDMI.'
    }
    return
}
function Set-EsilioDesktopGioco {
    $rc=[Esilio.Schermi]::DesktopTV($Modello,1440,$true,$soloHdmi)
    if ($rc) {throw "Impossibile impostare il desktop a 1440p (codice $rc)."}
    $uscitaTV=& (Join-Path $PSScriptRoot 'VerificaTV.ps1') -Modello $Modello -SoloHdmi:$soloHdmi
    if ($uscitaTV.Desktop -ne $profilo.Desktop -or $uscitaTV.GPU -ne $hdmi.Gpu) {throw 'Desktop HDMI non confermato.'}
    $uscitaTV
}
if (!$Ripristina) {
    $schermi=@([Esilio.Schermi]::Leggi())
    $soloHdmi=$schermi.Count -eq 1
    $rc=[Esilio.Schermi]::DesktopTV($Modello,1440,$false,$soloHdmi)
    if ($rc) {throw "Windows ha rifiutato il desktop a 1440p (codice $rc)."}
    $ruolo=if ($soloHdmi) {'Principale'} else {'Esteso'}
    $hdmi=$schermi | Where-Object { $_.Model -eq $Modello -and $_.Connector -eq 'HDMI' -and $_.Role -eq $ruolo }
    if (!$hdmi) {throw 'Gli schermi sono cambiati. Riprova.'}
    if ($SoloDesktop) {
        if ($PSCmdlet.ShouldProcess($Modello,'Prepara il solo desktop HDMI a 1440p')) {Set-EsilioDesktopGioco}
        return
    }
}
$file=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Path of Exile 2\poe2_production_Config.ini'
$salva=Join-Path $radice '.run/prima-salotto.json'
function Assert-EsilioGiocoChiuso {
    if (Get-Process 'PathOfExile*' -ErrorAction SilentlyContinue) {throw 'Chiudi PoE 2 prima di modificare il profilo.'}
}
if (($Applica -or $Ripristina) -and !$WhatIfPreference) {Assert-EsilioGiocoChiuso}
$bytes=[IO.File]::ReadAllBytes($file)
$bom=$bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191
$utf8=[Text.UTF8Encoding]::new($bom,$true)
$inizio=$utf8.GetPreamble().Length
$prima=$utf8.GetString($bytes,$inizio,$bytes.Length-$inizio)
$chiavi=@($profilo.Grafica.Keys)+@('resolution_width','resolution_height','adapter_name','adapter_uid')
$attuali=Get-EsilioOpzioni $prima $chiavi
if ($Ripristina) {
    $target=Get-Content -Raw -LiteralPath $salva | ConvertFrom-Json -AsHashtable
    if ($target.Count -ne $chiavi.Count -or (Compare-Object @($target.Keys) $chiavi -CaseSensitive)) {
        throw 'La copia locale non corrisponde al profilo.'
    }
    $operazione='Ripristina le opzioni video di PoE 2'
} else {
    if (!$PSBoundParameters.ContainsKey('Uscita')) {$Uscita=if ($soloHdmi) {0} else {$profilo.UscitaGioco}}
    $target=Get-EsilioSalotto $profilo $prima $hdmi.Gpu $Modello $Uscita
    $operazione="Imposta il desktop di $Modello a 1440p e il profilo grafico di PoE 2"
}
$dopo=Set-EsilioOpzioni $prima $target
if (!$Applica -and !$Ripristina) {
    [pscustomobject]@{
        Monitor=$Modello
        RuoloHDMI=$hdmi.Role
        UscitaGioco=$Uscita
        DesktopAttuale=$hdmi.Desktop
        Obiettivo=$profilo.Desktop
        DifferenzeNelFile=@($chiavi | Where-Object {$attuali[$_] -cne $target[$_]} | Sort-Object) -join ', '
        ProfiloTV="$($profilo.SteamLink.Video), $($profilo.SteamLink.Fps) FPS, $($profilo.SteamLink.Codec), limite $($profilo.SteamLink.LimiteMbps) Mb/s"
    }
    return
}
if (!$PSCmdlet.ShouldProcess('Salotto',$operazione)) {return}
Assert-EsilioGiocoChiuso
if (!$Ripristina) {$uscitaTV=Set-EsilioDesktopGioco}
if ($dopo -cne $prima) {
    if (!$Ripristina -and !(Test-Path -LiteralPath $salva)) {
        $null=New-Item -ItemType Directory -Path (Split-Path -Parent $salva) -Force
        $attuali | ConvertTo-Json | Out-File -LiteralPath $salva -NoClobber -Encoding utf8
    }
    $temp=$file+'.'+[guid]::NewGuid().ToString('N')+'.tmp'
    try {
        [IO.File]::WriteAllText($temp,$dopo,$utf8)
        Assert-EsilioGiocoChiuso
        if (![Collections.StructuralComparisons]::StructuralEqualityComparer.Equals([IO.File]::ReadAllBytes($file),$bytes)) {
            throw 'Il file è cambiato durante la preparazione. Ripeti il comando.'
        }
        [IO.File]::Move($temp,$file,$true)
    } finally {if (Test-Path -LiteralPath $temp) {Remove-Item -LiteralPath $temp}}
}
if ($Ripristina) {'Opzioni precedenti ripristinate.'}
elseif ($RestituisciSchermo) {$uscitaTV}
else {'Profilo Salotto pronto. Apri PoE 2 da Steam.'}
