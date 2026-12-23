using System;
using System.IO;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;

namespace Esilio {
    public sealed class TestoGioco {
        const byte Check=0, Write=1, Backspace=2, Enter=3;
        const byte Ok=0, NoFocus=1, Refused=2, Partial=3, Test=4, Busy=5;
        readonly Func<byte,string,byte> deliver;
        readonly Func<long> time;
        static readonly UTF8Encoding utf8=new UTF8Encoding(false,true);
        ulong writer;
        long lastEdit;
        bool inserted;
        public int Checks {get; private set;}
        public int Writes {get; private set;}
        public int Deletes {get; private set;}
        public int Enters {get; private set;}

        public TestoGioco(bool test) : this(test ? (op,text)=>Test : Deliver, ()=>Environment.TickCount64) {}
        internal TestoGioco(Func<byte,string,byte> output,Func<long> clock) {
            deliver=output;
            time=clock;
        }

        // ES, version, operation, two-byte big-endian size, strict UTF-8. One edit per connection.
        public byte Handle(Stream stream,ulong peer) {
            if(peer==0 || stream.ReadByte()!='E' || stream.ReadByte()!='S' || stream.ReadByte()!=1)
                return Refused;
            int kind=stream.ReadByte(), hi=stream.ReadByte(), lo=stream.ReadByte();
            int size=256*hi+lo;
            if(kind<Check || kind>Enter || hi<0 || lo<0 || size>288 ||
                (kind==Write ? size==0 : size!=0))return Refused;
            byte[] data=new byte[size];
            string text;
            try{
                stream.ReadExactly(data);
                text=utf8.GetString(data);
            }catch(EndOfStreamException){return Refused;}
            catch(DecoderFallbackException){return Refused;}
            finally{Array.Clear(data);}
            if(text.Length>96)return Refused;
            foreach(char c in text)if(!char.IsLetterOrDigit(c) && !" _-.,'’?!".Contains(c))return Refused;

            long now=time();
            if(writer!=peer && writer!=0 && now-lastEdit<10000)return Busy;
            if(kind==Enter && (!inserted || writer!=peer || now-lastEdit>=90000))return Refused;
            byte result=deliver((byte)kind,text);
            if(result!=Ok && result!=Test)return result;
            if(kind==Check){ Checks++;return result; }
            if(writer!=peer)inserted=false;
            writer=peer;
            lastEdit=now;
            if(kind==Write){Writes++;inserted=true;}
            else if(kind==Backspace){Deletes++;}
            else {Enters++;writer=0;inserted=false;}
            return result;
        }

        [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
        [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr window,out int pid);
        [DllImport("user32.dll",ExactSpelling=true)]
        static extern bool PostMessageW(IntPtr window,uint message,nuint code,nint flags);
        const uint WM_CHAR=0x102, WM_KEYDOWN=0x100, WM_KEYUP=0x101;

        static bool Active(IntPtr window,int pid) {
            return window!=IntPtr.Zero && window==GetForegroundWindow() &&
                GetWindowThreadProcessId(window,out var owner)!=0 && owner==pid;
        }

        // Never focus a window or use the system clipboard. Only address PoE 2's own
        // foreground window. Windows cannot tell us whether a game text field is open.
        static byte Deliver(byte kind,string text) {
            IntPtr target=GetForegroundWindow();
            if(target==IntPtr.Zero || GetWindowThreadProcessId(target,out int pid)==0)return NoFocus;
            try{
                using var process=Process.GetProcessById(pid);
                if(process.ProcessName is not ("PathOfExile" or "PathOfExileSteam" or "PathOfExile_x64" or "PathOfExile_x64Steam")
                    || process.MainWindowHandle!=target || process.MainWindowTitle!="Path of Exile 2")
                    return NoFocus;
            }catch(ArgumentException){return NoFocus;}
            catch(InvalidOperationException){return NoFocus;}
            catch(System.ComponentModel.Win32Exception){return NoFocus;}
            if(!Active(target,pid))return NoFocus;
            if(kind==Check)return Ok;
            if(kind==Write){
                foreach(char c in text) {
                    if(!Active(target,pid) || !PostMessageW(target,WM_CHAR,c,1))return Partial;
                }
                return Ok;
            }
            if(kind!=Enter && kind!=Backspace)return Refused;
            nuint vk=kind==Enter?13u:8u;
            int keyParams=((kind==Enter?0x1C:0x0E)<<16)|1;
            if(!PostMessageW(target,WM_KEYDOWN,vk,keyParams))return Partial;
            return PostMessageW(target,WM_KEYUP,vk,keyParams|unchecked((int)0xC0000000))?Ok:Partial;
        }
    }
}
