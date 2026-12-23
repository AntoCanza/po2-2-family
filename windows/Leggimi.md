# Esilio sul PC

Apri **PowerShell 7** nella cartella principale del progetto. Accendi il Bluetooth sul PC e sui tablet. Per leggere l’indirizzo della prima radio Bluetooth classica del PC e vedere i controller già disponibili, esegui

```powershell
.\windows\Computer.ps1
```

Il controllo termina subito e non scrive file. Tieni per te i seriali USB e gli indirizzi Bluetooth.

## Prima configurazione

1. Scarica `Esilio.apk` dalla [pagina delle versioni](https://github.com/AntoCanza/po2-2-family/releases) e posizionalo in `android/out/` oppure crealo con [build.ps1](../android/build.ps1). Servono Android 12 o successivo e un tablet che supporti il profilo Bluetooth HID in modalità periferica.
2. Collega i tablet via USB e autorizza il debug USB solo sul tuo PC. Esegui `adb devices -l`. Per ciascun tablet cerca la riga in stato `device` e copia il seriale della prima colonna. Se hai dubbi, collega un tablet alla volta.
3. Sostituisci i segnaposto nel comando seguente. Per configurare un solo tablet puoi omettere l’altro parametro.

```powershell
.\windows\Computer.ps1 -Installa -Tablet1 'SERIALE_USB_1' -Tablet2 'SERIALE_USB_2'
```

Il comando verifica entrambi i destinatari, installa o aggiorna Esilio tramite `adb install -g -r` e avvia l’app con il numero del giocatore e l’indirizzo del PC. L’APK di questo progetto richiede soltanto il permesso di connettersi ai dispositivi Bluetooth. Con `-Avvia` al posto di `-Installa` usi la versione già presente e concedi il permesso sul tablet, se richiesto.

ADB viene cercato nel `PATH`, in `ANDROID_HOME` e in `ANDROID_SDK_ROOT`. Puoi anche specificare i percorsi con `-Adb` e `-Apk`. Con `-WhatIf` verifichi i destinatari prima di procedere.

Apri **Impostazioni → Bluetooth e dispositivi** su Windows. Avvia il collegamento in Esilio prima sul tablet 1 e poi sul 2. Per ciascuno, confronta i codici e conferma l’abbinamento su entrambi gli schermi. Ad associazione completata puoi scollegare i cavi e disattivare il debug USB.

## Verifica in due

```powershell
.\windows\Computer.ps1 -Diagnosi 15
```

Per 15 secondi muovete entrambi le levette, premete i pulsanti e provate la croce. Per riconoscere i due tablet, usate pulsanti diversi. Il numero WinMM segue l’ordine scelto da Windows e può differire dal profilo di Esilio.

- **Controller leggibili insieme** indica il massimo rilevato nello stesso giro di lettura, inclusi eventuali altri gamepad. Due righe con assi variabili e pulsanti distinti mostrano che gli ingressi arrivano separati.
- **Assi** mostra minimo e massimo osservati. Un solo valore indica che l’asse è rimasto fermo. **Pulsanti** e **Croce** riepilogano i numeri e le direzioni rilevati.
- **Interruzioni** conta i passaggi da letture valide a letture fallite. La prova non misura la latenza del gioco o la perdita di pacchetti.

Controllate infine che i due giocatori possano selezionare personaggi distinti in Path of Exile 2. Sul PC provato, per passare dai due ingressi WinMM ai due controller nel gioco è stato necessario [configurare Steam Input e avviare il client da Steam](../docs/comandi.md#riconoscimento-dei-controller).

## Tastiera del tablet

Per scrivere con Esilio 0.3.0 o 0.3.1 apri il gioco e i controller. In PowerShell 7.4 o successivo, come utente normale, avvia una volta per partita

```powershell
.\windows\Scrivi.ps1
```

Torna alla finestra del gioco e usa [Tasti → Scrivi](../docs/comandi.md#scrivere-un-nome). Il ricevitore termina alla chiusura del gioco, con Ctrl+C o allo scadere di quattro ore. Il limite è regolabile con `-Secondi`. Per giocare senza tastiera puoi lasciarlo spento. Per verificare la ricezione senza scrivere nel gioco usa invece

```powershell
.\windows\Scrivi.ps1 -Prova -Secondi 90
```

Controlla sul tablet la dicitura **Modalità prova** prima di digitare un esempio. Al termine Windows riporta solo i conteggi. La [prova automatica](tests/Scrivi.ps1) del protocollo usa dati sintetici e non richiede dispositivi.

Il [servizio Bluetooth](TestoBluetooth.cs) seleziona fino a due dispositivi HID presenti con descrizione **Exile Pad**. Verifica che il mittente sia nella lista iniziale e abbinato al PC. Se un tablet mancava all’avvio, riavvia il ricevitore. Il canale [RFCOMM Android](https://developer.android.com/reference/android/bluetooth/BluetoothDevice#createRfcommSocketToServiceRecord(java.util.UUID)) usa [autenticazione e cifratura Bluetooth](https://learn.microsoft.com/en-us/windows/win32/bluetooth/bluetooth-and-socket-options). L’app non richiede l’accesso a Internet. Il profilo HID rimane il gamepad già abbinato.

Il [ricevitore](TestoGioco.cs) accetta una sola modifica per connessione. Per dieci secondi dopo una modifica riserva il campo al tablet che ha scritto. Una conferma esplicita libera subito il turno. Serve un inserimento dello stesso tablet per confermare, entro 90 secondi dall’ultima modifica. I caratteri sono indirizzati alla finestra principale di **Path of Exile 2** soltanto quando è in primo piano. Windows non può verificare quale campo interno sia attivo. L’app non conserva la bozza alla chiusura, il ricevitore non registra i nomi e lascia invariati gli appunti.

## Video per la TV

Per monitorare la cadenza del gioco, i fotogrammi sulla TCL e la traccia stereo segui [Miracast dal monitor 2](../docs/diretto.md) o il [profilo di prova Steam Link](../docs/fluidita.md). Per gli arresti anomali consulta [Riavvii e sensori](../docs/riavvii.md). La [misura di L2](../docs/verifica.md#latenza-di-l2) isola il tratto fra Android e Windows.

Per giocare usa la [procedura sulla TV](../docs/tv.md). Include il profilo senza bordi, l’abbinamento della TV, la chiusura della sessione e il ritorno allo schermo principale.

Per elencare le uscite video attive e le frequenze disponibili in 16:9, usa il primo comando. Il secondo misura la cattura della finestra di PoE 2 e la codifica HEVC sulla GPU AMD. Richiede il gioco aperto e una versione di FFmpeg con `gfxcapture`, `vpp_amf` e `hevc_amf`.

```powershell
.\windows\Schermi.ps1
.\windows\ProvaVideo.ps1 -Secondi 5
```

Le due prove lasciano invariati gli schermi e il gioco. Il video viene scartato sul PC. Consulta [risultati e istruzioni per la TV](../docs/video.md) per provare anche H.264 o simulare l’uscita 4K.

## Prova dal divano

Per verificare prima l’isolamento della [Prova al tatto](../docs/comandi.md#prova-al-tatto), chiudi il gioco, collega entrambi i tablet via USB mantenendo il Bluetooth e apri la prova in Esilio su ciascuno. Con i due controller a riposo e ADB nel PATH, esegui

```powershell
.\windows\VerificaProva.ps1 -Tablet1 'SERIALE_USB_1' -Tablet2 'SERIALE_USB_2'
```

Il controllo è per due tablet da 1340 × 800. Al termine tocca **Fine prova** su entrambi e scollega i cavi.

Per tenere gli occhi sul televisore durante la [prova con le mani](../docs/comandi.md#prova-a-due-senza-guardare-il-tablet), avviate questo comando sul PC. Basta il Bluetooth. Potete anche eseguirlo con il gioco chiuso.

```powershell
.\windows\Computer.ps1 -ProvaDivano 60
```

Iniziate con i due tablet a riposo nella schermata di combattimento. Per 60 secondi usate i tasti guardando la TV. Per distinguere i due utenti, il primo può iniziare con due attacchi, il secondo con due schivate. Al termine confrontate il riepilogo con ciò che avete cercato di fare.

- Lo script legge soltanto lo stato dei gamepad e non invia comandi. Conta ogni nuova pressione una volta. Ignora i tasti già premuti all’avvio e subito dopo una riconnessione.
- **In movimento** conta le pressioni iniziate con la levetta sinistra inclinata oltre un quarto della corsa. **Muovi** e **Mira** contano i passaggi oltre quella soglia. Un cambio di direzione che attraversa il centro può contare come un nuovo movimento.
- **Letture con almeno due controller in uso** indica quanti giri di lettura hanno rilevato comandi contemporanei. Sono inclusi eventuali altri gamepad. I numeri WinMM possono differire dai numeri P1 e P2.
- I nomi si riferiscono alla pagina di combattimento. Per esempio, una freccia sinistra nei menu verrà contata come **Vita**. Una pressione molto rapida fra due letture può sfuggire. Il conteggio non rileva gli sguardi o l’effetto dell’abilità nel gioco.

Puoi cambiare la durata da 1 a 300 secondi. Il comando `./windows/tests/Conteggio.ps1` verifica il conteggio con dati sintetici senza richiedere tablet.

## Prova automatica di indipendenza

La prova per sviluppatori richiede i due tablet USB da 1340 × 800, entrambi collegati via Bluetooth, PowerShell 7, JDK e Android SDK come per la [compilazione](../README.md#sviluppo). Chiudi il gioco e gli altri programmi che potrebbero reagire ai gamepad. Lascia entrambi i tablet su **Gioca**, con la mira automatica attiva, senza toccarli fino al termine.

```powershell
.\windows\VerificaDue.ps1 -Tablet1 'SERIALE_USB_1' -Tablet2 'SERIALE_USB_2'
```

Lo script usa UI Automator per inviare i gesti sugli schermi Android. Le risposte viaggiano dai due gamepad al PC via Bluetooth. Lo script individua il primo tablet muovendone la levetta verso destra. Poi verifica entrambi gli ingressi WinMM durante ogni pressione e dopo il rilascio, prima separatamente e poi insieme. Il test copre anche la croce in diagonale, il rilascio sfalsato, due dita per tablet e la mira manuale indipendente.

Usa `-Prova Rapido` per quattro controlli iniziali. Sono disponibili anche `Gioca`, `Tasti` e `Mira`. Le prove `Gioca`, `Tasti` e `Tutto` richiedono Esilio 0.3.0 o 0.3.1 sui due tablet. La sequenza completa prevede 164 casi e termina sulla pagina di combattimento con mira automatica. Il file di test è temporaneo e viene rimosso da ciascun tablet. Il test non fa parte dell’APK. In caso di interruzione verifica pagina e mira prima di ripetere.

Sui due dispositivi di riferimento gli assi WinMM sono X/Y per il movimento, V/U per la mira e Z/R per LT/RT. La diagnostica riconosce le direzioni oltre la metà della corsa. I [risultati della prova](../docs/verifica.md) distinguono i segnali ricevuti da Windows dalla selezione dei personaggi nel gioco.

## Tablet associato ma assente da WinMM

Con Esilio aperto, verifica l’indirizzo **Bluetooth del tablet** nelle sue informazioni di sistema. Se il profilo HID manca, puoi richiederne l’attivazione per quella specifica associazione. Sostituisci il segnaposto con le sei coppie esadecimali separate da due punti.

```powershell
.\windows\Computer.ps1 -AbilitaHid -BluetoothTablet 'INDIRIZZO_BLUETOOTH_DEL_TABLET'
```

Windows deve già aver memorizzato e autenticato il tablet. Il comando lascia invariato il servizio se è già attivo. Riconnetti il tablet e ripeti la diagnosi.

Riferimenti tecnici · [Android Debug Bridge](https://developer.android.com/tools/adb) · [Servizio Bluetooth HID](https://learn.microsoft.com/en-us/windows/win32/api/bluetoothapis/nf-bluetoothapis-bluetoothsetservicestate) · [Lettura WinMM](https://learn.microsoft.com/en-us/windows/win32/api/joystickapi/nf-joystickapi-joygetposex)
