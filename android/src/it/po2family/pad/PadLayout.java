package it.po2family.pad;

import static it.po2family.pad.TouchState.*;

/** Labels and hit rectangles use the same coordinates on both tablets. */
final class PadLayout {
    static final class Zone {
        final int key,x,y,w,h;
        final String text;
        Zone(int k,int a,int b,int c,int d,String s) { key=k;x=a;y=b;w=c;h=d;text=s; }
        boolean has(float a,float b){return a>=x && a<x+w && b>=y && b<y+h;}
    }
    private static Zone z(int k,int x,int y,int w,int h,String s){return new Zone(k,x,y,w,h,s);}
    static final Zone[] COMBAT={
        z(MANA,38,127,200,217,"Mana"), z(ALT,38,368,200,217,"L2"),
        z(MOVE,260,127,384,458,"L"), z(FROST,1102,127,200,217,"Y"),
        z(BOLT,1102,368,200,217,"X"),z(LIFE,38,616,515,148,"Vita"),
        z(INTERACT,577,616,186,148,"A"),z(DODGE,787,616,515,148,"B")
    };
    static final Zone MAIN=z(ATTACK,696,127,384,458,"R1");
    static final Zone TARGET=z(AIM,696,127,384,281,"R");
    static final Zone STRIKE=z(ATTACK,696,426,384,159,"R1");
    static final Zone[] EXTRA={z(LB,344,9,134,74,"L1"),z(RT,759,9,134,74,"R2")};
    private static Zone pad(int key,int x,int y,String name){
        return z(key,x-62,y-62,124,124,name);
    }
    // Two mirrored clusters. Index fingers can rest over the sticks while
    // adjacent fingers reach the triggers. Keep the pause action in the header.
    static final Zone[] NAV={
        z(ALT,28,125,190,144,"L2"),z(LB,232,125,185,144,"L1"),
        z(RB,923,125,185,144,"R1"),z(RT,1122,125,190,144,"R2"),
        pad(UP,222,380,"↑"),pad(LEFT,89,513,"←"),
        pad(RIGHT,355,513,"→"),pad(DOWN,222,646,"↓"),
        pad(FROST,1118,380,"Y"),pad(BOLT,985,513,"X"),
        pad(DODGE,1251,513,"B"),pad(INTERACT,1118,646,"A"),
        z(MOVE,435,125,225,430,"L"),z(AIM,680,125,225,430,"R"),
        z(LS,435,576,225,132,"Premi L"),z(RS,680,576,225,132,"Premi R")
    };
    static int pick(Zone[] zones,float x,float y) {
        for(Zone q:zones)if(q.has(x,y))return q.key;
        return NONE;
    }
}
