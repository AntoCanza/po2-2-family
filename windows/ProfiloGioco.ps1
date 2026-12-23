#requires -Version 7.0
# Funzioni pure. Nessun accesso al PC o ai dati dell'account.
function Get-EsilioDisplay {
    param([string]$Testo)
    $sezioni=[regex]::Matches($Testo,'(?ms)^\[DISPLAY\][ \t]*\r?\n.*?(?=^\[|\z)')
    if ($sezioni.Count -ne 1) {throw 'Serve una sola sezione DISPLAY nel file di PoE 2.'}
    $sezioni[0]
}

function Get-EsilioOpzioni {
    param([string]$Testo, [string[]]$Chiavi)
    $parte=Get-EsilioDisplay $Testo
    $valori=[ordered]@{}
    foreach($nome in $Chiavi) {
        if ($nome -cnotmatch '^[a-z0-9_]+$') {throw 'Nome di opzione non valido.'}
        $voci=[regex]::Matches($parte.Value,"(?m)^$nome=([^\r\n]*)\r?$")
        if ($voci.Count -ne 1) {throw "Voce grafica $nome assente o ambigua."}
        $valori[$nome]=$voci[0].Groups[1].Value
    }
    return $valori
}

function Set-EsilioOpzioni {
    param([string]$Testo, [System.Collections.IDictionary]$Opzioni)
    $null=Get-EsilioOpzioni $Testo @($Opzioni.Keys)
    $parte=Get-EsilioDisplay $Testo
    $nuova=$parte.Value
    foreach($nome in $Opzioni.Keys) {
        $valore=$Opzioni[$nome]
        if ($valore -isnot [string] -or !$valore -or $valore -match '[\r\n\x00]') {throw "Valore non valido per $nome."}
        $nuova=[regex]::Replace($nuova,"(?m)^$nome=[^\r\n]*", [Text.RegularExpressions.MatchEvaluator]{param($m) "$nome=$valore"})
    }
    return $Testo.Remove($parte.Index,$parte.Length).Insert($parte.Index,$nuova)
}

function Get-EsilioSalotto {
    param([hashtable]$Profilo, [string]$Testo, [string]$Gpu, [string]$Modello, [int]$Uscita)
    $adapter=Get-EsilioOpzioni $Testo @('adapter_name','adapter_uid')
    if (!$adapter.adapter_name.StartsWith($Gpu+' - ') -or $adapter.adapter_uid -notmatch '^([a-fA-F0-9]+)-\d{2}$') {
        throw 'Verifica che il gioco e il monitor HDMI usino la stessa scheda video.'
    }
    $id=$Matches[1]
    if ($Profilo.Desktop -ne '2560x1440' -or $Uscita -notin 0..9) {throw 'Verifica il profilo Salotto.'}
    $voci=$Profilo.Grafica.Clone()
    $voci.resolution_width,$voci.resolution_height=$Profilo.Desktop -split 'x'
    $voci.adapter_name="$Gpu - $Modello"
    $voci.adapter_uid='{0}-{1:D2}' -f $id,$Uscita
    return $voci
}
