#requires -Version 7.0
<#
.SYNOPSIS
Controlla la traccia AAudio di Steam Link sulla TCL.
.DESCRIPTION
Lettura ADB per Google TV con il formato AAudio della TCL provata.
Non registra audio, non cambia il volume e non richiede le statistiche video.
La progressione del contatore non garantisce che l'audio sia udibile.
.PARAMETER SteamLink
Opzione facoltativa mantenuta per compatibilità con i comandi precedenti.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Dispositivo,
    [ValidateNotNullOrEmpty()][string]$Adb='adb.exe',
    [ValidateRange(1,300)][int]$Secondi=2,
    [switch]$SteamLink
)
$ErrorActionPreference='Stop'
function Read-EsilioAudioValve {
    $pkg=(& $Adb -s $Dispositivo shell cmd package list packages -U com.valvesoftware.steamlink) -join ''
    if ($LASTEXITCODE -or $pkg -notmatch '^package:com\.valvesoftware\.steamlink uid:(\d+)$') {throw 'Verifica Steam Link sulla TV.'}
    $uidAudio=$Matches[1]
    $lines=@(& $Adb -s $Dispositivo shell dumpsys media.aaudio |
        Where-Object {$_ -match "^\s*0x\w+\s+$uidAudio\s+\d+\s+yes\s+"})
    if($LASTEXITCODE -or $lines.Count -ne 1){throw 'Serve una sola traccia attiva di Steam Link in modalità audio a bassa latenza.'}
    $col=$lines[0].Trim() -split '\s+'
    if($col.Count -lt 16 -or ($col[-5..-1] -join ' ') -notmatch '^\d+ \d+ \d+ -?\d+ \d+$'){
        throw 'Formato AAudio inatteso.'
    }
    [pscustomobject]@{Id=$col[0];Hz=[int]$col[-5];Contatore=[long]$col[-3];XRuns=[long]$col[-1]}
}
$prima=Read-EsilioAudioValve
Start-Sleep -Seconds $Secondi
$dopo=Read-EsilioAudioValve
if ($prima.Id -ne $dopo.Id -or $prima.XRuns -gt $dopo.XRuns){throw 'Traccia cambiata durante la verifica. Riprova.'}
[pscustomobject]@{
    FrequenzaHz=$dopo.Hz
    Attiva=$true
    ContatoreInMovimento=($dopo.Contatore -ne $prima.Contatore)
    AumentoXRuns=$dopo.XRuns - $prima.XRuns
}
