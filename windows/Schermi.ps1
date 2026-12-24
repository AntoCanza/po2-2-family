#requires -Version 7.0
<#
.SYNOPSIS
Mostra le uscite attive del PC e le modalità 16:9 utilizzabili per la TV.
.DESCRIPTION
Restituisce un oggetto per ogni schermo attivo, senza modificare Windows.
La frequenza del segnale deriva dal rapporto esatto fornito dal driver.
Le modalità progressive per il desktop sono espresse in Hz interi da Windows.
In modalità clone le uscite condividono la stessa sorgente desktop.
.PARAMETER Dati
Mantiene gli elenchi delle frequenze come array numerici per elaborazioni e JSON.
.PARAMETER VerificaHz
Controlla se Windows accetta le coppie di frequenze a desktop invariati. Serve
uno schermo DisplayPort e uno HDMI. Non applica né salva alcuna modalità.
.EXAMPLE
.\windows\Schermi.ps1 | Where-Object Connessione -eq 'HDMI'
.EXAMPLE
.\windows\Schermi.ps1 -Dati | ConvertTo-Json
#>
[CmdletBinding()]
param([switch]$Dati, [switch]$VerificaHz)

$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'Esegui questo comando sul PC Windows che ospita il gioco.' }
if (-not ('Esilio.Schermi' -as [type])) {
    Add-Type -Path (Join-Path $PSScriptRoot 'Schermi.cs')
}

if ($VerificaHz) {
    foreach($pair in @(@(0,0), @(60,60), @(120,60))) {
        $rc=[Esilio.Schermi]::VerificaFrequenze($pair[0],$pair[1])
        [pscustomobject]@{
            Profilo=if ($pair[0]) {"DP $($pair[0]) Hz, HDMI $($pair[1]) Hz"} else {'Segnali attuali'}
            Accettato=($rc -eq 0)
            CodiceWindows=$rc
        }
    }
    return
}

function Format-EsilioRates([uint32[]]$Rates) {
    if ($Dati) { return ,$Rates }
    if (!$Rates.Count) { return '—' }
    return $Rates -join ', '
}

foreach ($screen in [Esilio.Schermi]::Leggi()) {
    [pscustomobject]@{
        Modello     = $screen.Model
        GPU         = $screen.Gpu
        Connessione = $screen.Connector
        Ruolo       = $screen.Role
        Desktop     = $screen.Desktop
        Sinistra    = $screen.Left
        Alto        = $screen.Top
        Segnale     = $screen.Signal
        FrequenzaHz = if ($screen.Denominator) { [Math]::Round($screen.Numerator / $screen.Denominator, 5) }
        RapportoHz  = if ($screen.Denominator) { "$($screen.Numerator)/$($screen.Denominator)" }
        '1080pHz'   = Format-EsilioRates $screen.Rates(1920,1080)
        '1440pHz'   = Format-EsilioRates $screen.Rates(2560,1440)
        '2160pHz'   = Format-EsilioRates $screen.Rates(3840,2160)
    }
}
