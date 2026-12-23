using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Linq;
using System.Media;
using System.Runtime.InteropServices;
using System.Windows.Forms;

// Visual and acoustic reference for the TV. No screen capture and no recording.
sealed class SegnaleTV : Form {
    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();
    readonly Stopwatch clock = new Stopwatch();
    readonly Timer ticker = new Timer { Interval=15 };
    readonly Screen source;
    readonly Rectangle track;
    readonly Font label, title, time;
    readonly SoundPlayer ping;
    readonly int duration;
    readonly string stop;
    int lastBeat=-1;

    static Stream Tone() {
        const int rate=48000, samples=4800;
        var buffer=new MemoryStream();
        var writer=new BinaryWriter(buffer);
        writer.Write(0x46464952); writer.Write(36+samples*4); writer.Write(0x45564157);
        writer.Write(0x20746d66); writer.Write(16); writer.Write((short)1);
        writer.Write((short)2); writer.Write(rate); writer.Write(rate*4);
        writer.Write((short)4); writer.Write((short)16);
        writer.Write(0x61746164); writer.Write(samples*4);
        for(int i=0;i<samples;i++) {
            double envelope=Math.Sin(Math.PI*i/samples);
            short value=(short)(3000*Math.Sin(2*Math.PI*660*i/rate)*envelope*envelope);
            writer.Write(value); writer.Write(value);
        }
        writer.Flush(); buffer.Position=0; return buffer;
    }

    SegnaleTV(Screen s, int seconds, bool audio, string stopFile) {
        source=s; duration=seconds; stop=stopFile;
        Text="Esilio · Segnale TV";
        FormBorderStyle=FormBorderStyle.None;
        StartPosition=FormStartPosition.Manual;
        AutoScaleMode=AutoScaleMode.None;
        Bounds=s.Bounds;
        BackColor=Color.FromArgb(8,20,35);
        DoubleBuffered=true;
        int w=Bounds.Width,h=Bounds.Height;
        track=new Rectangle(w/10, h*4/10, w*8/10, h/4);
        label=new Font("Segoe UI",h/36f,FontStyle.Regular,GraphicsUnit.Pixel);
        title=new Font("Segoe UI",h/18f,FontStyle.Bold,GraphicsUnit.Pixel);
        time=new Font("Consolas",h/22f,FontStyle.Bold,GraphicsUnit.Pixel);
        if(audio) { ping=new SoundPlayer(Tone()); ping.Load(); }
        Shown+=delegate { clock.Start(); ticker.Start(); };
        KeyDown+=delegate(object sender,KeyEventArgs e) { if(e.KeyCode==Keys.Escape)Close(); };
        ticker.Tick+=delegate {
            double t=clock.Elapsed.TotalSeconds;
            if(t>=duration || Bounds!=source.Bounds || Screen.FromHandle(Handle).Primary){ Close(); return; }
            int beat=(int)(t/2);
            if(lastBeat!=beat){
                if(File.Exists(stop)) { Close(); return; }
                lastBeat=beat;
                if(ping!=null && beat>0)ping.Play();
            }
            Invalidate(track);
        };
        FormClosed+=delegate { ticker.Dispose(); if(ping!=null)ping.Dispose(); label.Dispose();title.Dispose();time.Dispose(); };
    }

    void Center(Graphics g,string value,Font face,int y,Brush brush){
        SizeF size=g.MeasureString(value,face);
        g.DrawString(value,face,brush,(ClientSize.Width-size.Width)/2,y);
    }
    protected override void OnPaint(PaintEventArgs e){
        var g=e.Graphics;
        g.SmoothingMode=SmoothingMode.AntiAlias;
        int w=ClientSize.Width, h=ClientSize.Height;
        if(!track.Contains(e.ClipRectangle)){
            Center(g,"E S I L I O    /    T V",label,h*17/100,Brushes.Turquoise);
            Center(g,"Secondo schermo",title,h/4,Brushes.White);
            Center(g,ping==null?"Prova video":"Un suono ogni 2 secondi, quando il punto passa al centro",label,h*72/100,Brushes.LightSteelBlue);
            Center(g,"ESC per uscire",label,h*80/100,Brushes.SlateGray);
        }
        double t=clock.Elapsed.TotalSeconds;
        int r=h/42,y=h*48/100,x=(int)(w/2+w*.345*Math.Sin(Math.PI*t/2));
        g.FillRectangle(Brushes.SlateGray,w*15/100,y-1,w*7/10,3);
        g.FillRectangle(Brushes.White,w/2-2,y-2*r,4,4*r);
        g.FillEllipse(t%2<.15?Brushes.Gold:Brushes.Turquoise,x-r,y-r,2*r,2*r);
        Center(g,String.Format("{0:000.00} s",t),time,h*55/100,Brushes.White);
    }
    [STAThread] static void Main(){
        SetProcessDPIAware();
        string dir=AppDomain.CurrentDomain.BaseDirectory;
        string file=Path.Combine(dir,"schermo-prova.txt");
        if(!File.Exists(file))return;
        string[] p=File.ReadAllLines(file);
        if(p.Length!=3 || (p[2]!="audio" && p[2]!="video"))return;
        Screen target=Screen.AllScreens.SingleOrDefault(s=>s.DeviceName==p[0] && !s.Primary);
        int seconds;
        if(target==null || !int.TryParse(p[1],out seconds) || seconds<5 || seconds>300)return;
        Application.Run(new SegnaleTV(target,seconds,p[2]=="audio",Path.Combine(dir,"ferma-prova.tv")));
    }
}
