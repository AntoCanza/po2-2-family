package it.po2family.tests;

import android.os.SystemClock;
import com.android.uiautomator.core.UiDevice;
import com.android.uiautomator.core.UiObject;
import com.android.uiautomator.core.UiSelector;
import com.android.uiautomator.testrunner.UiAutomatorTestCase;
import java.io.BufferedReader;
import java.io.InputStreamReader;

/** Sonda di sviluppo esterna all'APK. Accetta solo richieste di orario e pressioni di L2. */
@SuppressWarnings("deprecation")
public final class EsilioLatency extends UiAutomatorTestCase {
    private static final String APP = "it.po2family.pad";

    private static void reply(String s) {
        System.out.println("PAD " + s);
        System.out.flush();
    }

    private int checkPage() {
        UiDevice device = getUiDevice();
        assertEquals(1340, device.getDisplayWidth());
        assertEquals(800, device.getDisplayHeight());
        UiSelector view = new UiSelector().packageName(APP);
        boolean nav = new UiObject(view.descriptionStartsWith("Esilio. Tasti.")).exists();
        assertTrue(nav || new UiObject(view.descriptionStartsWith("Esilio. Gioca.")).exists());
        assertEquals(APP, device.getCurrentPackageName());
        return nav ? 194 : 480;
    }

    public void testLatency() throws Exception {
        BufferedReader reader = new BufferedReader(new InputStreamReader(System.in));
        int y = checkPage();
        reply("READY " + (y == 194 ? "Tasti" : "Gioca"));
        for (String line; (line = reader.readLine()) != null;) {
            if (line.equals("END")) break;
            if (line.equals("TIME")) {
                reply("TIME " + SystemClock.uptimeMillis());
                continue;
            }
            assertEquals("L2", line);
            assertEquals(y, checkPage());
            UiDevice device = getUiDevice();
            long start = SystemClock.uptimeMillis();
            assertTrue(device.swipe(125, y, 125, y, 33));
            reply("L2 " + start);
        }
    }
}
