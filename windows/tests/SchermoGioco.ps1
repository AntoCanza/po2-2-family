#requires -Version 7.0
# Prova della selezione HDMI con due monitor simulati. Nessun accesso al gioco o agli schermi.
$ErrorActionPreference='Stop'
$dir=Join-Path $PSScriptRoot ('schermi-'+[guid]::NewGuid().ToString('N'))
$mock=Join-Path $dir 'Schermi.ps1'
$verifica=Join-Path $dir 'VerificaTV.ps1'
function Assert-EsilioSchermoRifiutato([string]$motivo) {
    try { $null=& $verifica -Modello '28E850' }
    catch {
        if ($_.Exception.Message -like "$motivo*") { return }
        throw
    }
    throw "Verifica omessa. Atteso $motivo"
}

$null=New-Item -ItemType Directory -Path $dir
try {
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot '../VerificaTV.ps1') -Destination $verifica
    Set-Content -LiteralPath $mock -Value 'param([switch]$Dati) $simulati'
    $pc=[pscustomobject]@{Modello='LG';Ruolo='Principale';Desktop='3440x1440';FrequenzaHz=160}
    $hdmi=[pscustomobject]@{
        Modello='28E850';Ruolo='Esteso';GPU='Radeon';Connessione='HDMI'
        Desktop='2560x1440';Segnale='3840x2160';FrequenzaHz=59.94
    }
    $simulati=@($pc,$hdmi)
    foreach ($desktop in '2560x1440','1920x1080') {
        $hdmi.Desktop=$desktop
        foreach ($segnale in '3840x2160',$desktop) {
            $hdmi.Segnale=$segnale
            $uscita=& $verifica -Modello '28E850'
            if ($uscita.Desktop -ne $desktop -or $uscita.Segnale -ne $segnale) {
                throw 'Il desktop del gioco e il segnale devono restare distinti.'
            }
        }
    }
    $hdmi.Desktop='2560x1440'
    Assert-EsilioSchermoRifiutato 'Imposta il desktop'
    $hdmi.Segnale='3840x2160'
    $hdmi.FrequenzaHz=30
    Assert-EsilioSchermoRifiutato 'Imposta il desktop'
    $hdmi.FrequenzaHz=60
    $null=& $verifica -Modello '28E850'
    $hdmi.Desktop='3840x2160'
    Assert-EsilioSchermoRifiutato 'Imposta il desktop'
    $hdmi.Desktop='2560x1440'
    $hdmi.Ruolo='Clone'
    Assert-EsilioSchermoRifiutato 'Uscita HDMI'
    $hdmi.Ruolo='Esteso'
    $simulati=@($pc,$hdmi,$hdmi)
    Assert-EsilioSchermoRifiutato 'Uscita HDMI'
} finally {
    [IO.File]::Delete($mock)
    [IO.File]::Delete($verifica)
    [IO.Directory]::Delete($dir,$false)
}
'Selezione HDMI a 1440p e 1080p verificata.'
