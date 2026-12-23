#requires -Version 7.0
# Synthetic JOYINFOEX samples only. No device, account or running game required.
$ErrorActionPreference = 'Stop'
if (-not ('Esilio.Conteggio' -as [type])) {
    Add-Type -Path (Join-Path $PSScriptRoot '../Conteggio.cs')
}

$one = [Esilio.Conteggio]::new()
$two = [Esilio.Conteggio]::new()
[uint32[]]$idle = @(52,703,32767,32767,0,0,32767,32767,0,0,65535,0,0)
$sample = $idle.Clone()
$sample[8] = 32
$one.Observe($sample)
$two.Observe($idle)
if (!$one.Active -or $two.Active -or $one.Presses[5]) {throw 'Already pressed on startup'}
$one.Observe($idle)

# Move + attack + held secondary bar + life, while the other pad dodges.
$sample[2] = 65000
$sample[4] = 65535
$sample[10] = 27000
$other = $idle.Clone()
$other[8] = 2
for ($i=0; $i -lt 50; $i++) {
    $one.Observe($sample)
    $two.Observe($other)
}
if (!$one.Active -or !$two.Active) {throw 'Overlapping actions'}
$two.Observe($idle)
if (!$one.Active -or $two.Active) {throw 'Independent release'}
$sample[8] = 0
$sample[10] = 9000
$one.Observe($sample)
$sample[8] = 32
$one.Observe($sample)
$one.Observe($null)
if ($one.Active) {throw 'Disconnected input'}
$one.Observe($sample)
$one.Observe($idle)
if ($one.Active -or ($one.Presses -join ',') -ne '0,0,0,0,1,2,0,0,1,1,1,0') {throw 'Press counts or reconnect'}
if ($one.InMotion[5] -ne 2 -or $one.InMotion[8] -ne 1 -or $one.InMotion[9] -ne 1) {throw 'Moving counts'}
if (($two.Presses -join ',') -ne '0,1,0,0,0,0,0,0,0,0,0,0' -or $two.InMotion[1]) {throw 'Isolated dodge'}

# Ignore unrelated navigation keys, non-cardinal hat values and small stick drift.
$sample = $idle.Clone()
$sample[2] += 4000
$sample[6] -= 2000
$sample[8] = 16 + 256 + 512
$sample[10] = 31500
$two.Observe($sample)
if ($two.Active) {throw 'Navigation or drift'}
$sample[8] = 1 + 4 + 8 + 64 + 128
$sample[7] = 0
$two.Observe($sample)
if (($two.Presses -join ',') -ne '1,1,1,1,0,0,1,1,0,0,0,1') {throw 'Button mapping or manual aim'}
'Conteggio passed'
