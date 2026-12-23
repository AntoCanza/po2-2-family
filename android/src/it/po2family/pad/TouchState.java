package it.po2family.pad;

import java.util.Arrays;

/** Per-pointer capture, measured in 1340 x 800 design units. No timers or generated actions. */
final class TouchState {
    static final int NONE=0, MOVE=1, ATTACK=2, AIM=3, LIFE=4, MANA=5, DODGE=6, INTERACT=7,
        BOLT=8, FROST=9, ALT=10, RT=11, BACK=12, MENU=13, LB=14, RB=15, LS=16, RS=17,
        UP=18, DOWN=19, LEFT=20, RIGHT=21, X=22, Y=23, CROSS=24;
    static final int COUNT = 32;
    final int[] key = new int[COUNT];
    final float[] x = new float[COUNT], y = new float[COUNT], ox = new float[COUNT], oy = new float[COUNT];
    private final long[] sequence = new long[COUNT];
    private long next;
    private boolean practice, awaitingDown;
    int buttons, hat=8, lx, ly, rx, ry, lt, rt;
    float radius=78;

    interface Output {
        void send(int buttons,int hat,int lx,int ly,int rx,int ry,int lt,int rt);
    }

    boolean practicing(){return practice;}
    void setPractice(boolean enabled,Output output) {
        // Release the live gamepad once *before* isolating all local touches.
        reset();
        if(enabled && !practice) emit(output,false);
        practice=enabled;
    }

    void emit(Output output,boolean allowAim) {
        if(!practice) output.send(buttons,hat,lx,ly,allowAim?rx:0,allowAim?ry:0,lt,rt);
    }

    void beginGesture() {
        reset();
        awaitingDown=false;
    }

    boolean held(int which) {
        for (int k:key) if(k==which) return true;
        return false;
    }

    void reset() {
        // Ignore leftover fingers after losing focus, reconnecting or leaving practice.
        awaitingDown=true;
        Arrays.fill(key,NONE);
        next=0;
        resolve();
    }

    // A lost POINTER_UP must never leave a skill held by a finger that has gone.
    boolean retainPointers(int present) {
        boolean changed=false;
        for(int i=0;i<COUNT;i++) {
            if(key[i]!=NONE && (present & (1<<i))==0) {
                key[i]=NONE;
                changed=true;
            }
        }
        if(changed) resolve();
        return changed;
    }

    void down(int id,int k,float px,float py) {
        if(awaitingDown || id<0 || id>=COUNT || k==NONE || key[id]!=NONE) return;
        // A second finger never moves the origin of a held thumbstick.
        if ((k==MOVE || k==AIM || k==CROSS) && held(k)) return;
        key[id]=k;
        sequence[id]=++next;
        ox[id]=x[id]=px;
        oy[id]=y[id]=py;
        resolve();
    }

    void move(int id,float px,float py) {
        if(id<0 || id>=COUNT || key[id]==NONE) return;
        x[id]=px; y[id]=py;
        if(key[id]==MOVE || key[id]==AIM) {
            // Let the resting point follow a long stroke. A small reversal still steers back.
            double dist=Math.hypot(px-ox[id],py-oy[id]);
            if (dist>radius) {
                ox[id]=px-(px-ox[id])*(float)(radius/dist);
                oy[id]=py-(py-oy[id])*(float)(radius/dist);
            }
        }
        resolve();
    }

    void up(int id) {
        if(id<0 || id>=COUNT) return;
        key[id]=NONE;
        resolve();
    }

    private void resolve() {
        buttons=lx=ly=rx=ry=lt=rt=0;
        hat=8;
        int hx=0,hy=0;
        long newestFlask=-1;
        for(int i=0;i<COUNT;i++) {
            int k=key[i];
            if (k==NONE) continue;
            switch (k) {
                case INTERACT: buttons |= 1; break;
                case DODGE: buttons |= 2; break;
                case X: case BOLT: buttons |= 4; break;
                case Y: case FROST: buttons |= 8; break;
                case LB: buttons |= 16; break;
                case RB: case ATTACK: buttons |= 32; break;
                case BACK: buttons |= 64; break;
                case MENU: buttons |= 128; break;
                case LS: buttons |= 256; break;
                case RS: buttons |= 512; break;
                case ALT: lt=255; break;
                case RT: rt=255; break;
                case LIFE: case MANA:
                    if(sequence[i]>newestFlask) {
                        hx=k==LIFE?-1:1;
                        newestFlask=sequence[i];
                    }
                    break;
                case UP: hy--; break;
                case RIGHT: hx++; break;
                case DOWN: hy++; break;
                case LEFT: hx--; break;
                case CROSS:
                    float dx=x[i]-ox[i],dy=y[i]-oy[i];
                    if(Math.hypot(dx,dy)>28) {
                        hx=Math.abs(dx)>Math.abs(dy)*.45f?(dx>0?1:-1):0;
                        hy=Math.abs(dy)>Math.abs(dx)*.45f?(dy>0?1:-1):0;
                    }
                    break;
            }
            // Only the manual aiming area or a navigation stick can own AIM.
            if(k!=MOVE && k!=AIM) continue;
            float dx=x[i]-ox[i], dy=y[i]-oy[i];
            float distance=(float)Math.hypot(dx,dy);
            float dead=10;
            if(distance<=dead) continue;
            float scale=127*Math.min(1,(distance-dead)/(radius-dead))/distance;
            int vx=Math.round(dx*scale), vy=Math.round(dy*scale);
            if(k==MOVE){ lx=vx; ly=vy; }
            else { rx=vx; ry=vy; }
        }
        if(hx!=0 || hy!=0) hat=(int)(Math.round(4*Math.atan2(hx,-hy)/Math.PI)+8)%8;
    }
}
