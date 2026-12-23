#requires -Version 7.0
<#
.SYNOPSIS
Sceglie lo schermo dedicato per PoE 2, oppure ripristina le sei voci video salvate.
.DESCRIPTION
Eseguire a gioco chiuso. L'indice di uscita del gioco parte da 0 e può
differire dal numero mostrato in Windows. Verificare sempre dopo l'avvio.
Con -Miracast verifica anche il duplicato wireless. L'emulatore HDMI può
inviare un segnale 4K mentre il desktop condiviso resta a 1080p.
#>
[CmdletBinding(DefaultParameterSetName='TV')]
param(
    [Parameter(ParameterSetName='TV')][string]$Modello='28E850',
    [switch]$Miracast,
    [Parameter(Mandatory,ParameterSetName='TV')][ValidateRange(0,9)][int]$Uscita,
    [Parameter(Mandatory,ParameterSetName='PC')][switch]$Ripristina
)
$ErrorActionPreference='Stop'
function Assert-EsilioGiocoChiuso {
    if (Get-Process 'PathOfExile*' -ErrorAction SilentlyContinue) {throw 'Chiudi prima PoE 2.'}
}
Assert-EsilioGiocoChiuso
$file=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Path of Exile 2\poe2_production_Config.ini'
$run=Join-Path (Split-Path -Parent $PSScriptRoot) '.run'
$save=Join-Path $run $(if($Miracast){'prima-di-miracast.json'}else{'schermo-poe2.json'})
$keys='resolution_width','resolution_height','fullscreen','borderless_windowed_fullscreen','adapter_name','adapter_uid'
$bytes=[IO.File]::ReadAllBytes($file)
$bom=$bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191
$utf8=[Text.UTF8Encoding]::new($bom,$true)
$original=$utf8.GetString($bytes,$utf8.GetPreamble().Length,$bytes.Length-$utf8.GetPreamble().Length)
$current=[ordered]@{}
foreach ($key in $keys) {
    $m=[regex]::Matches($original,"(?m)^$key=([^\r\n]+)(?=\r?$)")
    if ($m.Count -ne 1) {throw "Voce $key assente o ambigua."}
    $current[$key]=$m[0].Groups[1].Value
}
if ($Ripristina) {
    $target=Get-Content -LiteralPath $save -Raw | ConvertFrom-Json -AsHashtable
} else {
    $screen=& (Join-Path $PSScriptRoot 'VerificaTV.ps1') -Modello $Modello -Miracast:$Miracast
    if (!$current.adapter_name.StartsWith($screen.GPU+' - ') -or $current.adapter_uid -notmatch '^([a-fA-F0-9]+)-\d{2}$') {
        throw 'Verifica in PoE 2 che i due monitor usino la stessa scheda video.'
    }
    $id=$Matches[1]
    $w,$h=$screen.Desktop -split 'x'
    $target=@{
        resolution_width=$w; resolution_height=$h
        fullscreen='false'; borderless_windowed_fullscreen='true'
        adapter_name="$($screen.GPU) - $Modello"; adapter_uid=('{0}-{1:D2}' -f $id,$Uscita)
    }
}
$updated=$original
foreach ($key in $keys) {
    $value=$target[$key]
    if (!$value -or $value -match '[\r\n]') {throw "Valore $key non valido."}
    $updated=[regex]::Replace($updated,"(?m)^$key=[^\r\n]+", [Text.RegularExpressions.MatchEvaluator]{param($m) "$key=$value"})
}
if ($updated -cne $original) {
    if (!$Ripristina -and !(Test-Path -LiteralPath $save)) {
        $null=New-Item -ItemType Directory -Path $run -Force
        $current | ConvertTo-Json | Out-File -LiteralPath $save -NoClobber -Encoding utf8
    }
    $temp=$file+'.esilio.tmp'
    $stream=[IO.File]::Open($temp,'CreateNew','Write','None')
    try {
        try {
            $stream.Write($utf8.GetPreamble())
            $stream.Write($utf8.GetBytes($updated))
        } finally { $stream.Dispose() }
        Assert-EsilioGiocoChiuso
        if ([IO.File]::ReadAllText($file,$utf8) -cne $original) {throw 'Configurazione modificata durante la verifica.'}
        [IO.File]::Move($temp,$file,$true)
    } finally {if (Test-Path -LiteralPath $temp) {Remove-Item -LiteralPath $temp}}
}
if ($Ripristina) {Remove-Item -LiteralPath $save}
"$($target.adapter_name)   $($target.resolution_width)x$($target.resolution_height)   Senza bordi = $($target.borderless_windowed_fullscreen)"
