#requires -Version 7.0
<#
.SYNOPSIS
Verifica o applica il desktop a 1080p o 1440p sul monitor HDMI esteso per Steam Link.
.DESCRIPTION
Eseguire prima di avviare il gioco oppure in pausa. Nessun aggiornamento
del profilo salvato di Windows. Il segnale HDMI può rimanere a 2160p dopo
la riduzione della dimensione del desktop usato da PoE 2.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateNotNullOrEmpty()][string]$Modello='28E850',
    [ValidateSet('1080','1440')][string]$Altezza='1080',
    [switch]$Applica
)
$ErrorActionPreference='Stop'
if (-not $IsWindows) {throw 'Usa PowerShell 7 sul PC Windows del gioco.'}
if (!('Esilio.Schermi' -as [type])) {Add-Type -Path (Join-Path $PSScriptRoot 'Schermi.cs')}
$target=if ($Altezza -eq '1440') {'2560x1440'} else {'1920x1080'}
$rc=[Esilio.Schermi]::DesktopTV($Modello,[uint32]$Altezza,$false)
if ($rc) {throw "Windows ha rifiutato il profilo $target (codice $rc)."}
if (!$Applica) {
    [pscustomobject]@{Modello=$Modello;Compatibile=$true;Obiettivo=$target;DesktopAttuale=([Esilio.Schermi]::Leggi() | Where-Object Model -eq $Modello).Desktop}
    return
}
if ($PSCmdlet.ShouldProcess($Modello,"Imposta il desktop HDMI a $target per questa sessione")) {
    $rc=[Esilio.Schermi]::DesktopTV($Modello,[uint32]$Altezza,$true)
    if ($rc) {throw "Impossibile impostare il desktop $target (codice $rc)."}
    & (Join-Path $PSScriptRoot 'Schermi.ps1')
}
