namespace Esilio {
    // One instance per WinMM slot. The report is read immediately and never stored.
    public sealed class Conteggio {
        public readonly int[] Presses = new int[12], InMotion = new int[12];
        public bool Active { get; private set; }
        bool ready;
        uint previous;

        static bool Tilted(uint x, uint y) {
            long dx = (long)x - 32767, dy = (long)y - 32767;
            return dx * dx + dy * dy > 8192L * 8192;
        }

        public void Observe(uint[] report) {
            if (report == null) {
                ready = Active = false;
                return;
            }
            // JOYINFOEX: X/Y move, Z = LT, U/V aim, buttons, hat in hundredths of a degree.
            bool moving = Tilted(report[2], report[3]);
            uint now = report[8] & 0xEF; // A, B, X, Y, RB, View, Menu. LB is not on Gioca.
            if (report[4] > 49000) now |= 1U << 4;
            if (report[10] == 27000) now |= 1U << 8;
            if (report[10] == 9000) now |= 1U << 9;
            if (moving) now |= 1U << 10;
            if (Tilted(report[6], report[7])) now |= 1U << 11;
            Active = now != 0;
            // Do not count a key held at startup or through a reconnection as a new press.
            uint changes = ready ? now & ~previous : 0;
            previous = now;
            ready = true;
            for (int i = 0; i < Presses.Length; i++) {
                if ((changes & (1U << i)) == 0) continue;
                Presses[i]++;
                if (moving) InMotion[i]++;
            }
        }
    }
}
