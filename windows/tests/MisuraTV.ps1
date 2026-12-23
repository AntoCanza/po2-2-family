#requires -Version 7.0
# Dati sintetici. Nessuna chiamata a dispositivi o ad adb.exe.
$ErrorActionPreference = 'Stop'
$LASTEXITCODE = 0
$measure = Join-Path $PSScriptRoot '../MisuraTV.ps1'
$samples = [Collections.Generic.Queue[string]]::new()
$focus = 'com.limelight/com.limelight.Game'
$feature = 'feature:android.software.leanback'

function Invoke-EsilioAdbSimulato {
    switch ($args -join ' ') {
        '-s tv shell pm list features' { $feature }
        '-s tv shell dumpsys window' {
            "  mCurrentFocus=Window{abc u0 $focus}"
            '  mFocusedApp=ActivityRecord{abc u0 com.limelight/.Game t1}'
        }
        '-s tv exec-out uiautomator dump /dev/tty' { $samples.Dequeue() }
        default { throw 'Comando inatteso' }
    }
}

$xml = @'
<?xml version="1.0"?><hierarchy><node package="com.limelight" text="Flusso video: 1920x1080 60,00 FPS&#10;Decoder: c2.mtk.hevc.decoder&#10;Frame rate in ingresso dalla rete: 59,00 FPS&#10;Frame rate renderizzato: 58,00 FPS&#10;Frame scartati dalla tua connessione di rete: 0,00%&#10;Latenza media della rete: 16 ms (varianza: 18 ms)&#10;Latenza di codifica da parte dell'host min/max/average: 3,1/11,3/4,2 ms&#10;Tempo medio di decodifica: 4,63 ms"/></hierarchy>UI hierarchy dumped to: /dev/tty
'@
$samples.Enqueue($xml)
$samples.Enqueue($xml.Replace('60,00','59.50').Replace('58,00','56.00').Replace('0,00%','2.50%').Replace('18 ms','ms'))
$samples.Enqueue($xml.Replace('16 ms (varianza: 18 ms)','non disponibile').Replace('hevc','avc'))
$samples.Enqueue($xml.Replace('1920x1080','3840x2160'))
$samples.Enqueue($xml.Replace('60,00','0,00'))
$samples.Enqueue($xml.Replace('com.limelight','com.example'))
$samples.Enqueue('<hierarchy><node></hierarchy>')
$result = @(& $measure -Dispositivo tv -Adb Invoke-EsilioAdbSimulato -Campioni $samples.Count)
if ($result.Count -ne 3 -or $samples.Count) { throw 'Separazione delle modalità o numero letture' }
$hd = $result | Where-Object { $_.Risoluzione -eq '1920x1080' -and $_.Decoder -eq 'c2.mtk.hevc.decoder' }
if ($hd.Validi -ne 2 -or $hd.Richiesti -ne 7 -or $hd.Scartati -ne 3 -or $hd.AltraModalita -ne 2) {
    throw 'Conteggio dei campioni'
}
if ($hd.FpsFlusso.Media -ne 59.75 -or $hd.FpsIngresso.Min -ne 59 -or $hd.FpsResi.Media -ne 57 -or
    $hd.FpsResi.Min -ne 56 -or $hd.FpsResi.Max -ne 58 -or $hd.ScartiRetePercento.Media -ne 1.25) {
    throw 'FPS o perdite di rete'
}
if ($hd.ReteMs.Campioni -ne 2 -or $hd.VarianzaMs.Campioni -ne 1 -or $hd.VarianzaMs.Media -ne 18 -or
    $hd.CodificaMinMs.Min -ne 3.1 -or $hd.CodificaMaxMs.Max -ne 11.3 -or
    $hd.CodificaMediaMs.Media -ne 4.2 -or $hd.DecodificaMs.Media -ne 4.63) { throw 'Latenze' }
$avc = $result | Where-Object Decoder -EQ 'c2.mtk.avc.decoder'
if ($avc.ReteMs.Campioni -ne 0 -or $null -ne $avc.ReteMs.Media) { throw 'Rete non disponibile' }

# La finestra effettiva ha la precedenza su mFocusedApp. Non leggere altre app.
$focus = 'com.limelight/com.limelight.GameSettings'
try { & $measure -Dispositivo tv -Adb Invoke-EsilioAdbSimulato -Campioni 1; throw 'Focus non verificato' }
catch { if ($_.Exception.Message -notlike 'Nessun campione valido*') { throw } }
$feature = 'feature:android.hardware.touchscreen'
try { & $measure -Dispositivo tv -Adb Invoke-EsilioAdbSimulato -Campioni 1; throw 'TV non verificata' }
catch { if ($_.Exception.Message -notlike 'Serve una TV Android*') { throw } }
'MisuraTV superato'
