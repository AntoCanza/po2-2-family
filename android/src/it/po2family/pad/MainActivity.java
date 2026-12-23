package it.po2family.pad;

import android.Manifest;
import android.app.*;
import android.bluetooth.BluetoothAdapter;
import android.content.*;
import android.content.pm.PackageManager;
import android.content.res.ColorStateList;
import android.media.AudioManager;
import android.media.ToneGenerator;
import android.os.Bundle;
import android.text.InputFilter;
import android.view.*;
import android.widget.*;
import java.util.Locale;

public final class MainActivity extends Activity {
    private static final String PERM=Manifest.permission.BLUETOOTH_CONNECT;
    PadRadio radio;
    Arena arena;
    private SharedPreferences prefs;
    private ToneGenerator tones;
    private SpokenGuide voice;
    private Button endPractice;
    private boolean voiceInGame;
    private boolean started, pendingPair, wasOnline;
    int seat;
    boolean sounds, autoAim;
    String host, attack, frost, fire;
    private AlertDialog popup;
    private Writing writing;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        prefs=getSharedPreferences("pad",MODE_PRIVATE);
        seat=prefs.getInt("seat",1);
        host=prefs.getString("host","");
        sounds=prefs.getBoolean("sound",true);
        voiceInGame=prefs.getBoolean("voice",false);
        autoAim=prefs.getBoolean("autoAim",true);
        attack=prefs.getString("attack","Attacca");
        frost=prefs.getString("frost","Gelo");
        fire=prefs.getString("fire","Fuoco");
        provision(getIntent());
        Window w=getWindow();
        w.setDecorFitsSystemWindows(false);
        w.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        setVolumeControlStream(AudioManager.STREAM_MUSIC);
        radio=new PadRadio(this,this::refresh);
        arena=new Arena(this);
        arena.state.radius=prefs.getInt("travel",78);

