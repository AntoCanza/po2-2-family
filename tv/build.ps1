#requires -Version 7.0
param(
    [string]$Sdk=$env:ANDROID_HOME,
    [string]$Jdk=$env:JAVA_HOME,
    [string]$Platform='android-37.2',
    [string]$ToolsVersion='37.0.0',
    [string]$Keystore=(Join-Path $HOME '.android/esilio-family.p12')
)
$ErrorActionPreference='Stop'
if(!(Test-Path -LiteralPath $Keystore)){throw 'Crea la chiave con android/build.ps1 o specifica -Keystore.'}
$bin=Join-Path $Jdk 'bin'
$tools=Join-Path $Sdk "build-tools/$ToolsVersion"
$jar=Join-Path $Sdk "platforms/$Platform/android.jar"
$root=$PSScriptRoot
$work=Join-Path $root ('out/'+[guid]::NewGuid().ToString('N'))
function Invoke-EsilioTool([string]$App){
    & $App @args
    if($LASTEXITCODE){throw "Errore durante l’esecuzione di $App"}
}
$previous=$env:ESILIO_KEY_PASSWORD
$null=New-Item -ItemType Directory -Path "$work/classes" -Force
Push-Location -LiteralPath $work
try{
    Invoke-EsilioTool "$tools/aapt2.exe" compile --dir "$root/res" -o resources.zip
    Invoke-EsilioTool "$tools/aapt2.exe" link -I $jar --manifest "$root/AndroidManifest.xml" --java gen -o base.apk resources.zip
    Invoke-EsilioTool "$bin/javac.exe" --release 17 -encoding UTF-8 -classpath $jar -d classes gen/it/po2family/tv/R.java "$root/src/it/po2family/tv/GameRoom.java"
    Invoke-EsilioTool "$bin/jar.exe" --create --file main.jar -C classes .
    Invoke-EsilioTool "$bin/java.exe" -cp "$tools/lib/d8.jar" com.android.tools.r8.D8 --min-api 34 --lib $jar --output . main.jar
    $null=Invoke-EsilioTool "$tools/aapt.exe" add base.apk classes.dex
    Invoke-EsilioTool "$tools/zipalign.exe" -f 4 base.apk aligned.apk
    if(!$previous){
        $secure=Get-Content -Raw -LiteralPath "$Keystore.password" | ConvertTo-SecureString
        $env:ESILIO_KEY_PASSWORD=([pscredential]::new('local',$secure)).GetNetworkCredential().Password
    }
    Invoke-EsilioTool "$bin/java.exe" --enable-native-access=ALL-UNNAMED -jar "$tools/lib/apksigner.jar" sign --ks $Keystore --ks-pass env:ESILIO_KEY_PASSWORD --v4-signing-enabled false --out SofaStream.apk aligned.apk
    Invoke-EsilioTool "$bin/java.exe" --enable-native-access=ALL-UNNAMED -jar "$tools/lib/apksigner.jar" verify SofaStream.apk
    Copy-Item -LiteralPath "$work/SofaStream.apk" -Destination "$root/out/SofaStream.apk" -Force
    Get-FileHash "$root/out/SofaStream.apk"
}finally{
    $env:ESILIO_KEY_PASSWORD=$previous
    Pop-Location
    & "$root/../tools/PulisciBuild.ps1" -Lavoro $work
}
