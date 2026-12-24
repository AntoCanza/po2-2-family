#requires -Version 7.0
function Get-EsilioFinestraGioco([string]$Eseguibile) {
    if (!('Esilio.FinestraGioco' -as [type])) {Add-Type -Path (Join-Path $PSScriptRoot 'FinestraGioco.cs')}
    [Esilio.FinestraGioco]::Leggi($Eseguibile)
}

function Get-EsilioDesktopGioco([string]$Modello) {
    & (Join-Path $PSScriptRoot 'VerificaTV.ps1') -Modello $Modello
}

function Set-EsilioPosizioneGioco([string]$Eseguibile,[string]$Modello) {
    # Il client può ricreare la finestra più volte durante l'avvio da Steam.
    # Controlla solo finché la posizione è stabile, senza un servizio residente.
    $stabile=0
    $spostamenti=0
    $riprova=0
    for ($i=0; $i -lt 180; $i++) {
        if ($i) { Start-Sleep -Seconds 1 }
        $finestra=Get-EsilioFinestraGioco $Eseguibile
        if (!$finestra) { $stabile=0; continue }
        $hdmi=Get-EsilioDesktopGioco $Modello
        if ($hdmi.Desktop -ne '2560x1440' -or $null -eq $hdmi.Sinistra -or $null -eq $hdmi.Alto) {
            throw 'Controlla il desktop HDMI a 2560 × 1440 e riapri PoE 2 - Salotto.'
        }
        if ($finestra.X -eq $hdmi.Sinistra -and $finestra.Y -eq $hdmi.Alto -and
            $finestra.Width -eq 2560 -and $finestra.Height -eq 1440) {
            if ((++$stabile) -ge 6) {return}
            continue
        }
        $stabile=0
        if ($i -lt $riprova) {continue}
        if ($spostamenti -ge 3) {throw 'PoE 2 non resta sul monitor HDMI. Verifica la modalità a schermo intero senza bordi.'}
        $finestra.Posiziona($hdmi.Sinistra,$hdmi.Alto)
        $spostamenti++
        $riprova=$i+3
    }
    throw 'Finestra di PoE 2 non trovata. Verifica Steam, eventuali aggiornamenti e lo schermo intero senza bordi, poi riprova.'
}
