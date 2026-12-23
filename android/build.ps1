# Run in PowerShell 7 with a JDK 17+ and the Android SDK build tools.
param(
    [string]$Sdk = $env:ANDROID_HOME,
    [string]$Jdk = $env:JAVA_HOME,
    [string]$Platform = 'android-37.2',
    [string]$ToolsVersion = '37.0.0',
    [string]$Keystore = (Join-Path $HOME '.android/esilio-family.p12'),
    [switch]$TestsOnly
)
$ErrorActionPreference = 'Stop'
if (!$Jdk) { throw 'Set JAVA_HOME to a JDK 17 or newer.' }
$bin = Join-Path $Jdk 'bin'
$root = $PSScriptRoot
$work = Join-Path $root ('out/' + [guid]::NewGuid().ToString('N'))
[void](New-Item -ItemType Directory -Path "$work/classes","$work/test-classes" -Force)
function Invoke-EsilioTool([string]$Tool) {
    & $Tool @args
    if ($LASTEXITCODE -ne 0) {throw "Failed to run $Tool ($LASTEXITCODE)"}
}
function Get-EsilioSigningPassword {
    if ($env:ESILIO_KEY_PASSWORD) {return $env:ESILIO_KEY_PASSWORD}
    $file = "$Keystore.password"
    if (Test-Path -LiteralPath $file) {
        $secure = Get-Content -Raw -LiteralPath $file | ConvertTo-SecureString
        return ([pscredential]::new('local',$secure)).GetNetworkCredential().Password
    }
    if (Test-Path -LiteralPath $Keystore) {throw 'Set ESILIO_KEY_PASSWORD to sign with your existing key.'}
    $secret = [Convert]::ToBase64String([Security.Cryptography.RandomNumberGenerator]::GetBytes(32))
    ConvertTo-SecureString $secret -AsPlainText -Force | ConvertFrom-SecureString | Set-Content -NoNewline -LiteralPath $file
    return $secret
}
$priorSecret = $env:ESILIO_KEY_PASSWORD
Push-Location -LiteralPath $work
try {
    $package = "$root/src/it/po2family/pad"
    Invoke-EsilioTool "$bin/javac.exe" -encoding UTF-8 --release 17 -d test-classes "$package/TouchState.java" "$package/PadLayout.java" "$package/GameText.java" "$root/tests/TouchStateTest.java" "$root/tests/GameTextTest.java"
    Invoke-EsilioTool "$bin/java.exe" -cp test-classes it.po2family.pad.TouchStateTest
    Invoke-EsilioTool "$bin/java.exe" -cp test-classes it.po2family.pad.GameTextTest
    if ($TestsOnly) {return}
    if (!$Sdk) {throw 'Pass -Sdk or set ANDROID_HOME.'}
    $tools = Join-Path $Sdk "build-tools/$ToolsVersion"
    $platformJar = Join-Path $Sdk "platforms/$Platform/android.jar"
    if (!(Test-Path -LiteralPath $platformJar)) {throw "Missing platform $platformJar"}
    Invoke-EsilioTool "$tools/aapt2.exe" compile --dir "$root/res" -o resources.zip
    Invoke-EsilioTool "$tools/aapt2.exe" link -I $platformJar --manifest "$root/AndroidManifest.xml" --java gen -o base.apk resources.zip
    $sources = @(Get-ChildItem -LiteralPath "$root/src", "$work/gen" -Filter '*.java' -File -Recurse | ForEach-Object FullName)
    Invoke-EsilioTool "$bin/javac.exe" --release 17 -encoding UTF-8 -classpath $platformJar -d classes @sources
    Invoke-EsilioTool "$bin/javac.exe" --release 17 -encoding UTF-8 -classpath "classes;$platformJar" -d test-classes "$root/tests/ReportTest.java"
    Invoke-EsilioTool "$bin/java.exe" -cp "classes;test-classes;$platformJar" it.po2family.pad.ReportTest
    Invoke-EsilioTool "$bin/jar.exe" --create --file main.jar -C classes .
    Invoke-EsilioTool "$bin/java.exe" -cp "$tools/lib/d8.jar" com.android.tools.r8.D8 --min-api 31 --lib $platformJar --output . main.jar
    Invoke-EsilioTool "$tools/aapt.exe" add base.apk classes.dex
    Invoke-EsilioTool "$tools/zipalign.exe" -f 4 base.apk aligned.apk
    [void](New-Item -ItemType Directory -Path (Split-Path -Parent $Keystore) -Force)
    $env:ESILIO_KEY_PASSWORD = Get-EsilioSigningPassword
    if (!(Test-Path -LiteralPath $Keystore)) {
        Invoke-EsilioTool "$bin/keytool.exe" -genkeypair -keystore $Keystore -storetype PKCS12 '-storepass:env' ESILIO_KEY_PASSWORD '-keypass:env' ESILIO_KEY_PASSWORD -alias esilio -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=Esilio local'
    }
    Invoke-EsilioTool "$bin/java.exe" --enable-native-access=ALL-UNNAMED -jar "$tools/lib/apksigner.jar" sign --ks $Keystore --ks-pass env:ESILIO_KEY_PASSWORD --v4-signing-enabled false --out Esilio.apk aligned.apk
    Invoke-EsilioTool "$bin/java.exe" --enable-native-access=ALL-UNNAMED -jar "$tools/lib/apksigner.jar" verify Esilio.apk
    Copy-Item -LiteralPath "$work/Esilio.apk" -Destination "$root/out/Esilio.apk" -Force
    "Verified $root/out/Esilio.apk"
} finally {
    $env:ESILIO_KEY_PASSWORD=$priorSecret
    Pop-Location
    & "$root/../tools/PulisciBuild.ps1" -Lavoro $work
}
