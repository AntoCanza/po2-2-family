#requires -Version 7.0
<#
.SYNOPSIS
Misura il percorso dalla TV al gateway Wi-Fi del PC. Usare sulla stessa LAN.
.DESCRIPTION
Il ping parte dal client Android. ADB restituisce solo il riepilogo elaborato.
Il risultato include l'andata e il ritorno e il tempo di risposta del router.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9._:-]+$')][string]$Dispositivo,
    [ValidateRange(20,500)][int]$Campioni=100,
    [string]$Adb='adb.exe'
)
$ErrorActionPreference='Stop'
$Adb=(Get-Command $Adb -CommandType Application |Select-Object -First 1).Source
$gateways=@(Get-NetIPConfiguration | Where-Object {
    $_.NetAdapter.Status -eq 'Up' -and $_.IPv4DefaultGateway
} | ForEach-Object {$_.IPv4DefaultGateway.NextHop} | Sort-Object -Unique)
if($gateways.Count -ne 1 -or $gateways[0] -notmatch '^(?:10\.|172\.(?:1[6-9]|2\d|3[01])\.|192\.168\.)'){
    throw 'Serve un solo gateway IPv4 privato sul PC.'
}
$gateway=[ipaddress]::Parse($gateways[0]).IPAddressToString
$routes=@(& $Adb -s $Dispositivo shell ip -4 route show table all)
if($LASTEXITCODE -or !($routes -match ('^default via '+[regex]::Escape($gateway)+' dev (wlan|eth)\d+\b'))){
    throw 'Verifica che il dispositivo e il PC usino lo stesso router.'
}
function Get-EsilioAscolto {
    $r=(& $Adb -s $Dispositivo shell dumpsys wifip2p | Where-Object {$_ -match '^mListenStarted (true|false)'}) -join ''
    if($r -match '^mListenStarted (true|false)$'){return [bool]::Parse($Matches[1])}
}
$before=Get-EsilioAscolto
$raw=& $Adb -s $Dispositivo shell ping -c $Campioni -i 0.21 -W 1 $gateway
if($LASTEXITCODE){throw 'Nessuna risposta dal router o comando non supportato.'}
$after=Get-EsilioAscolto
if($before -ne $after){throw 'Ascolto Wi-Fi Direct cambiato durante la prova.'}
$times=@($raw | ForEach-Object {
    if($_ -match 'icmp_seq=\d+.*time[=<]([\d.]+)\s*ms'){[double]$Matches[1]}
} | Sort-Object)
if(!$times.Count -or $times.Count -gt $Campioni){throw 'Risposte assenti o duplicate.'}
[pscustomobject]@{
    AscoltoWiFiDirect=$after
    Ricevuti=$times.Count
    Persi=$Campioni-$times.Count
    P50ms=$times[[math]::Ceiling(.50*$times.Count)-1]
    P95ms=$times[[math]::Ceiling(.95*$times.Count)-1]
    MaxMs=$times[-1]
    Oltre16ms=@($times|Where-Object {$_ -gt 16}).Count
    Oltre45ms=@($times|Where-Object {$_ -gt 45}).Count
}
