package it.po2family.pad;

import android.content.Context;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;
import android.speech.tts.Voice;
import java.util.Comparator;
import java.util.Set;

/** Italian touch feedback. Never request a language download or a network voice. */
final class SpokenGuide {
    private final Context app;
    private final Runnable changed;
    private final Handler main=new Handler(Looper.getMainLooper());
    private final Bundle params=new Bundle();
    private TextToSpeech engine;
    private int generation, serial;
    private boolean triedAlternate, ready, failed;
    private String latest;

    SpokenGuide(Context context,Runnable changed) {
        app=context.getApplicationContext();
        this.changed=changed;
        params.putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME,0.55f);
    }

    void start(){open(null);}
    boolean failed(){return failed;}
    boolean ready(){return ready;}

    private void open(String name) {
        int token=++generation;
        try {
            // Some engines can report a failed initialization before the constructor returns.
            engine=new TextToSpeech(app,result->main.post(()->initialized(token,result)),name);
            main.postDelayed(()->{if(token==generation && !ready) retry();},5000);
        } catch(RuntimeException e) {retry();}
    }

    private static boolean installed(Voice voice){
        if(voice==null || voice.getLocale()==null || voice.isNetworkConnectionRequired())return false;
        String language=voice.getLocale().getLanguage();
        Set<String> features=voice.getFeatures();
        return ("it".equals(language)||"ita".equals(language)) && features!=null
            && !features.contains(TextToSpeech.Engine.KEY_FEATURE_NOT_INSTALLED);
    }

    private void initialized(int token,int status) {
        if(token!=generation)return;
        try {
            if(status==TextToSpeech.SUCCESS) {
                Set<Voice> voices=engine.getVoices();
                Voice voice=voices==null?null:voices.stream().filter(SpokenGuide::installed)
                    .min(Comparator.comparingInt(Voice::getLatency).thenComparing(Voice::getName))
                    .orElse(null);
                if(voice!=null && engine.setVoice(voice)==TextToSpeech.SUCCESS && installed(engine.getVoice())) {
                    engine.setSpeechRate(1.15f);
                    engine.setOnUtteranceProgressListener(new UtteranceProgressListener(){
                        public void onStart(String id){}
                        public void onDone(String id){}
                        @SuppressWarnings("deprecation") public void onError(String id){
                            main.post(()->{if(token==generation && id!=null && id.equals(latest))retry();});
                        }
                    });
                    ready=true;
                    changed.run();
                    return;
                }
            }
        } catch(RuntimeException ignored){}
        retry();
    }

    private void retry() {
        // On the two tablets a second installed engine may already have the Italian data.
        String alternative=null;
        if(!triedAlternate && engine!=null) {
            try {
                String preferred=engine.getDefaultEngine();
                for(TextToSpeech.EngineInfo info:engine.getEngines()) {
                    if(("com.google.android.tts".equals(info.name)||"com.samsung.SMT".equals(info.name))
                            && !info.name.equals(preferred)) {
                        alternative=info.name;
                        break;
                    }
                }
            } catch(RuntimeException ignored){}
        }
        close();
        triedAlternate=true;
        if(alternative!=null)open(alternative);
        else failed=true;
        changed.run();
    }

    boolean say(String text) {
        if(!ready || text.isEmpty())return false;
        latest=Integer.toString(++serial);
        try {
            if(engine.speak(text,TextToSpeech.QUEUE_FLUSH,params,latest)==TextToSpeech.SUCCESS)return true;
        } catch(RuntimeException ignored){}
        retry();
        return false;
    }

    void stop() {
        latest=null;
        if(engine!=null)try {engine.stop();}catch(RuntimeException ignored){}
    }

    void close() {
        generation++;
        ready=false;
        main.removeCallbacksAndMessages(null);
        stop();
        if(engine!=null)try {engine.shutdown();}catch(RuntimeException ignored){}
        engine=null;
    }
}