        FrameLayout surface=new FrameLayout(this);
        // A gesture belongs to the first view touched until all fingers have lifted.
        // A second finger can never close practice while moving or holding a skill.
        surface.setMotionEventSplittingEnabled(false);
        surface.addView(arena);
        endPractice=new Button(this);
        endPractice.setVisibility(View.GONE);
        endPractice.setText("Fine prova");endPractice.setAllCaps(false);
        endPractice.setTextColor(0xff21190b);
        endPractice.setBackgroundTintList(ColorStateList.valueOf(0xffeed49f));
        endPractice.setPadding(0,0,0,0);
        endPractice.setOnClickListener(v->practice(false));
        surface.addView(endPractice);
        if(state!=null && state.getBoolean("practice")) practice(true);
        setContentView(surface);
        if(!granted()) requestPermissions(new String[]{PERM},11);
    }

    @Override protected void onSaveInstanceState(Bundle out){
        out.putBoolean("practice",arena.state.practicing());
        super.onSaveInstanceState(out);
    }

    void placeExit(float scale,float x,float y) {
        FrameLayout.LayoutParams slot=new FrameLayout.LayoutParams(Math.round(212*scale),Math.round(78*scale));
        slot.leftMargin=Math.round(x+684*scale);slot.topMargin=Math.round(y+6*scale);
        endPractice.setLayoutParams(slot);
        endPractice.setTextSize(android.util.TypedValue.COMPLEX_UNIT_PX,24*scale);
    }

    private void practice(boolean enabled) {
        if(voice!=null)voice.stop();
        arena.practice(enabled);
        endPractice.setVisibility(enabled?View.VISIBLE:View.GONE);
        if(started)setupSound();
        arena.describe();
    }

    private void provision(Intent intent) {
        if(intent==null || !intent.hasExtra("host")) return;
        String mac=intent.getStringExtra("host");
        if(mac==null) return;
        mac=mac.toUpperCase(Locale.ROOT);
        if(!BluetoothAdapter.checkBluetoothAddress(mac) || (!host.isEmpty()&&!host.equals(mac)))return;
        host=mac;
        seat=intent.getIntExtra("seat",seat)==2?2:1;
        prefs.edit().putString("host",host).putInt("seat",seat).apply();
    }

    @Override protected void onNewIntent(Intent intent){
        super.onNewIntent(intent);
        provision(intent);
        if(started && granted()) radio.start(host);
        arena.invalidate();
    }
    boolean granted() {return checkSelfPermission(PERM)==PackageManager.PERMISSION_GRANTED;}
    @Override public void onRequestPermissionsResult(int code,String[] perms,int[] result) {
        super.onRequestPermissionsResult(code,perms,result);
        if(granted()&&started) {
            radio.start(host);
            if(pendingPair) radio.connect();
        }
        pendingPair=false;
        refresh();
    }
    @Override protected void onStart(){
        super.onStart();
        started=true;
        if(granted()) radio.start(host);
        setupSound();
        refresh();
    }
    private void setupSound(){
        boolean speak=voiceInGame || arena.state.practicing();
        if((sounds || speak) && tones==null){
            try { tones=new ToneGenerator(AudioManager.STREAM_MUSIC,18); }
            catch(RuntimeException ignored){tones=null;}
        }
        if(!sounds && !speak && tones!=null){tones.release();tones=null;}
        if(voice!=null && (!speak || voice.failed())){voice.close();voice=null;}
        if(speak && voice==null){
            voice=new SpokenGuide(this,arena::describe);
            voice.start();
        }
    }
    boolean voiceUnavailable(){return voice!=null && voice.failed();}
    String voiceStatus(){
        if(voice!=null && voice.ready())return "Voce italiana";
        if(voiceUnavailable())return tones==null?"Audio assente":"Solo toni";
        return "Avvio voce…";
    }
    void note(int action,String label){
        if(voice!=null && voice.say(label))return;
        if(tones==null) return;
        int n;
        switch(action){
            case TouchState.LIFE: n=ToneGenerator.TONE_DTMF_9;break;
            case TouchState.MANA: n=ToneGenerator.TONE_DTMF_1;break;
            case TouchState.DODGE:n=ToneGenerator.TONE_PROP_BEEP;break;
            case TouchState.INTERACT:n=ToneGenerator.TONE_DTMF_5;break;
            case TouchState.ALT:n=ToneGenerator.TONE_DTMF_0;break;
            case TouchState.BOLT:n=ToneGenerator.TONE_DTMF_3;break;
            case TouchState.FROST:n=ToneGenerator.TONE_DTMF_7;break;
            case TouchState.ATTACK:n=ToneGenerator.TONE_DTMF_2;break;
            default:
                if(voice==null)return;
                n=switch(action){
                    case TouchState.MOVE -> ToneGenerator.TONE_DTMF_4;
                    case TouchState.AIM -> ToneGenerator.TONE_DTMF_6;
                    case TouchState.BACK -> ToneGenerator.TONE_DTMF_8;
                    case TouchState.MENU -> ToneGenerator.TONE_PROP_BEEP2;
                    default -> ToneGenerator.TONE_PROP_ACK;
                };
        }
        tones.startTone(n,action==TouchState.LIFE?68:34);
    }
    void fullscreen(){
        WindowInsetsController c=getWindow().getInsetsController();
        if(c==null)return;
        c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        c.hide(WindowInsets.Type.systemBars());
    }
    @Override public void onWindowFocusChanged(boolean focus){
        super.onWindowFocusChanged(focus);
        if(focus)fullscreen();
        else if(arena!=null) {
            arena.release();
            if(voice!=null)voice.stop();
        }
    }
    @Override protected void onPause(){
        if(writing!=null)writing.dismiss();
        arena.release();
        super.onPause();
    }
    @Override protected void onStop(){
        started=false;
        radio.stop();
        if(voice!=null){voice.close();voice=null;}
        if(tones!=null){ tones.release();tones=null; }
        super.onStop();
    }
    @Override protected void onDestroy(){
        if(popup!=null)popup.dismiss();
        super.onDestroy();
    }
    private void refresh(){
        if(isDestroyed() || arena==null)return;
        if(wasOnline!=radio.online()){
            wasOnline=radio.online();
            if(writing!=null && writing.visible())writing.dismiss();
            arena.release();
            if(sounds && tones!=null && started)
                tones.startTone(wasOnline?ToneGenerator.TONE_PROP_ACK:ToneGenerator.TONE_PROP_NACK,180);
        }
        arena.invalidate();
    }
    void writeText(){
        if(arena.state.practicing() || (popup!=null && popup.isShowing())
                || (writing!=null && writing.visible()))return;
        arena.release();
        writing=new Writing(this);
        writing.show();
    }
    String status(){
        if(!granted())return "Consenti Bluetooth";
        if(host.isEmpty())return "Scegli il PC";
        return radio.status();
    }
    void pair(){
        arena.release();
        if(!granted()){
            pendingPair=true;
            requestPermissions(new String[]{PERM},11);
        } else if (host.isEmpty()) settings();
        else if("Attiva Bluetooth".equals(radio.status())) {
            startActivity(new Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE));
        } else {
            radio.start(host);
            radio.connect();
        }
    }

    private int dp(int n){return Math.round(n*getResources().getDisplayMetrics().density);}
    private EditText field(LinearLayout panel,String label,String value,int size) {
        TextView title=new TextView(this);
        title.setText(label); title.setTextSize(15); title.setTextColor(0xffebcc90);
        title.setPadding(0,dp(9),0,0);
        panel.addView(title);
        EditText ed=new EditText(this);
        ed.setSingleLine(true);ed.setText(value);ed.setSelectAllOnFocus(true);
        ed.setFilters(new InputFilter[]{new InputFilter.LengthFilter(size)});
        ed.setTextSize(18);ed.setMinimumHeight(dp(48));panel.addView(ed);
        return ed;
    }
    private CheckBox option(LinearLayout panel,String label,boolean checked){
        CheckBox b=new CheckBox(this);
        b.setChecked(checked);b.setText(label);b.setTextSize(16);b.setMinHeight(dp(48));
        panel.addView(b);return b;
    }
    private String value(EditText e,String fallback){
        String s=e.getText().toString().trim();return s.isEmpty()?fallback:s;
    }
    void settings(){
        if(arena.state.practicing() || (popup!=null && popup.isShowing()))return;
        arena.release();
        ScrollView scroll=new ScrollView(this);
        LinearLayout form=new LinearLayout(this);
        form.setOrientation(LinearLayout.VERTICAL);
        form.setPadding(dp(24),dp(10),dp(24),dp(10));scroll.addView(form);
        form.setFocusableInTouchMode(true);
        form.setDescendantFocusability(ViewGroup.FOCUS_BEFORE_DESCENDANTS);
        CheckBox player=option(form,"Giocatore 2",seat==2);
        CheckBox auto=option(form,"Mira automatica · lascia puntare il gioco",autoAim);
        CheckBox feedback=option(form,"Suoni brevi al tocco",sounds);
        CheckBox speech=option(form,"In partita pronuncia i tasti al posto dei suoni",voiceInGame);
        Button trial=new Button(this);
        trial.setText("Prova al tatto");trial.setAllCaps(false);trial.setMinHeight(dp(48));
        trial.setTextColor(0xff21190b);
        trial.setBackgroundTintList(ColorStateList.valueOf(0xffeed49f));
        trial.setOnClickListener(v->{popup.dismiss();practice(true);});
        form.addView(trial);
        TextView info=new TextView(this);
        info.setText("Prova i comandi salvati senza inviarli al PC. Se manca una voce italiana offline sentirai i toni.");
        info.setTextSize(15);info.setPadding(0,0,0,dp(8));form.addView(info);

        TextView distance=new TextView(this);
        distance.setTextColor(0xffebcc90);distance.setTextSize(16);distance.setPadding(0,dp(10),0,0);
        form.addView(distance);
        SeekBar travel=new SeekBar(this);
        travel.setMax(70);travel.setMinimumHeight(dp(48));
        travel.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener(){
            public void onProgressChanged(SeekBar s,int n,boolean user){distance.setText("Corsa levette  ·  "+(n+45)+" px");}
            public void onStartTrackingTouch(SeekBar s){}
            public void onStopTrackingTouch(SeekBar s){}
        });
        travel.setProgress((int)arena.state.radius-45);
        distance.setText("Corsa levette  ·  "+(int)arena.state.radius+" px");
        form.addView(travel);
        EditText main=field(form,"Nome azione centrale  ·  R1",attack,14);
        EditText upper=field(form,"Abilità in alto  ·  Y",frost,12);
        EditText lower=field(form,"Abilità in basso  ·  X",fire,12);
        EditText address=field(form,"Bluetooth del PC  ·  XX:XX:XX:XX:XX:XX",host,17);
        TextView hint=new TextView(this); hint.setTextSize(15);
        hint.setText("Disattiva la mira automatica per orientare la levetta destra prima di attaccare. Assegna le abilità corrispondenti nel gioco. Usa Tasti per muoverti nei menu, gestire la mira separatamente o controllare le assegnazioni.");
        hint.setPadding(0,dp(8),0,dp(14));form.addView(hint);
        AlertDialog.Builder b=new AlertDialog.Builder(this).setTitle("Esilio   ·   Il tuo controller")
            .setView(scroll).setPositiveButton("Salva",null).setNegativeButton("Annulla",null);
        if(radio.online()) b.setNeutralButton("Disconnetti",(d,w)->radio.disconnect());
        popup=b.create();
        popup.getWindow().setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_HIDDEN | WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
        popup.setOnDismissListener(d->fullscreen());
        popup.show();
        form.requestFocus();
        popup.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(v->{
            String mac=address.getText().toString().trim().toUpperCase(Locale.ROOT).replace('-',':');
            if(!mac.isEmpty() && !BluetoothAdapter.checkBluetoothAddress(mac)){
                address.setError("Verifica l’indirizzo Bluetooth");address.requestFocus();return;
            }
            boolean different=!host.equals(mac);
            host=mac;seat=player.isChecked()?2:1;
            sounds=feedback.isChecked();voiceInGame=speech.isChecked();setupSound();
            autoAim=auto.isChecked();
            arena.state.radius=45+travel.getProgress();

            attack=value(main,"Attacca");frost=value(upper,"Gelo");fire=value(lower,"Fuoco");
            prefs.edit().putString("host",host).putInt("seat",seat).putBoolean("sound",sounds)
                .putBoolean("voice",voiceInGame)
                .putBoolean("autoAim",autoAim).putInt("travel",(int)arena.state.radius)
                .putString("attack",attack).putString("frost",frost).putString("fire",fire).apply();
            if (different && granted()) radio.start(host);
            popup.dismiss();arena.invalidate();
        });
    }
}
