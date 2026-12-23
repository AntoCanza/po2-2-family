package it.po2family.pad;

import static it.po2family.pad.TouchState.*;
import static it.po2family.pad.PadLayout.*;

/** Run with a plain JVM. No Android classes or enabled assertions required. */
public final class TouchStateTest {
    public static void main(String[] args) {
        moveAttackAndHeal();
        capturedTouches();
        missingPointerUp();
        navigationAndTriggers();
        independentReleases();
        diagonalAndCancel();
        invalidPointer();
        combatNeverAims();
        practiceIsolation();
        layoutAndThreeFingers();
        System.out.println("TouchStateTest passed");
    }

    private static void moveAttackAndHeal() {
        TouchState pad = new TouchState();
        neutral(pad, "initial");
        pad.down(5, MOVE, 200, 300);
        pad.move(5, 194, 306);
        neutral(pad, "movement dead zone");
        pad.move(5, 122, 300);
        pad.down(2, ATTACK, 710, 280);
        check(pad.buttons == 32 && pad.held(ATTACK), "attack fires on contact");
        pad.move(2, 710, 256);
        check(pad.rx == 0 && pad.ry == 0, "minor drift leaves automatic aim alone");
        pad.move(2, 710, 202);
        pad.down(17, LIFE, 230, 120);
        check(pad.lx == -127 && pad.ly == 0, "movement while aiming");
        check(pad.rx == 0 && pad.ry == 0, "automatic aiming during long attack drag");
        check(pad.hat == 6 && pad.buttons == 32, "heal while attacking");
        pad.up(2);
        check(pad.buttons == 0 && pad.rx == 0 && pad.ry == 0, "release attack and aim");
        check(pad.lx == -127 && pad.hat == 6, "other fingers survive attack release");
        pad.up(17);
        check(pad.hat == 8 && pad.lx == -127, "release flask while moving");
        pad.up(5);
        neutral(pad, "combat release");
    }

    private static void missingPointerUp() {
        TouchState pad = new TouchState();
        pad.down(0,MOVE,440,280);
        pad.move(0,540,280);
        pad.down(1,ATTACK,882,498);
        pad.down(31,LIFE,270,684);
        check(!pad.retainPointers(3 | (1<<31)), "preserve valid stream");
        check(pad.retainPointers(1 | (1<<31)), "recover a missing pointer up");
        check(pad.buttons==0 && pad.lx==127 && pad.hat==6, "clear only missing attack");
        pad.up(31);
        check(!pad.retainPointers(1), "regular release remains valid");
        pad.reset();
        neutral(pad,"last up clears orphaned inputs");
    }

    private static void capturedTouches() {
        TouchState pad = new TouchState();
        pad.down(0, DODGE, 300, 400);
        pad.down(31, MANA, 100, 100);
        pad.move(0, 100, 100);
        pad.move(31, 300, 400);
        check(pad.buttons == 2 && pad.hat == 2, "crossing fingers retain their keys");
        pad.up(31);
        check(pad.held(DODGE) && !pad.held(MANA), "release follows pointer ID");
        check(pad.buttons == 2 && pad.hat == 8, "dodge stays held for sprint");
        pad.up(0);
        neutral(pad, "crossed fingers released");
    }

    private static void navigationAndTriggers() {
        TouchState pad = new TouchState();
        pad.down(7, ALT, 20, 10);
        pad.down(8, RT, 800, 10);
        pad.down(9, AIM, 620, 310);
        pad.move(9, 730, 310);
        check(pad.lt == 255 && pad.rt == 255, "second bar and right trigger together");
        check(pad.rx == 127 && pad.ry == 0 && pad.buttons == 0, "aim without attack");
        pad.up(7);
        check(pad.lt == 0 && pad.rt == 255 && pad.rx == 127, "independent trigger release");
        pad.up(9);
        check(pad.rx == 0 && pad.ry == 0 && pad.rt == 255, "aim release");
        pad.up(8);
        neutral(pad, "navigation release");
    }

