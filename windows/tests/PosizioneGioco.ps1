#requires -Version 7.0
# Simula l'avvio di PoE 2 e la ricreazione della finestra. Non chiama user32.
$ErrorActionPreference='Stop'
. "$PSScriptRoot/../PosizioneGioco.ps1"
$stato=@{Letture=0;Spostamenti=0;Avvio=$true}
$destinazione=[pscustomobject]@{Sinistra=3440;Alto=0;Desktop='2560x1440'}
$finta=[pscustomobject]@{X=0;Y=0;Width=3440;Height=1440}
$finta | Add-Member -MemberType ScriptMethod -Name Posiziona -Value {
    param($x,$y)
    if ($x -ne 3440 -or $y -ne 0) {throw 'Destinazione inattesa.'}
    $stato.Spostamenti++
    $this.X=$x
    $this.Y=$y
    $this.Width=2560
    $this.Height=1440
}
function Get-EsilioFinestraGioco([string]$Eseguibile) {
    $stato.Letture++
    if ($stato.Avvio) {
        if ($stato.Letture -eq 1) {return}
        if ($stato.Letture -eq 4) {
            # Il gioco ricrea una finestra della larghezza giusta, ma sull'LG.
            $finta.X=0
        }
    }
    $finta
}
function Get-EsilioDesktopGioco([string]$Modello) {$destinazione}
Set-EsilioPosizioneGioco 'simulato' 'HDMI'
if ($stato.Spostamenti -ne 2 -or $finta.X -ne 3440 -or $stato.Letture -lt 10) {
    throw 'La finestra non è stabile sul monitor 2.'
}
$stato.Avvio=$false
$destinazione.Sinistra=0
$finta.X=0
Set-EsilioPosizioneGioco 'simulato' 'HDMI'
if ($stato.Spostamenti -ne 2) {throw 'La finestra corretta non va spostata.'}
$destinazione.Desktop='1920x1200'
try {Set-EsilioPosizioneGioco 'simulato' 'HDMI'; throw 'Formato 16:10 accettato.'}
catch {if ($_.Exception.Message -notlike 'Controlla il desktop HDMI*') {throw}}
'Verificati monitor 2, finestra ricreata, HDMI singolo e rifiuto del formato 16:10.'
