#requires -Version 7.0
<#
.SYNOPSIS
Mostra l'indirizzo Bluetooth del PC e verifica i controller di Esilio.
.DESCRIPTION
Senza opzioni legge solo lo stato locale. Con -ProvaDivano 60 conta per un minuto
i comandi del profilo Gioca senza inviare input. Per la configurazione USB indica
il seriale ADB in -Tablet1 o -Tablet2. Esempi e dettagli in Leggimi.md.
#>
[CmdletBinding(DefaultParameterSetName='Stato', SupportsShouldProcess)]
param(
    [ValidateRange(0,120)][int]$Diagnosi = 0,
    [Parameter(Mandatory, ParameterSetName='Divano')]
    [ValidateRange(1,300)][int]$ProvaDivano,
    [Parameter(ParameterSetName='Divano')][switch]$OrariPausa,
    [Parameter(Mandatory, ParameterSetName='Installa')][switch]$Installa,
    [Parameter(Mandatory, ParameterSetName='Avvia')][switch]$Avvia,
    [Parameter(ParameterSetName='Installa')][Parameter(ParameterSetName='Avvia')]
    [ValidatePattern('^[a-zA-Z0-9._-]+$')][string]$Tablet1,
    [Parameter(ParameterSetName='Installa')][Parameter(ParameterSetName='Avvia')]
    [ValidatePattern('^[a-zA-Z0-9._-]+$')][string]$Tablet2,
    [Parameter(ParameterSetName='Installa')][Parameter(ParameterSetName='Avvia')]
    [string]$Adb,
    [Parameter(ParameterSetName='Installa')]
    [string]$Apk = (Join-Path $PSScriptRoot '../android/out/Esilio.apk'),
    [Parameter(Mandatory, ParameterSetName='Hid')][switch]$AbilitaHid,
    [Parameter(Mandatory, ParameterSetName='Hid')]
    [ValidatePattern('^(?:[0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$')][string]$BluetoothTablet
)

$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'Esegui questo comando sul PC Windows che ospita il gioco.' }

