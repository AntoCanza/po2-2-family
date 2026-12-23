#requires -Version 7.0
<#
.SYNOPSIS
Correla gli avvii anomali di oggi con PoE 2, Steam e il registro di sistema.
.DESCRIPTION
Le ore dell'evento 41 sono quelle del nuovo avvio. Il registro del gioco può
essere incompleto. Stampa categorie e orari, senza nomi dei giocatori, righe
dei log, indirizzi o percorsi locali. Esaminare i dati solo sul PC interessato.
#>
[CmdletBinding()]
param(
    [datetime]$Giorno=(Get-Date).Date,
    [string]$LogGioco="${env:ProgramFiles(x86)}\Grinding Gear Games\Path of Exile 2 - poe2_production\logs\Client.txt",
    [string]$LogSteam
)
$ErrorActionPreference='Stop'
$day=$Giorno.Date
$end=$day.AddDays(1)
if(!$LogSteam){
    $path=Get-ItemPropertyValue 'HKCU:\Software\Valve\Steam' -Name SteamPath -ErrorAction SilentlyContinue
    if($path){$LogSteam=Join-Path $path 'logs/streaming_log.txt'}
}
function Get-EsilioDate([string]$Stamp,[string]$Format){
    [datetime]::ParseExact($Stamp,$Format,[cultureinfo]::InvariantCulture)
}
function Get-EsilioEventi([hashtable]$Filter){
    try { Get-WinEvent -FilterHashtable $Filter }
    catch {if($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*'){throw}}
}
$events=@(Get-EsilioEventi @{
    LogName='System';StartTime=$day.AddMinutes(-3);EndTime=$end.AddMinutes(3)
    Id=41,4101,46,161,1001,1,17,18,19,20,1074,6006
})
$boots=@($events|Where-Object {$_.Id -eq 41 -and $_.ProviderName -eq 'Microsoft-Windows-Kernel-Power' -and
    $_.TimeCreated -ge $day -and $_.TimeCreated -lt $end}|Sort-Object TimeCreated)
if(!$boots.Count){Write-Verbose 'Nessun evento Kernel-Power 41.';return}
$game=@(if($LogGioco -and (Test-Path -LiteralPath $LogGioco -PathType Leaf)){
    $prefix=$day.ToString('yyyy/MM/dd',[cultureinfo]::InvariantCulture)
    $previous=$day.AddDays(-1).ToString('yyyy/MM/dd',[cultureinfo]::InvariantCulture)
    foreach($line in (Select-String -LiteralPath $LogGioco -Pattern "^($prefix |$previous 23:5[789]:)" -CaseSensitive).Line){
        if(!$line.StartsWith($prefix) -or $line -notmatch '^([0-9/]{10} \d\d:\d\d:\d\d) .*?\[\w+ Client \d+\] (.*)$'){continue}
        $time=Get-EsilioDate $Matches[1] 'yyyy/MM/dd HH:mm:ss'
        $type=switch -Regex ($Matches[2]){
            '^Generating level \d+ area ' {'Generazione zona';break}
            '^\[LOADING SCREEN\].*Duration' {'Fine caricamento';break}
            '^\[WINDOW\] Gained focus' {'Primo piano';break}
            '^\[WINDOW\] Lost focus' {'In secondo piano';break}
            '^\[D3D12\].*Found matching adapter' {'Avvio D3D12';break}
            '^\[D3D12\].*(DXGI_ERROR|device lost|device removed)' {'Errore D3D12';break}
        }
        [pscustomobject]@{Time=$time;Tipo=$type}
    }
})
$capture=@(if($LogSteam -and (Test-Path -LiteralPath $LogSteam -PathType Leaf)){
    foreach($line in (Select-String -LiteralPath $LogSteam -SimpleMatch 'setting capture size').Line){
        if($line -match '^\[([0-9-]{10} \d\d:\d\d:\d\d)\].*setting capture size (\d{2,5}x\d{2,5})\s*$'){
            [pscustomobject]@{Time=Get-EsilioDate $Matches[1] 'yyyy-MM-dd HH:mm:ss';Formato=$Matches[2]}
        }
    }
})
foreach($boot in $boots){
    $data=@{}
    foreach($v in ([xml]$boot.ToXml()).Event.EventData.Data){$data[$v.Name]=$v.'#text'}
    $time=$boot.TimeCreated
    $from=$time.AddMinutes(-3)
    $window=@($game|Where-Object {$_.Time -ge $from -and $_.Time -lt $time})
    $last=$window|Where-Object Tipo|Select-Object -Last 1
    $steam=$capture|Where-Object {$_.Time -ge $from -and $_.Time -lt $time}|Select-Object -Last 1
    $alerts=@($events |Where-Object {$_.TimeCreated -ge $from -and $_.TimeCreated -lt $time -and
        $_.ProviderName -in 'Microsoft-Windows-WHEA-Logger','Display','volmgr','Microsoft-Windows-WER-SystemErrorReporting','User32','EventLog'} |
        ForEach-Object {"$($_.ProviderName) $($_.Id)"})
    $post=@($events |Where-Object {$_.TimeCreated -ge $time -and $_.TimeCreated -lt $time.AddMinutes(3) -and
        $_.ProviderName -in 'Microsoft-Windows-WHEA-Logger','Display','volmgr','Microsoft-Windows-WER-SystemErrorReporting'} |
        ForEach-Object {"$($_.ProviderName) $($_.Id)"})
    [pscustomobject]@{
        Avvio=$time.ToString('yyyy-MM-dd HH:mm:ss')
        BugcheckCode=$data.BugcheckCode
        PressioneProlungata=$data.LongPowerButtonPressDetected
        InSospensione=$data.SleepInProgress
        WHEAAvvio=$data.WHEABootErrorCount
        UltimaRigaGioco=if($window.Count){$window[-1].Time.ToString('HH:mm:ss')}
        UltimaFaseRiconosciuta=if($last){"$($last.Time.ToString('HH:mm:ss')) $($last.Tipo)"}
        UltimoCambioCattura=if($steam){"$($steam.Time.ToString('HH:mm:ss')) $($steam.Formato)"}
        EventiTreMinutiPrima=$alerts
        EventiTreMinutiDopo=$post
    }
}
