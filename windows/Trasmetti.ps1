#requires -Version 7.0
<#
.SYNOPSIS
Avvia la sessione locale di Esilio sullo schermo HDMI dedicato.
.DESCRIPTION
Eseguire da PowerShell 7 senza privilegi amministrativi. Per interrompere la
sessione premere Ctrl+C. Usare -ConsentiTV solo se servono le regole temporanee.
Con -Abbina e -Dispositivo la conferma arriva da Moonlight sulla TV autorizzata.
Senza -Dispositivo si legge il codice a mano. Nessun codice finisce nel log.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ipaddress]$TV,
    [string]$Modello='28E850',
    [switch]$ConsentiTV,
    [switch]$Abbina,
    [string]$Dispositivo,
    [string]$Adb='adb.exe'
)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$dir=Join-Path $root '.run/Sunshine-v2026.914.233613/Sunshine'
$exe=Join-Path $dir 'sunshine.exe'
$cfg=Join-Path $dir 'config'
$guard=Join-Path $PSScriptRoot 'VerificaTV.ps1'
$ip=$TV.IPAddressToString
if ($TV.AddressFamily -ne 'InterNetwork' -or [ipaddress]::IsLoopback($TV)) {throw "Usa l’indirizzo IPv4 locale della TV."}
if ((Get-FileHash -LiteralPath $exe).Hash -ne 'A8DDF74E93297529CA5AA9C59234A7043B94587E8D11EA24C521FA69D6F59FD3') {throw 'Controlla la versione di Sunshine.'}
if (Get-Process -Name sunshine -ErrorAction SilentlyContinue) {throw 'Sunshine è già attivo.'}
if ($Dispositivo) {
    if (!$Abbina -or $Dispositivo -notmatch ('^'+[regex]::Escape($ip)+':\d{1,5}$')) {throw "Per abbinare usa l’indirizzo e la porta ADB della stessa TV."}
    $Adb=(Get-Command $Adb -CommandType Application | Select-Object -First 1).Source
    if ((& $Adb -s $Dispositivo shell pm list features) -notcontains 'feature:android.software.leanback' -or
        (& $Adb -s $Dispositivo shell pm list packages com.limelight) -notcontains 'package:com.limelight') {throw 'Serve la TV Android già autorizzata con Moonlight.'}
}
$null=& $guard -Modello $Modello
$config=Get-Content (Join-Path $cfg 'sunshine.conf') -Raw
if ($config -notmatch '(?m)^output_name = (\{[a-fA-F0-9-]{36}\})\s*$') {throw 'Seleziona il monitor HDMI con PreparaTV.ps1.'}
$targetId=$Matches[1]
foreach ($option in 'controller','keyboard','mouse','native_pen_touch','upnp','dd_configuration_option','install_steam_audio_drivers') {
    if ($config -notmatch "(?m)^$option = disabled\s*$") {throw "Controlla l’opzione $option."}
}
function Test-EsilioOutput {
    $log=Get-Content (Join-Path $cfg 'sunshine.log') -Raw -ErrorAction SilentlyContinue
    if (!$log) {return $false}
    $m=[regex]::Match($log,'(?ms)Currently available display devices:\s*(\[.*?^\])')
    if (!$m.Success) {return $false}
    $displays=$m.Groups[1].Value | ConvertFrom-Json
    $active=@($displays | Where-Object { $_.device_id -eq $targetId -and $_.friendly_name -eq $Modello -and $_.info.primary -eq $false })
    if ($active.Count -ne 1) {throw 'Lo schermo dedicato non coincide con la configurazione.'}
    $size="$($active[0].info.resolution.width)x$($active[0].info.resolution.height)"
    $sizes=[regex]::Matches($log,'Desktop resolution \[(\d+x\d+)\]')
    if (!$sizes.Count) {return $false}
    foreach ($entry in $sizes) {
        if ($entry.Groups[1].Value -ne $size) {throw "Schermo inatteso. Rilevato $($entry.Groups[1].Value), previsto $size."}
    }
    return $log.Contains('Configuration UI available')
}
function Read-EsilioPairing([int]$Processo) {
    $peers=@(Get-NetTCPConnection -OwningProcess $Processo -LocalPort 47989 -State Established -ErrorAction SilentlyContinue)
    if (!$peers.Count -or @($peers | Where-Object RemoteAddress -NE $ip).Count) {Write-Warning 'Origine della richiesta non verificata.';return ''}
    if (!$Dispositivo) {
        $secure=Read-Host 'Codice di Moonlight sulla TV' -AsSecureString
        return ([pscredential]::new('TV',$secure)).GetNetworkCredential().Password
    }
    # Il titolo della finestra di dialogo cambia con la lingua. Verificare app e pacchetto.
    for ($try=0;$try -lt 3;$try++) {
        $focus=& $Adb -s $Dispositivo shell dumpsys window | Select-String 'mFocusedApp=.*com\.limelight/.*PcView'
        if ($focus) {
            $ui=(& $Adb -s $Dispositivo exec-out uiautomator dump /dev/tty) -join ''
            if ($ui.Contains('package="com.limelight"')) {
                $found=[regex]::Matches($ui,'(?i)text="[^"]*?\bPIN\b[^"\d]{0,80}(\d{4})\b[^"]*"[^>]*?package="com\.limelight"')
                if ($found.Count -eq 1) {return $found[0].Groups[1].Value}
            }
        }
        Start-Sleep -Milliseconds 250
    }
    Write-Warning 'Codice di Moonlight non disponibile sulla TV.'
    return ''
}
$si=[Diagnostics.ProcessStartInfo]::new($exe)
$si.WorkingDirectory=$dir
$si.UseShellExecute=$false
$si.CreateNoWindow=$true
$si.RedirectStandardInput=$true
$si.RedirectStandardOutput=$true
$si.RedirectStandardError=$true
$si.ArgumentList.Add('-0')
$hostVideo=[Diagnostics.Process]::Start($si)
$stderr=$hostVideo.StandardError.ReadToEndAsync()
$buffer=[char[]]::new(2048)
$tail=''
$timer=[Diagnostics.Stopwatch]::StartNew()
$ready=$false
$network=$null
try {
    Write-Host "Avvio di Sunshine (processo $($hostVideo.Id))."
    $read=$hostVideo.StandardOutput.ReadAsync($buffer,0,$buffer.Length)
    while(!$hostVideo.HasExited) {
        if ($read.Wait(150)) {
            if (!$read.Result) {break}
            $tail+=[string]::new($buffer,0,$read.Result)
            if ($tail.Length -gt 4096) {$tail=$tail.Substring($tail.Length-4096)}
            if ($tail.Contains('Please insert pin:')) {
                $tail=''
                $code=''
                if ($ready -and $Abbina) {$code=Read-EsilioPairing $hostVideo.Id}
                if ($code -match '^\d{4}$') {
                    $hostVideo.StandardInput.WriteLine($code)
                    $Abbina=$false
                    Write-Host "Codice inoltrato localmente. Controlla l’elenco app su Moonlight."
                } else {
                    $hostVideo.StandardInput.WriteLine('')
                    Write-Warning 'Richiesta di abbinamento rifiutata.'
                }
                $code=$null
                $hostVideo.StandardInput.Flush()
            }
            $read=$hostVideo.StandardOutput.ReadAsync($buffer,0,$buffer.Length)
        }
        if (!$ready) {
            if ($timer.Elapsed.TotalSeconds -gt 35) {throw 'Controlla il log locale di Sunshine.'}
            if ($timer.Elapsed.TotalSeconds -lt 1 -or !(Test-EsilioOutput)) {continue}
            if ($ConsentiTV) {
                $firewall=Join-Path $PSScriptRoot 'ReteTV.ps1'
                $null=& $firewall -Processo $hostVideo.Id -TV $TV -Verifica
                $argsAdmin='-NoLogo -NoProfile -NonInteractive -File "'+$firewall+'" -Processo '+$hostVideo.Id+' -TV '+$ip
                $network=Start-Process -FilePath (Join-Path $PSHOME 'pwsh.exe') -ArgumentList $argsAdmin -PassThru `
                    -Verb RunAs -WindowStyle Hidden -WorkingDirectory $PSHOME
            }
            $ready=$true
            Write-Host 'Schermo verificato. Seleziona Esilio in Moonlight. Ctrl+C chiude la sessione.'
        }
        if ($network -and $network.HasExited) {throw 'Controlla il firewall. Supervisione terminata.'}
        if ($timer.Elapsed.TotalMilliseconds -gt 900) {
            $timer.Restart()
            $null=& $guard -Modello $Modello
        }
    }
} finally {
    if (!$hostVideo.HasExited) {$hostVideo.Kill();$hostVideo.WaitForExit()}
    $hostVideo.Dispose()
    if ($network) {
        if (!$network.WaitForExit(20000) -or $network.ExitCode) {Write-Warning 'Verifica il ripristino delle regole di Windows.'}
        $network.Dispose()
    }
}
