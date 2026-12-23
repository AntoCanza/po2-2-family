package it.po2family.pad;

import android.annotation.SuppressLint;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothHidDevice;
import android.bluetooth.BluetoothHidDeviceAppSdpSettings;
import android.bluetooth.BluetoothManager;
import android.bluetooth.BluetoothProfile;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.os.Build;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.Looper;
import android.os.SystemClock;

import java.util.Arrays;
import java.util.Locale;

/** Foreground Bluetooth HID peripheral for exactly one selected PC. */
@SuppressLint("MissingPermission") // The activity requests BLUETOOTH_CONNECT before start().
public final class PadRadio {
    private static final int REPORT_ID = 1;
    private static final byte[] DESCRIPTOR = {
        0x05, 0x01, 0x09, 0x05, (byte) 0xa1, 0x01, // Generic Desktop / Game Pad
        (byte) 0x85, REPORT_ID,
        0x05, 0x09, 0x19, 0x01, 0x29, 0x0a,       // Buttons 1–10
        0x15, 0x00, 0x25, 0x01, 0x75, 0x01, (byte) 0x95, 0x0a, (byte) 0x81, 0x02,
        0x75, 0x06, (byte) 0x95, 0x01, (byte) 0x81, 0x03,
        0x05, 0x01, 0x09, 0x39,                   // Hat, clockwise from north, 8 = null
        0x15, 0x00, 0x25, 0x07, 0x35, 0x00, 0x46, 0x3b, 0x01, 0x65, 0x14,
        0x75, 0x04, (byte) 0x95, 0x01, (byte) 0x81, 0x42,
        0x75, 0x04, (byte) 0x95, 0x01, (byte) 0x81, 0x03,
        0x65, 0x00, 0x35, 0x00, 0x45, 0x00,       // Reset angular unit and physical range
        0x09, 0x30, 0x09, 0x31, 0x09, 0x32,       // X, Y, Z = move and LT
        0x09, 0x33, 0x09, 0x34, 0x09, 0x35,       // Rx, Ry, Rz = aim and RT
        0x15, 0x00, 0x26, (byte) 0xff, 0x00,
        0x75, 0x08, (byte) 0x95, 0x06, (byte) 0x81, 0x02,
        (byte) 0xc0
    };

    // The report ID goes separately to Android. The two triggers must work together.
    static byte[] report(int buttons, int hat, int lx, int ly, int rx, int ry, int lt, int rt) {
        return new byte[] {
            (byte) buttons, (byte) ((buttons >> 8) & 3), (byte) (hat >= 0 && hat <= 7 ? hat : 8),
            stick(lx), stick(ly), trigger(lt), stick(rx), stick(ry), trigger(rt)
        };
    }

    private static byte stick(int value) {
        int v = Math.max(-127, Math.min(127, value));
        return (byte) (((v + 127) * 255 + 127) / 254);
    }

    private static byte trigger(int value) {
        return (byte) Math.max(0, Math.min(255, value));
    }

    private static final byte[] REST = report(0, 8, 0, 0, 0, 0, 0, 0);

    // One ordered queue across activity recreations. A paused activity must release its
    // SDP registration before the next instance requests ownership from Android.
    private static final class Queue {
        static final HandlerThread THREAD = new HandlerThread("PadRadio");
        static { THREAD.start(); }
    }

    private final Handler work = new Handler(Queue.THREAD.getLooper());
    private final Handler main = new Handler(Looper.getMainLooper());
    private final Context app;
    private final Runnable changed;
    private volatile String message = "Disconnesso";
    private volatile Link live;

    // All following fields, including the last report in each Link, belong to work.
    private BluetoothAdapter adapter;
    private BluetoothDevice pc;
    private Link link;
    private boolean started, listening, paused, pairRequested;
    private long pairDeadline;
    private int failures;
    private final Runnable tick = () -> guarded(this::advance);
    private final Runnable refresh = () -> guarded(this::refreshReport);
    private final Runnable analog = () -> guarded(this::flushMotion);

    public PadRadio(Context context, Runnable changed) {
        app = context.getApplicationContext();
        this.changed = changed;
    }

    public boolean online() { return live != null; }
    public String status() { return message; }
    // Text may only go to the PC that currently receives this pad's controls.
    BluetoothDevice textHost() {
        Link current=live;
        return current==null ? null : current.target;
    }

