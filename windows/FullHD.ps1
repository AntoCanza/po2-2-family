#requires -Version 7.0
<#
.SYNOPSIS
Verifica o applica il desktop 1920 × 1080 sul monitor HDMI esteso per Steam Link.
.DESCRIPTION
Eseguire prima di avviare il gioco oppure in pausa. Nessun aggiornamento
del profilo salvato di Windows. Il segnale HDMI può rimanere a 2160p dopo
la riduzione della dimensione del desktop usato da PoE 2.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateNotNullOrEmpty()][string]$Modello='28E850',
    [switch]$Applica
)
$ErrorActionPreference='Stop'
if (-not $IsWindows) {throw 'Usa PowerShell 7 sul PC Windows del gioco.'}
if (!('Esilio.Schermi' -as [type])) {Add-Type -Path (Join-Path $PSScriptRoot 'Schermi.cs')}
$rc=[Esilio.Schermi]::FullHD($Modello,$false)
if ($rc) {throw "Windows ha rifiutato il profilo Full HD (codice $rc)."}
if (!$Applica) {
    [pscustomobject]@{Modello=$Modello;Compatibile=$true;DesktopAttuale=([Esilio.Schermi]::Leggi() | Where-Object Model -eq $Modello).Desktop}
    return
}
if ($PSCmdlet.ShouldProcess($Modello,'Imposta il desktop HDMI a 1920 × 1080 per questa sessione')) {
    $rc=[Esilio.Schermi]::FullHD($Modello,$true)
    if ($rc) {throw "Impossibile impostare il desktop Full HD (codice $rc)."}
    & (Join-Path $PSScriptRoot 'Schermi.ps1')
}
