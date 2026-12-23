#requires -Version 7.4
<#
.SYNOPSIS
Riceve le modifiche esplicite da Tasti → Scrivi mediante Bluetooth.
Usa -Prova per confermare la ricezione senza inviare nulla al gioco.
Con il gioco aperto il ricevitore termina alla sua chiusura o con Ctrl+C.
#>
[CmdletBinding()]
param(
    [switch]$Prova,
    [ValidateRange(1,43200)][int]$Secondi=14400
)
if(!$IsWindows){throw 'Serve un PC Windows con Bluetooth.'}
function Get-EsilioGioco {
    Get-Process -Name 'PathOfExile','PathOfExileSteam','PathOfExile_x64','PathOfExile_x64Steam' -ErrorAction SilentlyContinue | Where-Object MainWindowTitle -CEQ 'Path of Exile 2'
}
$ErrorActionPreference='Stop'
$tablets=@(Get-PnpDevice -Class HIDClass -PresentOnly | Where-Object { $_.InstanceId -like "BTHENUM\{00001124-0000-1000-8000-00805f9b34fb}_*" } | ForEach-Object {
    if ($_.InstanceId -match '&([A-Fa-f0-9]{12})_[^\\]+$') {
        $mac=$Matches[1]
        $desc=Get-PnpDeviceProperty -InstanceId $_.InstanceId -KeyName DEVPKEY_Device_BusReportedDeviceDesc
        if($desc.Data -ceq 'Exile Pad') { $mac }
    }
} | Sort-Object -Unique)
if ($tablets.Count -lt 1 -or $tablets.Count -gt 2) {throw 'Collega uno o due Exile Pad e riavvia Scrivi.ps1.'}
if(!$Prova) {
    $gioco=@(Get-EsilioGioco)
    if($gioco.Count -ne 1){throw 'Avvia Path of Exile 2 prima della tastiera.'}
}
if(!('Esilio.TestoBluetooth' -as [type])){Add-Type -Path (Join-Path $PSScriptRoot 'TestoBluetooth.cs')}
if(!('Esilio.TestoGioco' -as [type])){Add-Type -Path (Join-Path $PSScriptRoot 'TestoGioco.cs')}
$mutex=[System.Threading.Mutex]::new($false,'Local\EsilioScrivi')
$locked=$false
$server=$null
try{
    try{$locked=$mutex.WaitOne(0)}catch [System.Threading.AbandonedMutexException]{$locked=$true}
    if(!$locked){throw 'Il ricevitore di Esilio è già in esecuzione.'}
    $mode=if($Prova){'Prova senza invio al gioco'}else{'Solo Path of Exile 2 in primo piano'}
    $receiver=[Esilio.TestoGioco]::new([bool]$Prova)
    $server=[Esilio.TestoBluetooth]::new([string[]]$tablets)
    $handle=[Func[IO.Stream,byte]]{param($stream) $receiver.Handle($stream,$server.Peer)}
    $timer=[Diagnostics.Stopwatch]::StartNew()
    Write-Host "$mode. Tablet autorizzati $($tablets.Count). Ctrl+C per chiudere."
    while($timer.Elapsed.TotalSeconds -lt $Secondi -and ($Prova -or !$gioco[0].HasExited)) {
        $server.Step($handle)
    }
}finally{
    try{if($server){$server.Dispose()}}
    finally{if($locked){$mutex.ReleaseMutex()};$mutex.Dispose()}
    if($receiver){
        Write-Host "Verifiche $($receiver.Checks), testi $($receiver.Writes), cancellazioni $($receiver.Deletes), conferme $($receiver.Enters)."
    }
}
