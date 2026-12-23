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

## Verificare il carico del gruppo di continuità

Per l’[EPYC NYTRO da 1500 VA](https://www.justepyc.com/it/ups/18-158-epyc-nytro-ups-onda-sinusoidale-pura.html) la potenza attiva nominale è **900 W**. Applicando il [margine raccomandato da EPYC](https://www.justepyc.com/it/content/26-gruppo-di-continuita-per-pc-quale-scegliere) si ottiene un obiettivo di **720 W complessivi** (80%). La soglia di intervento delle protezioni è una questione distinta. Conta il consumo effettivo di tutti gli apparecchi collegati. La potenza di targa dell’alimentatore indica la sua capacità.

1. Leggi la barra **LOAD** a destra sul display. La barra a sinistra indica la carica della batteria. Annota il carico a riposo e durante l’uso normale. Evita prove di distacco dalla rete elettrica.
2. Per confrontare i dati dell’UPS con i campioni della Radeon, collega la porta USB dati posteriore al PC con il cavo fornito. Usa PowerMaster+ per il monitoraggio. Conserva i dati sul PC e confronta gli orari con quelli dei riavvii.
3. I codici **F14** e **A64** indicano sovraccarico. Se compaiono, interrompi la prova e segui le istruzioni del [manuale NYTRO, pagine 2 e 3](https://justepyc.com/download/manuali/UPS/NYTRO/Manuale%20NYTRO%20versione%20web-ITA_Rev%202026-06.pdf#page=2). Se anche il monitor è collegato all’UPS, annota se si spegne la sua spia di alimentazione o si perde solo il segnale video.

Per una prova separata su un sistema stabile, il [profilo di gioco in AMD Adrenalin](https://www.amd.com/en/resources/support-articles/faqs/DH3-020.html) consente di regolare il limite di potenza della GPU su schede compatibili. Sulla Radeon provata il driver ha riportato un valore di serie dello 0% e un minimo di −10%. La percentuale si applica al limite della GPU. Il risparmio sul carico totale dell’UPS va misurato a parità di scena e FPS.

### Confrontare lo storico di una presa Tapo

Prima di interpretare i watt, annota dove si trova la presa. A monte del gruppo misura l’ingresso dell’UPS, incluse perdite e possibile ricarica. Se alimenta solo il PC a valle, lascia fuori eventuali altri apparecchi collegati all’UPS. Per confrontare il carico totale con la capacità di uscita usa anche l’indicatore **LOAD** del gruppo.

Nell’app seleziona la presa, espandi i dati di consumo e apri il grafico giornaliero della **potenza in W**. Se disponibile esporta i dati e confronta gli orari locali con le ultime righe del gioco prima degli avvii. Conserva esportazioni e schermate fuori dal repository. La [guida TP-Link](https://www.tp-link.com/it/support/faq/3490/) descrive un aggiornamento della lettura corrente ogni 5 secondi e intervalli minimi di 5 minuti per il grafico giornaliero. Un valore massimo osservato non esclude picchi più brevi.

Verifica anche eventuali notifiche e la soglia della funzione **Power Protection** sui modelli compatibili. Questa funzione può interrompere l’alimentazione della presa. Per limitare il consumo della GPU usa il profilo grafico. Evita prove di spegnimento della presa durante l’uso del PC.

## Come isolare la frequenza

Con `-VerificaHz`, [Schermi](../windows/Schermi.ps1) usa [SDC_VALIDATE](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setdisplayconfig) senza applicare le combinazioni proposte. Windows ha accettato i segnali attuali, 60/60 e 120/60 Hz con gli stessi desktop. La validazione controlla la compatibilità della configurazione. La stabilità richiede una prova reale.

Prima di riprovare, verifica modello e cablaggio dell’alimentatore con le istruzioni del produttore e controlla che i profili hardware siano di serie. Con il PC stabile, procedi per gradi. Interrompi al primo segno di instabilità.

1. Tieni chiusi gioco e trasmissione. Registra le frequenze attuali e i sensori.
2. Con entrambe le uscite attive imposta 60 Hz per ciascuna da **Impostazioni → Sistema → Schermo → Schermo avanzato**. Rileggi i rapporti effettivi con Schermi. Windows può mostrare valori arrotondati.
3. Confronta la stessa scena a parità di risoluzione e limite FPS, prima con sola uscita di gioco e poi con entrambe a 60 Hz. Aggiungi lo streaming solo dopo la verifica locale. Ripristina la frequenza originale dell’LG separatamente quando il PC è stabile.
4. Annota eventuali errori prima di considerare altre modifiche. Un solo tentativo riuscito è un dato preliminare.
