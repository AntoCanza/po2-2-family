#requires -Version 7.0
<#
.SYNOPSIS
Ripristina i blocchi di Sunshine dopo un arresto improvviso del PC.
.DESCRIPTION
Eseguire a Sunshine spento. Controlla percorso, protocollo, direzione e
profilo delle regole. Non crea permessi. Per la sola verifica usa -WhatIf.
#>
[CmdletBinding(SupportsShouldProcess)]
param()
$ErrorActionPreference='Stop'
$file=Join-Path (Split-Path -Parent $PSScriptRoot) '.run/Sunshine-v2026.914.233613/Sunshine/sunshine.exe'
function Assert-EsilioTrasmissioneFerma {
    if(Get-Process sunshine -ErrorAction SilentlyContinue){throw 'Chiudi Sunshine prima del ripristino.'}
}
Assert-EsilioTrasmissioneFerma
$rules=@(Get-NetFirewallApplicationFilter -Program $file -PolicyStore PersistentStore | Get-NetFirewallRule)
$local=@($rules | Where-Object {
    $_.Profile -eq 'Public' -and $_.Direction -eq 'Inbound' -and $_.PolicyStoreSourceType -eq 'Local'
})
$blocks=@($local | Where-Object {
    $_.Name -match '^(TCP|UDP) Query User\{[a-fA-F0-9-]{36}\}' -and
    $_.Name.EndsWith($file,[StringComparison]::OrdinalIgnoreCase) -and $_.Action -eq 'Block'
})
$temp=@($local | Where-Object {
    $_.Name -match '^Esilio-Prova-[0-9]+-(TCP|UDP)$' -and $_.DisplayName -eq $_.Name -and $_.Action -eq 'Allow'
})
if(!$temp.Count -and !@($blocks | Where-Object Enabled -NE 'True').Count){
    'Nessuna regola di Esilio da ripristinare.';return
}
if($blocks.Count -ne 2 -or @($blocks | Where-Object Name -Like 'TCP *').Count -ne 1){
    throw 'Coppia di blocchi di Sunshine non identificata. Nessuna modifica.'
}
foreach($rule in $temp){
    $port=$rule | Get-NetFirewallPortFilter
    $expected=if($rule.Name.EndsWith('-TCP')){'47984,47989,48010'}else{'47998,47999,48000,48002,48010'}
    if(!$rule.Name.EndsWith('-'+$port.Protocol) -or ($port.LocalPort -join ',') -ne $expected){
        throw 'Regola diversa da quella creata da Esilio. Nessuna modifica.'
    }
}
if(!$PSCmdlet.ShouldProcess('Regole locali di Sunshine per Esilio','Riattiva i due blocchi e rimuovi i permessi di prova')){return}
$user=[Security.Principal.WindowsPrincipal]::new([Security.Principal.WindowsIdentity]::GetCurrent())
if(!$user.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)){throw 'Serve PowerShell come amministratore.'}
Assert-EsilioTrasmissioneFerma
foreach($r in $blocks){Enable-NetFirewallRule -Name $r.Name -PolicyStore PersistentStore}
foreach($r in $temp){Remove-NetFirewallRule -Name $r.Name -PolicyStore PersistentStore}
$check=@(Get-NetFirewallApplicationFilter -Program $file -PolicyStore ActiveStore | Get-NetFirewallRule)
if(@($check|Where-Object {$_.Name -in $blocks.Name -and $_.Enabled -eq 'True' -and $_.Action -eq 'Block'}).Count -ne 2 -or
    @($check|Where-Object Name -Like 'Esilio-Prova-*').Count){
    throw 'Verifica finale del firewall non riuscita.'
}
'Blocchi attivi e permessi temporanei rimossi.'
