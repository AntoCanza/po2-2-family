# PoE 2 sulla TV con Moonlight e Sunshine

Per la [prova di Steam Link, Esilio TV e le misure aggiornate](fluidita.md) usa la guida dedicata. I risultati 4K in questa pagina riguardano il profilo iniziale. Prima di fare altre prove su un PC che si riavvia da solo, leggi la [diagnostica](riavvii.md).

I due tablet comandano il PC tramite Bluetooth. Steam Input traduce i due gamepad per il client di PoE 2. La Radeon invia lo schermo dedicato a Sunshine, che trasmette video e audio a Moonlight sulla TCL. I due personaggi condividono la stessa inquadratura.

**Per la partita successiva** lascia collegato l’emulatore HDMI e accendi la TV. Apri Esilio sui due tablet, poi segui [Avviare la partita](#avviare-la-partita). Il debug wireless serve solo alla configurazione assistita e alle misure.

## Preparazione sul PC

Apri PowerShell 7 nella radice di questo progetto. Il profilo di riferimento usa una Radeon RX 7900 XT, due monitor sulla stessa scheda, Windows in modalità **Estendi** e una TV Google TV in rete locale. L’LG resta principale a 3440 × 1440 e 160 Hz. L’emulatore HDMI 28E850 offre 3840 × 2160 a 59,94 Hz. Il limite di 80 FPS del gioco è gestito da Adrenalin. Lo streaming punta a 60 FPS.

```powershell
.\windows\Schermi.ps1
.\windows\VerificaTV.ps1 -Modello 28E850
.\windows\PreparaTV.ps1 -ScaricaMoonlight
.\windows\PreparaTV.ps1 -ScaricaMoonlight -Verifica
```

[VerificaTV](../windows/VerificaTV.ps1) richiede un solo HDMI attivo del modello indicato, secondario, con desktop e segnale corrispondenti a 1080p, 1440p o 2160p. Se usi un altro modello specifica `-Modello` con il suo nome nei comandi interessati. [PreparaTV](../windows/PreparaTV.ps1) prepara [Sunshine portatile](https://github.com/SunshineStream/Sunshine/releases/tag/v2026.914.233613) in `.run`. Verifica SHA-256, ricava l’uscita da una breve esecuzione locale e configura un solo elemento **Esilio - PoE 2**. Lascia intatti i profili esistenti. Con `-Verifica` esegue soltanto i controlli locali.

Il profilo punta alla cartella di lavoro e a PowerShell con percorsi assoluti. Evita di spostarli. Tratta `.run` come privata. Vi risiedono profilo, log, chiavi di abbinamento e copia locale delle sole impostazioni video interessate. Il repository contiene gli script e le impronte delle dipendenze esterne.

## Preparazione sulla TCL

Installa **Moonlight Game Streaming** dal Play Store, oppure usa l’[APK ufficiale nonRoot v12.2](https://github.com/moonlight-stream/moonlight-android/releases/tag/v12.2) scaricato e verificato da `-ScaricaMoonlight`. Per l’installazione tramite [ADB](https://developer.android.com/tools/adb?hl=it), abilita temporaneamente il debug wireless nelle opzioni sviluppatore della TV sulla rete di casa. Usa le porte effettivamente indicate dalla TCL. La porta di abbinamento può essere diversa da quella di connessione. Se la TV è già autorizzata salta l’abbinamento. Sostituisci i segnaposto.

```powershell
adb mdns services
adb pair INDIRIZZO_TV:PORTA_ABBINAMENTO
adb connect INDIRIZZO_TV:PORTA_CONNESSIONE
adb devices -l
$dispositivo = 'INDIRIZZO_TV:PORTA_CONNESSIONE'
adb -s $dispositivo shell pm list features | Select-String leanback
adb -s $dispositivo install -r .run\Moonlight-v12.2.apk
```

Prima dell’installazione controlla che il destinatario sia la TV. Il progetto usa la versione Android di Moonlight senza root. Sulla TCL abbiamo scelto **3840 × 2160, 60 FPS, HEVC, SDR, stereo** e 80 Mb/s nel selettore del client. Per confrontare le prestazioni, abilita temporaneamente le statistiche in Moonlight.

## Avviare la partita

1. Apri Esilio su entrambi i tablet. Controlla i due gamepad in [Windows](../windows/Leggimi.md#verifica-in-due) e la [configurazione di Steam Input](comandi.md#riconoscimento-dei-controller).
2. Con PoE 2 chiuso, verifica che l’emulatore sia attivo. Imposta il profilo senza bordi. Sul PC provato l’uscita 0 è l’LG e l’uscita 1 è l’HDMI. È un indice del gioco che può differire dalla numerazione di Windows.
3. Avvia la trasmissione come utente normale. Il comando resta aperto. Sostituisci il segnaposto con il singolo indirizzo IPv4 locale della TV.

```powershell
.\windows\SchermoGioco.ps1 -Modello 28E850 -Uscita 1
$tv = 'INDIRIZZO_TV'
.\windows\Trasmetti.ps1 -TV $tv -ConsentiTV
```

**Primo collegamento**. Aggiungi `-Abbina` all’ultima riga per la prima associazione. Apri Moonlight, seleziona **Esilio** o aggiungi l’IP locale del PC e inserisci nel terminale il codice mostrato sulla TV. In alternativa aggiungi anche `-Dispositivo $dispositivo` per leggere il codice da Moonlight sulla TV già autorizzata via ADB. Il programma accetta una sola associazione per avvio e controlla la provenienza della richiesta. L’abbinamento di Moonlight è separato da quello di ADB.

### Entrare in cooperativa

1. In Moonlight apri **Esilio - PoE 2**. Se appare **Riprendi sessione**, scegli questa voce. Dovresti vedere il desktop 16:9 dedicato. Avvia PoE 2 dalla libreria Steam e lascialo in primo piano. Il riquadro di Moonlight avvia la visualizzazione del secondo schermo. L’avvio di PoE 2 da Steam permette al gioco di ricevere i due controller.
2. Verifica nelle opzioni video del gioco la selezione di **28E850** e **Windowed Fullscreen**. Se hai inserito l’emulatore a gioco aperto, esci e riavvia PoE 2. Una finestra massimizzata su questa uscita misurava 3840 × 2071 e mostrava le barre di Windows. Dopo il riavvio il log DirectX 12 ha confermato 28E850 e l’immagine sulla TCL occupava l’intero quadro.
3. Alla scelta dei personaggi premi **Interagisci** sul primo tablet per passare ai comandi gamepad e sul secondo per **Press A to Join**. Per giocare sullo stesso account selezionate personaggi diversi della stessa lega e confermate su entrambi. Prima di cominciare provate [i comandi al tatto](comandi.md#prova-al-tatto).

[SchermoGioco](../windows/SchermoGioco.ps1) modifica solo larghezza, altezza, schermo intero, finestra senza bordi, nome e identificatore dell’uscita. Conserva il primo profilo in `.run/schermo-poe2.json` fino al ripristino. La prova di andata e ritorno ha restituito un file di configurazione con lo stesso SHA-256 di partenza.

## Vedere solo il gioco

Sunshine cattura **tutto lo schermo dedicato** e il mix audio dell’uscita Windows. Anche finestre, notifiche e altri suoni su quelle uscite possono arrivare in salotto. Lascia libero il secondo desktop. Le [prove della sola finestra](video.md) con FFmpeg misurano il PC e scartano il flusso.

[Trasmetti](../windows/Trasmetti.ps1) controlla la destinazione prima di aprire la sessione e ricontrolla periodicamente l’HDMI. Il controllo non è istantaneo. **Lascia collegato l’emulatore fino alla chiusura di Sunshine.** Il profilo disabilita input remoto, modifiche del desktop, installazione dei driver audio Steam e UPnP. La gestione web è limitata al PC.

## Rete e chiusura

Il parametro `-ConsentiTV` è specifico per il PC di prova. Windows aveva creato due blocchi automatici in ingresso per la copia portatile di Sunshine. [ReteTV](../windows/ReteTV.ps1) richiede due regole di blocco locali previste, una rete domestica IPv4 di tipo `192.168.x.0/24`, profilo pubblico, firewall attivo e blocco predefinito in ingresso. Se le condizioni differiscono, lo script si ferma. Se il firewall permette già lo streaming sulla tua rete locale, ometti `-ConsentiTV`. Al primo avvio su un PC nuovo controlla le regole create da Windows prima di usare questa opzione.

Con conferma amministratore, il processo di supervisione crea due permessi per il solo eseguibile verificato, l’interfaccia e l’indirizzo locale del PC e il singolo IP della TV. Sospende i due blocchi automatici. Sono ammesse TCP 47984, 47989 e 48010 e UDP 47998, 47999, 48000, 48002 e 48010. La porta 47990 è esclusa. Il router resta invariato. In caso di consenso generale dato in precedenza, `-RipristinaBlocco` di ReteTV serve a riportare le sole due regole automatiche compatibili a Block prima della prova.

**Per chiudere**, esci dal gioco e ferma [Trasmetti](../windows/Trasmetti.ps1) sul PC con Ctrl+C. Puoi anche usare il primo comando seguente da una seconda console. Il secondo ripristina il profilo video del monitor principale a gioco chiuso.

```powershell
.\windows\ChiudiTV.ps1
.\windows\SchermoGioco.ps1 -Ripristina
```

[ChiudiTV](../windows/ChiudiTV.ps1) verifica percorso, versione e sessione utente del processo. Tornare alla home della TV lascia attivo Sunshine. Alla chiusura di Sunshine, ReteTV riabilita i blocchi e rimuove i permessi temporanei. Abbiamo verificato il ripristino in una sessione di prova. In caso di arresto improvviso del PC o del processo di supervisione, controlla il firewall prima di ripartire. Le due regole automatiche devono essere attive con azione Block, senza regole `Esilio-Prova-*` residue.

Se il supervisore si è interrotto per mancanza di alimentazione o riavvio, a Sunshine spento esegui `.\windows\RipristinaReteTV.ps1 -WhatIf`. Se risultano regole residue, esegui [RipristinaReteTV](../windows/RipristinaReteTV.ps1) come amministratore senza `-WhatIf`. Controlla la coppia di blocchi attivi e l’assenza di permessi temporanei. Lo script riguarda esclusivamente la copia portatile prevista.

## Audio e statistiche

Per giocare lasciamo **disattivate** le voci **Mostra le statistiche delle performance durante la trasmissione** e **Mostra un messaggio sulla latenza dopo la trasmissione**. Per una misura metti in pausa dal tablet, premi Indietro sulla TV, torna all’ingranaggio di Moonlight e attiva solo la prima voce in fondo alle impostazioni. Seleziona **Esilio → Esilio - PoE 2 → Riprendi sessione**. Al termine ripeti la sequenza togliendo la spunta. PoE 2 resta aperto sul PC.

Durante una prova la TV era impostata sugli altoparlanti, senza muto. Sul PC il gioco e Sunshine mostravano segnale sulla stessa uscita. Sunshine indicava Opus stereo a 48 kHz. Android segnalava la riproduzione avviata, ma nel mixer AudioFlinger la traccia di Moonlight risultava inattiva con contatore a zero. La riconnessione di Moonlight a gioco aperto ha riattivato la traccia e il contatore ha ripreso ad avanzare. La causa iniziale del blocco resta da determinare.

Con ADB autorizzato sulla TCL e Moonlight in primo piano puoi verificare l’audio anche senza statistiche. Per il secondo comando abilita le statistiche in italiano. Al termine puoi spegnere il debug wireless.

```powershell
.\windows\VerificaAudioTV.ps1 -Dispositivo $dispositivo
.\windows\MisuraTV.ps1 -Dispositivo $dispositivo -Campioni 20 | ConvertTo-Json -Depth 6
```

[VerificaAudioTV](../windows/VerificaAudioTV.ps1) controlla lo stato e l’avanzamento della traccia del processo Moonlight fra due letture del mixer. Dipende dal formato Android della TV provata. Non registra audio. Se i due indicatori sono veri, verifica comunque l’ascolto dal divano. Se restano falsi, prova a scollegare e riprendere la trasmissione mantenendo il gioco in pausa.

## Misure sulla TCL C8L

[MisuraTV](../windows/MisuraTV.ps1) legge il riquadro di Moonlight. PC e TV erano connessi in Wi-Fi. Il profilo usava HEVC hardware AMD, SDR BT.709 a 8 bit e decoder `c2.mtk.hevc.decoder`. Per il confronto iniziale abbiamo raccolto sei campioni per formato con due personaggi nella stessa zona, gioco in pausa in finestra massimizzata, desktop 4K. L’ultima riga riguarda la prova sul divano dopo il riavvio a 3840 × 2160 senza bordi.

| Video ricevuto | Mb/s selezionati | Campioni | FPS resi medi | Rete ms | Codifica ms | Decodifica ms | Scarti di rete |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1920 × 1080 | 20 | 6 | 59,35 | 20,00 | 5,62 | 4,16 | 0% |
| 2560 × 1440 | 40 | 6 | 60,36 | 25,83 | 16,13 | 5,01 | 0% |
| 3840 × 2160 | 80 | 6 | 59,95 | 7,67 | 10,03 | 6,58 | 0% |
| 3840 × 2160 in cooperativa | 80 | 20 | 59,91 | 10,65 | 10,55 | 6,86 | 0% |

Il bitrate selezionato è quello del client. Per esempio, a 80 Mb/s Sunshine ha indicato circa 63 Mb/s per l’encoder. Negli ultimi 20 campioni gli FPS resi vanno da 59,26 a 60,40 e la latenza media di rete riportata da 5 a 16 ms. Subito dopo l’ingresso in zona un blocco precedente di otto campioni mostrava un picco di codifica di **422,2 ms** e una media di 67,6 ms. Possibili scatti anche senza scarti di rete. Una media su intervalli brevi può superare i 60 FPS richiesti.

Queste prime misure riguardano il flusso. Il gioco può applicare upscaling interno. Questi valori non misurano gli FPS distinti prodotti dal motore, la latenza completa dal dito allo schermo o la fluidità in uno scontro affollato. La rete può variare fra prove. Per il riscontro sui controller vedi la [prova a due](verifica.md#prova-dal-divano).

## Distinguere una pausa da uno scatto

Se compare il menu di pausa, controlla prima i tasti. Se audio o video si bloccano senza menu, confronta i tempi prima e dopo la trasmissione. Per queste verifiche lascia le statistiche spente. Esegui i due comandi in due finestre PowerShell durante la stessa scena di gioco.

```powershell
.\windows\Computer.ps1 -ProvaDivano 60 -OrariPausa
.\windows\ConfrontaTV.ps1 -Dispositivo $dispositivo -Secondi 60 | ConvertTo-Json -Depth 6
```

[Computer](../windows/Computer.ps1) stampa l’ora di ogni nuova pressione di Menu o Zaino su ciascun ingresso WinMM. Identifica prima i tablet con due azioni diverse. Nella prima osservazione di 200 secondi abbiamo contato cinque pressioni di Zaino e nessuna di Menu. In una seconda di 145 secondi l’ingresso dell’A7 Lite ha inviato due pressioni di Menu distanti 4,3 secondi. Nessuna interruzione WinMM nelle due prove. Il conteggio da solo non distingue un tocco voluto da un contatto involontario. Con entrambi gli inventari aperti il gioco può andare in pausa.

[ConfrontaTV](../windows/ConfrontaTV.ps1) avvia le tre letture con ThreadJob. Le finestre temporali si sovrappongono ma possono avere estremi leggermente diversi.

- [CadenzaPC](../windows/CadenzaPC.ps1) usa la CLI [PresentMon](https://github.com/GameTechDev/PresentMon/blob/main/README-ConsoleApplication.md) di Adrenalin con il solo processo di PoE 2 e metriche v1. Per un’altra installazione specifica `-PresentMon`. **Gioco** misura gli intervalli fra le chiamate Present. Per la lettura aggiuntiva **Schermo PC** richiama direttamente CadenzaPC con `-ConSchermo`. Nelle prove in modalità Composed Flip il tracciamento completo ha contato meno chiamate. Per le misure successive abbiamo usato il tracciamento minimo.
- [CadenzaTV](../windows/CadenzaTV.ps1) misura gli intervalli di presentazione della superficie di Moonlight letti da SurfaceFlinger tramite ADB. Il contatore del decoder può essere vicino a 60 anche quando la visualizzazione è irregolare. Controlla la durata coperta e i segmenti persi. Il dato non include le elaborazioni successive del pannello.
- **Audio** controlla l’avanzamento della traccia e la variazione del contatore Underruns di Android. Il valore non equivale al numero di interruzioni udibili.

Con il profilo 4K da 80 Mb/s, una prima osservazione di sei secondi ha rilevato circa 26 presentazioni al secondo sul PC in modalità Composed Flip. Le prove successive hanno mostrato risultati molto diversi.

| Durata | Presentazioni del gioco/s | Intervallo massimo PC | FPS sulla superficie TV | Intervallo massimo TV |
| --- | ---: | ---: | ---: | ---: |
| 30 s, cambio di modalità sul PC | 64,02 | 100,35 ms | 54,46 | 50 ms |
| 40 s, Independent Flip | 66,29 | 33,56 ms | 53,05 | 350 ms |
| 30 s, Independent Flip | 66,46 | 33,35 ms | 51,19 | 766,67 ms |

Durante una lettura separata di 130 secondi un intervallo da 516,67 ms sulla TV coincideva con un aumento del contatore audio. In 100 ping locali il 95° percentile è stato 25 ms verso il router e 66 ms verso la TV, con picco di 151 ms verso la TV. Il ping include il percorso di ritorno. Questi dati indicano irregolarità anche dopo la presentazione del gioco sul PC. Per isolare rete e ricevitore occorre ripetere la misura nella stessa scena, variando un’impostazione alla volta. Un primo confronto possibile è la [cadenza bilanciata di Moonlight](https://github.com/moonlight-stream/moonlight-docs/wiki/Frequently-Asked-Questions#what-do-the-frame-pacing-options-on-the-android-client-mean), seguito da un bitrate inferiore.

Riferimenti · [Configurazione Sunshine](https://docs.lizardbyte.dev/projects/sunshine/latest/md_docs_2configuration.html) · [Guida a Moonlight](https://github.com/moonlight-stream/moonlight-docs/wiki/Setup-Guide) · [Moonlight Android 12.2](https://github.com/moonlight-stream/moonlight-android/blob/v12.2/app/src/main/java/com/limelight/Game.java) · [Regole di Windows Firewall](https://learn.microsoft.com/en-us/windows/security/operating-system-security/network-security/windows-firewall/rules)
