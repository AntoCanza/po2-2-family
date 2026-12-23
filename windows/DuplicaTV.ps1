#requires -Version 7.0
<#
.SYNOPSIS
Verifica o duplica il solo monitor HDMI sullo schermo Miracast a 1080p60.
.DESCRIPTION
Collega la TV con Win + K e scegli Estendi. Posiziona l'HDMI subito a destra
del principale, allineato in alto. Senza -Applica verifica solo la compatibilità.
La modifica non viene salvata in Windows. Non riapre una sessione interrotta.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateNotNullOrEmpty()][string]$Modello='28E850',
    [switch]$Applica
)
$ErrorActionPreference='Stop'
$lettura=Join-Path $PSScriptRoot 'Schermi.ps1'
$all=@(& $lettura -Dati)
if (@($all | Where-Object Ruolo -eq 'Clone').Count) {
    $null=& (Join-Path $PSScriptRoot 'VerificaTV.ps1') -Modello $Modello -Miracast
    Write-Verbose 'Duplicazione già attiva.'
    & $lettura
    return
}
$rc=[Esilio.Schermi]::DuplicaTV($Modello,$false)
if ($rc) {throw "Windows ha rifiutato la verifica della configurazione (codice $rc)."}
if (!$Applica) {
    [pscustomobject]@{Compatibile=$true; Applicato=$false; Modello=$Modello}
    return
}
if (Get-Process 'PathOfExile*','EsilioSegnale' -ErrorAction SilentlyContinue) {
    throw 'Chiudi il gioco e il segnale di prova prima di cambiare schermo.'
}
if ($PSCmdlet.ShouldProcess($Modello,'Duplica su Miracast a 1080p60 per questa sessione')) {
    $rc=[Esilio.Schermi]::DuplicaTV($Modello,$true)
    if ($rc) {throw "Windows ha rifiutato la duplicazione (codice $rc)."}
    & $lettura
}
