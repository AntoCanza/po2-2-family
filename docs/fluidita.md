# Steam Link ed Esilio TV sulla TCL

I comandi dei due tablet arrivano al PC via Bluetooth. Steam Input li presenta a PoE 2. Steam Link porta immagine e audio alla TV attraverso la rete di casa. Durante le prove il PC e la TV erano entrambi collegati in Wi-Fi a 5 GHz allo stesso punto di accesso.

Il profilo qui sotto è sperimentale. La [prova di stabilità](riavvii.md) ha rilevato riavvii anomali del PC. La misura con Steam Link copre la schermata animata di accesso e la prova dei comandi arriva alla selezione in cooperativa. Manca una partita prolungata con il nuovo profilo.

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
