#requires -Version 7.0
<#
.SYNOPSIS
Prova i comandi di due tablet USB 1340 × 800. Windows riceve i segnali via Bluetooth.
Avvia con entrambi i tablet in combattimento, mira automatica attiva e giochi chiusi.
Le prove Tutto, Gioca e Tasti richiedono Esilio 0.3.0 o 0.3.1 su entrambi i tablet.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9._-]+$')][string]$Tablet1,
    [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9._-]+$')][string]$Tablet2,
    [string]$Sdk = $env:ANDROID_HOME,
    [string]$Jdk = $env:JAVA_HOME,
    [string]$Platform = 'android-37.2',
    [string]$ToolsVersion = '37.0.0',
    [ValidateSet('Tutto','Rapido','Gioca','Tasti','Mira')][string]$Prova = 'Tutto'
)
$ErrorActionPreference='Stop'
if(!$IsWindows -or !$Sdk -or !$Jdk){ throw 'Servono Windows, Android SDK e JDK.' }
if($Tablet1 -eq $Tablet2){throw 'Specifica tablet diversi.'}
$adb = Join-Path $Sdk 'platform-tools/adb.exe'
$serials = @($Tablet1,$Tablet2)
function Assert-EsilioIdle {
    if (Get-Process -Name 'PathOfExile*' -ErrorAction SilentlyContinue) {throw 'Chiudi il gioco prima della prova.'}
}
Assert-EsilioIdle
foreach($s in $serials){
    $actual = & $adb -s $s shell getprop ro.serialno
    $top = (& $adb -s $s shell dumpsys window | Select-String 'mCurrentFocus=') -join ''
    if($actual -cne $s -or $top -notmatch 'it\.po2family\.pad/') {throw 'Apri Esilio sui due tablet USB.'}
    if($Prova -in 'Tutto','Gioca','Tasti'){
        # Le prove Rapido e Mira usano soltanto le coordinate rimaste invariate.
        $package=(& $adb -s $s shell dumpsys package it.po2family.pad) -join "`n"
        $code=[regex]::Match($package,'(?m)^[ \t]*versionCode=(\d+)\b').Groups[1].Value
        if($LASTEXITCODE -ne 0 -or $code -notin '3','4'){
            $number=if($s -ceq $Tablet1){1}else{2}
            throw "Verifica Esilio 0.3.0 o 0.3.1 sul tablet $number prima di provare le nuove posizioni dei tasti."
        }
    }
}

# Build a test-only JAR. Nothing from this harness ships in the controller APK.
$root=Split-Path -Parent $PSScriptRoot
$out=Join-Path $root 'android\out\gestures'
$bin=Join-Path $Jdk 'bin'
$plat=Join-Path $sdk "platforms\$Platform"
[void](New-Item -ItemType Directory -Force -Path "$out\classes")
& "$bin\javac.exe" -encoding UTF-8 --release 17 -classpath "$plat\android.jar;$plat\uiautomator.jar;$plat\optional\android.test.base.jar" -d "$out\classes" "$root\android\tests\EsilioGestures.java"
if ($LASTEXITCODE) {throw 'Test compilation failed'}
& "$bin\jar.exe" --create --file "$out\test.jar" -C "$out\classes" .
& "$bin\java.exe" -cp "$sdk\build-tools\$ToolsVersion\lib\d8.jar" com.android.tools.r8.D8 --min-api 31 --lib "$plat\android.jar" --classpath "$plat\uiautomator.jar" --classpath "$plat\optional\android.test.base.jar" --output "$out\gestures.jar" "$out\test.jar"
if ($LASTEXITCODE) {throw 'DEX failed'}

