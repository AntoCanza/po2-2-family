#requires -Version 7.0
<#
.SYNOPSIS
Stima i millisecondi dall'inizio del gesto sintetico L2 al primo campione WinMM premuto.
.DESCRIPTION
Apri Tasti o Gioca su Esilio 0.3.0/0.3.1 a 1340 × 800. Lascia fermi i controller.
-SoloVerifica compila senza toccare alcun tablet. Se specifichi anche -Tablet
controlla la pagina e confronta gli orologi via ADB, senza premere L2.
La misura comprende UI Automator e il campionamento di Windows. Esclude il
sensore tattile, Steam Input, il gioco e il video. Non misura il rilascio.
.EXAMPLE
.\windows\ProvaL2.ps1 -Tablet $tablet -Campioni 6
#>
[CmdletBinding()]
param(
    [ValidatePattern('^[a-zA-Z0-9._:-]+$')][string]$Tablet,
    [ValidateRange(1,60)][int]$Campioni=6,
    [switch]$SoloVerifica,
    [switch]$ProvaInGioco,
    [string]$Sdk=$env:ANDROID_HOME,
    [string]$Jdk=$env:JAVA_HOME,
    [string]$Platform='android-37.2',
    [string]$ToolsVersion='37.0.0'
)
$ErrorActionPreference='Stop'
if(!$IsWindows -or !$Sdk -or !$Jdk){throw 'Servono Windows, Android SDK e JDK.'}
if(!$SoloVerifica -and !$Tablet){throw 'Specifica -Tablet o -SoloVerifica.'}
function Assert-EsilioGioco {
    if(!$SoloVerifica -and !$ProvaInGioco -and (Get-Process 'PathOfExile*' -ErrorAction SilentlyContinue)){
        throw 'Chiudi PoE 2 oppure usa -ProvaInGioco in una zona sicura. La prova preme L2.'
    }
}
Assert-EsilioGioco
$adb=Join-Path $Sdk 'platform-tools/adb.exe'
$android=Join-Path (Split-Path -Parent $PSScriptRoot) 'android'
$out=Join-Path $android 'out/latency'
$plat=Join-Path $Sdk "platforms\$Platform"
$null=New-Item -ItemType Directory -Force -Path $out
& "$Jdk\bin\javac.exe" -encoding UTF-8 --release 17 -classpath "$plat\android.jar;$plat\uiautomator.jar;$plat\optional\android.test.base.jar" -d $out "$android\tests\EsilioLatency.java"
if($LASTEXITCODE){throw 'Compilazione della sonda non riuscita.'}
& "$Jdk\bin\java.exe" -cp "$Sdk\build-tools\$ToolsVersion\lib\d8.jar" com.android.tools.r8.D8 --min-api 31 --lib "$plat\android.jar" --classpath "$plat\uiautomator.jar" --classpath "$plat\optional\android.test.base.jar" --output "$out\latency.jar" "$out\it\po2family\tests\EsilioLatency.class"
if($LASTEXITCODE){throw 'Conversione in DEX non riuscita.'}

if(!('EsilioL2' -as [type])){
    Add-Type -TypeDefinition @'
using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
public static class EsilioL2 {
    [DllImport("winmm.dll")] static extern uint joyGetNumDevs();
    [DllImport("winmm.dll")] static extern uint joyGetPosEx(uint id, [In, Out] uint[] report);
    public static double Now() => Stopwatch.GetTimestamp()*1000.0/Stopwatch.Frequency;
    public static double[] Press(StreamWriter writer, int expected) {
        uint[] r=new uint[13];
        int slot=-1;
        double down=0, start=Now(), last=start, gap=0;
        uint count=joyGetNumDevs();
        bool sent=false;
        while(Now()-start<5000) {
            int active=-1, connected=0;
            for(uint id=0; id<count; id++) {
                r[0]=52; r[1]=0x2bf;
                if(joyGetPosEx(id,r)!=0) {
                    if(id==expected) throw new Exception("Controller scollegato.");
                    continue;
                }
                connected++;
                if(r[4]<=49000) continue;
                if(!sent || active>=0 || (expected>=0 && expected!=id))
                    throw new Exception("Lascia entrambi i controller a riposo e riprova.");
                active=(int)id;
            }
            if(connected<1 || connected>2) throw new Exception("Servono uno o due controller.");
            double now=Now();
            if(!sent) { writer.WriteLine("L2"); sent=true; }
            else if(slot<0) {
                gap=Math.Max(gap, now-last);
                if(active>=0) { slot=expected=active; down=now; }
            } else if(active<0) return new double[]{slot,down,gap};
            last=now;
            Thread.Sleep(3);
        }
        throw new TimeoutException("Pressione o rilascio di L2 non rilevato.");
    }
}
'@
}
if(!$Tablet){'Sonda compilata. Nessun dispositivo contattato.';return}
$version=& $adb -s $Tablet shell dumpsys package it.po2family.pad | Where-Object {$_ -match '^\s*versionCode=[34]\b'}
$top=& $adb -s $Tablet shell dumpsys window | Where-Object {$_ -match 'mCurrentFocus=.*it\.po2family\.pad/'}
if(!$version -or !$top){throw 'Apri Esilio 0.3.0 o 0.3.1 sul tablet indicato.'}