if (-not ('Esilio.Computer' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

namespace Esilio {
    public static class Computer {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct Radio {
            public uint Size;
            public ulong Address;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 248)] public string Name;
            public uint Class;
            public ushort Subversion, Manufacturer;
        }
        [StructLayout(LayoutKind.Sequential)]
        struct SystemTime {
            public ushort Year, Month, DayOfWeek, Day, Hour, Minute, Second, Millis;
        }
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct Device {
            public uint Size;
            public ulong Address;
            public uint Class;
            public int Connected, Remembered, Authenticated;
            public SystemTime LastSeen, LastUsed;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 248)] public string Name;
        }

        const string Bluetooth = "bthprops.cpl";
        [DllImport(Bluetooth, SetLastError=true)]
        static extern IntPtr BluetoothFindFirstRadio(ref uint size, out SafeFileHandle radio);
        [DllImport(Bluetooth)] static extern bool BluetoothFindRadioClose(IntPtr search);
        [DllImport(Bluetooth)] static extern int BluetoothGetRadioInfo(SafeFileHandle radio, ref Radio info);
        [DllImport(Bluetooth)] static extern int BluetoothGetDeviceInfo(SafeFileHandle radio, ref Device info);
        [DllImport(Bluetooth)] static extern int BluetoothEnumerateInstalledServices(
            SafeFileHandle radio, ref Device info, ref uint count, [Out] Guid[] services);
        [DllImport(Bluetooth)] static extern int BluetoothSetServiceState(
            SafeFileHandle radio, ref Device info, ref Guid service, uint flags);

        static void Check(int code, string action) {
            if (code != 0) throw new InvalidOperationException(
                action + " (" + code + "). " + new Win32Exception(code).Message);
        }
        static SafeFileHandle FirstRadio() {
            uint size = sizeof(uint);
            IntPtr search = BluetoothFindFirstRadio(ref size, out var radio);
            if (search == IntPtr.Zero)
                throw new InvalidOperationException("Nessuna radio Bluetooth classica disponibile. Controlla che il Bluetooth sia acceso.");
            BluetoothFindRadioClose(search);
            return radio;
        }
        static ulong Local(SafeFileHandle radio) {
            var info = new Radio { Size = (uint)Marshal.SizeOf<Radio>() };
            Check(BluetoothGetRadioInfo(radio, ref info), "Lettura della radio Bluetooth non riuscita");
            if (info.Address == 0) throw new InvalidOperationException("Indirizzo Bluetooth locale non disponibile.");
            return info.Address;
        }
        public static string Address() {
            using var radio = FirstRadio();
            ulong value = Local(radio);
            var bytes = new string[6];
            for (int i = 0; i < bytes.Length; i++)
                bytes[i] = ((value >> (8 * (5 - i))) & 255).ToString("X2");
            return string.Join(":", bytes);
        }
        static bool HasService(SafeFileHandle radio, ref Device info, Guid service) {
            uint count = 32;
            var services = new Guid[count];
            int rc = BluetoothEnumerateInstalledServices(radio, ref info, ref count, services);
            if (rc == 234) { // ERROR_MORE_DATA
                services = new Guid[count];
                rc = BluetoothEnumerateInstalledServices(radio, ref info, ref count, services);
            }
            Check(rc, "Lettura dei servizi Bluetooth non riuscita");
            return Array.IndexOf(services, service, 0, (int)count) >= 0;
        }
        public static string EnableHid(string mac) {
            using var radio = FirstRadio();
            ulong target = Convert.ToUInt64(mac.Replace(":", ""), 16);
            if (target == 0 || target == Local(radio))
                throw new InvalidOperationException("Indica l'indirizzo Bluetooth del tablet.");
            var device = new Device { Size = (uint)Marshal.SizeOf<Device>(), Address = target };
            Check(BluetoothGetDeviceInfo(radio, ref device), "Tablet non trovato sulla radio del PC");
            if (device.Address != target || device.Authenticated == 0 || device.Remembered == 0)
                throw new InvalidOperationException("Associa prima il tablet al PC e conferma il codice su entrambi.");
            var hid = new Guid("00001124-0000-1000-8000-00805f9b34fb");
            if (HasService(radio, ref device, hid)) return "Servizio HID già attivo. Nessuna modifica.";
            Check(BluetoothSetServiceState(radio, ref device, ref hid, 1), "Attivazione del servizio HID non riuscita");
            return HasService(radio, ref device, hid) ? "Servizio HID attivato sul tablet indicato."
                : "Richiesta HID inviata. Riconnetti il tablet e ripeti la diagnosi.";
        }
    }

    public sealed class Controller {
        [DllImport("winmm.dll")] public static extern uint joyGetNumDevs();
        [DllImport("winmm.dll")] static extern uint joyGetPosEx(uint id, [In, Out] uint[] report);
        // JOYINFOEX contiene 13 DWORD. Indici 2..7 = X, Y, Z, R, U, V.
        readonly uint[] data = new uint[13];
        public uint[] Current => Present ? data : null;
        public readonly uint[] Min = new uint[6], Max = new uint[6];
        public readonly uint Slot;
        public uint Buttons, Directions;
        public int Reads, Interruptions;
        public bool Present;
        public Controller(uint slot) { Slot = slot; }
        public void Poll() {
            data[0] = 13 * sizeof(uint);
            data[1] = 0x2BF; // Sei assi, pulsanti e POV continuo
            data[10] = 65535;
            if (joyGetPosEx(Slot, data) != 0) {
                if (Present) Interruptions++;
                Present = false;
                return;
            }
            Present = true;
            for (int i = 0; i < 6; i++) {
                uint x = data[i + 2];
                if (Reads == 0 || x < Min[i]) Min[i] = x;
                if (Reads == 0 || x > Max[i]) Max[i] = x;
            }
            Buttons |= data[8];
            if (data[10] < 36000) Directions |= 1U << (int)(((data[10] + 2250) / 4500) % 8);
            Reads++;
        }
    }
}
'@
}

