#requires -Version 7.0
<#
.SYNOPSIS
Mostra le opzioni del profilo TV. Per applicare o ripristinare chiudi prima il gioco.
#>
[CmdletBinding(SupportsShouldProcess,DefaultParameterSetName='Mostra')]
param(
    [Parameter(Mandatory,ParameterSetName='Salva')][switch]$SalvaPrima,
    [Parameter(Mandatory,ParameterSetName='Applica')][switch]$Applica,
    [Parameter(Mandatory,ParameterSetName='Ripristina')][switch]$Ripristina,
    [Parameter(ParameterSetName='Mostra')][Parameter(ParameterSetName='Applica')]
    [ValidateSet(30,60)][int]$Fps=60
)
$ErrorActionPreference='Stop'
$file=Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Path of Exile 2\poe2_production_Config.ini'
$run=Join-Path (Split-Path -Parent $PSScriptRoot) '.run'
$save=Join-Path $run 'grafica-poe2.json'
$profile=[ordered]@{
    framerate_limit=[string]$Fps
    framerate_limit_enabled='true'
    use_dynamic_particle_culling2='true'
    screenspace_effects_resolution='1'
}
function Assert-EsilioGraficaFerma {
    if(Get-Process 'PathOfExile*' -ErrorAction SilentlyContinue){throw 'Chiudi PoE 2 per aggiornare il file delle opzioni.'}
}
if(($Applica -or $Ripristina) -and !$WhatIfPreference){Assert-EsilioGraficaFerma}
$bytes=[IO.File]::ReadAllBytes($file)
$bom=$bytes.Length -ge 3 -and $bytes[0] -eq 239 -and $bytes[1] -eq 187 -and $bytes[2] -eq 191
$utf8=[Text.UTF8Encoding]::new($bom,$true)
$before=$utf8.GetString($bytes,$utf8.GetPreamble().Length,$bytes.Length-$utf8.GetPreamble().Length)
$target=if($Ripristina){Get-Content -LiteralPath $save -Raw |ConvertFrom-Json -AsHashtable}else{$profile}
$current=[ordered]@{}
$after=$before
foreach($key in $profile.Keys){
    $pattern="(?m)^$key=([^\r\n]+)(?=\r?$)"
    $m=[regex]::Matches($before,$pattern)
    if($m.Count -ne 1){throw "Voce $key assente o ambigua."}
    $value=$m[0].Groups[1].Value
    $next=$target[$key]
    $format=switch ($key) {
        'framerate_limit' {'\A\d{1,4}\z'}
        'screenspace_effects_resolution' {'\A[0-2]\z'}
        default {'\A(true|false)\z'}
    }
    if($value -cnotmatch $format -or $next -isnot [string] -or $next -cnotmatch $format){throw "Valore imprevisto per $key."}
    $current[$key]=$value
    [pscustomobject]@{Opzione=$key; File=$value; Obiettivo=$next}
    $after=[regex]::Replace($after,$pattern,"$key=$next")
}
if(!$Applica -and !$Ripristina -and !$SalvaPrima){return}
if(($SalvaPrima -or $Applica) -and !(Test-Path -LiteralPath $save) -and $PSCmdlet.ShouldProcess('Profilo grafico PoE 2','Conserva i valori iniziali')){
    $null=New-Item -ItemType Directory -Path $run -Force
    $current |ConvertTo-Json|Out-File -LiteralPath $save -Encoding utf8 -NoClobber
}
if($SalvaPrima -or !$PSCmdlet.ShouldProcess('Quattro opzioni grafiche di PoE 2','Aggiorna')){return}
if($before -cne $after){
    $tmp=$file+'.grafica-'+[guid]::NewGuid().ToString('N')+'.tmp'
    try{
        [IO.File]::WriteAllText($tmp,$after,$utf8)
        Assert-EsilioGraficaFerma
        if([IO.File]::ReadAllText($file,$utf8) -cne $before){throw 'Il gioco ha aggiornato il file. Riprova.'}
        [IO.File]::Move($tmp,$file,$true)
    } finally {if(Test-Path -LiteralPath $tmp){Remove-Item -LiteralPath $tmp}}
}
if($Ripristina){Remove-Item -LiteralPath $save}
