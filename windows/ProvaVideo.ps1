#requires -Version 7.0
<#
.SYNOPSIS
Misura la cattura della finestra di Path of Exile 2 e la codifica AMD a 60 FPS.
.DESCRIPTION
Scarta il video in memoria. Nessuna registrazione, riproduzione, connessione o acquisizione audio.
Usa le dimensioni della finestra, salvo richiesta esplicita di simulare un formato video.
.PARAMETER SimulaUscita
Ridimensiona la cattura in 16:9 preservando le proporzioni. Lascia invariate le opzioni del gioco.
.EXAMPLE
.\windows\ProvaVideo.ps1 -SimulaUscita 2160p -Secondi 5 -Codec HEVC
#>
[CmdletBinding()]
param(
    [string]$FFmpeg = 'ffmpeg.exe',
    [ValidateSet('H264','HEVC')][string]$Codec = 'HEVC',
    [ValidateRange(2,120)][int]$Secondi = 10,
    [ValidateRange(5,150)][int]$Mbps,
    [ValidateSet('1080p','1440p','2160p')][string]$SimulaUscita
)
$ErrorActionPreference = 'Stop'
if (!$IsWindows) { throw 'Questa prova richiede Windows e una GPU AMD con supporto AMF.' }
$exe = (Get-Command -Name $FFmpeg -CommandType Application | Select-Object -First 1).Source
$game = @(Get-Process -Name 'PathOfExile','PathOfExileSteam','PathOfExile_x64','PathOfExile_x64Steam' -ErrorAction SilentlyContinue |
    Where-Object { $_.MainWindowTitle -eq 'Path of Exile 2' -and $_.MainWindowHandle -ne 0 -and $_.Responding })
if ($game.Count -ne 1) { throw 'Apri una sola finestra di Path of Exile 2 e attendi il caricamento.' }
$game = $game[0]
$handle = $game.MainWindowHandle.ToInt64()
if ($handle -le 0) { throw 'Finestra non valida.' }
$capture = "gfxcapture=hwnd=${handle}:capture_cursor=0:capture_border=0:max_framerate=240"

function Invoke-EsilioVideoProbe([string[]]$Arguments, [int]$Timeout) {
    $start = [Diagnostics.ProcessStartInfo]::new($exe)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardError = $true
    $start.RedirectStandardOutput = $true
    foreach ($arg in (@('-nostdin','-hide_banner','-nostats','-loglevel','verbose') + $Arguments + @('-an','-f','null','-'))) {
        $start.ArgumentList.Add($arg)
    }
    $process = $null
    $timer = [Diagnostics.Stopwatch]::StartNew()
    try {
        do {
            $game.Refresh()
            if ($game.HasExited -or $game.MainWindowHandle.ToInt64() -ne $handle -or $game.MainWindowTitle -ne 'Path of Exile 2') {
                throw 'Il gioco ha cambiato finestra. Cattura interrotta.'
            }
            if (!$process) {
                $process = [Diagnostics.Process]::Start($start)
                $log = $process.StandardError.ReadToEndAsync()
                $sizes = $process.StandardOutput.ReadToEndAsync()
            }
            if ($timer.Elapsed.TotalSeconds -gt $Timeout) { throw 'Tempo scaduto. Verifica che il gioco sia visibile e attivo.' }
        } while (!$process.WaitForExit(200))
        $timer.Stop()
        if ($process.ExitCode) {
            $reason = $log.Result -split '\r?\n' | Where-Object { $_ -match 'error|invalid|failed|unsupported|not found|unknown|no such' } |
                Select-Object -First 2
            throw "FFmpeg ha restituito $($process.ExitCode). $($reason -join ' ')"
        }
        $video = [regex]::Match($log.Result, 'Stream #\d+:\d+[^\r\n]*Video:[^\r\n]*?\b(\d{3,5})x(\d{3,5})\b')
        if (!$video.Success) { throw 'Formato video della finestra non rilevato.' }
        [pscustomobject]@{
            Size = "$($video.Groups[1].Value)x$($video.Groups[2].Value)"
            Height = [int]$video.Groups[2].Value
            Seconds = $timer.Elapsed.TotalSeconds
            Log = $log.Result
            Sizes = $sizes.Result
        }
    } finally {
        if ($process) {
            if (!$process.HasExited) { $process.Kill(); $process.WaitForExit() }
            $process.Dispose()
        }
    }
}

$probe = @('-filter_complex',$capture,'-frames:v','1','-c:v','wrapped_avframe')
$source = Invoke-EsilioVideoProbe $probe 8
$target = $source.Size
$height = $source.Height
if ($SimulaUscita) {
    $height = [int]$SimulaUscita.TrimEnd('p','P')
    $width = [int]($height * 16 / 9)
    $target = "${width}x$height"
    $capture += ":width=${width}:height=${height}:resize_mode=scale_aspect"
    Write-Host "Simulazione del solo formato di uscita. Finestra $($source.Size), video $target."
}
if (!$Mbps) { $Mbps = if ($height -gt 1440) { 80 } elseif ($height -gt 1080) { 40 } else { 20 } }
$encoder = if ($Codec -eq 'HEVC') { 'hevc_amf' } else { 'h264_amf' }
$settings = @(
    '-filter_complex',"$capture,fps=60,vpp_amf=format=nv12:color_profile=bt709:in_color_range=full:out_color_range=studio",
    '-t',"$Secondi",'-fps_mode','passthrough','-enc_time_base','1:60',
    '-c:v',$encoder,'-usage','ultralowlatency','-quality','speed','-async_depth','1','-b:v',"${Mbps}M",'-g','60',
    '-stats_mux_pre','pipe:1','-stats_mux_pre_fmt','{size}'
)
$result = Invoke-EsilioVideoProbe $settings ($Secondi + 8)
if ($result.Size -ne $target) { throw 'Il formato video è cambiato durante la prova.' }
if ((Invoke-EsilioVideoProbe $probe 8).Size -ne $source.Size) {
    throw 'La finestra ha cambiato dimensioni. Ripeti la prova senza ridimensionare il gioco.'
}
$filter = [regex]::Matches($result.Log, '(\d+) frames in, (\d+) frames out; (\d+) frames dropped, (\d+) frames duplicated') |
    Where-Object { [int]$_.Groups[2].Value -gt 0 } | Select-Object -Last 1
$packets = @($result.Sizes -split '\r?\n' | Where-Object { $_ -match '^\d+$' } | ForEach-Object { [long]$_ })
if (!$filter -or $packets.Count -ne 60 * $Secondi) {
    throw "Misura incompleta. Pacchetti video rilevati $($packets.Count) su $(60 * $Secondi) attesi."
}
[pscustomobject]@{
    FinestraGioco = $source.Size
    FormatoVideo = $result.Size
    Simulazione = [bool]$SimulaUscita
    Encoder = $encoder
    SecondiVideo = $Secondi
    SecondiInclusoAvvio = [Math]::Round($result.Seconds,3)
    FotogrammiCodificati = $packets.Count
    IngressoFiltro = [int]$filter.Groups[1].Value
    UscitaFiltro = [int]$filter.Groups[2].Value
    ScartiFiltro = [int]$filter.Groups[3].Value
    DuplicatiFiltro = [int]$filter.Groups[4].Value
    MbpsRichiesti = $Mbps
    MbpsVideo = [Math]::Round(($packets | Measure-Object -Sum).Sum * 8 / 1e6 / $Secondi,2)
}