    public void start(String pcBluetoothMac) {
        String address = pcBluetoothMac == null ? "" : pcBluetoothMac.trim().toUpperCase(Locale.ROOT);
        post(() -> {
            if (started && pc != null && pc.getAddress().equals(address)) return;
            shutdown();
            BluetoothManager manager = app.getSystemService(BluetoothManager.class);
            adapter = manager == null ? null : manager.getAdapter();
            if (adapter == null) { show("Bluetooth assente"); return; }
            if (!BluetoothAdapter.checkBluetoothAddress(address)) { show("Seleziona il PC"); return; }
            if (pc == null || !pc.getAddress().equals(address)) {
                paused = false;
                pairDeadline = 0;
            }
            pc = adapter.getRemoteDevice(address);
            IntentFilter filter = new IntentFilter(BluetoothAdapter.ACTION_STATE_CHANGED);
            filter.addAction(BluetoothDevice.ACTION_BOND_STATE_CHANGED);
            // The Bluetooth stack broadcasts from a privileged process outside the system UID.
            if (Build.VERSION.SDK_INT >= 33) {
                app.registerReceiver(receiver, filter, null, work, Context.RECEIVER_EXPORTED);
            } else {
                app.registerReceiver(receiver, filter, null, work);
            }
            listening = started = true;
            failures = 0;
            advance();
        });
    }

    /** A user gesture is required before initiating each new pairing. */
    public void connect() {
        post(() -> {
            if (!started || live != null) return;
            paused = false;
            if (SystemClock.elapsedRealtime() >= pairDeadline) pairDeadline = 0;
            pairRequested = pairDeadline == 0;
            failures = 0;
            advance();
        });
    }

    public void disconnect() {
        post(() -> {
            paused = true;
            pairRequested = false;
            release();
            show("Disconnesso");
        });
    }

    public void stop() { work.post(this::shutdown); }

    /** Digital transitions keep their order, even a press and release within one frame. */
    public void send(int buttons, int hat, int lx, int ly, int rx, int ry, int lt, int rt) {
        Link destination = live;
        if (destination == null) return;
        byte[] data = report(buttons, hat, lx, ly, rx, ry, lt, rt);
        post(() -> {
            if (live != destination) return;
            long wait=destination.pacer.offer(destination.last,data,
                SystemClock.uptimeMillis()-destination.sentAt);
            if(wait>0){
                if(!work.hasCallbacks(analog))work.postDelayed(analog,wait);
            }else{
                work.removeCallbacks(analog);
                if(wait==0)transmit(destination,data);
            }
        });
    }

    private void flushMotion() {
        Link destination=live;
        if(destination==null || destination!=link || paused || !started)return;
        byte[] data=destination.pacer.take();
        if(data!=null)transmit(destination,data);
    }

    // Keep the HID link alive without continuously repeating unchanged states.
    private void transmit(Link destination, byte[] data) {
        if (destination.hid.sendReport(pc, REPORT_ID, data)) {
            destination.last = data;
            destination.sentAt = SystemClock.uptimeMillis();
        } else retry("Connessione interrotta");
    }

    private void refreshReport() {
        Link destination = live;
        if (destination == null || destination != link || paused || !started) return;
        long remaining = ReportPacer.IDLE_MS - (SystemClock.uptimeMillis() - destination.sentAt);
        if (remaining <= 0) {
            transmit(destination, destination.last);
            remaining = ReportPacer.IDLE_MS;
        }
        if (live == destination) work.postDelayed(refresh, remaining);
    }

    private void post(Runnable action) { work.post(() -> guarded(action)); }

    private void guarded(Runnable action) {
        try {
            action.run();
        } catch (SecurityException denied) {
            shutdown();
            show("Consenti dispositivi vicini");
        } catch (RuntimeException unavailable) {
            if (started) retry("Bluetooth non disponibile");
            else show("Bluetooth non disponibile");
        }
    }

    private void show(String text) {
        if (message.equals(text)) return;
        message = text;
        main.post(changed);
    }

    private void schedule(long ms) {
        work.removeCallbacks(tick);
        work.postDelayed(tick, ms);
    }

    // A Samsung tablet can finish bonding several seconds before the PC enumerates
    // HID. Keep SDP continuously visible across transport retries: unregistering
    // makes Windows see a different service list during the same pairing.
    private void waitForHost() {
        if (link == null || !link.registered || !started || paused) return;
        work.removeCallbacks(refresh);
        work.removeCallbacks(analog);
        link.pacer.take();
        live = null;
        link.connecting = false;
        link.connected = false;
        link.last = REST;
        failures = Math.min(6, failures + 1);
        show("Attendo il PC · riprovo tra " + failures + " s");
        schedule(failures * 1000L);
    }