function Find-EsilioAdb {
    if ($Adb) { return (Get-Command -Name $Adb -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source }
    $command = Get-Command adb.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    foreach ($sdk in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT)) {
        if ($sdk) {
            $candidate = Join-Path $sdk 'platform-tools/adb.exe'
            if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
        }
    }
    throw 'ADB non trovato. Indica il percorso di adb.exe con -Adb.'
}

function Invoke-EsilioAdb([string]$Serial, [int]$Seat, [string[]]$Arguments) {
    $output = & $adbPath -s $Serial @Arguments 2>&1
    if ($LASTEXITCODE -ne 0) { throw "Tablet $Seat. ADB ha restituito un errore. $($output -join ' ')" }
    return ($output -join [Environment]::NewLine).Trim()
}

if ($ProvaDivano) {
    if ($Diagnosi) { throw 'Usa -ProvaDivano oppure -Diagnosi separatamente.' }
    if (-not ('Esilio.Conteggio' -as [type])) {
        Add-Type -Path (Join-Path $PSScriptRoot 'Conteggio.cs')
    }
} else {
    $pc = [Esilio.Computer]::Address()
    Write-Host "Bluetooth del PC  $pc"
}

if ($Installa -or $Avvia) {
    if (-not ($Tablet1 -or $Tablet2)) { throw 'Indica almeno un seriale USB con -Tablet1 o -Tablet2.' }
    if ($Tablet1 -and $Tablet1 -eq $Tablet2) { throw 'Usa due seriali USB diversi.' }
    $adbPath = Find-EsilioAdb
    if ($Installa) {
        if (-not (Test-Path -LiteralPath $Apk -PathType Leaf)) { throw "APK non trovato. Verifica il percorso $Apk." }
        $Apk = (Resolve-Path -LiteralPath $Apk).ProviderPath
    }
    $serials = @($Tablet1, $Tablet2)
    # Verifica entrambi i destinatari prima di installare il primo APK.
    foreach ($seat in 1,2) {
        $serial = $serials[$seat - 1]
        if (-not $serial) { continue }
        $actual = Invoke-EsilioAdb $serial $seat @('shell','getprop','ro.serialno')
        if ($actual -cne $serial) { throw "Tablet $seat. Usa il seriale USB indicato da adb devices." }
        $api = Invoke-EsilioAdb $serial $seat @('shell','getprop','ro.build.version.sdk')
        if ([int]$api -lt 31) { throw "Tablet $seat. Serve Android 12 o successivo." }
    }
    foreach ($seat in 1,2) {
        $serial = $serials[$seat - 1]
        if (-not $serial) { continue }
        $action = if ($Installa) { 'Installa Esilio, concedi i permessi richiesti e avvia' } else { 'Avvia Esilio' }
        if (-not $PSCmdlet.ShouldProcess("Tablet $seat", $action)) { continue }
        if ($Installa) {
            $result = Invoke-EsilioAdb $serial $seat @('install','-g','-r',$Apk)
            if ($result -notmatch '(?m)^Success\s*$') { throw "Tablet $seat. Installazione non confermata. $result" }
        }
        $result = Invoke-EsilioAdb $serial $seat @('shell','am','start','-W','-n','it.po2family.pad/.MainActivity',
            '--es','host',$pc,'--ei','seat',"$seat")
        if ($result -notmatch '(?m)^Status:\s+ok\s*$' -or $result -match '(?m)^Error') {
            throw "Tablet $seat. Avvio non confermato. $result"
        }
        Write-Host "Esilio avviato sul tablet $seat. Completa il collegamento Bluetooth sullo schermo."
    }
}
if ($AbilitaHid -and $PSCmdlet.ShouldProcess($BluetoothTablet, 'Attiva solo il servizio Bluetooth HID')) {
    Write-Host ([Esilio.Computer]::EnableHid($BluetoothTablet))
}

