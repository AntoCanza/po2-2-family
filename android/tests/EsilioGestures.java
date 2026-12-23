package it.po2family.tests;

import android.graphics.Point;
import android.view.MotionEvent.PointerCoords;

import com.android.uiautomator.core.UiDevice;
import com.android.uiautomator.core.UiObject;
import com.android.uiautomator.core.UiSelector;
import com.android.uiautomator.testrunner.UiAutomatorTestCase;
import java.io.BufferedReader;
import java.io.InputStreamReader;

/**
 * Development-only USB test. Runs under the system UI Automator runner, outside the
 * APK. Only accepts predefined gestures over stdin while the Esilio view is visible.
 */
@SuppressWarnings("deprecation")
public final class EsilioGestures extends UiAutomatorTestCase {
    private static final String APP = "it.po2family.pad";
    private UiDevice device;
    private UiObject pad;
    private boolean nav;

    private void checkPad() {
        assertTrue("Open Esilio in landscape", (APP.equals(device.getCurrentPackageName()) || pad.exists())
                && device.getDisplayWidth()==1340
                && device.getDisplayHeight()==800);
    }

    private static void reply(String s) {
        System.out.println("ESILIO " + s);
        System.out.flush();
    }

    public void testGestures() throws Exception {
        device = getUiDevice();
        pad = new UiObject(new UiSelector().packageName(APP).descriptionStartsWith("Esilio."));
        checkPad();
        reply("READY");
        BufferedReader reader = new BufferedReader(new InputStreamReader(System.in));
        for (String line; (line=reader.readLine())!=null;) {
            if (line.equals("END")) break;
            checkPad();
            if (line.equals("MANUAL") || line.equals("AUTO")) {
                assertFalse(nav);
                setAim(line.equals("AUTO"));
            } else if (line.equals("SWITCH")) {
                assertTrue(device.click(976,46));
                nav = !nav;
                sleep(160);
            } else {
                String[] parts=line.split(" ");
                int steps = parts.length>1 && parts[1].equals("long") ? 58 : 19;
                String[] names=parts[0].split("\\+");
                if(names.length==1) {
                    int[] pos=target(names[0]);
                    Point end=new Point(pos[2],pos[3]);
                    assertTrue(device.swipe(new Point[]{new Point(pos[0],pos[1]),end,end},steps));
                } else {
                    // The legacy Android runner releases three pointers in the wrong order.
                    assertEquals(2,names.length);
                    PointerCoords[][] fingers=new PointerCoords[names.length][];
                    for(int i=0;i<names.length;i++) fingers[i]=path(target(names[i]), steps*2);
                    assertTrue(pad.performMultiPointerGesture(fingers));
                }
            }
            reply("DONE");
        }
    }

    private void setAim(boolean auto) throws Exception {
        assertTrue(device.click(190,44));
        UiObject mode=new UiObject(new UiSelector().packageName(APP).textStartsWith("Mira automatica").checkable(true));
        UiObject save=new UiObject(new UiSelector().packageName(APP).resourceId("android:id/button1").clickable(true));
        assertTrue(mode.waitForExists(3000) && save.exists());
        reply(mode.isChecked() ? "WAS_AUTO" : "WAS_MANUAL");
        if(mode.isChecked()!=auto) assertTrue(mode.click());
        assertEquals(auto,mode.isChecked());
        // On some Samsung builds the dialog closes before click() sees its own
        // accessibility confirmation. Verify the resulting screen instead.
        save.click();
        assertTrue(save.waitUntilGone(3000));
        assertTrue(pad.waitForExists(3000));
        sleep(240);
    }

    private static PointerCoords[] path(int[] p,int steps) {
        PointerCoords[] out=new PointerCoords[steps];
        for(int i=0;i<out.length;i++) {
            PointerCoords xy=out[i]=new PointerCoords();
            xy.pressure=xy.size=1;
            float t=Math.min(1,i/10f);
            xy.x=p[0]+(p[2]-p[0])*t;
            xy.y=p[1]+(p[3]-p[1])*t;
        }
        return out;
    }

    private static int[] at(int x,int y) { return new int[]{x,y,x,y}; }
    private int[] target(String action) {
        if (nav) return switch(action) {
            case "LT" -> at(132,182);
            case "LB" -> at(324,185);
            case "RB" -> at(1005,185);
            case "RT" -> at(1210,182);
            case "LS" -> at(546,497);
            case "RS" -> at(789,497);
            case "View" -> at(547,620);
            case "Menu" -> at(795,620);
            case "Up" -> at(223,333);
            case "Down" -> at(223,612);
            case "Left" -> at(85,473);
            case "Right" -> at(356,473);
            case "A" -> at(1115,610);
            case "B" -> at(1248,471);
            case "X" -> at(977,471);
            case "Y" -> at(1115,346);
            case "LX" -> new int[]{462,272,624,272};
            case "LY" -> new int[]{555,178,555,370};
            case "RX" -> new int[]{715,272,856,272};
            case "RY" -> new int[]{785,178,785,370};
            default -> throw new IllegalArgumentException(action);
        };
        return switch(action) {
            case "Ovest" -> new int[]{510,325,342,325};
            case "Est" -> new int[]{367,350,525,350};
            case "Nord" -> new int[]{433,467,433,210};
            case "Sud" -> new int[]{433,220,433,467};
            case "MiraO" -> new int[]{982,245,785,245};
            case "MiraE" -> new int[]{785,245,982,245};
            case "MiraN" -> new int[]{877,357,877,190};
            case "MiraS" -> new int[]{877,190,877,357};
            case "Attacca" -> at(882,498);
            case "Trascina" -> new int[]{885,240,1160,485};
            case "Schiva" -> at(1110,685);
            case "Interagisci" -> at(671,685);
            case "Vita" -> at(270,684);
            case "Mana" -> at(117,220);
            case "Fuoco" -> at(1211,479);
            case "Gelo" -> at(1200,208);
            case "BarraII" -> at(130,480);
            case "Zaino" -> at(1106,43);
            case "Menu" -> at(1250,43);
            default -> throw new IllegalArgumentException(action);
        };
    }
}