    private void retry(String reason) {
        release();
        if (!started || paused) return;
        failures = Math.min(6, failures + 1);
        show(reason + " · riprovo tra " + failures + " s");
        schedule(failures * 1000L);
    }

    private void shutdown() {
        started = pairRequested = false;
        release();
        if (listening) {
            app.unregisterReceiver(receiver);
            listening = false;
        }
        show("Disconnesso");
    }

    private void release() {
        work.removeCallbacks(tick);
        work.removeCallbacks(refresh);
        work.removeCallbacks(analog);
        Link old = link;
        live = link = null;
        if (old == null || old.hid == null) return;
        // Binder calls can independently fail while the radio is being disabled.
        if (old.connected) {
            try { old.hid.sendReport(pc, REPORT_ID, REST); } catch (RuntimeException ignored) {}
        }
        if (old.connected || old.connecting) {
            try { old.hid.disconnect(pc); } catch (RuntimeException ignored) {}
        }
        if (old.registrationRequested) {
            try { old.hid.unregisterApp(); } catch (RuntimeException ignored) {}
        }
        close(old.hid);
    }

    private void close(BluetoothProfile profile) {
        try { adapter.closeProfileProxy(BluetoothProfile.HID_DEVICE, profile); }
        catch (RuntimeException ignored) {} // Android already closed the service.
    }