$slots = @(for ($n = 0; $n -lt [Esilio.Controller]::joyGetNumDevs(); $n++) { [Esilio.Controller]::new($n) })
$duration = $Diagnosi
if ($ProvaDivano) {
    $duration = $ProvaDivano
    $counts = @(foreach ($slot in $slots) { [Esilio.Conteggio]::new() })
    $overlap = 0
    Write-Host "Prova di $ProvaDivano s. Iniziate con le mani sollevate, poi usate Gioca guardando la TV."
}
if ($Diagnosi) { Write-Host "Prova di $Diagnosi s. Muovete le levette, premete i pulsanti e provate la croce direzionale." }
$timer = [Diagnostics.Stopwatch]::StartNew()
$peak = 0
do {
    $present = 0
    $active = 0
    foreach ($slot in $slots) {
        $slot.Poll()
        if ($slot.Present) { $present++ }
        if ($ProvaDivano) {
            $counter = $counts[$slot.Slot]
            if ($OrariPausa) {
                $zaino=$counter.Presses[6]
                $menu=$counter.Presses[7]
            }
            $counter.Observe($slot.Current)
            if ($OrariPausa -and ($counter.Presses[6] -ne $zaino -or $counter.Presses[7] -ne $menu)) {
                $azioni=@()
                if ($counter.Presses[6] -ne $zaino) {$azioni+='Zaino'}
                if ($counter.Presses[7] -ne $menu) {$azioni+='Menu'}
                Write-Host ('{0:HH:mm:ss.fff} WinMM {1} {2}' -f (Get-Date),($slot.Slot+1),($azioni -join ' + '))
            }
            if ($counter.Active) { $active++ }
        }
    }
    if ($active -ge 2) { $overlap++ }
    $peak = [Math]::Max($peak, $present)
    if ($timer.Elapsed.TotalSeconds -ge $duration) { break }
    Start-Sleep -Milliseconds 15
} while ($true)

Write-Host "Controller leggibili insieme tramite WinMM  $peak"
if ($ProvaDivano) {
    Write-Host "Letture con almeno due controller in uso contemporaneamente  $overlap"
    $labels = @('Interagisci','Schiva','Fuoco (X)','Gelo (Y)','Barra II','Attacca','Zaino','Menu','Vita','Mana','Muovi','Mira')
}
foreach ($slot in $slots) {
    if ($slot.Reads -eq 0) { continue }
    if ($ProvaDivano) {
        $counter = $counts[$slot.Slot]
        Write-Host "WinMM $($slot.Slot + 1)    Interruzioni  $($slot.Interruptions)"
        for ($i = 0; $i -lt $labels.Count; $i++) {
            $motion = if ($labels[$i] -ne 'Muovi') { "   in movimento  $($counter.InMotion[$i])" }
            Write-Host ('  {0,-14} {1,4}{2}' -f $labels[$i],$counter.Presses[$i],$motion)
        }
        continue
    }
    $axes = foreach ($i in 0..5) {
        $value = "$($slot.Min[$i])"
        if ($slot.Max[$i] -ne $slot.Min[$i]) { $value += "–$($slot.Max[$i])" }
        "$('XYZRUV'[$i]) $value"
    }
    $buttons = foreach ($i in 0..31) {
        if ($slot.Buttons -band (1u -shl $i)) { $i + 1 }
    }
    $pov = foreach ($i in 0..7) {
        if ($slot.Directions -band (1 -shl $i)) { @('↑','↗','→','↘','↓','↙','←','↖')[$i] }
    }
    Write-Host "WinMM $($slot.Slot + 1)    $($axes -join '   ')"
    Write-Host "  Pulsanti  $(if ($buttons) { $buttons -join ', ' } else { '—' })    Croce  $(if ($pov) { $pov -join ' ' } else { '—' })    Interruzioni  $($slot.Interruptions)"
}
