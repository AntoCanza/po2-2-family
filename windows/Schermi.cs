using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Linq;
using System.Runtime.InteropServices;

namespace Esilio {
    public sealed class Schermi {
        // Virtual clones have independent sources, sometimes on different GPUs.
        const uint ActivePaths = 2, SourceName = 1, TargetName = 2;
        const uint VirtualQuery = 0x10, VirtualSet = 0x8000, VirtualPath = 8;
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
            public uint Src => (Flags & VirtualPath) != 0 ? SourceMode >> 16 : SourceMode;
            public uint Dst => (Flags & VirtualPath) != 0 ? TargetMode >> 16 : TargetMode;
        }
        // DISPLAYCONFIG_MODE_INFO union. Source modes describe the desktop,
        // target modes the video signal sent to the connector after scaling.
        [StructLayout(LayoutKind.Explicit, Size=64)]
        struct Mode {
            [FieldOffset(0)] public uint Type;
            [FieldOffset(16)] public uint Width;
            [FieldOffset(20)] public uint Height;
            [FieldOffset(28)] public int Left;
            [FieldOffset(32)] public int Top;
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

        public string Model = "Sconosciuto", Gpu = "Sconosciuta", Connector, Role, DesktopName;
        public bool Primary;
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
            if (path.Src < size && config[path.Src].Type == 1) {
                var src = config[path.Src];
                Desktop = $"{src.Width}x{src.Height}";
            }
            if (path.Dst < size && config[path.Dst].Type == 2) {
                var dst = config[path.Dst];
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
            DesktopName = source.Name;
            for (uint i=0; ; i++) {
                var card = new Device { Size=(uint)Marshal.SizeOf<Device>() };
                if (!EnumDisplayDevices(null, i, ref card, 0)) break;
                if (!string.Equals(card.Name, source.Name, StringComparison.OrdinalIgnoreCase)) continue;
                Gpu = card.Gpu;
                Primary = (card.Flags & 4) != 0;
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

        static (Path[], Mode[]) Configurazione(uint flags = ActivePaths | VirtualQuery) {
            // Connecting an HDMI adapter can change the topology between the two calls.
            for (int attempt=0; attempt<3; attempt++) {
                int rc = GetDisplayConfigBufferSizes(flags, out uint n, out uint m);
                if (rc != 0) throw new Win32Exception(rc);
                if (n == 0) return (Array.Empty<Path>(), Array.Empty<Mode>());
                var paths = new Path[n];
                var config = new Mode[m];
                rc = QueryDisplayConfig(flags, ref n, paths, ref m, config, IntPtr.Zero);
                if (rc == BufferTooSmall) continue;
                if (rc != 0) throw new Win32Exception(rc);
                return (paths.Take((int)n).ToArray(), config.Take((int)m).ToArray());
            }
            throw new InvalidOperationException("Gli schermi stanno cambiando. Riprova tra qualche secondo.");
        }

        // Two different adapters can present the same desktop rectangle.
        static bool StessoDesktop(Path a, Path b, Mode[] config) {
            if (a.Source.Equals(b.Source)) return true;
            if (a.Src >= config.Length || b.Src >= config.Length) return false;
            var x = config[a.Src];
            var y = config[b.Src];
            return x.Type == 1 && y.Type == 1 && x.Width == y.Width && x.Height == y.Height &&
                x.Left == y.Left && x.Top == y.Top;
        }

        static Schermi[] Descrivi(Path[] active, Mode[] config) {
            return active.Select(p => new Schermi(p, config, (uint)config.Length,
                active.Count(q => StessoDesktop(p, q, config)) > 1)).ToArray();
        }

        public static Schermi[] Leggi() {
            var (active, config) = Configurazione();
            return Descrivi(active, config);
        }

        // Session only. The HDMI source keeps its position on the right of
        // the primary monitor. Do not select a generic HDMI device as a sink.
        public static int DuplicaTV(string modelloHdmi, bool applica) {
            const uint UseSupplied = 0x20 | VirtualSet, Validate = 0x40, Apply = 0x80;
            var (p, m) = Configurazione();
            var screens = Descrivi(p, m);
            int main = Array.FindIndex(screens, s => s.Primary && s.Role == "Principale");
            int hdmi = Array.FindIndex(screens, s => s.Model == modelloHdmi && s.Connector == "HDMI"
                && s.Role == "Esteso" && !s.Gpu.StartsWith("Miracast", StringComparison.OrdinalIgnoreCase));
            int tv = Array.FindIndex(screens, s => s.Role == "Esteso" &&
                s.Gpu.StartsWith("Miracast", StringComparison.OrdinalIgnoreCase));
            if (p.Length != 3 || main < 0 || hdmi < 0 || tv < 0 ||
                p.Any(path => path.Src >= m.Length || m[path.Src].Type != 1) ||
                (p[hdmi].Flags & p[tv].Flags & VirtualPath) == 0 ||
                !screens[hdmi].Rates(1920,1080).Contains(60u) || !screens[tv].Rates(1920,1080).Contains(60u))
                throw new InvalidOperationException("Servono tre schermi estesi con HDMI e Miracast a 1080p60.");
            var primary = m[p[main].Src];
            var source = m[p[hdmi].Src];
            if (source.Left != primary.Width || source.Top != 0)
                throw new InvalidOperationException("Allinea in alto lo schermo HDMI a destra del principale.");
            var originalPaths = (Path[])p.Clone();
            var originalModes = (Mode[])m.Clone();
            foreach (int i in new [] {hdmi, tv}) {
                uint k = p[i].Src;
                m[k].Left = source.Left;
                m[k].Top = source.Top;
                m[k].Width = 1920;
                m[k].Height = 1080;
                p[i].TargetMode = uint.MaxValue;
                p[i].Numerator = 60;
                p[i].Denominator = 1;
                p[i].Scanline = 1;
            }
            int rc = SetDisplayConfig((uint)p.Length,p,(uint)m.Length,m,UseSupplied | Validate);
            if (rc != 0 || !applica) return rc;
            rc = SetDisplayConfig((uint)p.Length,p,(uint)m.Length,m,UseSupplied | Apply);
            if (rc != 0) return rc;
            try {
                // Allow the wireless display to renegotiate video before checking.
                // An immediate second mode change can end the RTSP session.
                System.Threading.Thread.Sleep(4000);
                var now = Leggi();
                if (now.Length == 3 && now.Any(s => s.Primary && s.Role == "Principale" &&
                        s.DesktopName == screens[main].DesktopName && s.Desktop == screens[main].Desktop &&
                        s.Numerator == screens[main].Numerator && s.Denominator == screens[main].Denominator) &&
                    now.Count(s => !s.Primary && s.Role == "Clone" && s.Desktop == "1920x1080") == 2 &&
                    now.Any(s => s.Model == modelloHdmi && s.DesktopName == screens[hdmi].DesktopName) &&
                    now.Any(s => s.Gpu == screens[tv].Gpu && s.Signal == "1920x1080" && s.Denominator != 0 &&
                        Math.Abs((double)s.Numerator / s.Denominator - 60) < 0.1))
                    return 0;
                throw new InvalidOperationException("Duplicazione non confermata. " + string.Join(", ",
                    now.Select(s => $"{s.Role} {s.Desktop} {s.Signal} {s.Numerator}/{s.Denominator}")));
            } catch {
                rc = SetDisplayConfig((uint)p.Length,originalPaths,(uint)m.Length,originalModes,UseSupplied | Apply);
                if (rc != 0) throw new Win32Exception(rc, "Controlla la disposizione degli schermi dopo il ripristino fallito.");
                throw;
            }
        }

        // Steam Link captures the extended HDMI desktop. Only resize this
        // desktop, keeping the primary path, the HDMI position and its rate.
        public static int FullHD(string model, bool apply) => DesktopTV(model, 1080, apply);
        public static int DesktopTV(string model, uint height, bool apply) {
            if (height != 1080 && height != 1440) throw new ArgumentOutOfRangeException(nameof(height));
            uint width = height == 1440 ? 2560u : 1920u;
            string requested = $"{width}x{height}";
            const uint UseSupplied = 0x20 | VirtualSet, Validate = 0x40, Apply = 0x80;
            var (p, m) = Configurazione();
            var before = Descrivi(p, m);
            int i = Array.FindIndex(before, s => s.Model == model && s.Connector == "HDMI" &&
                s.Role == "Esteso" && !s.Gpu.StartsWith("Miracast",StringComparison.OrdinalIgnoreCase));
            if (p.Length != 2 || i < 0 || !before[1-i].Primary || p[i].Src >= m.Length ||
                m[p[i].Src].Type != 1 || (p[i].Flags & VirtualPath) == 0 ||
                !before[i].Rates(width,height).Contains(60u) || before[i].Denominator == 0 ||
                Math.Abs((double)before[i].Numerator/before[i].Denominator-60) >= 0.1)
                throw new InvalidOperationException("Servono un principale e un HDMI esteso a circa 60 Hz.");
            if (before[i].Desktop == requested) return 0;
            uint src = p[i].Src;
            if (p[1-i].Src >= m.Length || m[p[1-i].Src].Type != 1 ||
                    m[src].Left != m[p[1-i].Src].Width || m[src].Top != 0)
                throw new InvalidOperationException("Allinea in alto il secondo desktop a destra del principale.");
            var backupPaths = (Path[])p.Clone();
            var backupModes = (Mode[])m.Clone();
            m[src].Width = width;
            m[src].Height = height;
            p[i].TargetMode = uint.MaxValue;
            p[i].Scanline = 1;
            p[i].Numerator = before[i].Numerator;
            p[i].Denominator = before[i].Denominator;
            int rc = SetDisplayConfig(2,p,(uint)m.Length,m,UseSupplied | Validate);
            if (rc != 0 || !apply) return rc;
            rc = SetDisplayConfig(2,p,(uint)m.Length,m,UseSupplied | Apply);
            if (rc != 0) return rc;
            try {
                System.Threading.Thread.Sleep(1200);
                var now = Leggi();
                var main = before[1-i];
                if (now.Length == 2 && now.Any(s => s.Primary && s.DesktopName == main.DesktopName &&
                        s.Desktop == main.Desktop && s.Signal == main.Signal &&
                        s.Numerator == main.Numerator && s.Denominator == main.Denominator) &&
                    now.Any(s => s.Model == model && s.Role == "Esteso" && s.DesktopName == before[i].DesktopName &&
                        s.Desktop == requested && s.Denominator != 0 &&
                        Math.Abs((double)s.Numerator / s.Denominator - (double)before[i].Numerator/before[i].Denominator) < 0.01)) return 0;
                throw new InvalidOperationException($"Desktop {requested} non confermato.");
            } catch {
                rc = SetDisplayConfig(2,backupPaths,(uint)backupModes.Length,backupModes,UseSupplied | Apply);
                if (rc != 0) throw new Win32Exception(rc, "Controlla gli schermi dopo il ripristino fallito.");
                throw;
            }
        }

        // SDC_VALIDATE is exclusive with SDC_APPLY. Never switch modes or save a profile.
        // Keep desktop sizes and positions. For a requested rate let Windows find the signal timings.
        public static int VerificaFrequenze(uint displayPortHz, uint hdmiHz) {
            const uint UseSupplied = 0x20, Validate = 0x40;
            var (paths, modes) = Configurazione(ActivePaths);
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
