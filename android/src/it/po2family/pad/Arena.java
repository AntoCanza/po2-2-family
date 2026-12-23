package it.po2family.pad;

import android.graphics.*;
import android.view.*;
import java.util.Locale;
import static it.po2family.pad.TouchState.*;

/** All artwork and touch targets share the same 1340 × 800 coordinate space. */
final class Arena extends View {
    private static final int SETTINGS=90, LINK=91, SWITCH=92;
    private static final int GOLD=0xffeed49f, INK=0xfff9edda, ICE=0xff91d6eb, MINT=0xff84e0c5;
    private static final Typeface SANS=Typeface.create("sans-serif-medium",0);
    private static final Typeface SERIF=Typeface.create("serif",0);
    private final MainActivity owner;
    private final TouchState.Output output;
    private final Bitmap art;
    private final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);
    final TouchState state=new TouchState();
    private float scale=1, marginX,marginY;
    private boolean nav;
    private final RectF rect=new RectF();
    private static final class Zone {
        final int key,x,y,w,h;
        final String text;
        Zone(int k,int a,int b,int c,int d,String s) {key=k;x=a;y=b;w=c;h=d;text=s;}
        boolean has(float a,float b){return a>=x && a<x+w && b>=y && b<y+h;}
    }
    private static Zone z(int k,int x,int y,int w,int h,String s){return new Zone(k,x,y,w,h,s);}
    private static final Zone[] COMBAT={
        z(MANA,38,127,200,217,"Mana"), z(ALT,38,368,200,217,"Barra II"),
        z(MOVE,260,127,384,458,"Muovi"), z(FROST,1102,127,200,217,"Y"),
        z(BOLT,1102,368,200,217,"X"),z(LIFE,38,616,515,148,"Vita"),
        z(INTERACT,577,616,186,148,"Interagisci"),z(DODGE,787,616,515,148,"Schiva")
    };
    private static final Zone MAIN=z(ATTACK,696,127,384,458,"RB");
    private static final Zone TARGET=z(AIM,696,127,384,281,"Mira");
    private static final Zone STRIKE=z(ATTACK,696,426,384,159,"RB");
    private static final Zone[] NAV={
        z(ALT,40,132,180,118,"LT"),z(LB,236,132,180,118,"LB"),
        z(RB,924,132,180,118,"RB"),z(RT,1120,132,180,118,"RT"),
        z(MOVE,437,132,223,297,"Levetta S"),z(AIM,680,132,223,297,"Levetta D"),
        z(UP,171,285,114,114,"↑"),z(LEFT,41,415,114,114,"←"),
        z(DOWN,171,546,114,114,"↓"),z(RIGHT,301,415,114,114,"→"),
        z(LS,437,448,223,102,"LS"),z(RS,680,448,223,102,"RS"),
        z(FROST,1055,285,114,114,"Y"),z(BOLT,925,415,114,114,"X"),
        z(DODGE,1185,415,114,114,"B"),z(INTERACT,1055,546,114,114,"A"),
        z(BACK,437,570,223,90,"View"),z(MENU,680,570,223,90,"Menu")
    };

    Arena(MainActivity a) {
        super(a);
        owner=a;
        output=a.radio::send;
        art=BitmapFactory.decodeResource(getResources(),R.drawable.arena);
        setFocusable(true);
        setClickable(true);
        describe();
    }

    void describe() {
        setContentDescription(state.practicing()
            ?"Esilio. Prova al tatto. "+owner.voiceStatus()+". Nessun comando al PC."
            :"Esilio. Tocca Giocatore per impostare il controller.");
        invalidate();
    }

    void practice(boolean enabled) {
        state.setPractice(enabled,output);
        nav=false;
        describe();
    }

    @Override protected void onSizeChanged(int w,int h,int ow,int oh) {
        release();
        scale=Math.min(w/1340f,h/800f);
        marginX=(w-1340*scale)/2; marginY=(h-800*scale)/2;
        owner.placeExit(scale,marginX,marginY);
    }
    private void label(String s,float x,float baseline,float size,int color,float max,boolean serif) {
        p.setColor(color);p.setStyle(Paint.Style.FILL);p.setTypeface(serif?SERIF:SANS);
        p.setTextAlign(Paint.Align.CENTER);p.setTextSize(size);
        float width=p.measureText(s);
        if(width>max)p.setTextSize(size*max/width);
        c.drawText(s,x,baseline,p);
    }
    private Canvas c;
    private void box(float x,float y,float w,float h,int bg,int stroke,float r) {
        rect.set(x,y,x+w,y+h);
        p.setStyle(Paint.Style.FILL);p.setColor(bg);c.drawRoundRect(rect,r,r,p);
        p.setColor(stroke);p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(2);c.drawRoundRect(rect,r,r,p);
        p.setStyle(Paint.Style.FILL);
    }
    private void card(Zone q,int accent) {
        box(q.x,q.y,q.w,q.h,0xff1a2330,0xff59574f,18);
        if(q.key==MOVE||q.key==AIM){
            int x=q.x+q.w/2,y=q.y+118;
            p.setStyle(Paint.Style.STROKE);p.setColor(accent);p.setStrokeWidth(2);c.drawCircle(x,y,77,p);
            p.setColor(0xff3d5060);p.setStyle(Paint.Style.FILL);c.drawCircle(x,y,43,p);
        }
        label(q.text,q.x+q.w/2f,q.y+((q.key==MOVE||q.key==AIM)?250:q.h/2+12),
            q.text.length()==1?44:32,accent,q.w-20,false);
    }

    private void header(){
        boolean online=owner.radio.online();
        int col=online?MINT:0xffffb368;
        boolean local=state.practicing();
        label("Giocatore "+owner.seat+(local?"":"  ⚙"),220,42,25,INK,200,false);
        p.setColor(col);c.drawCircle(134,65,5,p);
        label(online?"PC collegato":local?"Scollegato":"Impostazioni",215,71,18,col,144,false);
        if(local) {
            box(336,6,565,78,0xff30271e,0xffd9ae68,12);
            label("Prova al tatto",510,39,26,GOLD,318,false);
            label(owner.voiceStatus()+"  ·  Nessun invio al PC",510,67,18,INK,324,false);
        } else if(!online) {
            box(336,6,565,78,0xff111d27,0xffc7a670,12);
            label(owner.status(),614,40,25,GOLD,490,false);
            label(owner.host.isEmpty()?"Configura il collegamento":"Tocca per collegare",614,68,17,INK,490,false);
        } else if(owner.voiceUnavailable()) {
            box(336,6,565,78,0xff111d27,0xffc7a670,12);
            label("Voce italiana non disponibile",614,40,25,GOLD,490,false);
            label(owner.voiceStatus(),614,68,18,INK,490,false);
        }
        box(916,15,120,61,nav?0xff285346:0xff202c38,nav?MINT:0xff6d7575,13);
        label(nav?"Gioca":"Tasti",976,54,23,nav?MINT:ICE,105,false);
        label("Zaino",1107,54,24,state.held(BACK)?MINT:INK,112,false);
        label("Menu",1255,54,24,state.held(MENU)?MINT:INK,112,false);
    }
    private void combat(){
        boolean alt=state.held(ALT);
        String attack=alt?"RB · II":owner.attack.toUpperCase(Locale.ITALIAN);
        label("MUOVI",452,502,39,INK,343,true);
        label("Trascina da dove tocchi",452,546,23,ICE,348,false);
        if(owner.autoAim) {
            label(attack,888,502,39,INK,342,true);
            label("Mira automatica",888,546,23,GOLD,348,false);
        } else {
            p.setColor(0xff171b21);p.setStyle(Paint.Style.FILL);c.drawRect(692,123,1084,591,p);
            card(TARGET,ICE);
            box(696,426,384,159,0xff3b291a,0xffd49f5e,17);
            label(attack,888,502,35,INK,341,true);
            label("Mira manuale",888,548,22,GOLD,350,false);
        }
        label(alt?"Y · II":owner.frost,1202,313,30,INK,170,false);
        label(alt?"X · II":owner.fire,1202,554,30,INK,170,false);
        for(Zone q:COMBAT) highlight(q);
        if(owner.autoAim)highlight(MAIN);
        else {highlight(TARGET);highlight(STRIKE);}
    }
    private void navigation(){
        p.setStyle(Paint.Style.FILL);
        p.setColor(0xff101720);c.drawRect(0,104,1340,800,p);
        for(Zone q:NAV) {
            int col=switch(q.key) {
                case INTERACT->MINT; case DODGE->0xffff9783;
                case BOLT,MOVE,AIM->ICE; case FROST->0xffffd071; default -> INK;
            };
            card(q,col); highlight(q);
        }
        label("Usa le levette nei menu radiali. Tocca Gioca per tornare al combattimento.",670,740,23,GOLD,1280,false);
    }
    private void highlight(Zone q){
        if(!state.held(q.key))return;
        box(q.x+2,q.y+2,q.w-4,q.h-4,0x405bd5d0,MINT,17);
    }
    private void pointerMarks(){
        for(int i=0;i<COUNT;i++) {
            if(state.key[i]!=MOVE && state.key[i]!=AIM) continue;
            float x=state.ox[i],y=state.oy[i];
            p.setStyle(Paint.Style.FILL);p.setColor(0xd3223440);c.drawCircle(x,y,state.radius,p);
            p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(3);p.setColor(ICE);c.drawCircle(x,y,state.radius,p);
            p.setStrokeWidth(7);c.drawLine(x,y,state.x[i],state.y[i],p);
            p.setStyle(Paint.Style.FILL);p.setColor(0xffcef0ff);c.drawCircle(state.x[i],state.y[i],27,p);
        }
    }

    @Override protected void onDraw(Canvas canvas) {
        c=canvas;
        c.drawColor(0xff090e16);
        c.save();c.translate(marginX,marginY);c.scale(scale,scale);c.clipRect(0,0,1340,800);
        p.setAlpha(255);p.setStyle(Paint.Style.FILL);
        c.drawBitmap(art,0,0,p);
        if(nav)navigation();else combat();
        header();pointerMarks();
        c.restore();c=null;
    }

    private int hit(float x,float y) {
        if(x<0||y<0||x>1340||y>800)return NONE;
        if(y<=97){
            if(state.practicing() && x<909)return NONE;
            if(x<338)return SETTINGS;
            if(x>=909 && x<1044)return SWITCH;
            if(x>=1044 && x<1181)return BACK;
            if(x>=1181)return MENU;
            if(!owner.radio.online())return LINK;
            return NONE;
        }
        if(nav) {
            for(Zone q:NAV)if(q.has(x,y))return q.key;
            return NONE;
        }
        // Fingers can land at the bezel. The gaps between keys remain inactive.
        if(y>=616) {
            if(x<=553)return LIFE;
            if(x>=787)return DODGE;
        }
        if(x<38)x=38;
        if(x>=1302)x=1301;
        for(Zone q:COMBAT)if(q.has(x,y))return q.key;
        if(owner.autoAim)return MAIN.has(x,y)?ATTACK:NONE;
        if(TARGET.has(x,y))return AIM;
        return STRIKE.has(x,y)?ATTACK:NONE;
    }
    private void emit(){
        // Right-stick input is impossible on the auto-aim combat page even after a mode change.
        state.emit(output,nav||!owner.autoAim);
        postInvalidateOnAnimation();
    }
    private String spokenName(int k){
        if(nav) return switch(k){
            case MOVE -> "Levetta sinistra"; case AIM -> "Levetta destra";
            case UP -> "Su"; case DOWN -> "Giù"; case LEFT -> "Sinistra"; case RIGHT -> "Destra";
            case ALT -> "Elle ti"; case RT -> "Erre ti"; case LB -> "Elle bi"; case RB -> "Erre bi";
            case LS -> "Elle esse"; case RS -> "Erre esse"; case BACK -> "View"; case MENU -> "Menù";
            case INTERACT -> "A"; case DODGE -> "Bi"; case BOLT -> "Ics"; case FROST -> "Ipsilon";
            default -> "";
        };
        boolean alt=state.held(ALT);
        return switch(k){
            case MOVE -> "Muovi"; case AIM -> "Mira"; case DODGE -> "Schiva";
            case LIFE -> "Vita"; case MANA -> "Mana"; case ALT -> "Barra due";
            case INTERACT -> "Interagisci"; case BACK -> "Zaino"; case MENU -> "Menù";
            case ATTACK -> alt?"Erre bi due":owner.attack;
            case BOLT -> alt?"Ics due":owner.fire; case FROST -> alt?"Ipsilon due":owner.frost;
            default -> "";
        };
    }
    void release(){state.reset();emit();}
    @Override public boolean onTouchEvent(MotionEvent e){
        int action=e.getActionMasked(),idx=e.getActionIndex();
        // DOWN/UP delimit an entire gesture, even if a device dropped a pointer event.
        if(action==MotionEvent.ACTION_CANCEL || action==MotionEvent.ACTION_UP){
            release();
            return true;
        }
        if(action==MotionEvent.ACTION_DOWN) {
            state.beginGesture();
            emit();
        } else {
            int present=0;
            for(int j=0;j<e.getPointerCount();j++) present |= 1<<e.getPointerId(j);
            if(state.retainPointers(present)) emit();
        }
        if(action==MotionEvent.ACTION_DOWN || action==MotionEvent.ACTION_POINTER_DOWN){
            float x=(e.getX(idx)-marginX)/scale,y=(e.getY(idx)-marginY)/scale;
            int k=hit(x,y);
            if(k>=SETTINGS){
                if(action==MotionEvent.ACTION_DOWN){
                    release();
                    switch(k){
                        case SETTINGS:owner.settings();break;
                        case LINK:owner.pair();break;
                        case SWITCH:nav=!nav;invalidate();owner.note(NONE,nav?"Tasti":"Gioca");break;
                    }
                }
                return true;
            }
            if(k!=NONE) {
                int id=e.getPointerId(idx);
                state.down(id,k,x,y);
                emit();
                if(id>=0 && id<COUNT && state.key[id]==k) owner.note(k,spokenName(k));
            }
        } else if(action==MotionEvent.ACTION_MOVE){
            for(int j=0;j<e.getPointerCount();j++){
                state.move(e.getPointerId(j),(e.getX(j)-marginX)/scale,(e.getY(j)-marginY)/scale);
            }
            emit();
        } else if(action==MotionEvent.ACTION_POINTER_UP){
            state.up(e.getPointerId(idx));emit();
        }
        return true;
    }
}
