#requires -Version 5.1
<#
.SYNOPSIS
Gruppo Wi-Fi Direct autonomo di prova, con scadenza. Windows PowerShell 5.1.
.DESCRIPTION
Non abilita la condivisione di Internet. La chiave temporanea resta protetta
con DPAPI per l'utente corrente. Usa -Ferma in una seconda finestra per uscire.
#>
[CmdletBinding()]
param([ValidateRange(1,60)][int]$Minuti=15,[switch]$Ferma)
$ErrorActionPreference='Stop'
$dir=Join-Path $env:LOCALAPPDATA 'Esilio\Diagnostica'
$state=Join-Path $dir 'gruppo-diretto.xml'
if($Ferma){
    if(Test-Path -LiteralPath $state){Remove-Item -LiteralPath $state}
    return
}
if($PSVersionTable.PSEdition -ne 'Desktop'){throw 'Avvia con powershell.exe (Windows PowerShell 5.1).'}
if(Test-Path -LiteralPath $state){throw 'Gruppo in uso. Per chiuderlo usa -Ferma.'}
if(Get-NetAdapter -IncludeHidden | Where-Object {$_.InterfaceDescription -like 'Microsoft Wi-Fi Direct*' -and $_.Status -eq 'Up'}){
    throw 'Una connessione diretta risulta gia attiva.'
}
$null=New-Item -ItemType Directory -Force -Path $dir
$null=[Windows.Devices.WiFiDirect.WiFiDirectAdvertisementPublisher,Windows.Devices.WiFiDirect,ContentType=WindowsRuntime]
$null=[Windows.Security.Credentials.PasswordCredential,Windows.Security.Credentials,ContentType=WindowsRuntime]
$pub=[Windows.Devices.WiFiDirect.WiFiDirectAdvertisementPublisher]::new()
$adv=$pub.Advertisement
$adv.IsAutonomousGroupOwnerEnabled=$true
$legacy=$adv.LegacySettings
$legacy.IsEnabled=$true
$bytes=New-Object 'byte[]' 24
$rng=[Security.Cryptography.RandomNumberGenerator]::Create()
try{$rng.GetBytes($bytes)}finally{$rng.Dispose()}
$name='DIRECT-'+[BitConverter]::ToString($bytes,0,1)+'-Esilio-'+[BitConverter]::ToString($bytes,1,3).Replace('-','')
$key=[Convert]::ToBase64String($bytes,4,18).Replace('+','-').Replace('/','_')
$legacy.Ssid=$name
$cred=[Windows.Security.Credentials.PasswordCredential]::new()
$cred.Password=$key
$legacy.Passphrase=$cred
$owned=$false
try {
    $pub.Start()
    for($i=0;$i -lt 30 -and $pub.Status -eq 'Created';$i++){Start-Sleep -Milliseconds 250}
    if($pub.Status -ne 'Started'){throw "Gruppo non avviato ($($pub.Status))."}
    $deadline=(Get-Date).AddMinutes($Minuti)
    [pscustomobject]@{
        Ssid=$name
        Secret=ConvertTo-SecureString -String $key -AsPlainText -Force
        Fine=$deadline
        Processo=$PID
    }|Export-Clixml -LiteralPath $state -NoClobber
    $owned=$true
    "Gruppo attivo fino alle $($deadline.ToString('HH:mm:ss'))."
    while((Get-Date) -lt $deadline -and (Test-Path -LiteralPath $state) -and $pub.Status -eq 'Started'){
        Start-Sleep -Seconds 1
    }
    "Stato prima della chiusura: $($pub.Status)"
}finally{
    if($pub.Status -eq 'Started'){$pub.Stop()}
    if($owned -and (Test-Path -LiteralPath $state)){Remove-Item -LiteralPath $state}
}
