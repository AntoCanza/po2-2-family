package it.po2family.pad;

import android.annotation.SuppressLint;
import android.app.Dialog;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothSocket;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.os.Handler;
import android.os.Looper;
import android.text.InputType;
import android.view.*;
import android.view.inputmethod.EditorInfo;
import android.view.inputmethod.InputMethodManager;
import android.widget.*;
import java.io.IOException;
import static it.po2family.pad.GameText.*;

/** Compose locally. The IME's Done key and closing the panel never send anything. */
final class Writing {
    private final MainActivity owner;
    private final Dialog dialog;
    private final EditText draft;
    private final TextView message;
    private final Button write,erase,enter;
    private final Handler ui=new Handler(Looper.getMainLooper());
    private Transfer current;
    private boolean sent;
    private final Runnable timeout=()->{
        Transfer task=current;
        if(task!=null){
            task.cancel();
            finish(task,task.attempted ? UNKNOWN : OFFLINE);
        }
    };

    Writing(MainActivity activity) {
        owner=activity;
        dialog=new Dialog(owner,android.R.style.Theme_Material_Dialog_NoActionBar);
        dialog.setCanceledOnTouchOutside(false);
        Window window=dialog.getWindow();
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE);
        window.setGravity(Gravity.TOP|Gravity.CENTER_HORIZONTAL);
        window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE
            | WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE);
        ScrollView scroll=new ScrollView(owner);
        LinearLayout form=new LinearLayout(owner);
        form.setOrientation(LinearLayout.VERTICAL);
        form.setBackgroundColor(0xff141e28);
        form.setPadding(dp(16),dp(8),dp(16),dp(10));
        scroll.addView(form);

        LinearLayout top=row(form);
        TextView title=new TextView(owner);
        title.setText("Scrivi   ·   Giocatore "+owner.seat);
        title.setTextColor(0xffeed49f);title.setTextSize(19);
        top.addView(title,new LinearLayout.LayoutParams(0,-2,1));
        Button close=button(top,"Chiudi",false,0);
        close.setOnClickListener(v->dialog.dismiss());
        message=new TextView(owner);
        message.setTextSize(15);message.setTextColor(0xff9fdef3);
        message.setAccessibilityLiveRegion(View.ACCESSIBILITY_LIVE_REGION_POLITE);
        form.addView(message);
        draft=new EditText(owner);
        draft.setHint("Nome o testo breve · nessuna password");
        draft.setSingleLine(true);draft.setTextSize(20);
        draft.setInputType(InputType.TYPE_CLASS_TEXT|InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
        draft.setImeOptions(EditorInfo.IME_FLAG_NO_PERSONALIZED_LEARNING|EditorInfo.IME_FLAG_NO_EXTRACT_UI
            |EditorInfo.IME_FLAG_NO_FULLSCREEN|EditorInfo.IME_ACTION_DONE);
        draft.setImportantForAutofill(View.IMPORTANT_FOR_AUTOFILL_NO_EXCLUDE_DESCENDANTS);
        draft.setSaveEnabled(false);
        draft.setOnEditorActionListener((v,action,event)->{
            owner.getSystemService(InputMethodManager.class).hideSoftInputFromWindow(v.getWindowToken(),0);
            return true;
        });
        form.addView(draft,new LinearLayout.LayoutParams(-1,dp(52)));
        LinearLayout actions=row(form);
        erase=button(actions,"Cancella 1 sulla TV",false,1);
        enter=button(actions,"Tieni per Invio",false,1);
        write=button(actions,"Inserisci sulla TV",true,1.15f);
        write.setOnClickListener(v->{
            String s=draft.getText().toString();
            if(!valid(s)) {
                message.setText("Usa da 1 a 96 lettere, numeri, spazi o segni  _ - . , ’ ? !");
                return;
            }
            start(WRITE,s);
        });
        erase.setOnClickListener(v->start(BACKSPACE,""));
        enter.setOnClickListener(v->message.setText("Controlla il testo sulla TV. Tieni premuto solo per confermare."));
        enter.setOnLongClickListener(v->{
            if(draft.length()!=0)message.setText("Inserisci o cancella prima la bozza sul tablet.");
            else start(ENTER,"");
            return true;
        });
        dialog.setContentView(scroll);
        dialog.setOnDismissListener(d->{
            cancel();
            draft.getText().clear();
            owner.fullscreen();
        });
    }

    private int dp(int n){return Math.round(n*owner.getResources().getDisplayMetrics().density);}
    private LinearLayout row(LinearLayout form) {
        LinearLayout box=new LinearLayout(owner);
        box.setGravity(Gravity.CENTER_VERTICAL);
        form.addView(box,new LinearLayout.LayoutParams(-1,-2));
        return box;
    }
    private Button button(LinearLayout row,String label,boolean primary,float weight){
        Button b=new Button(owner);
        b.setAllCaps(false);b.setTextSize(15);b.setText(label);
        b.setTextColor(primary?0xff21190b:Color.WHITE);
        b.setBackgroundTintList(ColorStateList.valueOf(primary?0xffeed49f:0xff304759));
        b.setPadding(dp(6),0,dp(6),0);
        row.addView(b,new LinearLayout.LayoutParams(weight==0?-2:0,dp(52),weight));
        return b;
    }
    void show(){
        dialog.show();
        int width=owner.getResources().getDisplayMetrics().widthPixels;
        dialog.getWindow().setLayout(Math.min(width,dp(800)),WindowManager.LayoutParams.WRAP_CONTENT);
        draft.requestFocus();
        draft.post(()->{if(dialog.isShowing())owner.getSystemService(InputMethodManager.class)
            .showSoftInput(draft,InputMethodManager.SHOW_IMPLICIT);});
        start(CHECK,"");
    }
    boolean visible(){return dialog.isShowing();}
    void dismiss(){cancel();dialog.dismiss();}
    private void cancel(){
        ui.removeCallbacks(timeout);
        if(current!=null)current.cancel();
        current=null;
    }
    private void enabled(Button b,boolean on){b.setEnabled(on);b.setAlpha(on?1f:.47f);}
    private void buttons(boolean ready){
        enabled(write,ready);enabled(erase,ready);enabled(enter,ready && sent);
    }
    private void start(int action,String line) {
        if(current!=null || !visible())return;
        BluetoothDevice target=owner.radio.textHost();
        if(target==null){
            buttons(false);message.setText("Collega il controller al PC e riapri Scrivi.");
            return;
        }
        buttons(false);
        if(action!=CHECK)draft.setEnabled(false);
        message.setText(action==CHECK?"Controllo il collegamento al PC…":"Attendo il PC…");
        current=new Transfer(target,action,request(action,line));
        ui.postDelayed(timeout,6500);
        current.start();
    }
    private void finish(Transfer transfer,int result) {
        if(current!=transfer || !visible())return;
        ui.removeCallbacks(timeout);
        current=null;
        draft.setEnabled(true);
        boolean test=result==TEST, ok=test || result==OK;
        if(ok && transfer.action==WRITE) {
            draft.getText().clear();
            sent=true;
        }
        if(ok && transfer.action==ENTER){dialog.dismiss();return;}
        if(!ok)sent=false;
        buttons(owner.radio.online());
        String text=switch(result) {
            case OK -> transfer.action==CHECK?"Premi A nel campo sulla TV. Scrivete a turno."
                :"Controlla il testo sulla TV prima di confermare.";
            case TEST -> transfer.action==CHECK?"Modalità prova. Il testo resta fuori dal gioco."
                :"Prova riuscita. Il PC ha ricevuto il comando senza scrivere.";
            case NO_FOCUS -> "Porta PoE 2 in primo piano e seleziona il campo con A.";
            case REFUSED -> "Testo rifiutato dal PC. Verifica i caratteri.";
            case PARTIAL,UNKNOWN -> "Conferma mancante. Controlla la TV prima di riprovare.";
            case BUSY -> "Sta scrivendo l’altro giocatore. Aspetta qualche secondo.";
            default -> "Avvia Scrivi.ps1 sul PC e riprova.";
        };
        message.setText(text);
    }

    // Separate from the gamepad queue. Cancel a blocked connect/read by closing its socket.
    private final class Transfer extends Thread {
        final BluetoothDevice target;
        final int action;
        private final byte[] frame;
        private volatile BluetoothSocket socket;
        private volatile boolean cancelled,attempted;
        Transfer(BluetoothDevice pc,int kind,byte[] bytes){
            super("EsilioText");
            target=pc;action=kind;frame=bytes;
        }
        void cancel(){
            cancelled=true;
            BluetoothSocket s=socket;
            if(s!=null)try{s.close();}catch(IOException ignored){}
        }
        @Override @SuppressLint("MissingPermission") public void run(){
            int reply=OFFLINE;
            try(BluetoothSocket s=target.createRfcommSocketToServiceRecord(SERVICE)) {
                socket=s;
                if(cancelled)return;
                s.connect();
                if(!cancelled && owner.radio.textHost()==target){
                    attempted=action!=CHECK;
                    s.getOutputStream().write(frame);
                    s.getOutputStream().flush();
                    int response=s.getInputStream().read();
                    reply=response<0 ? (attempted?UNKNOWN:OFFLINE) : response;
                }
            } catch(IOException | RuntimeException error){reply=attempted?UNKNOWN:OFFLINE;}
            finally {java.util.Arrays.fill(frame,(byte)0);}
            int result=reply;
            ui.post(()->finish(this,result));
        }
    }
}
