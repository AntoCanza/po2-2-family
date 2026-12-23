#requires -Version 7.0
# Campionamento in sola lettura dei motori 3D e di codifica. Non sommare motori diversi.
param([ValidateRange(5,120)][int]$Secondi=25)
$ErrorActionPreference='Stop'
$gioco=@(Get-Process 'PathOfExile*' | Where-Object MainWindowTitle -EQ 'Path of Exile 2')
$video=@(Get-Process 'sunshine')
if($gioco.Count -ne 1 -or $video.Count -ne 1){throw 'Avvia una sessione di PoE 2 e una di Sunshine.'}
$giocoId=$gioco[0].Id
$videoId=$video[0].Id
function Get-EsilioPicco($Rows,[int]$AppId,[string]$Tipo){
    $values=@($Rows | Where-Object Name -Match "^pid_${AppId}_.*engtype_($Tipo)$" | ForEach-Object UtilizationPercentage)
    if($values.Count){($values|Measure-Object -Maximum).Maximum}
}
$timer=[Diagnostics.Stopwatch]::StartNew()
$campioni=@(while($timer.Elapsed.TotalSeconds -lt $Secondi){
    $prima=$timer.ElapsedMilliseconds
    $gpu=Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -Filter "Name LIKE 'pid_${giocoId}_%' OR Name LIKE 'pid_${videoId}_%'"
    $cpu=Get-CimInstance Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'"
    [pscustomobject]@{
        CpuTotale=$cpu.PercentProcessorTime
        Gioco3D=Get-EsilioPicco $gpu $giocoId '3D'
        Sunshine3D=Get-EsilioPicco $gpu $videoId '3D'
        Codifica=Get-EsilioPicco $gpu $videoId 'Video Codec Engine|VideoEncode'
    }
    $attesa=1000-($timer.ElapsedMilliseconds-$prima)
    if($attesa -gt 0){Start-Sleep -Milliseconds $attesa}
})
foreach($nome in 'CpuTotale','Gioco3D','Sunshine3D','Codifica'){
    $valori=@($campioni|ForEach-Object { if($null -ne $_.$nome){$_.$nome} }|Sort-Object)
    if(!$valori.Count){Write-Warning "Contatore $nome assente";continue}
    [pscustomobject]@{
        Motore=$nome; Campioni=$valori.Count
        MediaPercento=[math]::Round(($valori|Measure-Object -Average).Average,1)
        P95Percento=$valori[[math]::Ceiling($valori.Count*0.95)-1]
        MaxPercento=$valori[-1]
    }
}
