#requires -Version 7.0
$ErrorActionPreference='Stop'
. "$PSScriptRoot/../ProfiloGioco.ps1"
$profilo=Import-PowerShellDataFile "$PSScriptRoot/../../config/Salotto.psd1"
if ($profilo.SteamLink.LimiteMbps -ne 30 -or $profilo.SteamLink.Statistiche -or
    !$profilo.SteamLink.DecodificaHardware -or $profilo.Grafica.framerate_limit -ne '60' -or
    $profilo.Grafica.texture_quality -ne 'High' -or $profilo.Grafica.texture_filtering -ne '16') {
    throw 'Profilo inatteso.'
}
$righe=@('[DISPLAY]','adapter_name=Radeon - Monitor','adapter_uid=ab01-00',
    'resolution_width=3440','resolution_height=1440','preserva=1')
$righe+=@($profilo.Grafica.Keys|ForEach-Object {"$_=precedente"})
$righe+='[ALTRA]','texture_quality=altro','righe=ì'
foreach ($sep in "`r`n","`n") {
    $testo=$righe -join $sep
    $target=Get-EsilioSalotto $profilo $testo 'Radeon' 'HDMI' 1
    $singolo=Get-EsilioSalotto $profilo $testo 'Radeon' 'HDMI' 0
    if ($singolo.adapter_uid -cne 'ab01-00' -or $singolo.resolution_width -ne '2560' -or
        $singolo.resolution_height -ne '1440') {throw 'Profilo del solo HDMI inatteso.'}
    $vecchio=Get-EsilioOpzioni $testo @($target.Keys)
    $dopo=Set-EsilioOpzioni $testo $target
    if ($target.adapter_uid -cne 'ab01-01' -or $target.adapter_name -cne 'Radeon - HDMI' -or
        $target.resolution_width -ne '2560' -or $target.resolution_height -ne '1440' -or
        $dopo -notmatch 'preserva=1' -or !$dopo.EndsWith("texture_quality=altro${sep}righe=ì") -or
        (Set-EsilioOpzioni $dopo $target) -cne $dopo -or (Set-EsilioOpzioni $dopo $vecchio) -cne $testo) {
        throw 'Salvataggio o ripristino non fedele.'
    }
    foreach ($errato in @($testo.Replace('resolution_width','altra'),
        $testo.Replace('preserva=1','texture_quality=doppia'), "$testo${sep}[DISPLAY]${sep}a=b")) {
        $rifiutato=$false
        try {$null=Set-EsilioOpzioni $errato $target} catch {$rifiutato=$true}
        if (!$rifiutato) {throw 'File ambiguo accettato.'}
    }
}
'Profilo Salotto verificato su file sintetici con terminatori LF e CRLF.'
