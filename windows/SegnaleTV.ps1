#requires -Version 7.0
<#
.SYNOPSIS
Prepara o avvia un riferimento visivo sullo schermo selezionato, mai sul principale.
.DESCRIPTION
Su HDMI cerca il modello indicato. Con -Wireless usa direttamente lo schermo
Miracast in modalità Estendi. Il tono facoltativo usa l'uscita audio predefinita.
#>
[CmdletBinding(DefaultParameterSetName='HDMI')]
param(
    [Parameter(ParameterSetName='HDMI')][ValidateNotNullOrEmpty()][string]$Modello='28E850',
    [Parameter(Mandatory,ParameterSetName='TV')][switch]$Wireless,
    [ValidateRange(5,300)][int]$Secondi=30,
    [switch]$Audio,
    [switch]$SoloPrepara
)
$ErrorActionPreference='Stop'
if (Get-Process 'EsilioSegnale' -ErrorAction SilentlyContinue) {throw 'Segnale già attivo.'}
if (!('Esilio.Schermi' -as [type])) {Add-Type -Path (Join-Path $PSScriptRoot 'Schermi.cs')}
$screens=[Esilio.Schermi]::Leggi()
$targets=@($screens | Where-Object {
    !$_.Primary -and $_.DesktopName -and (
        ($Wireless -and $_.Gpu -like 'Miracast*' -and $_.Role -eq 'Esteso') -or
        (!$Wireless -and $_.Model -eq $Modello -and $_.Connector -eq 'HDMI' -and $_.Gpu -notlike 'Miracast*')
    )
})
if ($targets.Count -ne 1 -or @($screens | Where-Object Role -eq 'Principale').Count -ne 1) {
    throw 'Schermo di prova assente o ambiguo. Verifica gli schermi attivi.'
}
$dir=Join-Path (Split-Path -Parent $PSScriptRoot) '.run/SegnaleTV'
$null=New-Item $dir -ItemType Directory -Force
$exe=Join-Path $dir 'EsilioSegnale.exe'
$compiler=Join-Path $env:SystemRoot 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
& $compiler /nologo /target:winexe "/out:$exe" /reference:System.Drawing.dll /reference:System.Windows.Forms.dll /codepage:65001 (Join-Path $PSScriptRoot 'SegnaleTV.cs')
if ($LASTEXITCODE) {throw 'Compilazione del segnale di prova fallita.'}
$stop=Join-Path $dir 'ferma-prova.tv'
if (Test-Path -LiteralPath $stop) {Remove-Item -LiteralPath $stop}
$mode=if ($Audio) {'audio'} else {'video'}
@($targets[0].DesktopName,$Secondi,$mode) | Set-Content -LiteralPath (Join-Path $dir 'schermo-prova.txt') -Encoding ascii
if ($SoloPrepara) {return $exe}
& $exe
