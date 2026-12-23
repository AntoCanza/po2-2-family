#requires -Version 7.0
<#
.SYNOPSIS
Verifica che il gioco abbia uno schermo HDMI dedicato prima della trasmissione.
.DESCRIPTION
Controlla il desktop HDMI esteso per Steam Link senza modificare Windows.
Il driver può ingrandire il desktop a 2160p sul cavo HDMI. Per PoE 2
contano le dimensioni del desktop a 1440p o 1080p.
#>
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Modello)
$ErrorActionPreference = 'Stop'
$schermi = @(& (Join-Path $PSScriptRoot 'Schermi.ps1') -Dati)
$uscite = @($schermi | Where-Object Modello -EQ $Modello)
if ($schermi.Count -ne 2 -or $uscite.Count -ne 1 -or $uscite[0].Ruolo -ne 'Esteso' -or
    $uscite[0].Connessione -ne 'HDMI' -or $uscite[0].GPU -like 'Miracast*' -or
    @($schermi | Where-Object Ruolo -EQ 'Principale').Count -ne 1) {
    throw 'Uscita HDMI dedicata assente o ambigua. Controlla il cavo e la modalità Estendi.'
}
$uscita = $uscite[0]
if ($uscita.Desktop -notin '2560x1440','1920x1080' -or $uscita.Segnale -notin $uscita.Desktop,'3840x2160' -or
    [Math]::Abs([double]$uscita.FrequenzaHz - 60) -ge 0.1) {
    throw 'Imposta il desktop HDMI a 1440p o 1080p a circa 60 Hz. Il segnale può restare a 2160p.'
}
$uscita
