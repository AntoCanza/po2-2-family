#requires -Version 7.0
<#
.SYNOPSIS
Confronta PoE 2, il video sulla TV e l’audio per lo stesso intervallo, a statistiche spente.
.DESCRIPTION
Aprire la partita sulla TV. Sono necessari PresentMon con metriche v1, ADB
autorizzato sulla TCL e il modulo ThreadJob di PowerShell 7. Le misurazioni
si sovrappongono ma i loro istanti di inizio e fine possono differire.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Dispositivo,
    [ValidateRange(5,300)][int]$Secondi=30,
    [string]$Adb='adb.exe',
    [string]$PresentMon="$env:ProgramFiles\AMD\CNext\CNext\PresentMon-x64.exe",
    [switch]$SteamLink,
    [switch]$Miracast
)
$ErrorActionPreference='Stop'
if ($SteamLink -and $Miracast) {throw 'Seleziona un solo client tra Steam Link e Miracast.'}
$Adb=(Get-Command $Adb -CommandType Application | Select-Object -First 1).Source
$PresentMon=(Get-Command $PresentMon -CommandType Application | Select-Object -First 1).Source
$inputs=[ordered]@{
    CadenzaPC=@{Secondi=$Secondi;PresentMon=$PresentMon}
    CadenzaTV=@{Secondi=$Secondi;Dispositivo=$Dispositivo;Adb=$Adb;SteamLink=$SteamLink;Miracast=$Miracast}
    VerificaAudioTV=@{Secondi=$Secondi;Dispositivo=$Dispositivo;Adb=$Adb;SteamLink=$SteamLink;Miracast=$Miracast}
}
$jobs=@()
try {
    foreach($name in $inputs.Keys) {
        $file=Join-Path $PSScriptRoot "$name.ps1"
        $jobs+=Start-ThreadJob -ArgumentList $file,$inputs[$name] -ScriptBlock {
            param($scriptFile,$params)
            $ErrorActionPreference='Stop'
            & $scriptFile @params
        }
    }
    $null=Wait-Job -Job $jobs -Timeout ($Secondi+35)
    foreach ($job in $jobs) {
        if ($job.State -notin 'Completed','Failed') {throw 'Una misura non si è conclusa in tempo.'}
    }
    [pscustomobject]@{
        PC=@(Receive-Job -Job $jobs[0])
        TV=Receive-Job -Job $jobs[1]
        Audio=Receive-Job -Job $jobs[2]
    }
} finally {
    if ($jobs.Count) {Remove-Job -Job $jobs -Force}
}
