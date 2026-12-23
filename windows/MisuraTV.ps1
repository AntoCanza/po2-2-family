#requires -Version 7.0
<#
.SYNOPSIS
Misura il flusso di Moonlight dalla TV con le statistiche in italiano già visibili.
.DESCRIPTION
Legge soltanto la TV Android indicata, già autorizzata in ADB. Non cambia la
sessione e non salva la schermata. Restituisce un riepilogo per risoluzione e
decoder. Validi e AltraModalita contano i campioni nella modalità corrente e
nelle altre. Scartati comprende le letture non valide dell'intera prova.
Ogni metrica riporta il proprio numero di valori, media, minimo e massimo.
Le latenze mancanti restano nulle. Gli FPS del flusso sono misure di Moonlight.
.EXAMPLE
.\windows\MisuraTV.ps1 -Dispositivo $tv -Adb $adb -Campioni 5
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$Dispositivo,
    [ValidateNotNullOrEmpty()][string]$Adb = 'adb.exe',
    [ValidateRange(1,2147483647)][int]$Campioni = 5
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

function ConvertTo-EsilioNumero([string]$Valore) {
    if ($Valore) { [double]::Parse($Valore.Replace(',', '.'), [cultureinfo]::InvariantCulture) }
}

function Read-EsilioStatistiche([string]$Dump) {
    # uiautomator aggiunge una riga di stato dopo il documento XML.
    $start = $Dump.IndexOf('<hierarchy', [StringComparison]::Ordinal)
    $end = $Dump.IndexOf('</hierarchy>', [StringComparison]::Ordinal)
    if ($start -lt 0 -or $end -lt $start) { return }
    $xml = [xml]::new()
    $xml.XmlResolver = $null
    try { $xml.LoadXml($Dump.Substring($start, $end + '</hierarchy>'.Length - $start)) }
    catch { return }
    $nodes = $xml.SelectNodes('//node[@package="com.limelight" and contains(@text,"Flusso video:")]')
    if ($nodes.Count -ne 1) { return }
    $n = '(\d+(?:[.,]\d+)?)'
    $data = @{}
    foreach ($line in $nodes[0].GetAttribute('text').Split("`n")) {
        switch -Regex ($line.Trim()) {
            "^Flusso video:\s*([1-9]\d*x[1-9]\d*)\s+$n\s*FPS$" {
                $data.Risoluzione = $Matches[1]
                $data.FpsFlusso = ConvertTo-EsilioNumero $Matches[2]
            }
            '^Decoder:\s*([\w.-]+)$' { $data.Decoder = $Matches[1] }
            "^Frame rate in ingresso dalla rete:\s*$n\s*FPS$" {
                $data.FpsIngresso = ConvertTo-EsilioNumero $Matches[1]
            }
            "^Frame rate renderizzato:\s*$n\s*FPS$" {
                $data.FpsResi = ConvertTo-EsilioNumero $Matches[1]
            }
            "^Frame scartati dalla tua connessione di rete:\s*$n\s*%$" {
                $data.ScartiRetePercento = ConvertTo-EsilioNumero $Matches[1]
            }
            "^Latenza media della rete:\s*$n\s*ms\b" {
                $data.ReteMs = ConvertTo-EsilioNumero $Matches[1]
                if ($line -match "varianza:\s*$n\s*ms\b") {
                    $data.VarianzaMs = ConvertTo-EsilioNumero $Matches[1]
                }
            }
            "^Latenza di codifica da parte dell'host min/max/average:\s*$n/$n/$n\s*ms$" {
                $data.CodificaMinMs = ConvertTo-EsilioNumero $Matches[1]
                $data.CodificaMaxMs = ConvertTo-EsilioNumero $Matches[2]
                $data.CodificaMediaMs = ConvertTo-EsilioNumero $Matches[3]
            }
            "^Tempo medio di decodifica:\s*$n\s*ms$" {
                $data.DecodificaMs = ConvertTo-EsilioNumero $Matches[1]
            }
        }
    }
    # All'avvio possono mancare i contatori. Conserva uno zero reale nei singoli stadi.
    if (!$data.Decoder -or $data.FpsFlusso -le 0 -or $null -eq $data.FpsIngresso -or
        $null -eq $data.FpsResi -or $data.ScartiRetePercento -gt 100) { return }
    [pscustomobject]$data
}

function Test-EsilioGame {
    $windows = @(& $Adb -s $Dispositivo shell dumpsys window 2>$null |
        Where-Object { $_ -match '^\s*m(CurrentFocus|FocusedApp)\s*=' })
    if ($LASTEXITCODE) { return $false }
    $focus = @($windows -match '^\s*mCurrentFocus\s*=')
    if (!$focus.Count) { $focus = $windows }
    $focus.Count -eq 1 -and $focus[0] -cmatch '\scom\.limelight/(?:com\.limelight)?\.Game(?=[\s}]|$)'
}

$features = & $Adb -s $Dispositivo shell pm list features 2>$null
if ($LASTEXITCODE -or $features -notcontains 'feature:android.software.leanback') {
    throw 'Serve una TV Android già autorizzata in ADB.'
}
$validi = @(for ($i = 0; $i -lt $Campioni; $i++) {
    if ($i -and $timer.ElapsedMilliseconds -lt 1000) {
        Start-Sleep -Milliseconds ([Math]::Max(0L, 1000 - $timer.ElapsedMilliseconds))
    }
    $timer = [Diagnostics.Stopwatch]::StartNew()
    if (!(Test-EsilioGame)) { continue }
    $dump = (& $Adb -s $Dispositivo exec-out uiautomator dump /dev/tty 2>$null) -join ''
    if (!$LASTEXITCODE) { Read-EsilioStatistiche $dump }
    $dump = $null
})
if (!$validi.Count) {
    throw "Nessun campione valido su $Campioni. Verifica che la partita sia in primo piano e che le statistiche di Moonlight siano visibili in italiano."
}

# Gli FPS variano anche durante un'unica sessione. Non sono un identificatore di modalità.
foreach ($group in ($validi | Group-Object Risoluzione, Decoder)) {
    $result = [ordered]@{
        Risoluzione = $group.Group[0].Risoluzione
        Decoder = $group.Group[0].Decoder
        Richiesti = $Campioni
        Validi = $group.Count
        Scartati = $Campioni - $validi.Count
        AltraModalita = $validi.Count - $group.Count
    }
    foreach ($name in 'FpsFlusso','FpsIngresso','FpsResi','ScartiRetePercento','ReteMs',
        'VarianzaMs','CodificaMinMs','CodificaMaxMs','CodificaMediaMs','DecodificaMs') {
        $stats = $group.Group | ForEach-Object { $_.$name } | Where-Object { $null -ne $_ } |
            Measure-Object -Average -Minimum -Maximum
        $result[$name] = [pscustomobject]@{
            Campioni = $stats.Count
            Media = if ($stats.Count) { [Math]::Round($stats.Average, 3) }
            Min = $stats.Minimum
            Max = $stats.Maximum
        }
    }
    [pscustomobject]$result
}
