#requires -Version 7.0
# Prova isolata con un file VDF sintetico, un profilo fittizio e Steam simulato.
$ErrorActionPreference='Stop'
if (!$IsWindows) {throw 'Esegui la prova su Windows.'}
$cartella=Join-Path ([IO.Path]::GetTempPath()) ('Esilio-'+[guid]::NewGuid().ToString('N'))
$avvio=Join-Path $cartella 'Partita.ps1'
$schermo=Join-Path $cartella 'Salotto.ps1'
$posizione=Join-Path $cartella 'PosizioneGioco.ps1'
$vdf=Join-Path $cartella 'shortcuts.vdf'
$prova=@{Eventi=@();Aperto=$false;Errore=$false}
function Get-ItemProperty { [pscustomobject]@{SteamPath=$cartella} }
function Get-Process { if ($prova.Aperto) {[pscustomobject]@{Path=$prova.Aperto}} }
function Get-ChildItem { [pscustomobject]@{Name='1';FullName=$cartella} }
function Join-Path {
    param($Path,$ChildPath)
    if ($ChildPath -eq 'config/shortcuts.vdf') {return $vdf}
    Microsoft.PowerShell.Management\Join-Path $Path $ChildPath
}
function Test-Path {
    param($LiteralPath,$PathType)
    $LiteralPath -in $vdf,"$cartella\steam.exe",'C:\Città\PathOfExile.exe'
}
function Start-Process {
    param($FilePath)
    $prova.Eventi+=$FilePath
}
function Assert-Rifiutato([string]$Messaggio) {
    $prova.Eventi=@()
    try { & $avvio -Avvia } catch {
        if ($_.Exception.Message -notlike $Messaggio -or $prova.Eventi -like 'steam:*') {throw}
        return
    }
    throw 'Avvio inatteso.'
}
$null=[IO.Directory]::CreateDirectory($cartella)
try {
    [IO.File]::Copy("$PSScriptRoot\..\Partita.ps1",$avvio)
    [IO.File]::WriteAllText($schermo,@'
[CmdletBinding(SupportsShouldProcess)]
param([switch]$Applica,[switch]$RestituisciSchermo,[switch]$SoloDesktop)
if ($prova.Errore) {throw 'HDMI assente'}
if ($SoloDesktop) {$prova.Eventi+='desktop'}
elseif ($Applica) {$prova.Eventi+='profilo'}
else {$prova.Eventi+='lettura'}
if ($SoloDesktop -or $RestituisciSchermo) {[pscustomobject]@{Modello='MonitorTV'}}
'@)
    [IO.File]::WriteAllText($posizione,@'
function Set-EsilioPosizioneGioco([string]$Eseguibile,[string]$Modello) {
    if ($Modello -ne 'MonitorTV' -or $Eseguibile -ne 'C:\Città\PathOfExile.exe') {throw 'Destinazione inattesa.'}
    $prova.Eventi+='hdmi'
}
'@)
    $record=[byte[]]([Text.Encoding]::UTF8.GetBytes("`u{2}appid`0") + @(1,0,0,128) +
        [Text.Encoding]::UTF8.GetBytes("`u{1}appname`0Path of Exile 2`0`u{1}exe`0`"C:\Città\PathOfExile.exe`"`0"))
    [IO.File]::WriteAllBytes($vdf,$record)
    $null=& $avvio
    & $avvio -Avvia -WhatIf
    if (($prova.Eventi -join ',') -ne 'lettura') {throw 'La verifica ha modificato il profilo.'}
    & $avvio -Avvia
    if (($prova.Eventi -join ',') -ne 'lettura,profilo,steam://rungameid/9223372041183297536,hdmi') {
        throw 'Ordine o destinazione errati.'
    }
    $prova.Eventi=@()
    $prova.Aperto='C:\Città\PathOfExile.exe'
    & $avvio -Avvia -WhatIf
    & $avvio -Avvia
    if (($prova.Eventi -join ',') -ne 'desktop,hdmi') {throw 'La seconda apertura deve solo allineare la finestra.'}
    $prova.Aperto='C:\Altro\PathOfExile.exe'
    Assert-Rifiutato 'Path of Exile 2 è già aperto*'
    $prova.Aperto=$false
    $prova.Errore=$true
    Assert-Rifiutato 'HDMI assente'
    $prova.Errore=$false
    $altro=$record.Clone()
    $altro[7]=2
    [IO.File]::WriteAllBytes($vdf,($record+$altro))
    Assert-Rifiutato 'Controlla in Steam*'
    'Verificati avvio, anteprima, doppio avvio, errore HDMI e collegamenti ambigui.'
} finally {
    foreach ($file in $avvio,$schermo,$posizione,$vdf) {[IO.File]::Delete($file)}
    [IO.Directory]::Delete($cartella)
}