    @SuppressWarnings("deprecation") // Typed Parcelable extraction is available from API 33.
    private static BluetoothDevice bondDevice(Intent intent) {
        return Build.VERSION.SDK_INT >= 33
            ? intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE, BluetoothDevice.class)
            : intent.getParcelableExtra(BluetoothDevice.EXTRA_DEVICE);
    }

    private final BroadcastReceiver receiver = new BroadcastReceiver() {
        @Override public void onReceive(Context context, Intent intent) {
            if (!started || paused) return;
            guarded(() -> {
                if (BluetoothAdapter.ACTION_STATE_CHANGED.equals(intent.getAction())) {
                    if (!adapter.isEnabled()) {
                        release();
                        pairRequested = false;
                        show("Attiva Bluetooth");
                    } else advance();
                } else if (BluetoothDevice.ACTION_BOND_STATE_CHANGED.equals(intent.getAction())
                        && pc.equals(bondDevice(intent))) {
                    // Recheck the target's actual state rather than trusting broadcast extras.
                    if (pc.getBondState() == BluetoothDevice.BOND_NONE) {
                        pairDeadline = 0;
                        pairRequested = false;
                        release();
                        show("Associazione assente · riprova");
                    } else advance();
                }
            });
        }
    };

    private void advance() {
        work.removeCallbacks(tick);
        if (!started || paused) return;
        if (!adapter.isEnabled()) {
            release();
            pairRequested = false;
            show("Attiva Bluetooth");
            return;
        }
        long now = SystemClock.elapsedRealtime();
        int bond = pc.getBondState();
        if (bond == BluetoothDevice.BOND_NONE && !pairRequested && pairDeadline == 0) {
            release();
            show("Associa il PC");
            return;
        }
        if (link == null) {
            link = new Link();
            show("Avvio controller…");
            if (!adapter.getProfileProxy(app, link, BluetoothProfile.HID_DEVICE)) {
                retry("Profilo HID non disponibile");
                return;
            }
        }
        if (!link.registered) {
            if (now >= link.deadline) retry("Avvio HID scaduto");
            else schedule(link.deadline - now);
            return;
        }
        if (bond != BluetoothDevice.BOND_BONDED) {
            if (pairDeadline == 0) {
                if (bond == BluetoothDevice.BOND_NONE) {
                    // Consume this tap before calling Android, even if the Binder call fails.
                    pairRequested = false;
                    if (!pc.createBond()) {
                        release();
                        show("Associazione fallita · riprova");
                        return;
                    }
                }
                // The deadline only covers the initial call to Android. Once Android
                // owns the prompt, it can take over a minute to discover PC services.
                pairDeadline = now + 15_000;
            }
            pairRequested = false;
            if (bond == BluetoothDevice.BOND_BONDING) {
                // Keep advertising the same HID record until the system reports
                // success or cancellation. Never start another pairing from a timer.
                show(now < pairDeadline ? "Conferma su tablet e PC" : "Associazione in corso…");
                schedule(1000);
            } else if (now >= pairDeadline) {
                pairDeadline = 0;
                release();
                show("Tempo scaduto · riprova");
            } else {
                show("Avvio associazione…");
                schedule(500);
            }
            return;
        }
        pairRequested = false;
        pairDeadline = 0;
        int state = link.hid.getConnectionState(pc);
        if (state == BluetoothProfile.STATE_CONNECTED) {
            link.ready();
        } else if (link.connecting && now >= link.deadline) {
            if (state == BluetoothProfile.STATE_CONNECTING) link.hid.disconnect(pc);
            waitForHost();
        } else {
            if (!link.connecting) {
                link.connecting = true;
                link.deadline = now + 16_000;
                if (state == BluetoothProfile.STATE_DISCONNECTED && !link.hid.connect(pc)) {
                    waitForHost();
                    return;
                }
            }
            show("Connessione al PC…");
            schedule(1200);
        }
    }

    /** Identity guards discard late callbacks from a previous registration. */
    private final class Link extends BluetoothHidDevice.Callback implements BluetoothProfile.ServiceListener {
        final BluetoothDevice target=pc;
        final ReportPacer pacer=new ReportPacer();
        BluetoothHidDevice hid;
        boolean registrationRequested, registered, connecting, connected;
        long deadline = SystemClock.elapsedRealtime() + 8_000;
        byte[] last = REST;
        long sentAt;

        @Override public void onServiceConnected(int profile, BluetoothProfile proxy) {
            post(() -> {
                if (link != this) { close(proxy); return; }
                hid = (BluetoothHidDevice) proxy;
                BluetoothHidDeviceAppSdpSettings sdp = new BluetoothHidDeviceAppSdpSettings(
                    "Exile Pad", "Two-stick gamepad", "PO2 Family",
                    BluetoothHidDevice.SUBCLASS2_GAMEPAD, DESCRIPTOR);
                registrationRequested = hid.registerApp(sdp, null, null, PadRadio.this::post, this);
                if (!registrationRequested) retry("HID occupato");
            });
        }

        @Override public void onServiceDisconnected(int profile) {
            post(() -> { if (link == this) retry("Bluetooth interrotto"); });
        }

        @Override public void onAppStatusChanged(BluetoothDevice pluggedDevice, boolean enabled) {
            if (link != this) return;
            registered = enabled;
            if (enabled) advance();
            else {
                registrationRequested = false;
                retry("Profilo HID interrotto");
            }
        }

        @Override public void onConnectionStateChanged(BluetoothDevice host, int state) {
            if (link != this) return;
            if (!pc.equals(host)) {
                if (state == BluetoothProfile.STATE_CONNECTED) hid.disconnect(host);
                return;
            }
            if (state == BluetoothProfile.STATE_CONNECTED && registered
                    && pc.getBondState() == BluetoothDevice.BOND_BONDED) ready();
            else if (state == BluetoothProfile.STATE_DISCONNECTED && (connecting || connected))
                waitForHost();
        }

        void ready() {
            if (connected) return;
            work.removeCallbacks(tick);
            connected = true;
            connecting = false;
            if (!hid.sendReport(pc, REPORT_ID, REST)) {
                retry("PC non pronto");
                return;
            }
            failures = 0;
            last = REST;
            sentAt = SystemClock.uptimeMillis();
            live = this;
            work.postDelayed(refresh, ReportPacer.IDLE_MS);
            show("Connesso al PC");
        }

        @Override public void onGetReport(BluetoothDevice host, byte type, byte id, int size) {
            if (link != this || !pc.equals(host)) return;
            if (type != BluetoothHidDevice.REPORT_TYPE_INPUT || id != REPORT_ID) {
                hid.reportError(host, BluetoothHidDevice.ERROR_RSP_INVALID_RPT_ID);
            } else {
                hid.replyReport(host, type, id, size > 0 && size < last.length
                    ? Arrays.copyOf(last, size) : last);
            }
        }

        @Override public void onSetReport(BluetoothDevice host, byte type, byte id, byte[] data) {
            if (link == this && pc.equals(host))
                hid.reportError(host, BluetoothHidDevice.ERROR_RSP_UNSUPPORTED_REQ);
        }

        @Override public void onVirtualCableUnplug(BluetoothDevice host) {
            if (link != this || !pc.equals(host)) return;
            release();
            paused = true;
            show("PC disconnesso · riconnetti");
        }
    }
}
