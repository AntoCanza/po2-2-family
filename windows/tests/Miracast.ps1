#requires -Version 7.0
# Prove sintetiche. Nessun accesso a schermi, gioco o ADB.
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
function Assert-EsilioRifiutato([scriptblock]$Azione,[string]$Messaggio) {
    try { $null=& $Azione }
    catch {
        if ($_.Exception.Message -like $Messaggio) {return}
        throw
    }
    throw "Controllo mancante. Atteso $Messaggio"
}
foreach ($test in 'CadenzaTV','VerificaAudioTV','ConfrontaTV') {
    Assert-EsilioRifiutato {& (Join-Path $root "$test.ps1") -Dispositivo tv -SteamLink -Miracast} 'Seleziona un solo client*'
}

$dir=Join-Path ([IO.Path]::GetTempPath()) ('Esilio-'+[guid]::NewGuid().ToString('N'))
$null=New-Item $dir -ItemType Directory
$mock=Join-Path $dir 'Schermi.ps1'
$verify=Join-Path $dir 'VerificaTV.ps1'
try {
    Copy-Item -LiteralPath (Join-Path $root 'VerificaTV.ps1') -Destination $verify
    Set-Content -LiteralPath $mock -Value 'param([switch]$Dati) $simulati'
    $pc=[pscustomobject]@{Ruolo='Principale';Modello='Monitor'}
    $hdmi=[pscustomobject]@{Ruolo='Clone';Modello='HDMI-2';GPU='Radeon';Connessione='HDMI';Desktop='1920x1080';Segnale='3840x2160'}
    $tv=[pscustomobject]@{Ruolo='Clone';Modello='TV';GPU='Miracast display port driver V3';Connessione='HDMI';Desktop='1920x1080';Segnale='1920x1080';FrequenzaHz=60}
    $simulati=@($pc,$hdmi,$tv)
    if ((& $verify -Modello HDMI-2 -Miracast).Modello -ne 'HDMI-2') {throw 'Sorgente errata'}
    Assert-EsilioRifiutato {& $verify -Modello HDMI-2} 'Uscita HDMI*'
    $check={& $verify -Modello HDMI-2 -Miracast}
    $tv.FrequenzaHz=30
    Assert-EsilioRifiutato $check 'Verifica il duplicato*'
    $tv.FrequenzaHz=59.94
    $null=& $check
    $tv.GPU='Radeon'
    Assert-EsilioRifiutato $check 'Verifica il duplicato*'
    $tv.GPU='Miracast display port driver V3'
    $simulati=@($pc,$hdmi,$tv,$tv)
    Assert-EsilioRifiutato $check 'Verifica il duplicato*'
    $simulati=@($pc,$hdmi)
    $hdmi.Ruolo='Esteso'
    $hdmi.Desktop=$hdmi.Segnale
    Assert-EsilioRifiutato $check 'Verifica il duplicato*'
    if ((& $verify -Modello HDMI-2).Desktop -ne '3840x2160') {throw 'Regressione HDMI esteso'}
} finally {
    [IO.File]::Delete($mock)
    [IO.File]::Delete($verify)
    [IO.Directory]::Delete($dir,$false)
}
'Selezione dello schermo e del client Miracast verificata.'