# A distinct bit for every button, trigger, cardinal direction and stick polarity.
if (!('EsilioProbe' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class EsilioProbe {
    [DllImport("winmm.dll")] static extern uint joyGetPosEx(uint id, [In, Out] uint[] report);
    [DllImport("winmm.dll")] public static extern uint joyGetNumDevs();
    static readonly uint[] r=new uint[13];
    static int Stick(uint value, int bit) {
        return value<16000 ? 1<<bit : value>49000 ? 2<<bit : 0;
    }
    public static int Read(uint id) {
        r[0]=52; r[1]=0x2bf; r[10]=65535;
        if(joyGetPosEx(id,r)!=0) return -1;
        int code=(int)r[8];
        if(r[4]>49000) code |= 1024;
        if(r[5]>49000) code |= 2048;
        if(r[10]<36000) {
            int compass=(int)((r[10]+2250)/4500)%8;
            code |= new int[]{1,3,2,6,4,12,8,9}[compass]<<12;
        }
        // WinMM exposes the HID X/Y rotations as V/U on these Samsung tablets.
        return code | Stick(r[2],16) | Stick(r[3],18) | Stick(r[7],20) | Stick(r[6],22);
    }
}
'@
}
$slots = @(for($i=0; $i -lt [EsilioProbe]::joyGetNumDevs(); $i++){
    if([EsilioProbe]::Read($i) -ge 0){ $i }
})
if($slots.Count -ne 2){ throw 'Servono esattamente due controller leggibili in Windows.' }

$mask = @{
    A=1; Interagisci=1; B=2; Schiva=2; X=4; Fuoco=4; Y=8; Gelo=8
    LB=16; L1=16; RB=32; Attacca=32; Trascina=32; View=64; Zaino=64; Menu=128; LS=256; RS=512
    LT=1024; BarraII=1024; RT=2048; R2=2048; Up=4096; Right=8192; Mana=8192; Down=16384; Left=32768; Vita=32768
    Ovest=65536; 'LX-'=65536; Est=131072; LX=131072; Nord=262144; 'LY-'=262144; Sud=524288; LY=524288
    MiraO=1048576; 'RX-'=1048576; MiraE=2097152; RX=2097152; MiraN=4194304; 'RY-'=4194304; MiraS=8388608; RY=8388608
}
function Get-EsilioMask([string]$Gesture) {
    $value=0
    if(!$Gesture){return $value}
    foreach($part in ($Gesture.Split(' ')[0] -split '\+')){
        if(!$mask.ContainsKey($part)){throw "Azione sconosciuta $part"}
        $value=$value -bor $mask[$part]
    }
    return $value
}
$path="/data/local/tmp/esilio-"+[guid]::NewGuid().ToString("N")+".jar"
$workers=@()
$sent=@()
$stats=@{ cases=0; failures=0; minimum=100000; count=0 }
function Start-EsilioWorker([string]$Serial) {
    $info=[Diagnostics.ProcessStartInfo]::new($adb)
    $info.UseShellExecute=$false
    $info.CreateNoWindow=$true
    $info.RedirectStandardInput=$true
    $info.RedirectStandardOutput=$true
    foreach($v in @('-s',$Serial,'shell','-T','uiautomator','runtest',$path,'-s','-c','it.po2family.tests.EsilioGestures')){
        $info.ArgumentList.Add($v)
    }
    $proc=[Diagnostics.Process]::Start($info)
    $proc.StandardInput.AutoFlush=$true
    return $proc
}
function Wait-EsilioMessage($Worker, [string]$Goal) {
    for ($i=0; $i -lt 40; $i++) {
        $op=$Worker.StandardOutput.ReadLineAsync()
        if(!$op.Wait(15000)){throw "Nessuna risposta dal tablet durante $Goal"}
        $line=$op.Result
        if($null -eq $line){throw "UI Automator chiuso durante $Goal"}
        if($line -match "ESILIO $Goal$"){return}
        if($line -match 'ESILIO WAS_'){Write-Host $line}
        if($line -match 'Error:|Exception:|Failure:'){throw $line}
    }
    throw "Messaggio $Goal mancante"
}
function Set-EsilioPage([int[]]$Indexes,[string]$Request) {
    Assert-EsilioIdle
    foreach($index in $Indexes){$workers[$index].StandardInput.WriteLine($Request)}
    foreach($index in $Indexes){Wait-EsilioMessage $workers[$index] 'DONE'}
}

function Invoke-EsilioCase([string]$One, [string]$Two, [switch]$Detect) {
    Assert-EsilioIdle
    $wanted=@((Get-EsilioMask $One),(Get-EsilioMask $Two))
    $commands=@($One,$Two)
    $response=@($null,$null)
    foreach($slot in $slots){
        if([EsilioProbe]::Read($slot) -ne 0){throw 'Il controller deve essere connesso e a riposo.'}
    }
    $clock=[Diagnostics.Stopwatch]::StartNew()
    foreach($i in 0,1){
        if($commands[$i]){
            $workers[$i].StandardInput.WriteLine($commands[$i])
            $response[$i]=$workers[$i].StandardOutput.ReadLineAsync()
        }
    }
    $observed=@(0,0)
    $hold=0
    $streak=0
    $released=$false
    $finish=-1
    $n=0
    do {
        $now=$clock.ElapsedMilliseconds
        if($now -gt 12000){throw "Tempo scaduto $One / $Two"}
        $x=[EsilioProbe]::Read($slots[0])
        $y=[EsilioProbe]::Read($slots[1])
        if($x -lt 0 -or $y -lt 0){throw "Controller disconnesso $One / $Two"}
        $n++
        $observed[0]=$observed[0] -bor $x
        $observed[1]=$observed[1] -bor $y
        if($Detect -and $x -eq 0 -and $y -eq $wanted[0]){
            [array]::Reverse($slots)
            [array]::Reverse($observed)
            $x,$y=$y,$x
        }
        if($x -eq $wanted[0] -and $y -eq $wanted[1]) {
            $streak++
            if($streak -gt $hold){$hold=$streak}
        } else {
            if($hold -ge 5 -and $x -eq 0 -and $y -eq $wanted[1] -and $y -ne 0){$released=$true}
            $streak=0
        }
        if($finish -lt 0 -and (!$response[0] -or $response[0].IsCompleted) -and (!$response[1] -or $response[1].IsCompleted)){
            foreach($ack in $response){
                if($ack -and $ack.Result -ne 'ESILIO DONE'){throw "Test interrotto per $One / $Two. $($ack.Result)"}
            }
            $finish=$now+210
        }
        [Threading.Thread]::Sleep(8)
    } while ($finish -lt 0 -or $now -lt $finish)

    $stats.count+=$n
    $stats.cases++
    $ok=$observed[0] -eq $wanted[0] -and $observed[1] -eq $wanted[1] -and $hold -ge 5 -and $x -eq 0 -and $y -eq 0
    if($Two -like '* long' -and $One){$ok=$ok -and $released}
    if($ok){
        $stats.minimum=[Math]::Min([int]$stats.minimum,[int]$hold)
        Write-Host "OK   $One / $Two"
    }else{
        $stats.failures++
        Write-Host "ERRORE $One / $Two   attesi $wanted   letti $observed   tenuta $hold   residui $x $y"
        if($Detect){throw 'Impossibile distinguere i due tablet.'}
    }
}

function Test-EsilioGroup([string[]]$Actions) {
    foreach($a in $Actions) {
        Invoke-EsilioCase $a ''
        Invoke-EsilioCase '' $a
    }
    for($i=0;$i -lt $Actions.Count;$i++){
        Invoke-EsilioCase $Actions[$i] $Actions[(($i+1) % $Actions.Count)]
    }
}

$inNav=$false
$manual=$false
try {
    foreach($s in $serials){
        & $adb -s $s push "$out\gestures.jar" $path
        if ($LASTEXITCODE){throw 'Impossibile copiare il test sul tablet.'}
        $sent+=$s
        & $adb -s $s shell chmod 444 $path
        if ($LASTEXITCODE){throw 'Impossibile preparare il test.'}
        $workers+=Start-EsilioWorker $s
    }
    foreach($w in $workers){ Wait-EsilioMessage $w 'READY' }
    Invoke-EsilioCase 'Est' '' -Detect
    Write-Host "Tablet 1 su WinMM $($slots[0]+1), tablet 2 su WinMM $($slots[1]+1)"
    Invoke-EsilioCase '' 'Sud'
    Invoke-EsilioCase 'Attacca' 'Schiva long'
    Invoke-EsilioCase 'Nord+Fuoco' 'Sud+Attacca'
    if($Prova -in 'Tutto','Gioca'){
        Write-Host 'Combattimento e mira automatica'
        Test-EsilioGroup @('Nord','Sud','Est','Ovest','Attacca','Trascina','Schiva','Interagisci','Vita','Mana','Fuoco','Gelo','BarraII','Zaino','Menu')
        Invoke-EsilioCase 'Schiva long' 'Attacca'
        Invoke-EsilioCase 'BarraII+Gelo' 'BarraII+Fuoco'
        Invoke-EsilioCase 'Ovest+Mana' 'Est+Vita'
        Invoke-EsilioCase 'BarraII+Attacca' 'BarraII+Gelo'
        Invoke-EsilioCase 'BarraII+Fuoco' 'BarraII+Attacca'
        Invoke-EsilioCase 'Ovest+Schiva' 'Nord+Schiva'
        Invoke-EsilioCase 'Vita+Attacca' 'Mana+Attacca'
        Invoke-EsilioCase 'Est+Attacca' 'Sud+Gelo'
        Invoke-EsilioCase 'Attacca' 'Attacca long'
        Write-Host 'Scorciatoie L1 e R2 da sole, in movimento e con la seconda barra'
        Test-EsilioGroup @('L1','R2')
        Invoke-EsilioCase 'Nord+L1' 'Sud+R2'
        Invoke-EsilioCase 'Ovest+R2' 'Est+L1'
        Invoke-EsilioCase 'BarraII+L1' 'BarraII+R2'
        Invoke-EsilioCase 'BarraII+R2' 'BarraII+L1'
    }
    if($Prova -in 'Tutto','Tasti'){
        Write-Host 'Tasti e navigazione'
        Set-EsilioPage @(0,1) 'SWITCH'
        $inNav=$true
        Test-EsilioGroup @('LB','A','X','Y','B','RB','LT','Left','Up','Right','Down','RT',
            'LS','RS','View','Menu','LX','LX-','LY','LY-','RX','RX-','RY','RY-')
        Invoke-EsilioCase 'Up+Right' 'Down+Left'
        Invoke-EsilioCase 'Up+Left' 'Down+Right'
        Invoke-EsilioCase 'LT+RT' 'LX+RY'
        Invoke-EsilioCase 'LY+RX' 'LT+RT'
        Set-EsilioPage @(0,1) 'SWITCH'
        $inNav=$false
    }
    if($Prova -in 'Tutto','Mira'){
        Write-Host 'Mira impostata separatamente'
        $manual=$true
        Set-EsilioPage @(0) 'MANUAL'
        Invoke-EsilioCase 'MiraE' 'Trascina'
        Set-EsilioPage @(0) 'AUTO'
        Set-EsilioPage @(1) 'MANUAL'
        Invoke-EsilioCase 'Trascina' 'MiraO'
        Set-EsilioPage @(0) 'MANUAL'
        Test-EsilioGroup @('MiraN','MiraS','MiraO','MiraE','Attacca')
        Invoke-EsilioCase 'MiraE+Attacca' 'MiraS+Attacca'
        Invoke-EsilioCase 'Ovest+MiraN' 'Sud+MiraO'
        Set-EsilioPage @(0,1) 'AUTO'
        $manual=$false
        Invoke-EsilioCase 'Trascina' 'Trascina'
    }
    Write-Host "Prove $($stats.cases)   errori $($stats.failures)   coppie di letture $($stats.count)   tenuta minima $($stats.minimum)"
    if($stats.failures){throw 'Uno o più segnali non corrispondono.'}
} finally {
    if($inNav -or $manual) {
        try {
            if($inNav){Set-EsilioPage @(0,1) 'SWITCH'}
            if($manual){Set-EsilioPage @(0,1) 'AUTO'}
        } catch {Write-Warning 'Verifica Gioca e Mira automatica su entrambi i tablet.'}
    }
    foreach($w in $workers){
        if(!$w.HasExited){
            try { $w.StandardInput.WriteLine('END'); $w.StandardInput.Close() } catch {}
            if(!$w.WaitForExit(4000)){$w.Kill()}
        }
        $w.Dispose()
    }
    foreach($s in $sent){ & $adb -s $s shell rm -f $path }
}
