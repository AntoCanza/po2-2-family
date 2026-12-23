#requires -Version 7.0
<#
.SYNOPSIS
Controlla il mixer di Moonlight o Miracast TCL oppure la traccia AAudio di Steam Link.
.DESCRIPTION
Lettura ADB per Google TV con il formato AudioFlinger della TCL provata.
Non registra audio, non cambia il volume e non richiede le statistiche video.
La progressione del contatore non garantisce che l'audio sia udibile.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Dispositivo,
    [string]$Adb='adb.exe',
    [ValidateRange(1,300)][int]$Secondi=2,
    [switch]$SteamLink,
    [switch]$Miracast
)
$ErrorActionPreference='Stop'
if($SteamLink -and $Miracast){throw 'Seleziona un solo client tra Steam Link e Miracast.'}
$Adb=(Get-Command $Adb -CommandType Application | Select-Object -First 1).Source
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
if($SteamLink){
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
    return
}
function Read-EsilioTraccia {
    $pacchetto=if($Miracast){'com.tcl.miracast'}else{'com.limelight'}
    $client=(& $Adb -s $Dispositivo shell pidof $pacchetto) -join ''
    if ($LASTEXITCODE -or $client -notmatch '^\d+$') {throw 'Avvia il client selezionato sulla TV autorizzata.'}
    $righe=& $Adb -s $Dispositivo shell dumpsys media.audio_flinger
    if ($LASTEXITCODE) {throw 'Mixer della TV non leggibile.'}
    $formato=$false
    $tracce=@(foreach ($riga in $righe) {
        $col=$riga.Trim() -split '\s+'
        if ($riga -match '^\s*Type\s+Id\s+Active\s+Client') {
            # Port Id, Chn mask e le quattro indicazioni in dB hanno un solo valore ciascuna.
            $formato=($col.Count -gt 28 -and $col[12] -eq 'SRate' -and $col[24] -eq 'Server' -and
                      $col[25] -eq 'FrmCnt' -and $col[28] -eq 'Underruns')
        }
        if ($formato -and $col.Count -gt 22 -and $col[2] -in 'yes','no' -and $col[3] -eq $client -and
            $col[1] -match '^\d+$' -and $col[10] -match '^\d+$' -and $col[18] -match '^[a-f0-9]{8}$') {
            [pscustomobject]@{
                Id=$col[1]; Attiva=($col[2] -eq 'yes'); Hz=[int]$col[10]
                Contatore=[Convert]::ToUInt32($col[18],16)
                Underruns=if ($col[22] -match '^(\d+)\*?$') {[long]$Matches[1]}
            }
        }
    })
    if ($tracce.Count -ne 1) {throw 'Traccia non identificabile. Verifica la sessione e il formato del mixer Android.'}
    $tracce[0]
}
$prima=Read-EsilioTraccia
Start-Sleep -Seconds $Secondi
$dopo=Read-EsilioTraccia
if ($prima.Id -ne $dopo.Id) {throw 'Traccia cambiata durante la verifica. Riprova.'}
[pscustomobject]@{
    FrequenzaHz=$dopo.Hz
    Attiva=$dopo.Attiva
    ContatoreInMovimento=($dopo.Contatore -ne $prima.Contatore)
    AumentoUnderruns=if ($null -ne $prima.Underruns -and $null -ne $dopo.Underruns -and $dopo.Underruns -ge $prima.Underruns) {
        $dopo.Underruns - $prima.Underruns
    }
}
