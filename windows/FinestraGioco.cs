using System;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;

namespace Esilio {
    // Work in desktop pixels, including on monitors with different DPI settings.
    // Only the main, borderless game window may be repositioned. Ignore the patcher.
    public sealed class FinestraGioco {
        [StructLayout(LayoutKind.Sequential)]
        struct Rect { public int Left, Top, Right, Bottom; }
        [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
        [DllImport("user32.dll")] static extern bool IsIconic(IntPtr window);
        [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
        [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window, out int pid);
        [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out Rect rect);
        [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr window, out Rect rect);
        [DllImport("user32.dll", SetLastError=true)]
        static extern bool SetWindowPos(IntPtr window, IntPtr after, int x, int y, int width, int height, uint flags);

        readonly IntPtr handle;
        readonly int pid;
        public int X { get; }
        public int Y { get; }
        public int Width { get; }
        public int Height { get; }
        FinestraGioco(IntPtr window, int id, Rect bounds) {
            handle = window;
            pid = id;
            X = bounds.Left;
            Y = bounds.Top;
            Width = bounds.Right - X;
            Height = bounds.Bottom - Y;
        }

        static bool Ready(IntPtr window, int id) =>
            window != IntPtr.Zero && IsWindowVisible(window) && !IsIconic(window) &&
            GetWindowThreadProcessId(window, out int owner) != 0 && owner == id;

        public static FinestraGioco Leggi(string exe) {
            if (!string.Equals(Path.GetFileName(exe), "PathOfExile.exe", StringComparison.OrdinalIgnoreCase))
                throw new ArgumentException("Eseguibile del gioco inatteso.");
            var old = SetThreadDpiAwarenessContext(new IntPtr(-4));
            if (old == IntPtr.Zero) throw new InvalidOperationException("Coordinate fisiche del desktop non disponibili.");
            try {
                FinestraGioco result = null;
                foreach (var proc in Process.GetProcessesByName("PathOfExile")) {
                    using (proc) {
                        try {
                            var window = proc.MainWindowHandle;
                            if (!Ready(window, proc.Id) || proc.MainWindowTitle != "Path of Exile 2" ||
                                !string.Equals(proc.MainModule?.FileName, exe, StringComparison.OrdinalIgnoreCase) ||
                                !GetWindowRect(window, out var r) || !GetClientRect(window, out var c) ||
                                c.Right < 1280 || c.Bottom < 720 ||
                                r.Right-r.Left != c.Right || r.Bottom-r.Top != c.Bottom) continue;
                            if (result != null) throw new InvalidOperationException("Più finestre del gioco aperte.");
                            result = new FinestraGioco(window, proc.Id, r);
                        } catch (Exception e) when ((e is InvalidOperationException || e is Win32Exception) && proc.HasExited) {
                            // During patching, Steam can replace the launcher process.
                        }
                    }
                }
                return result;
            } finally { SetThreadDpiAwarenessContext(old); }
        }

        public void Posiziona(int x, int y) {
            // Avoid changing focus, z-order, input or window style.
            const uint NoZOrder = 0x4, NoActivate = 0x10, Async = 0x4000;
            var old = SetThreadDpiAwarenessContext(new IntPtr(-4));
            if (old == IntPtr.Zero) throw new InvalidOperationException("Coordinate fisiche del desktop non disponibili.");
            try {
                if (!Ready(handle, pid)) return;
                if (!SetWindowPos(handle, IntPtr.Zero, x, y, 2560, 1440, NoZOrder | NoActivate | Async))
                    throw new Win32Exception(Marshal.GetLastWin32Error());
            } finally { SetThreadDpiAwarenessContext(old); }
        }
    }
}
