# Riavvii durante la trasmissione

Se il PC si spegne o riparte durante la partita, interrompi la prova e salva il lavoro aperto. Evita altri tentativi sotto carico finché non hai verificato i registri. Se era attivo Sunshine, controlla il [ripristino delle regole temporanee](tv.md#rete-e-chiusura).

## Ricostruire gli eventi

Apri PowerShell 7 nella radice del progetto. Le letture seguenti lasciano invariati gli schermi e le impostazioni.

```powershell
.\windows\Riavvii.ps1 | Format-List
.\windows\Schermi.ps1
.\windows\Schermi.ps1 -VerificaHz
```

[Riavvii](../windows/Riavvii.ps1) confronta gli eventi 41 con gli ultimi tre minuti di registri di PoE 2 e Steam. Usa `-Giorno` per una data diversa e `-LogGioco` o `-LogSteam` per log in altre posizioni. Le ultime righe del gioco possono andare perse. Un campo vuoto può indicare che un registro manca, è stato ruotato o non contiene righe riconoscibili. L’orario del 41 è quello del nuovo avvio. Il cambio di cattura di Steam riguarda la sorgente del flusso. Il segnale inviato dal PC al monitor può rimanere invariato.

Nel registro **Sistema** verifica anche WHEA, Display 4101, BugCheck 1001, volmgr 46 e 161, arresti richiesti 1074 ed eventuali file di dump. In **Applicazione** confronta la data del file associato ai rapporti LiveKernelEvent con quella del riavvio. Windows può ripresentare rapporti vecchi. Evita di pubblicare file di dump e registri integrali.

## Riscontro sulla configurazione di prova

| Evento | Ultima attività registrata | Uscite |
| --- | --- | --- |
| Primo | Generazione di The Riverbank in DirectX 12 | Solo LG, prima dell’aggiunta dell’emulatore e della prova Steam Link |
| Secondo | Ritorno in primo piano e passaggio della cattura da 3440 × 1440 a 3840 × 2160 | LG 160 Hz e HDMI 59,94 Hz |
| Terzo | Generazione di The Riverbank in DirectX 12 | Stesse due uscite, Steam Link 1080p |

Il primo e il terzo caricamento si sono interrotti prima della riga di fine caricamento. Altri tre caricamenti della stessa zona sono riusciti, anche con due uscite. Nei tre eventi 41 mancavano un codice di arresto e una pressione prolungata. Non risultavano nuovi errori WHEA né un minidump attribuibile ai tre casi. L’installazione del driver Radeon è cambiata fra il primo e il secondo episodio.

La presenza di due monitor non spiega il primo episodio. Due frequenze diverse possono essere una variabile da isolare negli altri due. I dati non permettono di attribuire il guasto alla scheda video, all’alimentatore o al gioco. [Microsoft descrive le verifiche per l’evento 41 con valori a zero](https://learn.microsoft.com/en-us/troubleshoot/windows-client/performance/event-id-41-restart#scenario-3-the-computer-is-unresponsive-or-randomly-restarts-and-event-id-41-isnt-recorded-or-the-event-id-41-entry-lists-error-code-values-of-zero).

## Misurare senza cambiare profilo

```powershell
.\windows\SensoriRadeon.ps1 -Secondi 60 -Registra | Format-Table
```

[SensoriRadeon](../windows/SensoriRadeon.ps1) campiona una volta al secondo la prima Radeon attiva con [sensori AMD ADL](https://github.com/GPUOpen-LibrariesAndSDKs/display-library/blob/master/include/adl_defines.h) compatibili. Le colonne non disponibili restano vuote. Con `-Registra` crea un CSV in `%LOCALAPPDATA%\Esilio\Diagnostica` e forza il salvataggio a ogni riga. Senza il parametro mostra i valori solo nella console. Il comando termina alla scadenza o con Ctrl+C. Non installa driver o attività pianificate.

Nella prova successiva al riavvio, con i due monitor attivi e PoE 2 chiuso, in 60 secondi il punto più caldo della GPU ha raggiunto 79 °C e la potenza della scheda ha raggiunto 227 W. Le letture di un secondo non rilevano necessariamente i picchi più brevi. Il consumo della scheda è solo una parte del carico sull’alimentatore.

## Come isolare la frequenza

Con `-VerificaHz`, [Schermi](../windows/Schermi.ps1) usa [SDC_VALIDATE](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setdisplayconfig) senza applicare le combinazioni proposte. Windows ha accettato i segnali attuali, 60/60 e 120/60 Hz con gli stessi desktop. La validazione controlla la compatibilità della configurazione. La stabilità richiede una prova reale.

Prima di riprovare, verifica modello e cablaggio dell’alimentatore con le istruzioni del produttore e controlla che i profili hardware siano di serie. Con il PC stabile, procedi per gradi. Interrompi al primo segno di instabilità.

1. Tieni chiusi gioco e trasmissione. Registra le frequenze attuali e i sensori.
2. Con entrambe le uscite attive imposta 60 Hz per ciascuna da **Impostazioni → Sistema → Schermo → Schermo avanzato**. Rileggi i rapporti effettivi con Schermi. Windows può mostrare valori arrotondati.
3. Confronta la stessa scena a parità di risoluzione e limite FPS, prima con sola uscita di gioco e poi con entrambe a 60 Hz. Aggiungi lo streaming solo dopo la verifica locale. Ripristina la frequenza originale dell’LG separatamente quando il PC è stabile.
4. Annota eventuali errori prima di considerare altre modifiche. Un solo tentativo riuscito è un dato preliminare.
