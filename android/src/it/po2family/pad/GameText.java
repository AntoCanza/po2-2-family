package it.po2family.pad;

import java.nio.charset.StandardCharsets;
import java.util.UUID;

/** A single explicit edit, never a sequence of gamepad inputs. */
final class GameText {
    static final UUID SERVICE = UUID.fromString("867871e6-798c-4c8d-b8ea-d8710728a931");
    static final int CHECK=0, WRITE=1, BACKSPACE=2, ENTER=3, LIMIT=96;
    static final int OK=0, NO_FOCUS=1, REFUSED=2, PARTIAL=3, TEST=4, BUSY=5;
    static final int OFFLINE=-1, UNKNOWN=-2;

    static boolean valid(String line) {
        if(line.isEmpty() || line.length()>LIMIT) return false;
        for(int i=0;i<line.length();i++) {
            char c=line.charAt(i);
            if(!(Character.isLetterOrDigit(c) || " _-.,'’?!".indexOf(c)>=0))return false;
        }
        return true;
    }

    static byte[] request(int action,String line) {
        if(action<CHECK || action>ENTER || (action==WRITE ? !valid(line) : !line.isEmpty()))
            throw new IllegalArgumentException("Invalid edit");
        byte[] bytes=line.getBytes(StandardCharsets.UTF_8);
        byte[] frame=new byte[6+bytes.length];
        frame[0]='E';frame[1]='S';frame[2]=1;frame[3]=(byte)action;
        frame[4]=(byte)(bytes.length>>8);frame[5]=(byte)bytes.length;
        System.arraycopy(bytes,0,frame,6,bytes.length);
        return frame;
    }
}
