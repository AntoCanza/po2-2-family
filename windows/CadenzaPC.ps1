#requires -Version 7.0
<#
.SYNOPSIS
Misura le presentazioni di PoE 2 con la CLI PresentMon inclusa in Adrenalin.
.DESCRIPTION
Usa una sessione separata, filtra il processo del gioco e disabilita il tracciamento
degli input. Elabora in memoria il CSV v1. Non registra immagini o audio.
Per misurare anche il desktop usa -ConSchermo e confronta la copertura con
quella della lettura semplice. In Composed Flip il tracciamento completo
può perdere eventi durante la cattura dello schermo.
#>
[CmdletBinding()]
param(
    [ValidateRange(5,300)][int]$Secondi=30,
    [string]$PresentMon="$env:ProgramFiles\AMD\CNext\CNext\PresentMon-x64.exe",
    [switch]$ConSchermo
)
$ErrorActionPreference='Stop'
$games=@(Get-Process 'PathOfExile*' -ErrorAction SilentlyContinue | Where-Object MainWindowTitle -EQ 'Path of Exile 2')
if ($games.Count -ne 1) {throw 'Apri una sola finestra di Path of Exile 2.'}
$exe=(Get-Command $PresentMon -CommandType Application | Select-Object -First 1).Source
$gameId=$games[0].Id
$session='Esilio-'+[guid]::NewGuid().ToString('N')
# Anche senza privilegi amministrativi PresentMon legge il gioco di questo utente.
# Separa gli avvisi sulle altre sessioni dal CSV e controlla sempre il codice d'uscita.
$tracking=if($ConSchermo){@()}else{@('--no_track_gpu','--no_track_display')}
$lines=& $exe --process_id $gameId --timed $Secondi --terminate_after_timed --terminate_on_proc_exit --session_name $session --no_track_input --no_console_stats --v1_metrics --output_stdout @tracking 2>&1
if ($LASTEXITCODE) {throw 'PresentMon ha restituito un errore.'}
$csv=$lines | Where-Object {$_ -match '^(Application,ProcessID,|[^,]+,\d+,0x)'}
$rows=@($csv | ConvertFrom-Csv | Where-Object { $_.ProcessID -eq $gameId -and $_.msBetweenPresents })
if (!$rows.Count) {throw 'Nessun dato. Controlla la compatibilità della CLI con le metriche v1.'}
# Scegli la catena del gioco con più presentazioni. Non sommare flussi indipendenti.
$chains=@($rows | Group-Object SwapChainAddress | Sort-Object Count -Descending)
$main=$chains[0].Group
function Measure-EsilioIntervalli($data,[string]$campo,[string]$nome) {
    $valori=@(foreach($row in $data) {
        if ($row.$campo -match '^\d+(\.\d+)?$' -and [double]$row.$campo -gt 0) {[double]$row.$campo}
    })
    if (!$valori.Count) {return}
    $valori=@($valori|Sort-Object)
    $totale=($valori | Measure-Object -Sum).Sum
    [pscustomobject]@{
        Misura=$nome
        SecondiCoperti=[Math]::Round($totale/1000,3)
        Intervalli=$valori.Count
        FpsPC=[Math]::Round($valori.Count*1000/$totale,2)
        P95ms=[Math]::Round($valori[[Math]::Ceiling($valori.Count*0.95)-1],2)
        MaxMs=[Math]::Round($valori[-1],2)
        Oltre25Ms=@($valori|Where-Object {$_ -gt 25}).Count
        Oltre45Ms=@($valori|Where-Object {$_ -gt 45}).Count
    }
}
Measure-EsilioIntervalli $main 'msBetweenPresents' 'Gioco'
if($ConSchermo){
    Measure-EsilioIntervalli $main 'msBetweenDisplayChange' 'Schermo PC'
    foreach ($group in ($main|Group-Object PresentMode)) {
        Measure-EsilioIntervalli $group.Group 'msBetweenPresents' $group.Name
    }
}
