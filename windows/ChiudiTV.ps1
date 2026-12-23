#requires -Version 7.0
<#
.SYNOPSIS
Ferma la sola copia portatile di Sunshine avviata per Esilio.
.DESCRIPTION
Chiudi prima il gioco dalla TV. La finestra di Trasmetti.ps1 può invece
essere fermata direttamente con Ctrl+C. Nessuna modifica al firewall qui.
#>
[CmdletBinding(SupportsShouldProcess)]
param()
$ErrorActionPreference='Stop'
$file=Join-Path (Split-Path -Parent $PSScriptRoot) '.run/Sunshine-v2026.914.233613/Sunshine/sunshine.exe'
$session=(Get-Process -Id $PID).SessionId
$hosts=@(Get-Process -Name sunshine -ErrorAction SilentlyContinue | Where-Object {
    $_.SessionId -eq $session -and $_.Path -eq $file
})
if (!$hosts.Count) { 'Sunshine di Esilio già spento.'; return }
if ($hosts.Count -ne 1 -or (Get-FileHash -LiteralPath $file).Hash -ne 'A8DDF74E93297529CA5AA9C59234A7043B94587E8D11EA24C521FA69D6F59FD3') {
    throw 'La copia di Sunshine è ambigua o diversa da quella verificata.'
}
$video=$hosts[0]
if ($PSCmdlet.ShouldProcess("Sunshine di Esilio ($($video.Id))",'Ferma trasmissione')) {
    if (Get-Process 'PathOfExile*' -ErrorAction SilentlyContinue) {throw 'Esci prima da PoE 2 per non perdere la vista del gioco.'}
    $video.Kill()
    if (!$video.WaitForExit(10000)) {throw 'Chiusura di Sunshine non confermata.'}
    # La pulizia effettiva è a cura della supervisione amministrativa in ReteTV.
    for ($i=0;$i -lt 12;$i++) {
        Start-Sleep -Seconds 1
        $rules=@(Get-NetFirewallApplicationFilter -Program $file | Get-NetFirewallRule)
        if (!@($rules | Where-Object { $_.Name -like 'Esilio-Prova-*' -or
            ($_.Name -like '* Query User*' -and $_.Enabled -ne 'True') }).Count) {
            'Sunshine chiuso. Nessuna regola temporanea rilevata.';return
        }
    }
    throw 'Sunshine chiuso. Controlla il ripristino delle regole in Windows.'
}
