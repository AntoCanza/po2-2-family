#requires -Version 7.0
<#
.SYNOPSIS
Consente la prova di Sunshine solo dalla TV indicata, fino alla chiusura del processo.
.DESCRIPTION
Eseguire prima con -Verifica. Gestisce solo le due regole automatiche di Windows
per questa build portatile su rete pubblica con blocco predefinito in ingresso.
Se si è accettato il consenso generale di Windows durante questa prova, usare
-RipristinaBlocco per riportare le due regole automatiche a Block.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][int]$Processo,
    [Parameter(Mandatory)][ipaddress]$TV,
    [switch]$Verifica,
    [switch]$RipristinaBlocco
)
$ErrorActionPreference = 'Stop'
$file = Join-Path (Split-Path -Parent $PSScriptRoot) '.run/Sunshine-v2026.914.233613/Sunshine/sunshine.exe'
$hostVideo = Get-Process -Id $Processo
if ($hostVideo.Path -ne $file -or
    (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash -ne 'A8DDF74E93297529CA5AA9C59234A7043B94587E8D11EA24C521FA69D6F59FD3') {
    throw 'La versione o il percorso di Sunshine non corrisponde al pacchetto verificato.'
}
$address = $TV.IPAddressToString
if ($address -notmatch '^(192\.168\.\d+\.)\d+$' -or $TV.GetAddressBytes()[3] -in 0,255) {
    throw 'Usare il singolo indirizzo IPv4 della TV sulla rete domestica 192.168.x.0/24.'
}
$prefix = $Matches[1]
$local = @(Get-NetIPAddress -AddressFamily IPv4 -AddressState Preferred |
    Where-Object { $_.PrefixLength -eq 24 -and $_.IPAddress.StartsWith($prefix) })
if ($local.Count -ne 1 -or $local[0].IPAddress -eq $address) { throw 'Rete locale non univoca.' }
$network = Get-NetConnectionProfile -InterfaceIndex $local[0].InterfaceIndex
$policy = Get-NetFirewallProfile -PolicyStore ActiveStore -Name Public
if ($network.NetworkCategory -ne 'Public' -or $policy.Enabled -ne 'True' -or
    $policy.DefaultInboundAction -ne 'Block' -or $policy.AllowLocalFirewallRules -eq 'False') {
    throw 'Serve il profilo pubblico con firewall attivo e blocco predefinito in ingresso.'
}
$blocks = @(Get-NetFirewallApplicationFilter -Program $file | Get-NetFirewallRule |
    Where-Object { $_.Name -match '^(TCP|UDP) Query User\{[a-fA-F0-9-]{36}\}' -and
        $_.Name.EndsWith($file,[StringComparison]::OrdinalIgnoreCase) -and
        ($_.Action -eq 'Block' -or ($RipristinaBlocco -and $_.Action -eq 'Allow')) -and
        $_.Direction -eq 'Inbound' -and $_.Profile -eq 'Public' -and $_.Enabled -eq 'True' -and
        $_.PolicyStoreSourceType -eq 'Local' })
if ($blocks.Count -ne 2 -or @($blocks | Where-Object Name -Like 'TCP *').Count -ne 1) {
    throw 'Non trovo entrambi i blocchi automatici previsti. Nessuna modifica.'
}
if ($Verifica) { 'Sunshine, TV e due regole locali verificate. Nessuna modifica.'; return }
$user = [Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if (!$user.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Serve la conferma di amministratore sul PC.'
}
foreach ($rule in $blocks) {
    if ($rule.Action -eq 'Allow') {
        Set-NetFirewallRule -Name $rule.Name -Action Block -PolicyStore PersistentStore
    }
}
$ports = @{ TCP = @(47984,47989,48010); UDP = @(47998,47999,48000,48002,48010) }
$created = @()
$paused = @()
try {
    foreach ($protocol in @('TCP','UDP')) {
        $name = "Esilio-Prova-$Processo-$protocol"
        $created += New-NetFirewallRule -Name $name -DisplayName $name -PolicyStore PersistentStore `
            -Direction Inbound -Action Allow -Enabled True -Profile Public -Program $file `
            -RemoteAddress $address -LocalAddress $local[0].IPAddress -InterfaceAlias $local[0].InterfaceAlias `
            -Protocol $protocol -LocalPort $ports[$protocol] -EdgeTraversalPolicy Block
    }
    if ($hostVideo.HasExited) { throw 'Sunshine terminato.' }
    foreach ($rule in $blocks) {
        $paused += $rule.Name
        Disable-NetFirewallRule -Name $rule.Name -PolicyStore PersistentStore
    }
    $hostVideo.WaitForExit()
} finally {
    foreach ($name in $paused) { Enable-NetFirewallRule -Name $name -PolicyStore PersistentStore -ErrorAction Continue }
    foreach ($rule in $created) { Remove-NetFirewallRule -Name $rule.Name -PolicyStore PersistentStore -ErrorAction Continue }
}
