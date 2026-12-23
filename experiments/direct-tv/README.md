# Prova del collegamento Wi-Fi Direct

Per giocare con la TCL usa la [proiezione Miracast](../../docs/diretto.md). Nei due tentativi con questa sonda la TV ha rimosso il gruppo prima di completare la connessione. La sonda e il gruppo temporaneo sono stati rimossi al termine della prova.

Sonda temporanea per Android TV 14. Il PC deve aver già creato un gruppo autonomo Wi-Fi Direct con nome del tipo `DIRECT-xy-...` e chiave temporanea. La TV tenta di entrare come client. L’app lascia invariato il profilo Wi-Fi domestico. Il mantenimento di entrambe le connessioni dipende dal dispositivo. Prima di iniziare conserva la possibilità di controllare la TV dal telecomando.

## Preparazione

In PowerShell 7 esegui i comandi da questa cartella con JDK 17 o successivo e Android SDK. Usa `$adb` per il percorso di ADB e `$tv` per la sola TV autorizzata. La compilazione crea una chiave di debug locale nella cartella esclusa `out`.

```powershell
.\build.ps1 -Sdk $sdk
& $adb -s $tv install -r .\out\EsilioDirect.apk
& $adb -s $tv shell pm grant it.po2family.direct android.permission.NEARBY_WIFI_DEVICES
```

Il permesso **Dispositivi nelle vicinanze** permette alla sonda di chiedere il collegamento. L’avvio dell’attività è limitato ai chiamanti dotati del permesso di sistema `DUMP`, come la shell ADB. Il programma non ha bisogno di root.

## Collegamento e verifica

Con le altre proiezioni disconnesse, avvia `powershell.exe -NoProfile -File ..\..\windows\GruppoDiretto.ps1 -Minuti 10` da questa cartella in una seconda finestra. Tienila aperta. Nella prima finestra dello stesso utente importa lo stato locale protetto con DPAPI. Il canale standard di ingresso consente di scrivere il file privato senza mostrare la chiave negli argomenti. L’app lo elimina quando legge la richiesta.

```powershell
$group=Import-Clixml -LiteralPath "$env:LOCALAPPDATA\Esilio\Diagnostica\gruppo-diretto.xml"
if ($group.Fine -le (Get-Date)) {throw 'Gruppo scaduto.'}
"$($group.Ssid)`n$(ConvertFrom-SecureString $group.Secret -AsPlainText)" | & $adb -s $tv shell -T "run-as it.po2family.direct sh -c 'umask 077; cat > direct.txt'"
if ($LASTEXITCODE) {throw 'Scrittura dei dati di prova non riuscita.'}
& $adb -s $tv shell am start -n it.po2family.direct/.DirectActivity -a it.po2family.direct.JOIN
```

Se conosci già la frequenza effettiva del gruppo in MHz puoi aggiungere `--ei freq NUMERO` al comando di avvio. Attendi lo stato finale sul televisore, fino a 35 secondi. Una richiesta accettata può ancora fallire. Verifica che il gruppo risulti connesso e controlla separatamente che il traffico effettivo del client video passi per la nuova interfaccia. La sonda non instrada le altre app.

```powershell
& $adb -s $tv shell am start -n it.po2family.direct/.DirectActivity -a it.po2family.direct.STATUS
```

## Chiusura

Usa STOP dopo il termine della richiesta. La sonda richiede la rimozione soltanto se la TV è client del gruppo di prova identificato dal nome registrato. Arresta anche il gruppo sul PC, quindi rimuovi il pacchetto di debug e i suoi dati.

```powershell
& $adb -s $tv shell am start -n it.po2family.direct/.DirectActivity -a it.po2family.direct.STOP
..\..\windows\GruppoDiretto.ps1 -Ferma
```

Dopo aver verificato la disconnessione puoi eseguire `& $adb -s $tv uninstall it.po2family.direct`. Se l’avvio di JOIN fallisce prima di leggere il file, elimina il file con `& $adb -s $tv shell run-as it.po2family.direct rm -f direct.txt`.
