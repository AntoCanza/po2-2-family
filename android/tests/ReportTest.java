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
    private static void testPacing() {
        ReportPacer q=new ReportPacer();
        byte[] rest=PadRadio.report(0,8,0,0,0,0,0,0);
        byte[] start=PadRadio.report(0,8,10,0,0,0,0,0);
        byte[] walk=PadRadio.report(0,8,20,0,0,0,0,0);
        byte[] run=PadRadio.report(0,8,70,0,0,0,0,0);
        if(q.offer(rest,start,0)!=0 || q.offer(start,walk,1)!=23 ||
           q.offer(start,run,10)!=14 || q.take()!=run || q.take()!=null)
            throw new AssertionError("Only the newest motion should survive");
        for(int i : new int[]{0,1,2,5,8,6,7}) {
            byte[] press=walk.clone();
            press[i]=1;
            if(q.offer(start,run,5)<=0 || q.offer(start,press,6)!=0 || q.take()!=null ||
                q.offer(press,walk,1)!=0) throw new AssertionError("Lost transition at byte "+i);
        }
        if(q.offer(start,run,3)<=0 || q.offer(start,rest,4)!=0 || q.take()!=null ||
           q.offer(start,run,24)!=0 || q.offer(start,walk,5)<=0 ||
           q.offer(start,start.clone(),8)!=-1 || q.take()!=null)
            throw new AssertionError("Stale motion");
    }
    public static void main(String[] args) {
        testPacing();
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
