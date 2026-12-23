using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Linq;
using System.Runtime.InteropServices;

namespace Esilio {
    public sealed class Schermi {
        // QueryDisplayConfig with QDC_ONLY_ACTIVE_PATHS uses one source and one
        // target mode index per path. A clone shares the adapter and source ID.
        const uint ActivePaths = 2, SourceName = 1, TargetName = 2;
        const int BufferTooSmall = 122;

        [StructLayout(LayoutKind.Sequential)]
        struct Endpoint { public uint AdapterLow, AdapterHigh, Id; }
        [StructLayout(LayoutKind.Sequential)]
        struct Path {
            public Endpoint Source;
            public uint SourceMode, SourceStatus;
            public Endpoint Target;
            public uint TargetMode, Technology, Rotation, Scaling, Numerator, Denominator;
            public uint Scanline, Available, TargetStatus, Flags;
        }
        // DISPLAYCONFIG_MODE_INFO union. Source modes describe the desktop,
        // target modes the video signal sent to the connector after scaling.
        [StructLayout(LayoutKind.Explicit, Size=64)]
        struct Mode {
            [FieldOffset(0)] public uint Type;
            [FieldOffset(16)] public uint Width;
            [FieldOffset(20)] public uint Height;
            [FieldOffset(32)] public uint Numerator;
            [FieldOffset(36)] public uint Denominator;
            [FieldOffset(40)] public uint ActiveWidth;
            [FieldOffset(44)] public uint ActiveHeight;
        }
        [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
        struct SourceInfo {
            public uint Type, Size;
            public Endpoint Source;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string Name;
        }
        [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
        struct TargetInfo {
            public uint Type, Size;
            public Endpoint Target;
            public uint Flags, Technology, Edid, Connector;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst=64)] public string Model;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string DevicePath;
        }
        [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Unicode)]
        struct Device {
            public uint Size;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string Name;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string Gpu;
            public uint Flags;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string DeviceId;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string RegistryKey;
        }
        // Unicode DEVMODEW, without private driver data.
        [StructLayout(LayoutKind.Explicit, Size=220)]
        struct DesktopMode {
            [FieldOffset(68)] public ushort Size;
            [FieldOffset(168)] public uint Bits;
            [FieldOffset(172)] public uint Width;
            [FieldOffset(176)] public uint Height;
            [FieldOffset(180)] public uint Flags;
            [FieldOffset(184)] public uint Rate;
        }
        [DllImport("user32.dll")] static extern int GetDisplayConfigBufferSizes(uint flags, out uint paths, out uint modes);
        [DllImport("user32.dll")] static extern int QueryDisplayConfig(uint flags, ref uint n, [Out] Path[] paths,
            ref uint m, [Out] Mode[] modes, IntPtr topology);
        [DllImport("user32.dll")] static extern int SetDisplayConfig(uint n, [In] Path[] paths,
            uint m, [In] Mode[] modes, uint flags);
        [DllImport("user32.dll")] static extern int DisplayConfigGetDeviceInfo(ref SourceInfo info);
        [DllImport("user32.dll")] static extern int DisplayConfigGetDeviceInfo(ref TargetInfo info);
        [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern bool EnumDisplayDevices(
            string name, uint index, ref Device device, uint flags);
        [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern bool EnumDisplaySettings(
            string name, int index, ref DesktopMode mode);

        public string Model = "Sconosciuto", Gpu = "Sconosciuta", Connector, Role;
        public string Desktop = "Non disponibile", Signal = "Non disponibile";
        public uint Numerator, Denominator;
        readonly List<DesktopMode> modes = new List<DesktopMode>();
        public uint[] Rates(uint w, uint h) => modes.Where(m => m.Width == w && m.Height == h)
            .Select(m => m.Rate).Distinct().OrderBy(hz => hz).ToArray();

        Schermi(Path path, Mode[] config, uint size, bool clone) {
            Connector = path.Technology switch {
                0 => "VGA", 4 => "DVI", 5 => "HDMI", 6 => "LVDS", 10 => "DisplayPort",
                11 => "eDP", 15 => "Miracast", 16 => "Indiretta", 17 => "Virtuale",
                18 => "DisplayPort USB", 0x80000000 => "Interna", _ => "Altra"
            };
            if (path.SourceMode < size && config[path.SourceMode].Type == 1) {
                var src = config[path.SourceMode];
                Desktop = $"{src.Width}x{src.Height}";
            }
            if (path.TargetMode < size && config[path.TargetMode].Type == 2) {
                var dst = config[path.TargetMode];
                Signal = $"{dst.ActiveWidth}x{dst.ActiveHeight}";
                Numerator = dst.Numerator;
                Denominator = dst.Denominator;
            }
            if (Denominator == 0) {
                Numerator = path.Numerator;
                Denominator = path.Denominator;
            }
            var target = new TargetInfo { Type=TargetName, Size=(uint)Marshal.SizeOf<TargetInfo>(), Target=path.Target };
            if (DisplayConfigGetDeviceInfo(ref target) == 0 && !string.IsNullOrWhiteSpace(target.Model))
                Model = target.Model;

            Role = clone ? "Clone" : "Non determinato";
            var source = new SourceInfo { Type=SourceName, Size=(uint)Marshal.SizeOf<SourceInfo>(), Source=path.Source };
            if (DisplayConfigGetDeviceInfo(ref source) != 0 || string.IsNullOrEmpty(source.Name)) return;
            for (uint i=0; ; i++) {
                var card = new Device { Size=(uint)Marshal.SizeOf<Device>() };
                if (!EnumDisplayDevices(null, i, ref card, 0)) break;
                if (!string.Equals(card.Name, source.Name, StringComparison.OrdinalIgnoreCase)) continue;
                Gpu = card.Gpu;
                if (!clone) Role = (card.Flags & 4) != 0 ? "Principale" : "Esteso";
                break;
            }
            for (int i=0; ; i++) {
                var mode = new DesktopMode { Size=(ushort)Marshal.SizeOf<DesktopMode>() };
                if (!EnumDisplaySettings(source.Name, i, ref mode)) break;
                // DM_INTERLACED = 2. Rates 0 and 1 designate the hardware default.
                if (mode.Bits == 32 && (mode.Flags & 2) == 0 && mode.Rate > 1) modes.Add(mode);
            }
        }

        static (Path[], Mode[]) Configurazione() {
            // Connecting an HDMI adapter can change the topology between the two calls.
            for (int attempt=0; attempt<3; attempt++) {
                int rc = GetDisplayConfigBufferSizes(ActivePaths, out uint n, out uint m);
                if (rc != 0) throw new Win32Exception(rc);
                if (n == 0) return (Array.Empty<Path>(), Array.Empty<Mode>());
                var paths = new Path[n];
                var config = new Mode[m];
                rc = QueryDisplayConfig(ActivePaths, ref n, paths, ref m, config, IntPtr.Zero);
                if (rc == BufferTooSmall) continue;
                if (rc != 0) throw new Win32Exception(rc);
                return (paths.Take((int)n).ToArray(), config.Take((int)m).ToArray());
            }
            throw new InvalidOperationException("Gli schermi stanno cambiando. Riprova tra qualche secondo.");
        }

        public static Schermi[] Leggi() {
            var (active, config) = Configurazione();
            return active.Select(p => new Schermi(p, config, (uint)config.Length,
                active.Count(q => q.Source.Equals(p.Source)) > 1)).ToArray();
        }

        // SDC_VALIDATE is exclusive with SDC_APPLY. Never switch modes or save a profile.
        // Keep desktop sizes and positions. For a requested rate let Windows find the signal timings.
        public static int VerificaFrequenze(uint displayPortHz, uint hdmiHz) {
            const uint UseSupplied = 0x20, Validate = 0x40;
            var (paths, modes) = Configurazione();
            if (paths.Length != 2 || paths.Count(p => p.Technology == 10) != 1 ||
                paths.Count(p => p.Technology == 5) != 1 || paths[0].Source.Equals(paths[1].Source))
                throw new InvalidOperationException("Servono due schermi estesi, DisplayPort e HDMI.");
            for (int i = 0; i < paths.Length; ++i) {
                uint hz = paths[i].Technology == 10 ? displayPortHz : hdmiHz;
                if (hz == 0) continue;
                paths[i].TargetMode = uint.MaxValue;
                paths[i].Numerator = hz;
                paths[i].Denominator = 1;
            }
            return SetDisplayConfig((uint)paths.Length, paths, (uint)modes.Length, modes, Validate | UseSupplied);
        }
    }
}
