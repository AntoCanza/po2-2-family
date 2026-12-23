# Steam Link ed Esilio TV sulla TCL

I comandi dei due tablet arrivano al PC via Bluetooth. Steam Input li presenta a PoE 2. Steam Link porta immagine e audio alla TV attraverso la rete di casa. Durante le prove il PC e la TV erano entrambi collegati in Wi-Fi a 5 GHz allo stesso punto di accesso.

I profili sono sperimentali. La [prova di stabilità](riavvii.md) ha rilevato riavvii anomali del PC. Abbiamo provato Steam Link a [1080p](#steam-link-a-1080p-in-partita) e [1440p](#steam-link-a-1440p-in-partita) e verificato [la cooperativa a 1440p](#cooperativa-a-1440p). Manca una partita prolungata in due.

## Avvio dal divano

1. Installa **Steam Link** dal Play Store della TV. Attiva Remote Play in Steam sul PC. Seleziona il computer sulla TV e conferma l’abbinamento sul PC. Installa **EsilioTV.apk** sulla TV Android 14 o successiva. Servono Android TV, Wi-Fi Direct e il permesso **Dispositivi nelle vicinanze**.
2. Apri **Esilio TV → Steam Link**. La TV sospende l’ascolto Wi-Fi Direct prima di aprire il client. Seleziona **Comincia a giocare**. Ripeti il passaggio da Esilio TV dopo il risveglio della TV.
3. Apri Esilio sui due tablet e avvia PoE 2 dalla libreria di Steam con [Steam Input](comandi.md#riconoscimento-dei-controller). Usa **A** di P2 per unirti allo stesso account. In selezione tieni premuto **A** fino alla conferma su ciascun tablet. Passa a **Gioca** per il combattimento.
4. Mantieni in primo piano la finestra senza bordi sullo schermo 16:9. Steam può cambiare la sorgente quando cambi finestra e trasmettere il desktop e l’audio di altre applicazioni. Per concludere usa **Interrompi streaming**. Per tornare alla ricerca Miracast apri **Esilio TV → Ripristina Wi-Fi Direct**.

Per l’installazione tramite [ADB già autorizzato sulla TV](tv.md#preparazione-sulla-tcl) puoi usare `adb -s $dispositivo install -r .\tv\out\EsilioTV.apk`. Per giocare normalmente il debug wireless può rimanere spento. Per [Moonlight](tv.md) avvia il relativo server e seleziona il suo pulsante in Esilio TV. Evita due trasmissioni simultanee.

### Che cosa cambia sulla rete

Il progetto [Perigee](https://github.com/XT-Martinez/perigee#readme) segnala picchi periodici durante l’ascolto Wi-Fi Direct di alcuni televisori. Abbiamo verificato l’ipotesi sulla TCL con tre prove consecutive. Ogni prova comprende 100 ping dalla TV al router, uno ogni 210 ms, con 100 risposte.

| Ascolto Wi-Fi Direct | Mediana | 95° percentile | Massimo | Oltre 16 ms |
| --- | ---: | ---: | ---: | ---: |
| Sospeso | 1,81 ms | 2,07 ms | 3,28 ms | 0 |
| Ripristinato | 1,82 ms | 63,5 ms | 111 ms | 11 |
| Sospeso di nuovo | 1,82 ms | 2,08 ms | 2,56 ms | 0 |

Con Steam Link attivo e l’ascolto sospeso, in una verifica successiva il PC ha ricevuto 150 risposte su 150 dalla TV, con il 95% entro 7 ms e un massimo di 24 ms. I tempi comprendono andata e ritorno. Riguardano la rete locale e non misurano il tempo dal dito al pannello.

[Esilio TV](../tv/src/it/po2family/tv/GameRoom.java) usa [WifiP2pManager](https://developer.android.com/reference/android/net/wifi/p2p/WifiP2pManager) senza servizi in background né permesso Internet. Verifica prima che non ci sia un gruppo Wi-Fi Direct attivo. **Sospendi solo l’ascolto** ferma anche eventuali ricerche di servizi o dispositivi vicini. La TV può sparire dall’elenco Miracast. Il ripristino riattiva l’ascolto sospeso dall’app. Il normale Wi-Fi e i controller Bluetooth rimangono disponibili.

Per una proiezione audio e video con [Miracast](https://learn.microsoft.com/en-us/windows-hardware/drivers/display/wireless-displays--miracast-) ripristina prima l’ascolto e usa **Win + K** sul PC. Windows può usare anche la [rete esistente](https://learn.microsoft.com/en-us/windows-hardware/design/device-experiences/wireless-projection-implementing-over-existing-network) con ricevitori compatibili. La connessione diretta indicata da Steam Link non prova la presenza di un collegamento radio Wi-Fi Direct. Consulta le [misure Miracast e la procedura per il monitor 2](diretto.md).

## Steam Link a 1080p in partita

Per ripetere la prova a 60 FPS, chiudi la proiezione Miracast, lascia il monitor HDMI esteso a destra dell’LG e apri Steam Link da Esilio TV. La TV in prova era collegata al router a 5 GHz, con l’ascolto Wi-Fi Direct sospeso. I tablet restano collegati via Bluetooth al PC anche se Steam Link sulla TV indica che non rileva controller.

1. In PowerShell 7 esegui `.\windows\FullHD.ps1` per verificare il desktop, poi `.\windows\FullHD.ps1 -Applica` per impostare il solo HDMI a 1920 × 1080 nella sessione corrente. Usa `-Modello` se l’emulatore è diverso da `28E850`. Il comando conserva il monitor principale e la frequenza del secondo monitor, prossima a 60 Hz. Il driver può inviare un segnale 4K all’emulatore anche quando il gioco lavora in Full HD. Su questo PC Windows aveva ripristinato il desktop 4K alla chiusura di Miracast.
2. Sulla TV scegli **Impostazioni → Streaming → Personalizza**. In **Video** imposta **Bilanciato**, **1920 × 1080**, **59,94 FPS** e decodifica hardware attiva. Lascia disattivati HEVC e AV1 per questa prova. In **Rete** seleziona **20 MBit/s** e latenza ridotta attiva. Il limite è un massimo configurato. La banda effettiva varia con la scena.
3. Avvia PoE 2 tramite Steam e mantieni il gioco in primo piano. Se resta sull’LG, [sposta la finestra sul monitor 2](diretto.md#avvio). Seleziona **Comincia a giocare** sulla TCL. Se vedi bande nere o il desktop ultrawide, riporta il gioco in primo piano sul PC e verifica di nuovo l’immagine sulla TV. Steam può mostrare il desktop e l’audio di altre applicazioni quando il gioco perde il focus.

Il registro locale `Steam/logs/streaming_log.txt` ha mostrato una prima cattura del desktop LG a 1920 × 804. Riportando in primo piano il gioco, Steam ha selezionato la cattura DirectX 12 e la TCL ha ricevuto l’immagine intera a 1920 × 1080. Durante la transizione da una sorgente 4K a 1080p il server ha segnalato una codifica AMD AMF troppo lenta ed è passato a H.264 con libx264 sulla CPU, quattro thread e profilo a bassa latenza. La TV ha continuato a decodificare in hardware. Il messaggio riguarda questa sessione.

| The Riverbank, un personaggio | Durata | FPS PC | FPS superficie TV | Intervallo massimo TV | Intervalli TV oltre 45 ms | Interruzioni audio segnalate |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Miracast](diretto.md), 1080p | 45 s | 60,00 | 34,91 | 166,69 ms | 278 | 0 |
| Steam Link, 1080p bilanciato | 65 s | 59,90 | 56,19 | 33,40 ms | 0 | 0 |
| Steam Link, seconda misura | 60 s | 59,43 | 55,72 | 116,69 ms | 11 | 0 |
| Steam Link, terza misura | 60 s | 59,85 | 57,04 | 66,70 ms | 1 | 0 |

Il primo campione di Steam Link comprende la ripresa dalla pausa, movimento e attacchi. Windows ha letto entrambi i gamepad, con comandi da uno solo. Le prove sono nella stessa zona, con azioni e durate diverse. La cadenza della superficie video sulla TCL descrive la fluidità, mentre nitidezza e ritardo dal tocco vanno valutati dal divano. I contatori audio sono gli underrun del mixer per Miracast e gli XRuns AAudio per Steam Link.

Il secondo campione ha incluso anche l’esecuzione dei test locali degli script. Sul PC ci sono stati cinque intervalli oltre 45 ms e un massimo di 150,22 ms. Ripetendo la misura senza quei test, si sono osservati due intervalli oltre 45 ms e un massimo di 64,19 ms sul PC. Mancano dati per attribuire gli scatti a una sola causa. In un campione di 75 secondi con il desktop HDMI Full HD, la Radeon ha riportato 179 W di media, 211 W di massimo e 76 °C di picco sul sensore hotspot. Le letture riguardano la sola scheda video.

## Steam Link a 1440p in partita

Per provare una risoluzione intermedia tra Full HD e 4K, riparti dalla configurazione a 1080p e metti in pausa il gioco prima di cambiare il desktop. La risoluzione 2560 × 1440 offre il 78% di pixel in più rispetto a 1920 × 1080.

1. In PowerShell 7 esegui `.\windows\FullHD.ps1 -Altezza 1440` per verificare la compatibilità e `.\windows\FullHD.ps1 -Altezza 1440 -Applica` per cambiare il desktop HDMI per la sessione corrente. Nella prova l’HDMI è rimasto a 59,94 Hz e l’LG a 3440 × 1440 e 160 Hz.
2. Nella personalizzazione di Steam Link scegli **2560 × 1440**, **59,94 FPS**, **Bilanciato**, H.264 con decodifica hardware e rete a latenza ridotta. Alza il limite a **30 Mb/s**. La banda effettiva dipende dalla scena. Riporta PoE 2 in primo piano dopo aver avviato lo streaming.
3. Per tornare al profilo precedente usa `.\windows\FullHD.ps1 -Altezza 1080 -Applica` sul PC e ripristina **1920 × 1080** e **20 Mb/s** sulla TV.

**Come verificare la risoluzione sulla TCL.** Il registro di Steam riporta `Video size: 2560x1440` e `output size: 1920x1080`. La seconda misura coincide con lo spazio logico dell’interfaccia Android. In `adb -s $dispositivo shell dumpsys SurfaceFlinger`, cerca la superficie video di Steam Link in `HWC layers`. Sulla TCL il compositore hardware (`DEVICE`) usa un’area sorgente di 2560 × 1440 e un’area di destinazione di 3840 × 2160. La TV ingrandisce il video a tutto pannello. La superficie di 1280 × 256 appartiene alla grafica sovrapposta.

Steam ha iniziato a codificare la cattura DirectX 12 con AMD AMF. Dopo circa 16 secondi ha segnalato una codifica lenta ed è passato a libx264 sulla CPU con quattro thread. Le misure iniziano dopo il cambio. La decodifica sulla TCL è rimasta hardware.

| Un personaggio | Durata | FPS PC | FPS superficie TV | Intervallo massimo TV | Intervalli TV oltre 45 ms | Aumento XRuns |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Prima misura | 65 s | 59,91 | 56,34 | 50,02 ms | 2 | 0 |
| Seconda misura | 60 s | 59,70 | 55,54 | 116,69 ms | 8 | 0 |
| Terza misura | 60 s | 59,76 | 55,52 | 83,37 ms | 9 | 0 |

In circa 185 secondi per profilo, la superficie video ha presentato in media **55,8 FPS a 1440p** e **56,3 FPS a 1080p**. Gli intervalli oltre 45 ms sono stati 19 contro 12. Il PC ha mantenuto in media 59,8 FPS a 1440p con otto intervalli oltre 45 ms, di cui uno di 121,66 ms. I contatori audio a 48 kHz sono avanzati in tutti e tre i campioni senza nuovi XRuns. Durante un controllo di 42 secondi Windows ha visto entrambi i gamepad, con comandi da uno solo.

Su 120 letture a 1440p la Radeon ha indicato 211 W di media, 233 W di massimo e 81 °C di picco sul sensore hotspot. Le letture riguardano la sola scheda. Le azioni e le scene variano fra le prove e cambia anche il limite di banda. Questi dati non isolano l’effetto della sola risoluzione e non misurano il ritardo dal tocco alla TV.

### Dettagli grafici a 1440p

Controlla **Options → Graphics** sul PC o con **Menu** alla scelta dei personaggi. Il gioco usa DirectX 12 a schermo intero senza bordi. La risoluzione massima di rendering è 2560 × 1440, con risoluzione dinamica, riduzione dinamica delle particelle e obiettivo di 60 FPS. Nelle scene più pesanti la risoluzione interna può scendere anche se Steam continua a trasmettere 1440p.

Il profilo provato usa texture **High**, filtro anisotropico **16×**, **Shadows + Global Illumination**, ombre solari, numero di luci e dettaglio dell’acqua su **High**. Il gioco consente di portare **Shadow + GI Quality** da **High** a **Ultra**. Alla scelta dei personaggi abbiamo confrontato due campioni di 19 secondi, tenendo il limite di 60 FPS e lo stesso flusso Steam Link.

| Ombre e illuminazione globale | FPS PC | Tempo per fotogramma, 95° percentile | Utilizzo medio GPU | Potenza media scheda | Picco hotspot |
| --- | ---: | ---: | ---: | ---: | ---: |
| High | 59,90 | 17,31 ms | 72% | 228 W | 81 °C |
| Ultra | 59,93 | 17,28 ms | 83% | 276 W | 89 °C |

Con Ultra la differenza visiva era lieve nelle immagini ricevute sulla TCL e la scheda ha assorbito in media 48 W in più. Abbiamo quindi mantenuto **High**. Le misure riguardano il menu con due personaggi. Il confronto visivo è soggettivo e manca una prova di Ultra in combattimento.

### Cooperativa a 1440p

Per aggiungere P2 a una partita iniziata in singolo, [torna alla scelta dei personaggi](comandi.md#preparare-la-cooperativa-sul-pc). Nella prova abbiamo selezionato un Druido per P1 e una Ranger per P2 sullo stesso account. La TCL ha mostrato i due indicatori e le due barre dei comandi. Abbiamo mantenuto il profilo **High** a 1440p con limite di 30 Mb/s e statistiche nascoste.

| Campione | FPS PC | FPS superficie TV | Intervallo massimo PC | Intervallo massimo TV | Intervalli TV oltre 45 ms | Aumento XRuns | Potenza media scheda |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 80 s | 59,90 | 56,27 | 22,09 ms | 50,05 ms | 2 | 0 | 227 W |
| 60 s | 59,90 | 56,62 | 18,96 ms | 33,57 ms | 0 | 0 | 231 W |

Durante il primo campione Windows ha rilevato movimenti e attacchi da entrambi i tablet, senza sovrapposizioni fra i comandi dei due. Anche nel secondo campione i comandi sono arrivati a turno. In entrambi i campioni i due gamepad sono rimasti collegati. Questi contatori indicano i comandi letti sul PC. Per rilevarli insieme al video, avvia `.\windows\Computer.ps1 -ProvaDivano 60` in un’altra sessione di PowerShell mentre esegui `ConfrontaTV.ps1`. I numeri WinMM possono differire dai numeri P1 e P2 assegnati dal gioco.

In una prova separata, a personaggi fermi e con la pagina **Tasti** aperta su entrambi i tablet, abbiamo simulato su Android due pressioni simultanee di due secondi sul tasto **L2**. Windows ha registrato 127 letture con entrambi i grilletti attivi in un intervallo di 1,98 secondi, poi entrambi rilasciati. Sulla TCL entrambe le barre sono passate alla seconda serie di abilità e sono tornate alla prima al rilascio. La prova verifica il comando simultaneo. Rimane da valutare la risposta durante un combattimento prolungato con entrambi i giocatori attivi.

Durante l’ingresso in zona, prima dei campioni, il client Steam Link ha segnalato un fotogramma rimasto nel decoder per 278 ms e un recupero dopo sette fotogrammi. Il registro del PC contiene anche avvisi `VBV underflow` dell’encoder x264. Questi avvisi da soli non permettono di attribuire gli scatti alla rete.

## Profili e risultati

Per la priorità alla risposta abbiamo provato Steam Link con video **Veloce**, H.264 hardware, 1920 × 1080 a circa 60 FPS e 10 Mb/s, rete a latenza ridotta, audio stereo a 48 kHz, buffer da 40 ms, microfono e statistiche disattivati. L’emulatore HDMI continua a ricevere 3840 × 2160 a 59,94 Hz. Ridurre la risoluzione del flusso lascia invariata la risoluzione del desktop.

Per vedere le quattro opzioni gestite dal profilo grafico usa `.\windows\GraficaTV.ps1`. A gioco chiuso puoi applicare `-Applica -Fps 60` oppure `-Applica -Fps 30`. Lo script conserva i valori iniziali in `.run/grafica-poe2.json`, imposta il limite FPS, la riduzione dinamica delle particelle e la risoluzione degli effetti a schermo. Per tornare ai quattro valori iniziali usa `-Ripristina`. Il monitor è gestito separatamente da [SchermoGioco](tv.md#avviare-la-partita).

| Steam Link, scena di accesso | Durata | FPS PC | FPS superficie TV | Intervallo massimo TV | Intervalli TV oltre 45 ms | Aumento XRuns |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 30 FPS, ascolto attivo | 25 s | 30,00 | 28,27 | 166,72 ms | 28 | 0 |
| 30 FPS, ascolto sospeso | 25 s | 30,00 | 30,00 | 50,05 ms | 48 | 0 |
| 60 FPS, ascolto sospeso | 25 s | 59,94 | 54,22 | 66,67 ms | 5 | 0 |
| 60 FPS, ascolto sospeso | 75 s | 59,94 | 56,55 | 50,05 ms | 6 | 0 |

La riduzione dei picchi di rete non elimina ogni irregolarità. A 30 FPS l’intervallo atteso è 33,33 ms, a 60 FPS è 16,67 ms. Nella prova più lunga nessun intervallo del gioco sul PC ha superato 25 ms. Sulla superficie video Android 253 intervalli hanno superato 25 ms. La traccia AAudio è avanzata senza incremento del contatore XRuns. Serve comunque l’ascolto in salotto per valutare l’audio.

Prima di intervenire sul Wi-Fi Direct, con Moonlight e HEVC in partita, abbiamo misurato 45,64 FPS sulla TV a 2160p e 80 Mb/s, 49,98 a 1440p e 25 Mb/s, 48,54 a 1080p e 10 Mb/s. Con la cadenza bilanciata a 1080p siamo arrivati a 53,99 FPS, con un intervallo massimo di 133,33 ms. Il confronto con Steam Link richiede la stessa scena e lo stesso stato Wi-Fi Direct. Manca la ripetizione con Moonlight dopo la correzione.

## Ripetere le letture

Con il dispositivo autorizzato selezionato tramite `$dispositivo` e la TV in primo piano, lascia spente le statistiche. Evita di acquisire schermate durante la misura.

```powershell
.\windows\LatenzaTV.ps1 -Dispositivo $dispositivo -Campioni 100
.\windows\ConfrontaTV.ps1 -Dispositivo $dispositivo -Secondi 60 -SteamLink | ConvertTo-Json -Depth 6
```

[LatenzaTV](../windows/LatenzaTV.ps1) richiede lo stesso gateway IPv4 privato su PC e TV. [ConfrontaTV](../windows/ConfrontaTV.ps1) avvia PresentMon, legge i tempi di SurfaceFlinger per la superficie video ed esamina i contatori audio. Con Steam Link usa AAudio e ignora la superficie delle statistiche. Per Moonlight ometti `-SteamLink`. Il suo contatore AudioFlinger usa unità diverse. Le letture dipendono dal formato dei dati del firmware Android.
