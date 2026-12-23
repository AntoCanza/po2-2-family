package it.po2family.pad;

import static it.po2family.pad.TouchState.*;

/** Exercises actual HID report encoding on the desktop JVM, without opening a Bluetooth adapter. */
public final class ReportTest {
    private static void equal(byte[] actual,int... bytes) {
        if (actual.length != bytes.length) throw new AssertionError("Unexpected report size");
        for (int i=0;i<bytes.length;i++) if ((actual[i]&255) != bytes[i])
            throw new AssertionError("Byte " + i + " expected " + bytes[i] + " got " + (actual[i]&255));
    }
    private static byte[] encode(TouchState s) {
        return PadRadio.report(s.buttons,s.hat,s.lx,s.ly,s.rx,s.ry,s.lt,s.rt);
    }
    public static void main(String[] args) {
        TouchState p=new TouchState();
        equal(encode(p),0,0,8,128,128,0,128,128,0);
        equal(PadRadio.report(1023,1,-127,127,127,-127,255,255),255,3,1,0,255,255,255,0,255);
        p.down(1,MOVE,440,280);p.move(1,580,280);
        p.down(2,ATTACK,900,300);p.move(2,50,5);
        p.down(3,LIFE,100,690);
        equal(encode(p),32,0,6,255,128,0,128,128,0);
        p.up(3);p.up(2);
        p.down(4,AIM,800,230);p.move(4,800,125);
        equal(encode(p),0,0,8,255,128,0,128,0,0);
        p.down(2,ATTACK,890,520);p.down(5,ALT,156,470);
        equal(encode(p),32,0,8,255,128,255,128,0,0);
        p.up(4);
        equal(encode(p),32,0,8,255,128,255,128,128,0);
        p.reset();
        equal(encode(p),0,0,8,128,128,0,128,128,0);
        int[] hats={UP,RIGHT,DOWN,LEFT};
        for(int i=0;i<4;i++) {
            // A late pointer after focus loss must leave the report neutral.
            p.down(1,hats[i],0,0);
            equal(encode(p),0,0,8,128,128,0,128,128,0);
            p.beginGesture();
            p.down(1,hats[i],0,0);
            equal(encode(p),0,0,2*i,128,128,0,128,128,0);
            p.down(2,hats[(i+1)%4],0,0);
            equal(encode(p),0,0,2*i+1,128,128,0,128,128,0);
            p.reset();
        }
        System.out.println("ReportTest passed");
    }
}
