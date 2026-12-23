#requires -Version 7.0
<#
.SYNOPSIS
Controlla l'isolamento della Prova al tatto con due tablet USB da 1340 × 800.
.DESCRIPTION
Chiudi il gioco, collega i tablet via Bluetooth ed entra in Prova al tatto
su entrambi. Verranno simulati sei gesti per tablet. Lascia le mani sollevate.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Tablet1,
    [Parameter(Mandatory)][string]$Tablet2,
    [string]$Adb='adb.exe'
)
$ErrorActionPreference='Stop'
$Adb=(Get-Command $Adb -CommandType Application | Select-Object -First 1).Source
if ($Tablet1 -eq $Tablet2) {throw 'Servono due tablet diversi.'}
function Assert-EsilioProva {
    foreach ($s in @($Tablet1,$Tablet2)) {
        $xml=(& $Adb -s $s exec-out uiautomator dump /dev/tty) -join ''
        if ($xml -notmatch 'package="it.po2family.pad"[^>]+content-desc="Esilio\. Prova al tatto\.[^"]*"[^>]+bounds="\[0,0\]\[1340,800\]"') {
            throw 'Controlla che entrambi i tablet mostrino Prova al tatto a 1340 × 800.'
        }
    }
    if (Get-Process 'PathOfExile*' -ErrorAction SilentlyContinue) {throw 'Prima chiudi il gioco.'}
}
Assert-EsilioProva
& (Join-Path $PSScriptRoot 'Computer.ps1') -ProvaDivano 1 *> $null
$slots=@(for ($i=0;$i -lt [Esilio.Controller]::joyGetNumDevs();$i++) {
    $slot=[Esilio.Controller]::new($i)
    $slot.Poll()
    if ($slot.Present) { $slot }
})
if ($slots.Count -ne 2) {throw 'Servono esattamente i due tablet su WinMM.'}
function Test-EsilioRiposo {
    foreach ($slot in $slots) {
        $slot.Poll()
        if (!$slot.Present -or $slot.Buttons -or $slot.Directions) {throw 'Pulsante, croce o interruzione rilevati.'}
        foreach ($i in 0..5) {
            if ($slot.Min[$i] -ne $slot.Max[$i]) {throw 'Variazione di un asse rilevata.'}
        }
    }
}
Test-EsilioRiposo
# Movimento, attacco, schivata, vita, inventario e pausa. Ogni pressione dura almeno 200 ms.
$gesti='input swipe 410 310 545 310 320 && input swipe 890 310 890 310 220 && input swipe 1040 696 1040 696 220 && input swipe 290 682 290 682 220 && input swipe 1100 42 1100 42 220 && input swipe 1250 41 1250 41 220'
$processi=@()
try {
    foreach ($s in @($Tablet1,$Tablet2)) {
        $start=[Diagnostics.ProcessStartInfo]::new($Adb)
        $start.UseShellExecute=$false
        $start.CreateNoWindow=$true
        foreach ($a in @('-s',$s,'shell',$gesti)) { $start.ArgumentList.Add($a) }
        $processi+=[Diagnostics.Process]::Start($start)
    }
    $timer=[Diagnostics.Stopwatch]::StartNew()
    do {
        Test-EsilioRiposo
        if ($timer.Elapsed.TotalSeconds -gt 20) {throw 'Gesti non terminati in tempo.'}
        Start-Sleep -Milliseconds 8
    } while (!$processi[0].HasExited -or !$processi[1].HasExited)
    if ($processi[0].ExitCode -or $processi[1].ExitCode) {throw 'Invio dei gesti non riuscito.'}
    for ($i=0;$i -lt 30;$i++) {Test-EsilioRiposo;Start-Sleep -Milliseconds 10}
    Assert-EsilioProva
    "Prova al tatto isolata. Sei gesti per tablet, $($slots[0].Reads) coppie di letture invariate."
} finally {
    foreach ($proc in $processi) {
        if (!$proc.HasExited) { $proc.Kill();$proc.WaitForExit() }
        $proc.Dispose()
    }
}
