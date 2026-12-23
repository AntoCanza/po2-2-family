#requires -Version 7.4
# No game, Bluetooth device or Windows keyboard is accessed by this test.
$ErrorActionPreference='Stop'
$source=Get-Content -LiteralPath (Join-Path $PSScriptRoot '../TestoGioco.cs') -Raw
$fixture=@'
namespace Esilio {
    public static class TestoProva {
        static int checks;
        static void Expect(int expected,int actual) {
            if(expected!=actual)throw new Exception("Test "+(checks+1)+" failed: "+actual);
            checks++;
        }
        static byte[] Frame(byte op,string line="") {
            byte[] data=Encoding.UTF8.GetBytes(line);
            byte[] frame=new byte[data.Length+6];
            frame[0]=69;frame[1]=83;frame[2]=1;frame[3]=op;
            frame[4]=(byte)(data.Length>>8);frame[5]=(byte)data.Length;
            data.CopyTo(frame,6);return frame;
        }
        public static int Run() {
            checks=0;
            long now=0;
            int calls=0;
            string received="";
            byte result=0;
            var input=new TestoGioco((op,s)=>{calls++;received=s;return result;},()=>now);
            byte Send(byte[] packet,ulong peer=1) {
                using var stream=new MemoryStream(packet);
                return input.Handle(stream,peer);
            }
            Expect(2,Send(Frame(0),0));
            Expect(2,Send(Frame(3)));
            Expect(2,Send(Frame(0,"x")));
            Expect(2,Send(Frame(1)));
            Expect(2,Send(Frame(1,"a\r")));
            Expect(2,Send(Frame(1,"/exit")));
            Expect(2,Send(Frame(1,new string('X',97))));
            Expect(2,Send(Frame(2,"A")));
            Expect(2,Send(Frame(7)));
            Expect(2,Send(new byte[]{69,83,1,1,0,5,65}));
            Expect(2,Send(new byte[]{69,83,1,1,0,2,192,128}));
            Expect(2,Send(new byte[]{69,83,2,1,0,1,65}));
            Expect(2,Send(new byte[]{69,83,1,1,1}));
            Expect(0,calls);
            Expect(0,Send(Frame(0)));
            Expect(0,Send(new byte[]{69,83,1,1,0,6,69,195,168,95,65,55}));
            Expect(1,received=="Eè_A7"?1:0);
            Expect(0,input.Enters);
            Expect(5,Send(Frame(1,"B"),2));
            Expect(5,Send(Frame(2),2));
            Expect(5,Send(Frame(3),2));
            Expect(2,calls);
            Expect(0,Send(Frame(2)));
            Expect(0,Send(Frame(3)));
            Expect(2,Send(Frame(3)));
            Expect(1,input.Deletes);
            Expect(1,input.Enters);
            Expect(0,Send(Frame(1,"B"),2));
            now=10001;
            Expect(0,Send(Frame(1,new string('愛',96))));
            Expect(5,Send(Frame(3),2));
            now+=90001;
            Expect(2,Send(Frame(3)));
            result=1;
            Expect(1,Send(Frame(1,"Fuori"),2));
            Expect(3,input.Writes);
            var test=new TestoGioco(true);
            Expect(4,test.Handle(new MemoryStream(Frame(1,"Solo prova")),2));
            Expect(1,test.Writes);
            Expect(0,test.Enters);
            return checks;
        }
    }
}
'@
if(!('Esilio.TestoProva' -as [type])){Add-Type -TypeDefinition ($source+"`n"+$fixture)}
"Verifiche della scrittura superate $([Esilio.TestoProva]::Run())"
