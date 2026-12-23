# PoE 2 dal secondo monitor alla TCL con Miracast

Il PC esegue il gioco sul desktop HDMI a 1920 × 1080. Windows duplica quel desktop sul ricevitore Miracast della TCL a 60 Hz. Il monitor principale resta indipendente. La TV riproduce anche l’audio delle altre applicazioni che usano la stessa uscita di Windows. Prima di giocare sospendi video e musica in sottofondo.

I tablet comunicano con il PC tramite Bluetooth. Steam Input traduce i comandi dei due gamepad. Per questa modalità puoi lasciare chiusi Steam Link, Moonlight e Sunshine. PoE 2 continua a usare Internet.

## Avvio

1. A gioco chiuso, controlla che l’emulatore HDMI sia collegato. Nelle impostazioni schermo di Windows posizionalo a destra del monitor principale, allineato in alto. Se hai sospeso l’ascolto wireless da Esilio TV, scegli **Ripristina Wi-Fi Direct**.
2. Premi **Win + K** sul PC e seleziona la TCL. Al primo invito verifica il nome del PC e accetta sulla TV entro circa 20 secondi. Scegli **Estendi** sul PC. Devono comparire tre uscite distinte prima di duplicare solo le due secondarie.
3. Esegui i comandi seguenti con PowerShell 7 dalla radice del progetto. Il modello `28E850` identifica l’emulatore di prova. Usa `-Modello` se è diverso. Il primo comando mostra gli schermi, il secondo verifica la compatibilità e il terzo applica la configurazione alla sessione corrente. Se il duplicato è già attivo, lo script verifica le uscite e le lascia invariate.

```powershell
.\windows\Schermi.ps1
.\windows\DuplicaTV.ps1
.\windows\DuplicaTV.ps1 -Applica
.\windows\SegnaleTV.ps1 -Audio -Secondi 20
```

4. Verifica che il punto passi al centro in coincidenza con il suono ogni due secondi. **Esc** chiude la prova. Il comando usa l’uscita audio predefinita e lascia invariato il volume. Per provare la sola TV prima della duplicazione usa `-Wireless` con lo schermo in modalità Estendi.
5. Seleziona l’uscita del gioco a finestra senza bordi. Sul PC provato l’indice di PoE 2 è **1** per l’emulatore, che Windows chiama monitor **2**. Verifica l’indice in gioco prima di riutilizzarlo altrove. Avvia PoE 2 dalla libreria Steam e segui le [istruzioni per la cooperativa](comandi.md).

```powershell
.\windows\SchermoGioco.ps1 -Miracast -Uscita 1
.\windows\GraficaTV.ps1 -Applica -Fps 60
```

Per terminare chiudi PoE 2 e usa **Win + K → Disconnetti**. Verifica gli schermi con `Schermi.ps1`. Per recuperare i valori video di prima della proiezione usa `SchermoGioco.ps1 -Miracast -Ripristina` a gioco chiuso. L’eventuale backup HDMI precedente resta separato. Per le quattro voci grafiche usa `GraficaTV.ps1 -Ripristina` se hai applicato quel profilo. Se il PC si riavvia improvvisamente, interrompi la prova e [controlla i registri](riavvii.md).

## Riscontri sulla TCL C8L

La TV ha esposto a Windows il nome **Beyond TV** e una connessione indicata come HDMI. Per riconoscerla lo script controlla anche il driver Miracast. I due adattatori hanno sorgenti diverse, con la stessa posizione e dimensione del desktop in modalità clone. Il metodo usa la [duplicazione virtuale di Windows](https://learn.microsoft.com/en-us/windows-hardware/drivers/display/ccd-example-code) e [SetDisplayConfig](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setdisplayconfig) senza salvare il profilo nel database di Windows.

| Uscita | Desktop | Segnale | Hz |
| --- | --- | --- | ---: |
| LG principale | 3440 × 1440 | 3440 × 1440 | 160 |
| Emulatore HDMI | 1920 × 1080 | 3840 × 2160 | 60 |
| TCL Miracast | 1920 × 1080 | 1920 × 1080 | 60 |

Durante il primo cambio di modalità la sessione si è chiusa dopo il ripristino immediato. Dopo la riconnessione abbiamo verificato la configurazione con le modalità virtuali di Windows e atteso quattro secondi prima del controllo. La TV ha ricevuto video AVC e audio AAC stereo a 48 kHz. Il gruppo Wi-Fi Direct risultava attivo, la connessione di controllo sulla porta TCP locale 7236 usava quell’interfaccia e il contatore dei byte trasmessi avanzava durante la prova.

| Punto animato, circa 15 s per misura | FPS sulla superficie TV | Intervallo massimo | Intervalli oltre 45 ms |
| --- | ---: | ---: | ---: |
| TV estesa, 1440p a 30 Hz | 25,30 | 166,68 ms | 128 |
| Duplicato HDMI, 1080p a 60 Hz | 36,76 | 166,70 ms | 108 |

Il riferimento usa un timer Windows e ridisegna una regione dello schermo. La cadenza può variare anche alla sorgente. In ciascun controllo audio di tre secondi il contatore avanzava senza aumento degli underrun. Dal divano il suono è risultato sincronizzato con il punto nella prima prova. Queste letture non misurano il ritardo fra tocco e immagine.

## Misura in gioco

Per la sola diagnostica serve una TV autorizzata in ADB. Imposta `$dispositivo` sul dispositivo TV corrente. Usa `-Adb` per specificare il percorso di ADB se necessario. Puoi tenere le statistiche a video disattivate.

```powershell
.\windows\ConfrontaTV.ps1 -Dispositivo $dispositivo -Secondi 45 -Miracast | ConvertTo-Json -Depth 6
```

Il confronto usa PresentMon per il processo del gioco, SurfaceFlinger per la superficie video di Miracast e AudioFlinger per la traccia del ricevitore TCL. Confronta scene uguali e controlla la durata effettiva di ogni misura prima di interpretare i dati. Le altre prove sono in [Steam Link e Moonlight](fluidita.md).

La [sonda sperimentale per un gruppo autonomo](../experiments/direct-tv/README.md) serve solo a documentare due tentativi falliti di usare la TV come client Wi-Fi Direct di un gruppo creato dal PC. Miracast funziona senza quella sonda.
