package it.po2family.direct;

import android.Manifest;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.wifi.p2p.WifiP2pConfig;
import android.net.wifi.p2p.WifiP2pGroup;
import android.net.wifi.p2p.WifiP2pManager;
import android.os.Bundle;
import android.os.Handler;
import android.view.Gravity;
import android.widget.TextView;
import java.io.File;
import java.nio.file.Files;
import java.util.List;

/** Sonda ADB temporanea per un gruppo autonomo già attivo sul PC. */
public final class DirectActivity extends Activity {
    private static final String JOIN="it.po2family.direct.JOIN", STOP="it.po2family.direct.STOP";
    private WifiP2pManager service;
    private WifiP2pManager.Channel channel;
    private TextView view;
    private Handler handler;
    private int generation;
    private boolean busy;

    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        handler=new Handler(getMainLooper());
        view=new TextView(this);
        view.setTextSize(25);
        view.setGravity(Gravity.CENTER);
        view.setBackgroundColor(0xff102338);
        view.setTextColor(0xffd0eee6);
        setContentView(view);
        service=getSystemService(WifiP2pManager.class);
        run(state==null ? getIntent() : new Intent());
    }

    @Override protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        if(!busy)run(intent);
    }

    private void show(String status) {
        view.setText("Esilio  ·  Wi-Fi Direct\n\n"+status);
    }
    private void finishTest(String message){
        generation++;
        busy=false;
        show(message);
    }
    private void run(Intent intent){
        File credentials=new File(getDataDir(),"direct.txt");
        boolean join=JOIN.equals(intent.getAction()), stop=STOP.equals(intent.getAction());
        try {
            if(checkSelfPermission(Manifest.permission.NEARBY_WIFI_DEVICES)!=PackageManager.PERMISSION_GRANTED){
                finishTest("Autorizza i dispositivi nelle vicinanze tramite ADB.");return;
            }
            if(service==null){finishTest("Wi-Fi Direct assente.");return;}
            if(channel==null)channel=service.initialize(this,getMainLooper(),()->{
                channel=null;
                finishTest("Servizio Wi-Fi Direct scollegato.");
            });
            if(channel==null){finishTest("Servizio Wi-Fi Direct non disponibile.");return;}
            final WifiP2pConfig config;
            final String name;
            if(join){
                List<String> lines=Files.readAllLines(credentials.toPath());
                if(lines.size()!=2)throw new IllegalArgumentException();
                name=lines.get(0);
                WifiP2pConfig.Builder builder=new WifiP2pConfig.Builder()
                    .setNetworkName(name).setPassphrase(lines.get(1)).enablePersistentMode(false);
                int mhz=intent.getIntExtra("freq",0);
                if(mhz>0)builder.setGroupOperatingFrequency(mhz);
                config=builder.build();
            }else{
                config=null;
                name=getPreferences(0).getString("requested",null);
            }
            busy=true;
            show("Controllo del gruppo…");
            int id=++generation;
            handler.postDelayed(()->{if(generation==id)finishTest("Nessuna conferma entro 35 secondi. Verifica lo stato.");},35000);
            service.requestGroupInfo(channel,group->{
                if(generation!=id)return;
                if(group!=null && (join || !matches(group,name))){
                    finishTest("Gruppo preesistente lasciato invariato.");return;
                }
                if(!join && group==null){finishTest("Nessun gruppo attivo.");return;}
                if(!join && !stop){connected(group);return;}
                WifiP2pManager.ActionListener action=new WifiP2pManager.ActionListener(){
                    @Override public void onFailure(int reason){
                        if(generation==id)finishTest("Richiesta rifiutata. Codice "+reason);
                    }
                    @Override public void onSuccess(){
                        if(generation!=id)return;
                        if(stop){
                            getPreferences(0).edit().remove("requested").apply();
                            finishTest("Richiesta di disconnessione accettata.");return;
                        }
                        getPreferences(0).edit().putString("requested",name).apply();
                        show("Richiesta accettata. Attendo il collegamento…");
                        poll(id,name);
                    }
                };
                try {
                    if(join)service.connect(channel,config,action);
                    else service.removeGroup(channel,action);
                } catch(RuntimeException e){finishTest("Operazione non consentita.");}
            });
        }catch(Exception e){finishTest("Controlla servizio, autorizzazioni e dati di prova.");}
        finally{if(join)credentials.delete();}
    }
    private boolean matches(WifiP2pGroup group,String name){
        return name!=null && !group.isGroupOwner() && name.equals(group.getNetworkName());
    }
    private void connected(WifiP2pGroup group){
        finishTest("Gruppo connesso come client · "+group.getFrequency()+" MHz");
    }
    private void poll(int id,String name){
        handler.postDelayed(()->{
            if(id!=generation)return;
            try{
                service.requestGroupInfo(channel,group->{
                    if(id!=generation)return;
                    if(group==null)poll(id,name);
                    else if(matches(group,name))connected(group);
                    else finishTest("Gruppo diverso. Nessuna modifica.");
                });
            }catch(RuntimeException e){finishTest("Stato non disponibile.");}
        },800);
    }
    @Override protected void onDestroy(){
        generation++;
        handler.removeCallbacksAndMessages(null);
        if(channel!=null)channel.close();
        super.onDestroy();
    }
}
