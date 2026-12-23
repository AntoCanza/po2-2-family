#requires -Version 7.0
param(
    [string]$Sdk=$env:ANDROID_HOME,
    [string]$Jdk=$env:JAVA_HOME,
    [string]$Platform='android-37.2',
    [string]$ToolsVersion='37.0.0'
)
$ErrorActionPreference='Stop'
$bin=Join-Path $Jdk 'bin'
$tools=Join-Path $Sdk "build-tools/$ToolsVersion"
$jar=Join-Path $Sdk "platforms/$Platform/android.jar"
$root=$PSScriptRoot
$work=Join-Path $root 'out'
function Invoke-EsilioDirectTool([string]$App){
    & $App @args
    if($LASTEXITCODE){throw "Errore durante l’esecuzione di $App"}
}
$null=New-Item -ItemType Directory -Path "$work/classes" -Force
Push-Location -LiteralPath $work
try{
    # Chiave locale di debug riservata alla sonda temporanea.
    if(!(Test-Path -LiteralPath debug.p12)){
        Invoke-EsilioDirectTool "$bin/keytool.exe" -genkeypair -keystore debug.p12 -alias direct -keyalg RSA -keysize 2048 -validity 365 -dname 'CN=Esilio Direct Debug' -storepass android -keypass android -storetype PKCS12
    }
    Invoke-EsilioDirectTool "$tools/aapt2.exe" link -I $jar --manifest "$root/AndroidManifest.xml" -o base.apk
    Invoke-EsilioDirectTool "$bin/javac.exe" --release 17 -encoding UTF-8 -classpath $jar -d classes "$root/DirectActivity.java"
    Invoke-EsilioDirectTool "$bin/jar.exe" --create --file main.jar -C classes .
    Invoke-EsilioDirectTool "$bin/java.exe" -cp "$tools/lib/d8.jar" com.android.tools.r8.D8 --min-api 34 --lib $jar --output . main.jar
    $null=Invoke-EsilioDirectTool "$tools/aapt.exe" add base.apk classes.dex
    Invoke-EsilioDirectTool "$tools/zipalign.exe" -f 4 base.apk aligned.apk
    Invoke-EsilioDirectTool "$bin/java.exe" --enable-native-access=ALL-UNNAMED -jar "$tools/lib/apksigner.jar" sign --ks debug.p12 --ks-pass pass:android --v4-signing-enabled false --out EsilioDirect.apk aligned.apk
    Invoke-EsilioDirectTool "$bin/java.exe" --enable-native-access=ALL-UNNAMED -jar "$tools/lib/apksigner.jar" verify EsilioDirect.apk
    Get-FileHash "$work/EsilioDirect.apk"
}finally{
    Pop-Location
}
