#requires -Version 7.0
<#
.SYNOPSIS
Verifica che il gioco abbia uno schermo HDMI dedicato prima della trasmissione.
.DESCRIPTION
Controlla gli schermi attivi senza cambiare il desktop. Termina con un errore se
l’uscita è assente, duplicata, principale o ambigua.
#>
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Modello)
$ErrorActionPreference = 'Stop'
$schermi = @(& (Join-Path $PSScriptRoot 'Schermi.ps1') -Dati)
$uscite = @($schermi | Where-Object Modello -EQ $Modello)
if ($uscite.Count -ne 1 -or $uscite[0].Ruolo -ne 'Esteso' -or $uscite[0].Connessione -ne 'HDMI' -or
    @($schermi | Where-Object Ruolo -EQ 'Principale').Count -ne 1) {
    throw 'Uscita HDMI dedicata assente o ambigua. Controlla il cavo e la modalità Estendi.'
}
$uscita = $uscite[0]
if ($uscita.Desktop -notin '1920x1080','2560x1440','3840x2160' -or $uscita.Segnale -ne $uscita.Desktop) {
    throw 'Desktop e segnale HDMI devono coincidere in una modalità 16:9 supportata.'
}
$uscita
