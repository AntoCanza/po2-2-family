package it.po2family.pad;

import android.graphics.*;
import android.view.*;
import java.util.Locale;
import static it.po2family.pad.TouchState.*;
import static it.po2family.pad.PadLayout.*;

/** All artwork and touch targets share the same 1340 × 800 coordinate space. */
final class Arena extends View {
    private static final int SETTINGS=90, LINK=91, SWITCH=92, WRITE_TEXT=93;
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
    private static final int GREEN=0xff99e882,RED=0xffff7667,BLUE=0xff78b8ff,YELLOW=0xffffdc64;
    private static final Typeface BOLD=Typeface.create("sans-serif",Typeface.BOLD);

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
            :nav?"Esilio. Tasti. Scrivi in alto al centro. L2, L1, R1, R2. Croce a sinistra. A, B, X, Y a destra. Premi L o R sotto le levette."
                :"Esilio. Gioca. Tocca Tasti per il gamepad completo. Tocca Giocatore per le impostazioni.");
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
    private void glyph(String s,float x,float y,float size,int color){
        p.setColor(color);p.setStyle(Paint.Style.FILL);p.setTypeface(BOLD);
        p.setTextAlign(Paint.Align.CENTER);p.setTextSize(size);
        c.drawText(s,x,y-(p.descent()+p.ascent())/2,p);
    }
    private void disc(float x,float y,float r,int fill,int stroke){
        p.setStyle(Paint.Style.FILL);p.setColor(fill);c.drawCircle(x,y,r,p);
        p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(2.5f);p.setColor(stroke);
        c.drawCircle(x,y,r,p);p.setStyle(Paint.Style.FILL);
    }
    private void face(String s,float x,float y,float r,int color,boolean down){
        disc(x,y,r,down?color:0xff121923,down?INK:color);
        if(r>35)disc(x,y,r-7,down?color:0xff19232d,0x405e7991);
        glyph(s,x,y,r*1.12f,down?0xff11151b:color);
    }
    private void tag(String s,float x,float y,int accent){
        float w=s.length()>1?68:49;
        box(x-w/2,y-22,w,44,0xff11171f,accent,12);
        glyph(s,x,y,27,accent);
    }
    private void trigger(Zone q){
        boolean pressed=state.held(q.key);
        int color=(q.key==ALT||q.key==RT)?GOLD:INK;
        box(q.x,q.y,q.w,q.h,pressed?0xff384a49:0xff202936,pressed?MINT:0xff766849,19);
        if(q.h>100) {
            box(q.x+9,q.y+9,q.w-18,q.h-18,0xff19212d,0xff414345,13);
            p.setColor(pressed?MINT:color);
            c.drawRoundRect(q.x+q.w/2f-31,q.y+17,q.x+q.w/2f+31,q.y+21,2,2,p);
        }
        glyph(q.text,q.x+q.w/2f,q.y+q.h/2f,q.h>100?49:33,pressed?MINT:color);
    }
    private void stick(Zone q){
        float x=q.x+q.w/2f,y=q.y+q.h/2f;
        box(q.x,q.y,q.w,q.h,0xff141e28,0xff455769,22);
        disc(x,y,91,0xff0f1822,0xff496578);
        disc(x,y,64,0xff263949,0xff84bbcf);
        glyph(q.text,x,y,51,ICE);
        label("▲",x,y-116,20,ICE,50,false);
        label("▼",x,y+132,20,ICE,50,false);
    }
    private void direction(Zone q){
        float x=q.x+62,y=q.y+62;
        box(q.x,q.y,q.w,q.h,0xff202c39,0xff5d7788,20);
        c.save();c.translate(x,y);
        c.rotate(switch(q.key){case RIGHT->90;case DOWN->180;case LEFT->270;default->0;});
        p.setColor(ICE);p.setStrokeWidth(9);p.setStrokeCap(Paint.Cap.ROUND);
        c.drawLine(0,30,0,-29,p);c.drawLine(-26,-3,0,-29,p);c.drawLine(26,-3,0,-29,p);
        p.setStrokeCap(Paint.Cap.BUTT);c.restore();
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
        } else if(nav) {
            p.setColor(0xff171c24);
            c.drawRect(334,5,908,85,p);
            box(479,10,278,70,0xff293744,0xff92b8c5,15);
            box(517,30,49,32,0xff15222d,ICE,5);
            p.setColor(ICE);
            for(int j=0;j<2;j++)for(int i=0;i<5;i++)
                c.drawRect(523+8*i,36+7*j,527+8*i,40+7*j,p);
            c.drawRect(529,52,554,56,p);
            label("Scrivi",646,55,29,INK,150,false);
        } else if(!online) {
            box(336,6,565,78,0xff111d27,0xffc7a670,12);
            label(owner.status(),614,40,25,GOLD,490,false);
            label(owner.host.isEmpty()?"Configura il collegamento":"Tocca per collegare",614,68,17,INK,490,false);
        } else if(owner.voiceUnavailable()) {
            box(336,6,571,78,0xff111d27,0xffc7a670,12);
            label(owner.voiceStatus(),618,53,21,GOLD,239,false);
        }
        if(!nav && !local && online) {
            if(!owner.voiceUnavailable()) {
                p.setStyle(Paint.Style.FILL);p.setColor(0xff171c24);
                c.drawRect(334,5,908,85,p);
                label("ESILIO",618,56,31,GOLD,242,true);
            }
            for(Zone q:EXTRA)trigger(q);
        }
        box(916,15,120,61,nav?0xff285346:0xff202c38,nav?MINT:0xff6d7575,13);
        label(nav?"Gioca":"Tasti",976,54,23,nav?MINT:ICE,105,false);
        label("Zaino",1107,54,24,state.held(BACK)?MINT:INK,112,false);
        label("Menu",1255,54,24,state.held(MENU)?MINT:INK,112,false);
    }
    private void combat(){
        boolean alt=state.held(ALT);
        String attack=alt?"R1 · II":owner.attack.toUpperCase(Locale.ITALIAN);
        tag("L",307,166,ICE);
        tag("→",76,164,ICE);
        tag("←",84,659,INK);
        tag("L2",85,400,GOLD);
        face("B",1008,677,27,RED,state.held(DODGE));
        face("A",670,666,25,GREEN,state.held(INTERACT));
        label("MUOVI",452,502,39,INK,343,true);
        label("Trascina da dove tocchi",452,546,23,ICE,348,false);
        if(owner.autoAim) {
            tag("R1",745,166,GOLD);
            label(attack,888,502,39,INK,342,true);
            label("Mira automatica",888,546,23,GOLD,348,false);
        } else {
            p.setColor(0xff171b21);p.setStyle(Paint.Style.FILL);c.drawRect(692,123,1084,591,p);
            stick(TARGET);
            box(696,426,384,159,0xff3b291a,0xffd49f5e,17);
            tag("R1",744,502,GOLD);
            label(attack,926,512,34,INK,266,true);
            label("Mira manuale",888,548,22,GOLD,350,false);
        }
        face("Y",1143,301,25,YELLOW,state.held(FROST));
        face("X",1143,542,25,BLUE,state.held(BOLT));
        label(alt?"Barra II":owner.frost,1231,311,28,INK,111,false);
        label(alt?"Barra II":owner.fire,1231,552,28,INK,111,false);
        for(Zone q:COMBAT) highlight(q);
        if(owner.autoAim)highlight(MAIN);
        else {highlight(TARGET);highlight(STRIKE);}
    }
    private void navigation(){
        p.setStyle(Paint.Style.FILL);
        p.setColor(0xff101720);c.drawRect(0,104,1340,800,p);
        disc(222,513,153,0xff151f2a,0xff303d49);
        disc(1118,513,153,0xff171e27,0xff544b3c);
        disc(222,513,35,0xff24303c,0xff415264);
        disc(1118,513,13,0xff574532,0xff8c7654);
        for(Zone q:NAV) {
            switch(q.key) {
                case MOVE,AIM -> stick(q);
                case ALT,RT,LB,RB -> trigger(q);
                case UP,DOWN,LEFT,RIGHT -> direction(q);
                case INTERACT,DODGE,BOLT,FROST -> {
                    int color=switch(q.key){case INTERACT->GREEN;case DODGE->RED;case BOLT->BLUE;default->YELLOW;};
                    face(q.text,q.x+62,q.y+62,60,color,state.held(q.key));
                    continue;
                }
                default -> {
                    box(q.x,q.y,q.w,q.h,0xff1b2834,0xff577081,19);
                    label("▼",q.x+q.w/2f,q.y+41,21,ICE,q.w-30,false);
                    label(q.text,q.x+q.w/2f,q.y+90,32,INK,q.w-30,false);
                }
            }
            highlight(q);
        }
        label("Trascina su L o R per muovere la levetta",670,765,23,ICE,740,false);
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
            if(nav)return x>=479 && x<757 && y>=10 && y<80 ? WRITE_TEXT : NONE;
            if(!owner.radio.online())return LINK;
            return pick(EXTRA,x,y);
        }
        if(nav)return pick(NAV,x,y);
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
            case ALT -> "Elle due"; case RT -> "Erre due"; case LB -> "Elle uno"; case RB -> "Erre uno";
            case LS -> "Premi elle"; case RS -> "Premi erre"; case BACK -> "Zaino"; case MENU -> "Menù";
            case INTERACT -> "A"; case DODGE -> "Bi"; case BOLT -> "Ics"; case FROST -> "Ipsilon";
            default -> "";
        };
        boolean alt=state.held(ALT);
        return switch(k){
            case MOVE -> "Muovi"; case AIM -> "Mira"; case DODGE -> "Schiva";
            case LIFE -> "Vita"; case MANA -> "Mana"; case ALT -> "Elle due";
            case LB -> "Elle uno"; case RT -> "Erre due";
            case INTERACT -> "Interagisci"; case BACK -> "Zaino"; case MENU -> "Menù";
            case ATTACK -> alt?"Erre uno, barra due":owner.attack;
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
                        case WRITE_TEXT:owner.writeText();break;
                        case SWITCH:nav=!nav;describe();owner.note(NONE,nav?"Tasti":"Gioca");break;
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
