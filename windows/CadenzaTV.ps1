#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Dispositivo,
    [ValidateNotNullOrEmpty()][string]$Adb = 'adb.exe',
    [ValidateRange(5,300)][int]$Secondi = 30,
    [switch]$SteamLink,
    [switch]$Miracast
)
$ErrorActionPreference = 'Stop'
if($SteamLink -and $Miracast){throw 'Seleziona un solo client tra Steam Link e Miracast.'}
$PSNativeCommandUseErrorActionPreference = $false

$features = & $Adb -s $Dispositivo shell pm list features 2>$null
if ($LASTEXITCODE -or $features -notcontains 'feature:android.software.leanback') {
    throw 'Verifica che il dispositivo indicato sia una TV Android autorizzata in ADB.'
}

# Il nome viene passato alla shell Android solo dopo la verifica integrale.
if($SteamLink){
    # Steam Link crea una superficie 1280 × 256 distinta per il grafico.
    # Usiamo la superficie con video attivo, mai quella delle statistiche.
    $pattern = '\ASurfaceView\[com\.valvesoftware\.steamlink/com\.valvesoftware\.steamlink\.SteamLink\]\(BLAST\)#[0-9]+\z'
    $dump=& $Adb -s $Dispositivo shell dumpsys SurfaceFlinger 2>$null
    if ($LASTEXITCODE) {throw 'SurfaceFlinger non disponibile.'}
    $candidate=$null
    $layers=@(foreach($row in $dump){
        if($row -cmatch '^\* Layer \S+ \((.+)\)$'){
            $candidate=$Matches[1]
        }elseif($candidate -and $row -match 'geomBufferSize=\[0 0 (\d+) (\d+)\]'){
            if([int]$Matches[2] -ge 360 -and $candidate -cmatch $pattern){$candidate}
            $candidate=$null
        }
    })
}else{
    $pattern = if($Miracast){
        '\ASurfaceView\[com\.tcl\.miracast/com\.tcl\.miracast\.SinkActivity\]\(BLAST\)#[0-9]+\z'
    }else{
        '\ASurfaceView\[com\.limelight/com\.limelight\.Game\]\(BLAST\)#[0-9]+\z'
    }
    $layers = @(& $Adb -s $Dispositivo shell dumpsys SurfaceFlinger --list 2>$null |
        Where-Object { $_ -cmatch $pattern })
}
if ($LASTEXITCODE) { throw 'Impossibile leggere le superfici video della TV.' }
if ($layers.Count -ne 1) { throw 'Verifica il client selezionato e la presenza di una sola superficie video sulla TV.' }
$layer = $layers[0]

function Read-EsilioPresentazioni {
    $lines = & $Adb -s $Dispositivo shell "dumpsys SurfaceFlinger --latency '$layer'" 2>$null
    if ($LASTEXITCODE) { throw 'Lettura interrotta. Verifica la connessione ADB alla TV.' }
    $times = [Collections.Generic.SortedSet[long]]::new()
    foreach ($line in $lines) {
        # La prima riga indica il periodo del display. Delle triple serve solo il secondo tempo.
        if ($line -notmatch '^\s*-?[0-9]+\s+([0-9]+)\s+-?[0-9]+\s*$') { continue }
        $time = [long]$Matches[1]
        if ($time -gt 0 -and $time -lt [long]::MaxValue) { [void]$times.Add($time) }
    }
    if (!$times.Count) { throw 'Nessuna presentazione valida. Verifica che la stessa partita sia ancora attiva sulla TV.' }
    return ,$times
}

# Escludi lo storico e anche il primo intervallo a cavallo dell'inizio della misura.
$last = (Read-EsilioPresentazioni).Max
$watch = [Diagnostics.Stopwatch]::StartNew()
$polls = [Math]::Ceiling($Secondi / 0.85)
$frames = 0
$segments = 0
$lost = 0
$empty = 0
$totalNs = 0L
$maxNs = 0L
$over25 = 0
$over45 = 0
for ($i = 1; $i -le $polls; $i++) {
    $delay = [int]($i * $Secondi * 1000 / $polls - $watch.ElapsedMilliseconds)
    if ($delay -gt 0) { Start-Sleep -Milliseconds $delay }
    elseif ($i -lt $polls) { continue }
    $times = Read-EsilioPresentazioni
    if ($times.Max -lt $last) { throw 'I tempi della superficie video sono ripartiti. Ripeti la misura.' }
    if ($times.Max -eq $last) {
        $empty++
        continue
    }
    # Se il buffer circolare non copre più l'ultima lettura, non misurare il buco.
    $overlap = $times.Contains($last)
    if (!$overlap) { $lost++ }
    foreach ($time in $times) {
        if ($time -le $last) { continue }
        if (!$frames -or !$overlap) {
            $segments++
            $overlap = $true
        } else {
            $delta = $time - $last
            $totalNs += $delta
            if ($delta -gt $maxNs) { $maxNs = $delta }
            if ($delta -gt 25000000) { $over25++ }
            if ($delta -gt 45000000) { $over45++ }
        }
        $frames++
        $last = $time
    }
}
$watch.Stop()
$intervals = $frames - $segments
if (!$intervals) { throw 'Fotogrammi nuovi insufficienti per calcolare la cadenza. Controlla la riproduzione sulla TV.' }
[pscustomobject]@{
    SecondiOsservati = [Math]::Round($watch.Elapsed.TotalSeconds, 3)
    SecondiCoperti = [Math]::Round($totalNs / 1e9, 3)
    Fotogrammi = $frames
    Segmenti = $segments
    SovrapposizioniPerse = $lost
    LettureSenzaNovita = $empty
    Intervalli = $intervals
    FpsTV = [Math]::Round($intervals * 1e9 / $totalNs, 3)
    IntervalloMedioMs = [Math]::Round($totalNs / $intervals / 1e6, 3)
    IntervalloMassimoMs = [Math]::Round($maxNs / 1e6, 3)
    Oltre25Ms = $over25
    Oltre45Ms = $over45
}
