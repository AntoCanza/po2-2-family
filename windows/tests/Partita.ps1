#requires -Version 7.0
# Prova isolata con un file VDF sintetico, un profilo fittizio e Steam simulato.
$ErrorActionPreference='Stop'
if (!$IsWindows) {throw 'Esegui la prova su Windows.'}
$cartella=Join-Path ([IO.Path]::GetTempPath()) ('Esilio-'+[guid]::NewGuid().ToString('N'))
$avvio=Join-Path $cartella 'Partita.ps1'
$schermo=Join-Path $cartella 'Salotto.ps1'
$vdf=Join-Path $cartella 'shortcuts.vdf'
$prova=@{Eventi=@();Aperto=$false;Errore=$false}
function Get-ItemProperty { [pscustomobject]@{SteamPath=$cartella} }
function Get-Process { if ($prova.Aperto) {$true} }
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
param([switch]$Applica)
if ($prova.Errore) {throw 'HDMI assente'}
if ($Applica) {$prova.Eventi+='profilo'} else {$prova.Eventi+='lettura'}
'@)
    $record=[byte[]]([Text.Encoding]::UTF8.GetBytes("`u{2}appid`0") + @(1,0,0,128) +
        [Text.Encoding]::UTF8.GetBytes("`u{1}appname`0Path of Exile 2`0`u{1}exe`0`"C:\Città\PathOfExile.exe`"`0"))
    [IO.File]::WriteAllBytes($vdf,$record)
    $null=& $avvio
    & $avvio -Avvia -WhatIf
    if (($prova.Eventi -join ',') -ne 'lettura') {throw 'La verifica ha modificato il profilo.'}
    & $avvio -Avvia
    if (($prova.Eventi -join ',') -ne 'lettura,profilo,steam://rungameid/9223372041183297536') {
        throw 'Ordine o destinazione errati.'
    }
    $prova.Aperto=$true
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
    foreach ($file in $avvio,$schermo,$vdf) {[IO.File]::Delete($file)}
    [IO.Directory]::Delete($cartella)
}
