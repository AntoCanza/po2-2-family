#requires -Version 7.0
# Prove sintetiche. Nessun accesso al gioco o alla TV.
$ErrorActionPreference='Stop'
$LASTEXITCODE=0
$root=Split-Path -Parent $PSScriptRoot
$video=Join-Path $root 'CadenzaTV.ps1'
$audio=Join-Path $root 'VerificaAudioTV.ps1'
$simulati=@{Dispositivo='tv';Adb='Invoke-EsilioAdbSimulato'}
$superficie='SurfaceView[com.valvesoftware.steamlink/com.valvesoftware.steamlink.SteamLink](BLAST)'
$stato=@{Tempo=1000000000L;Audio=0;DoppioVideo=$false;DoppioAudio=$false}

function Invoke-EsilioAdbSimulato {
    switch -Exact ($args -join ' ') {
        '-s tv shell pm list features' { 'feature:android.software.leanback' }
        '-s tv shell dumpsys SurfaceFlinger' {
            "* Layer 0x1 ($superficie#1)"
            '  geomBufferSize=[0 0 1280 256]'
            "* Layer 0x2 ($superficie#2)"
            '  geomBufferSize=[0 0 2560 1440]'
            if ($stato.DoppioVideo) {
                "* Layer 0x3 ($superficie#3)"
                '  geomBufferSize=[0 0 1920 1080]'
            }
        }
        "-s tv shell dumpsys SurfaceFlinger --latency '$superficie#2'" {
            '16666667'
            "0 $($stato.Tempo) 0"
            foreach ($i in 1..10) {
                $stato.Tempo+=16666667L
                "0 $($stato.Tempo) 0"
            }
        }
        '-s tv shell cmd package list packages -U com.valvesoftware.steamlink' {
            'package:com.valvesoftware.steamlink uid:12345'
        }
        '-s tv shell dumpsys media.aaudio' {
            $stato.Audio++
            '0x1 12346 42 yes 0 0 0 0 0 0 0 44100 1 9000 0 9'
            "0x2 12345 43 yes 0 0 0 0 0 0 0 48000 1 $($stato.Audio*48000) 0 $($stato.Audio*2)"
            if ($stato.DoppioAudio) { '0x3 12345 43 yes 0 0 0 0 0 0 0 48000 1 9000 0 0' }
        }
        default { throw 'Comando ADB inatteso nella simulazione.' }
    }
}

$cadenza=& $video @simulati -Secondi 5
if ($cadenza.FpsTV -ne 60 -or $cadenza.Segmenti -ne 1 -or $cadenza.Oltre25Ms -ne 0) {
    throw 'Cadenza della superficie video errata.'
}
$traccia=& $audio @simulati -Secondi 1 -SteamLink
if ($traccia.FrequenzaHz -ne 48000 -or !$traccia.Attiva -or !$traccia.ContatoreInMovimento -or $traccia.AumentoXRuns -ne 2) {
    throw 'Misura AAudio errata.'
}
$stato.DoppioVideo=$true
try { $null=& $video @simulati -SteamLink; throw 'Due superfici video accettate.' }
catch { if ($_.Exception.Message -notlike 'Serve una sola superficie video*') { throw } }
$stato.DoppioAudio=$true
try { $null=& $audio @simulati; throw 'Due tracce audio accettate.' }
catch { if ($_.Exception.Message -notlike 'Serve una sola traccia attiva*') { throw } }
'Video e audio di Steam Link verificati con campioni sintetici.'
