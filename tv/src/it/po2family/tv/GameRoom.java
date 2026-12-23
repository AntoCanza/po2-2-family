package it.po2family.tv;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.wifi.p2p.WifiP2pManager;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

/** One explicit action per session. No background service, network socket or telemetry. */
public final class GameRoom extends Activity {
    private static final String PERMISSION=Manifest.permission.NEARBY_WIFI_DEVICES;
    private static final String STEAM="com.valvesoftware.steamlink", MOON="com.limelight";
    private static final int GOLD=0xffeed299, MINT=0xff7fe3c7, INK=0xff0a1825;
    private final Handler ui=new Handler(Looper.getMainLooper());
    private WifiP2pManager radio;
    private WifiP2pManager.Channel channel;
    private SharedPreferences prefs;
    private LinearLayout panel;
    private TextView status;
    private Button restore;
    private boolean busy,foreground;
    private int generation;
    private String pending;

    private int dp(int d){return Math.round(d*getResources().getDisplayMetrics().density);}
    private TextView line(String text,int size,int color,int margin){
        TextView v=new TextView(this);
        v.setText(text); v.setTextSize(size); v.setTextColor(color);
        v.setPadding(0,dp(margin),0,0);
        panel.addView(v);
        return v;
    }
    private void style(Button b,boolean selected){
        GradientDrawable bg=new GradientDrawable();
        bg.setColor(selected?GOLD:0xff162a3d);
        bg.setCornerRadius(dp(8));
        bg.setStroke(dp(1),selected?GOLD:0xff3d566c);
        b.setBackground(bg);
        b.setTextColor(selected?INK:0xfff0f3f5);
    }
    private Button action(LinearLayout row,String text,String task){
        Button b=new Button(this);
        b.setAllCaps(false); b.setText(text); b.setTextSize(17); b.setFocusable(true);
        b.setOnFocusChangeListener((v,selected)->style(b,selected));
        b.setOnClickListener(v->run(task));
        style(b,false);
        LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(0,dp(58),1);
        lp.rightMargin=dp(12);
        row.addView(b,lp);
        return b;
    }
    private LinearLayout row(){
        LinearLayout r=new LinearLayout(this);
        r.setPadding(0,dp(12),0,0);
        panel.addView(r, -1, -2);
        return r;
    }
    @Override public void onCreate(Bundle saved){
        super.onCreate(saved);
        radio=getSystemService(WifiP2pManager.class);
        prefs=getSharedPreferences("room",MODE_PRIVATE);
        panel=new LinearLayout(this);
        panel.setOrientation(LinearLayout.VERTICAL);
        panel.setGravity(Gravity.CENTER_VERTICAL);
        panel.setPadding(dp(66),dp(15),dp(54),dp(15));
        panel.setBackground(new GradientDrawable(GradientDrawable.Orientation.TL_BR,
            new int[]{0xff142b3d,INK,0xff07101a}));
        line("ESILIO    /    TV",16,GOLD,0).setLetterSpacing(.15f);
        line("Partita in salotto",35,0xfff9f4e9,10).setTypeface(Typeface.SERIF);
        line("Avvia lo streaming con l’ascolto Wi-Fi Direct in pausa. La TV può sparire\ndall’elenco Miracast. Per farla ricomparire scegli Ripristina.",16,0xffc7d7e5,8);
        status=line("Controllo della TV…",16,MINT,18);
        LinearLayout clients=row();
        Button first=action(clients,"Steam Link",STEAM);
        action(clients,"Moonlight",MOON);
        LinearLayout controls=row();
        action(controls,"Sospendi solo l’ascolto","pause");
        restore=action(controls,"Ripristina Wi-Fi Direct","restore");
        line("Per la partita successiva riapri Esilio TV dopo aver acceso il televisore.",14,0xffa3bbcc,18);
        setContentView(panel);
        first.requestFocusFromTouch();
    }
    private boolean permitted(){return checkSelfPermission(PERMISSION)==PackageManager.PERMISSION_GRANTED;}
    private void finishAction(String msg){
        busy=false;
        generation++;
        status.setText(msg);
        restore.setEnabled(prefs.getBoolean("paused",false));
        restore.setAlpha(restore.isEnabled()?1f:.45f);
    }
    private boolean valid(int id){return foreground && generation==id;}
    private void run(String task){
        if(busy || !foreground)return;
        if(!permitted()){
            finishAction("Per il controllo servono i dispositivi vicini.");
            if(!task.equals("read")){
                pending=task;
                requestPermissions(new String[]{PERMISSION},7);
            }
            return;
        }
        if(radio==null){finishAction("Wi-Fi Direct non disponibile.");return;}
        busy=true;
        int id=++generation;
        status.setText("Controllo della TV…");
        ui.postDelayed(()->{if(valid(id))finishAction("La TV non ha risposto. Riprova.");},6000);
        try {
            if(channel==null)channel=radio.initialize(this,getMainLooper(),()->{
                channel=null;
                if(foreground)finishAction("Servizio Wi-Fi interrotto. Riprova.");
            });
            if(channel==null){finishAction("Servizio Wi-Fi non disponibile.");return;}
            radio.getListenState(channel,getMainExecutor(),s->{
                if(!valid(id))return;
                if(s!=WifiP2pManager.WIFI_P2P_LISTEN_STARTED && s!=WifiP2pManager.WIFI_P2P_LISTEN_STOPPED){
                    finishAction("Stato dell’ascolto sconosciuto.");return;
                }
                boolean active=s==WifiP2pManager.WIFI_P2P_LISTEN_STARTED;
                if(active)prefs.edit().remove("paused").apply();
                boolean resume=task.equals("restore");
                if(task.equals("read") || (resume && !prefs.getBoolean("paused",false)) || active==resume){
                    done(task,active);return;
                }
                try {
                    radio.requestConnectionInfo(channel,info->{
                        if(!valid(id))return;
                        if(info==null || info.groupFormed){finishAction("Verifica la connessione Wi-Fi Direct già in uso.");return;}
                        change(id,task,resume);
                    });
                } catch(SecurityException e){finishAction("Accesso ai dispositivi vicini negato.");}
            });
        } catch(SecurityException|UnsupportedOperationException e){finishAction("Operazione non consentita dalla TV.");}
    }
    private void change(int id,String task,boolean resume){
        WifiP2pManager.ActionListener action=new WifiP2pManager.ActionListener(){
            @Override public void onSuccess(){
                if(isDestroyed())return;
                prefs.edit().putBoolean("paused",!resume).apply();
                if(valid(id))done(task,resume);
            }
            @Override public void onFailure(int reason){
                if(valid(id))finishAction("La TV ha rifiutato il cambio ("+reason+").");
            }
        };
        try{
            if(resume)radio.startListening(channel,action);
            else radio.stopListening(channel,action);
        }catch(SecurityException|UnsupportedOperationException e){finishAction("Operazione non consentita dalla TV.");}
    }
    private void done(String task,boolean active){
        finishAction(active?"Ascolto Wi-Fi Direct attivo":"Ascolto Wi-Fi Direct in pausa");
        if(!task.equals(STEAM) && !task.equals(MOON))return;
        Intent client=getPackageManager().getLeanbackLaunchIntentForPackage(task);
        if(client==null){finishAction("Installa prima il client sul televisore.");return;}
        startActivity(client);
    }
    @Override public void onRequestPermissionsResult(int code,String[] p,int[] r){
        super.onRequestPermissionsResult(code,p,r);
        if(code==7 && !permitted()){pending=null;finishAction("Permesso negato. Nessuna modifica.");}
        else if(code==7 && foreground && pending!=null){String task=pending;pending=null;run(task);}
    }
    @Override protected void onResume(){
        super.onResume();foreground=true;
        String task=permitted() && pending!=null?pending:"read";pending=null;run(task);
    }
    @Override protected void onPause(){foreground=false;generation++;busy=false;super.onPause();}
    @Override protected void onDestroy(){
        ui.removeCallbacksAndMessages(null);
        if(channel!=null)channel.close();
        super.onDestroy();
    }
}
