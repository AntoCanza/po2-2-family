#requires -Version 7.0
<#
.SYNOPSIS
Verifica che il gioco abbia uno schermo HDMI dedicato prima della trasmissione.
.DESCRIPTION
Controlla gli schermi attivi senza cambiare il desktop. In modalità Miracast
accetta solo una coppia HDMI e TV con il principale separato. Per gli altri
client il monitor HDMI deve essere esteso.
#>
[CmdletBinding()]
param([Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Modello,[switch]$Miracast)
$ErrorActionPreference = 'Stop'
$schermi = @(& (Join-Path $PSScriptRoot 'Schermi.ps1') -Dati)
$uscite = @($schermi | Where-Object Modello -EQ $Modello)
if ($Miracast) {
    $pair=@($schermi | Where-Object { $_.Ruolo -eq 'Clone' -and $_.Desktop -eq '1920x1080' })
    $source=@($pair | Where-Object { $_.Modello -eq $Modello -and $_.Connessione -eq 'HDMI' -and $_.GPU -notlike 'Miracast*' })
    $remote=@($pair | Where-Object { $_.GPU -like 'Miracast*' -and $_.Segnale -eq $_.Desktop -and [Math]::Abs($_.FrequenzaHz-60) -lt 0.1 })
    if ($schermi.Count -ne 3 -or @($schermi | Where-Object Ruolo -eq 'Principale').Count -ne 1 -or
        $uscite.Count -ne 1 -or $source.Count -ne 1 -or $remote.Count -ne 1) {
        throw 'Verifica il duplicato HDMI e Miracast a 1080p60.'
    }
    return $source[0]
}
if ($uscite.Count -ne 1 -or $uscite[0].Ruolo -ne 'Esteso' -or $uscite[0].Connessione -ne 'HDMI' -or
    @($schermi | Where-Object Ruolo -EQ 'Principale').Count -ne 1) {
    throw 'Uscita HDMI dedicata assente o ambigua. Controlla il cavo e la modalità Estendi.'
}
$uscita = $uscite[0]
if ($uscita.Desktop -notin '1920x1080','2560x1440','3840x2160' -or $uscita.Segnale -ne $uscita.Desktop) {
    throw 'Desktop e segnale HDMI devono coincidere in una modalità 16:9 supportata.'
}
$uscita