    private static void independentReleases() {
        TouchState pad = new TouchState();
        int[] keys = {INTERACT, BOLT, FROST, BACK, MENU};
        int[] masks = {1, 4, 8, 64, 128};
        int expected = 0;
        for (int i = 0; i < keys.length; i++) {
            pad.down(i, keys[i], 100 * i, 50);
            expected |= masks[i];
            check(pad.buttons == expected, "button mask on press " + i);
        }
        for (int i : new int[]{3, 0, 4, 2, 1}) {
            pad.up(i);
            expected &= ~masks[i];
            check(!pad.held(keys[i]) && pad.buttons == expected, "button mask on release " + i);
        }
        neutral(pad, "five fingers released");
    }

    private static void diagonalAndCancel() {
        TouchState pad = new TouchState();
        pad.down(1, MOVE, 50, 50);
        pad.move(1, 250, 250);
        pad.down(3, ATTACK, 500, 300);
        pad.move(3, 300, 500);
        check(diagonal(pad.lx, pad.ly), "left stick clamps to a circle, positive Y down");
        check(pad.rx == 0 && pad.ry == 0, "attack never overrides game targeting");
        pad.down(4, ALT, 100, 200);
        pad.down(5, MANA, 180, 90);
        pad.reset();
        neutral(pad, "cancel while moving, attacking and holding flask and modifier");
        for (int key : new int[]{MOVE, ATTACK, ALT, MANA}) {
            check(!pad.held(key), "cancel releases key " + key);
        }
        pad.move(3, 500, 20);
        pad.up(1);
        neutral(pad, "late events after cancel");
    }

    private static boolean diagonal(int x, int y) {
        return x > 0 && y > 0 && Math.abs(x - y) <= 1 && Math.abs(Math.hypot(x, y) - 127) <= 2;
    }

    private static void combatNeverAims() {
        TouchState pad = new TouchState();
        int[] keys={ATTACK, BOLT, FROST, MOVE, DODGE, ALT, INTERACT, LIFE, MANA};
        for(int p=0; p<keys.length;p++) {
            pad.down(p,keys[p],455,290);
            for (int step=0;step<500;step++) {
                pad.move(p,(step*17)%1340,(step*39)%800);
                check(pad.rx==0 && pad.ry==0,"neutral right stick in combat");
            }
        }
        pad.reset();
        neutral(pad,"combat stress");
    }

    private static void invalidPointer() {
        TouchState pad = new TouchState();
        pad.down(0, INTERACT, 40, 90);
        pad.down(32, ATTACK, 200, 200);
        pad.move(32, 500, 200);
        check(pad.buttons == 1 && pad.rx == 0 && !pad.held(ATTACK), "ignore pointer 32");
        pad.up(32);
        check(pad.held(INTERACT) && pad.buttons == 1, "invalid ID cannot release pointer zero");
        pad.up(0);
        neutral(pad, "invalid pointer");
    }

