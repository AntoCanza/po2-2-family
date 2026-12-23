package it.po2family.pad;

import static it.po2family.pad.GameText.*;
import java.util.Arrays;

public final class GameTextTest {
    static void denied(int type,String line) {
        try {request(type,line);throw new AssertionError("Unexpected edit");}
        catch(IllegalArgumentException expected) {}
    }
    public static void main(String[] args) {
        byte[] expected={'E','S',1,1,0,6,'E',(byte)0xc3,(byte)0xa8,'_','A','7'};
        if(!Arrays.equals(expected,request(WRITE,"Eè_A7")))throw new AssertionError("UTF-8");
        for(int op:new int[]{CHECK,BACKSPACE,ENTER}) {
            if(!Arrays.equals(new byte[]{'E','S',1,(byte)op,0,0},request(op,"")))
                throw new AssertionError("Invalid control packet");
            denied(op,"a");
        }
        byte[] full=request(WRITE,"愛".repeat(96));
        if(full.length!=294 || full[4]!=1 || full[5]!=32)throw new AssertionError("Length");
        for(String s:new String[]{"","/exit","x\ny","x\t","\r","\u0000","🛑","\u200e","a".repeat(97)})
            denied(WRITE,s);
        denied(7,"");denied(-1,"");
        System.out.println("GameTextTest passed");
    }
}