function Read-EsilioRisposta([string]$Pattern) {
    for($i=0;$i -lt 40;$i++){
        $op=$proc.StandardOutput.ReadLineAsync()
        if(!$op.Wait(15000) -or $null -eq $op.Result){break}
        if($op.Result -match $Pattern){return $Matches[1]}
    }
    throw 'Risposta della sonda assente. Controlla la pagina, le dimensioni e ADB.'
}
function Get-EsilioScarto {
    # Fra 14 scambi usa quello con il percorso di andata e ritorno più breve.
    $best=[double]::PositiveInfinity
    for($i=0;$i -lt 14;$i++){
        $a=[EsilioL2]::Now()
        $proc.StandardInput.WriteLine('TIME')
        $tabletMs=[double](Read-EsilioRisposta '^PAD TIME (\d+)$')
        $b=[EsilioL2]::Now()
        if($b-$a -lt $best){$best=$b-$a;$offset=($a+$b)/2-$tabletMs}
    }
    [pscustomobject]@{Offset=$offset;Rtt=$best}
}
$path='/data/local/tmp/esilio-'+[guid]::NewGuid().ToString('N')+'.jar'
$proc=$null
try{
    $null=& $adb -s $Tablet push "$out\latency.jar" $path
    if($LASTEXITCODE){throw 'Invio della sonda non riuscito.'}
    & $adb -s $Tablet shell chmod 444 $path
    if($LASTEXITCODE){throw 'Impossibile impostare la sola lettura.'}
    $info=[Diagnostics.ProcessStartInfo]::new($adb)
    $info.UseShellExecute=$false
    $info.CreateNoWindow=$true
    $info.RedirectStandardInput=$info.RedirectStandardOutput=$true
    foreach($arg in @('-s',$Tablet,'shell','-T','uiautomator','runtest',$path,'-s','-c','it.po2family.tests.EsilioLatency')){
        $info.ArgumentList.Add($arg)
    }
    $proc=[Diagnostics.Process]::Start($info)
    $proc.StandardInput.AutoFlush=$true
    $page=Read-EsilioRisposta 'PAD READY (Gioca|Tasti)$'
    $before=Get-EsilioScarto
    if($SoloVerifica){[pscustomobject]@{Pagina=$page;MinRttMs=[Math]::Round($before.Rtt,2);Pressioni=0};return}
    $slot=-1
    $maxGap=0.0
    $samples=@(for($i=0;$i -lt $Campioni;$i++){
        Assert-EsilioGioco
        $slot,$down,$gap=[EsilioL2]::Press($proc.StandardInput,$slot)
        $start=[double](Read-EsilioRisposta '^PAD L2 (\d+)$')
        $maxGap=[Math]::Max($maxGap,$gap)
        $down-$start
        Start-Sleep -Milliseconds 530
    })
    $after=Get-EsilioScarto
    $offset=($before.Offset+$after.Offset)/2
    $margin=1+([Math]::Max($before.Rtt,$after.Rtt)+[Math]::Abs($before.Offset-$after.Offset))/2
    $values=@($samples|ForEach-Object {[Math]::Round($_-$offset,1)})
    $sorted=@($values|Sort-Object)
    if($sorted[0] -lt 0){throw 'Tempi incoerenti. Ripeti senza toccare i tablet.'}
    [pscustomobject]@{
        Pagina=$page;IngressoWinMM=[int]$slot
        PressioniMs=$values
        MedianaMs=($sorted[($Campioni-1) -shr 1]+$sorted[$Campioni -shr 1])/2
        MaxMs=$sorted[-1]
        MargineOrologiMs=[Math]::Ceiling($margin*10)/10
        MaxIntervalloLettureMs=[Math]::Round($maxGap,1)
    }
} finally {
    if($proc){
        if(!$proc.HasExited){
            try{$proc.StandardInput.WriteLine('END');$proc.StandardInput.Close()}catch{}
            if(!$proc.WaitForExit(4000)){$proc.Kill()}
        }
        $proc.Dispose()
    }
    & $adb -s $Tablet shell rm -f $path
    if($LASTEXITCODE){Write-Warning 'Verifica la rimozione della sonda temporanea dal tablet.'}
}