    private static void practiceIsolation() {
        TouchState pad=new TouchState(), other=new TouchState();
        var packets=new java.util.ArrayList<int[]>();
        Output sink=(b,h,x,y,u,v,l,r)->packets.add(new int[]{b,h,x,y,u,v,l,r});
        pad.down(0,ATTACK,900,300);
        pad.emit(sink,false);
        pad.setPractice(true,sink);
        check(pad.practicing() && packets.size()==2 && packets.get(0)[0]==32, "enter from live play");
        check(java.util.Arrays.equals(packets.get(1),new int[]{0,8,0,0,0,0,0,0}),"release on entry");
        packets.clear();

        pad.beginGesture();
        for(int k=MOVE;k<=CROSS;k++){
            pad.down(k,k,400,300);
            pad.move(k,515,300);
            pad.emit(sink,true);
        }
        check(pad.buttons==1023 && pad.lx==127 && pad.rx==127 && pad.lt==255 && pad.rt==255,
            "practice still recognizes local touches including menu and inventory");
        pad.retainPointers((1<<MENU)|(1<<DODGE));
        pad.emit(sink,false);
        pad.up(MENU);
        pad.emit(sink,false);
        pad.reset(); // Focus loss, activity stop, or Bluetooth state change.
        pad.emit(sink,false);
        pad.beginGesture();
        pad.down(1,MENU,1250,43);
        pad.down(2,BACK,1106,43);
        pad.emit(sink,true);
        check(pad.buttons==192 && packets.isEmpty(),"practice never submits any touches");

        other.down(1,DODGE,1080,685);
        other.emit(sink,false);
        check(packets.size()==1 && packets.get(0)[0]==2,"second tablet remains live");
        packets.clear();
        pad.setPractice(false,sink);
        check(!pad.practicing() && packets.isEmpty(),"leaving practice does not replay held keys");
        pad.move(1,340,270);
        pad.down(3,ATTACK,894,302); // Late POINTER_DOWN, before a fresh ACTION_DOWN.
        pad.up(2);
        neutral(pad,"discard remainder of gesture after practice");
        pad.beginGesture();
        pad.down(3,ATTACK,894,302);
        pad.down(4,AIM,735,224);
        pad.move(4,855,224);
        pad.emit(sink,false);
        pad.emit(sink,true);
        check(packets.size()==2 && packets.get(0)[0]==32 && packets.get(0)[4]==0
            && packets.get(1)[4]==127,"live automatic and manual aim restored");
    }

    private static void layoutAndThreeFingers() {
        int[][] controls={
            {126,194,ALT},{323,194,LB},{1017,194,RB},{1214,194,RT},
            {222,380,UP},{89,513,LEFT},{355,513,RIGHT},{222,646,DOWN},
            {1118,380,FROST},{985,513,BOLT},{1251,513,DODGE},{1118,646,INTERACT},
            {548,355,MOVE},{792,355,AIM},{548,638,LS},{792,638,RS}
        };
        check(controls.length==NAV.length,"all gamepad controls");
        for(int[] c:controls)check(pick(NAV,c[0],c[1])==c[2],"gamepad hit "+c[2]);
        for(Zone a:NAV){
            check(a.x>=0 && a.y>97 && a.x+a.w<=1340 && a.y+a.h<=800,"inside screen");
            for(Zone b:NAV)if(a!=b){
                check(a.x+a.w<=b.x || b.x+b.w<=a.x || a.y+a.h<=b.y || b.y+b.h<=a.y,"overlap");
            }
        }
        check(pick(NAV,222,513)==NONE && pick(NAV,1118,513)==NONE,"safe gaps");
        check(pick(EXTRA,411,45)==LB && pick(EXTRA,826,45)==RT,"combat shortcuts");
        check(pick(COMBAT,130,480)==ALT && MAIN.key==ATTACK,"combat L2 and R1");

        for(boolean nav:new boolean[]{false,true}){
            TouchState pad=new TouchState();
            int x=nav?548:452;
            pad.down(3,pick(nav?NAV:COMBAT,x,355),x,355);
            pad.move(3,x-98,355);
            pad.down(5,nav?pick(NAV,126,194):pick(COMBAT,130,480),126,194);
            pad.down(0,nav?pick(NAV,1214,194):pick(EXTRA,826,45),1214,194);
            check(pad.lx==-127 && pad.lt==255 && pad.rt==255 && pad.buttons==0,"move + L2 + R2");
            pad.up(5);
            check(pad.lx==-127 && pad.lt==0 && pad.rt==255,"release only L2");
            pad.up(0);
            check(pad.lx==-127 && pad.lt==0 && pad.rt==0,"movement independent of triggers");
            pad.up(3);
            neutral(pad,"three releases");
            pad.down(2,pick(NAV,1251,513),1251,513);
            pad.move(2,1251,43);
            check(pad.buttons==2,"B dragged to Menu must remain B");
        }
    }

    private static void neutral(TouchState pad, String context) {
        check(pad.buttons == 0 && pad.hat == 8 && pad.lt == 0 && pad.rt == 0
                && pad.lx == 0 && pad.ly == 0 && pad.rx == 0 && pad.ry == 0, context);
    }

    private static void check(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }
}
