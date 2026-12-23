package it.po2family.pad;

import java.util.Arrays;

/** Radio thread only. A newer stick sample replaces an unsent intermediate one.
 * Button edges, trigger edges and stick starts/stops bypass the interval. */
final class ReportPacer {
    static final int INTERVAL_MS=24, IDLE_MS=500;
    private byte[] pending;
    private static boolean centered(byte[] report,int offset) {
        return report[offset]==(byte)128 && report[offset+1]==(byte)128;
    }
    private static boolean edge(byte[] a,byte[] b) {
        return a[0]!=b[0] || a[1]!=b[1] || a[2]!=b[2] || a[5]!=b[5] || a[8]!=b[8]
            || centered(a,3)!=centered(b,3) || centered(a,6)!=centered(b,6);
    }
    /** Zero means send now. Negative means nothing remains to send. */
    long offer(byte[] last,byte[] value,long elapsed) {
        pending=null;
        if(Arrays.equals(last,value))return -1;
        if(elapsed>=INTERVAL_MS || edge(last,value))return 0;
        pending=value;
        return INTERVAL_MS-elapsed;
    }
    byte[] take() {
        byte[] current=pending;
        pending=null;
        return current;
    }
}
