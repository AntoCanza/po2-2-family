#requires -Version 7.0
<#
.SYNOPSIS
Legge i sensori della Radeon ogni secondo. Nessun cambio di frequenze o tensioni.
.DESCRIPTION
Con -Registra scrive un CSV privato in LocalAppData, fuori dal repository.
Ogni campione viene inviato subito al disco. Un arresto improvviso può comunque
perdere gli ultimi dati. Il campionamento non misura i picchi elettrici brevi.
#>
[CmdletBinding()]
param(
    [ValidateRange(1,7200)][int]$Secondi=15,
    [switch]$Registra
)
$ErrorActionPreference='Stop'
if(!$IsWindows -or ![Environment]::Is64BitProcess){throw 'Serve PowerShell 7 x64 per Windows.'}
if(!('Esilio.Sensori' -as [type])){
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace Esilio {
    public sealed class Sensori : IDisposable {
        const string Adl = "atiadlxx.dll";
        [UnmanagedFunctionPointer(CallingConvention.StdCall)] delegate IntPtr Alloc(int bytes);
        static readonly Alloc heap = Marshal.AllocHGlobal;
        [DllImport(Adl), DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        static extern int ADL2_Main_Control_Create(Alloc mem, int connected, out IntPtr ctx);
        [DllImport(Adl), DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        static extern int ADL2_Main_Control_Destroy(IntPtr ctx);
        [DllImport(Adl), DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        static extern int ADL2_Adapter_NumberOfAdapters_Get(IntPtr ctx, out int count);
        [DllImport(Adl), DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        static extern int ADL2_Adapter_Active_Get(IntPtr ctx, int id, out int active);
        [DllImport(Adl), DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        static extern int ADL2_New_QueryPMLogData_Get(IntPtr ctx, int id, [In, Out]int[] values);

        IntPtr ctx;
        int id;
        // ADLPMLogDataOutput: byte size, then 256 pairs of (supported, value).
        readonly int[] values = new int[1+2*256];
        public Sensori() {
            if (ADL2_Main_Control_Create(heap,1,out ctx)!=0)
                throw new InvalidOperationException("Impossibile inizializzare AMD ADL.");
            try {
                if (ADL2_Adapter_NumberOfAdapters_Get(ctx, out int count)==0) {
                    for (id=0; id<count; id++) {
                        if (ADL2_Adapter_Active_Get(ctx,id,out int active)!=0 || active!=1) continue;
                        if (Leggi() && Valore(8).HasValue && Valore(1).HasValue) return;
                    }
                }
                throw new InvalidOperationException("Nessuna Radeon attiva con sensori ADL compatibili.");
            } catch { Dispose(); throw; }
        }
        public bool Leggi() {
            Array.Clear(values,0,values.Length);
            values[0]=sizeof(int)*values.Length;
            return ADL2_New_QueryPMLogData_Get(ctx,id,values)==0;
        }
        public int? Valore(int index) {
            return values[1+2*index]!=0 ? values[2+2*index] : (int?)null;
        }
        public void Dispose() {
            if(ctx!=IntPtr.Zero) ADL2_Main_Control_Destroy(ctx);
            ctx=IntPtr.Zero;
        }
    }
}
'@
}
$gpu=$file=$null
try {
    $gpu=[Esilio.Sensori]::new()
    if ($Registra) {
        $dir=Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'Esilio/Diagnostica'
        $null=New-Item -ItemType Directory -Force -Path $dir
        $path=Join-Path $dir ("Radeon-{0:yyyyMMdd-HHmmss-fff}.csv" -f (Get-Date))
        $file=[IO.FileStream]::new($path,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write,
            [IO.FileShare]::Read,4096,[IO.FileOptions]::WriteThrough)
    }
    $watch=[Diagnostics.Stopwatch]::StartNew()
    for($i=0;$i -lt $Secondi;$i++){
        $wait=$i*1000-$watch.ElapsedMilliseconds
        if($wait -gt 0){Start-Sleep -Milliseconds $wait}
        if(!$gpu.Leggi()){throw 'Lettura della Radeon interrotta.'}
        $row=[pscustomobject]@{
            Ora=(Get-Date).ToString('o')
            GPU_MHz=$gpu.Valore(1)
            VRAM_MHz=$gpu.Valore(2)
            GPU_C=$gpu.Valore(8)
            VRAM_C=$gpu.Valore(9)
            Hotspot_C=$gpu.Valore(27)
            Ventola_RPM=$gpu.Valore(14)
            GPU_Percento=$gpu.Valore(19)
            Scheda_W=$gpu.Valore(73)
        }
        if($file){
            $csv=$row|ConvertTo-Csv -NoTypeInformation
            if($i){$csv=$csv[-1]}
            $bytes=[Text.Encoding]::UTF8.GetBytes(($csv -join "`r`n")+"`r`n")
            $file.Write($bytes,0,$bytes.Length)
            $file.Flush($true)
        }
        $row
    }
} finally {
    if($file){$file.Dispose()}
    if($gpu){$gpu.Dispose()}
}
