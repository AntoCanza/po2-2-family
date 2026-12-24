# Salotto · PoE 2 sulla TCL

Il profilo salvato usa **Steam Link a 2560 × 1440 e 59,94 FPS**, limite di 30 Mb/s e dettagli alti. Esilio su ciascun tablet invia i comandi al PC via Bluetooth. Steam Input li presenta al gioco. Il video e l’audio passano sulla rete Wi-Fi di casa a 5 GHz. Nella [prova in due](#cooperativa-a-1440p) abbiamo misurato circa 56,4 FPS sulla TV. Resta da verificare la stabilità prolungata, anche per i [riavvii precedenti](riavvii.md).

## Prima della partita

1. Collega l’emulatore HDMI alla Radeon. In Windows scegli **Estendi**, lascia l’LG principale e allinea il bordo superiore dell’HDMI a destra dell’LG. Su questo PC l’emulatore è il monitor 2 e corrisponde all’uscita 1 di PoE 2. Il desktop del gioco è 2560 × 1440 a 59,94 Hz anche se Windows indica un segnale HDMI 3840 × 2160. L’LG resta a 3440 × 1440 e 160 Hz.
2. Con PoE 2 chiuso, apri PowerShell 7 nella cartella del repository ed esegui `.\windows\Salotto.ps1 -Applica`. Puoi ripetere il comando dopo un riavvio di Windows o se cambia il desktop. Il comando usa il [profilo salvato](../config/Salotto.psd1), imposta il secondo desktop per la sessione e aggiorna le sole voci video di PoE 2. Senza `-Applica` legge soltanto lo stato e indica le differenze nel file, che durante la partita può riportare la risoluzione precedente. Su un altro PC verifica prima modello e indice di uscita e specifica `-Modello` e `-Uscita`.
3. Sulla TCL installa **Steam Link** dal Play Store e [SofaStream](https://github.com/AntoCanza/po2-2-family/releases) per Android TV 14 o successivo. In Steam sul PC abilita Remote Play. Al primo avvio abbina la TV al PC. In **SofaStream** concedi **Dispositivi nelle vicinanze** e scegli **Avvia Steam Link**. Ripeti il passaggio da SofaStream dopo ogni risveglio della TV.
4. Su entrambi i tablet apri Esilio. Avvia PoE 2 dalla libreria di Steam con [Steam Input](comandi.md#riconoscimento-dei-controller) e scegli **Comincia a giocare** sulla TCL. Se il gioco resta sull’LG, selezionalo e usa **Win + Maiusc + Freccia destra** per [spostare la finestra](https://support.microsoft.com/it-it/accessibility/windows/keyboard-shortcuts-in-windows). Mantieni il gioco in primo piano. Steam può trasmettere il desktop e l’audio delle altre applicazioni quando cambi finestra.
5. [Aggiungi P2](comandi.md#preparare-la-cooperativa-sul-pc) con **A** sul secondo tablet alla scelta dei personaggi. Scegliete due personaggi diversi della stessa lega e tenete premuto **A** per circa un secondo su ciascun tablet. I comandi arrivano direttamente al PC anche se Steam Link sulla TCL indica che non rileva controller.

## Impostazioni sulla TCL

![Icona adattiva e riquadro di SofaStream visualizzati dal sistema Android della TCL](sofastream.png)

**SofaStream 0.2.0** aggiorna Esilio TV senza richiedere la disinstallazione. Cerca il triangolo bianco con le onde turchesi. Il pulsante **Avvia Steam Link** apre il client già abbinato al PC. I tablet mantengono l’app Esilio.

L’[icona](../tv/res/drawable/ic_tv.xml) e il [riquadro](../tv/res/drawable/banner.xml) usano lo stesso [simbolo vettoriale](../tv/res/drawable/stream_mark.xml). La TCL ha restituito un’icona adattiva e un riquadro di 320 × 180 pixel. Per il disegno abbiamo seguito le [linee guida di Android TV](https://developer.android.com/design/ui/tv/guides/system/tv-app-icon-guidelines).

Le preferenze restano nell’app Steam Link. Lo script Windows mostra i valori di riferimento e non configura il televisore. In **Impostazioni → Streaming → Personalizza** verifica questi valori alla prima installazione o dopo un ripristino dell’app.

| Sezione | Impostazioni |
| --- | --- |
| Video | Bilanciato, 2560 × 1440, 59,94 FPS, decodifica hardware attiva, HEVC e AV1 disattivati per usare H.264 |
| Rete | Latenza ridotta attiva e massimo 30 Mb/s. La banda effettiva varia con la scena |
| Audio e statistiche | Stereo e statistiche nascoste |

La trasmissione è rimasta in H.264. Nella prova Steam è passato dalla codifica AMD AMF a libx264 sulla CPU dopo aver segnalato una codifica lenta. Il client Android ha continuato a decodificare in hardware. Il profilo lascia a Steam la scelta del codificatore.

**SofaStream** sospende l’ascolto Wi-Fi Direct prima di aprire Steam Link. In 100 ping dalla TV al router, il 95° percentile è sceso da 63,5 ms con ascolto attivo a circa 2 ms con ascolto sospeso. Dopo **Interrompi streaming**, scegli **Ripristina Wi-Fi Direct** in SofaStream se desideri usare la proiezione wireless. L’app controlla che non ci sia un gruppo attivo e usa [WifiP2pManager](https://developer.android.com/reference/android/net/wifi/p2p/WifiP2pManager). Per giocare il debug wireless può rimanere spento.

Per ripristinare sul PC le opzioni del gioco precedenti, chiudi PoE 2 ed esegui `.\windows\Salotto.ps1 -Ripristina`. La prima modifica salva le sole voci interessate in `.run/prima-salotto.json`, escluso da Git. Conserva la copia su quel PC. Il ripristino lascia invariati i desktop Windows e le preferenze della TV.

## Verifiche sul televisore

In `Steam/logs/streaming_log.txt` la cattura del gioco deve essere a 2560 × 1440. Il campo `output size: 1920x1080` coincide con lo spazio logico di Android. Su questa TCL la sezione `HWC layers` di `adb -s $dispositivo shell dumpsys SurfaceFlinger` mostra il video di Steam Link con area sorgente 2560 × 1440 e destinazione 3840 × 2160. Il pannello ingrandisce il video. La superficie 1280 × 256 appartiene alla grafica sovrapposta.

Con un personaggio, in circa 185 secondi per profilo, abbiamo misurato 55,8 FPS sulla TV a 1440p con limite di 30 Mb/s e 56,3 FPS a 1080p con limite di 20 Mb/s. Gli intervalli oltre 45 ms sono stati 19 e 12 rispettivamente. Le scene e le azioni differivano. Le letture descrivono la cadenza video e non misurano il ritardo dal tocco alla TV.

## Dettagli grafici a 1440p

Controlla **Options → Graphics** sul PC o con **Menu** alla scelta dei personaggi. Il gioco usa DirectX 12 a schermo intero senza bordi. La risoluzione massima di rendering è 2560 × 1440, con risoluzione dinamica, riduzione dinamica delle particelle e obiettivo di 60 FPS. Nelle scene più pesanti la risoluzione interna può scendere anche se Steam continua a trasmettere 1440p.

Il profilo provato usa texture **High**, filtro anisotropico **16×**, **Shadows + Global Illumination**, ombre solari, numero di luci e dettaglio dell’acqua su **High**. Il gioco consente di portare **Shadow + GI Quality** da **High** a **Ultra**. Alla scelta dei personaggi abbiamo confrontato due campioni di 19 secondi, tenendo il limite di 60 FPS e lo stesso flusso Steam Link.

| Ombre e illuminazione globale | FPS PC | Tempo per fotogramma, 95° percentile | Utilizzo medio GPU | Potenza media scheda | Picco hotspot |
| --- | ---: | ---: | ---: | ---: | ---: |
| High | 59,90 | 17,31 ms | 72% | 228 W | 81 °C |
| Ultra | 59,93 | 17,28 ms | 83% | 276 W | 89 °C |

Con Ultra la differenza visiva era lieve nelle immagini ricevute sulla TCL e la scheda ha assorbito in media 48 W in più. Abbiamo quindi mantenuto **High**. Le misure riguardano il menu con due personaggi. Il confronto visivo è soggettivo e manca una prova di Ultra in combattimento.

## Cooperativa a 1440p

Per aggiungere P2 a una partita iniziata in singolo, [torna alla scelta dei personaggi](comandi.md#preparare-la-cooperativa-sul-pc). Nella prova abbiamo selezionato un Druido per P1 e una Ranger per P2 sullo stesso account. La TCL ha mostrato i due indicatori e le due barre dei comandi. Abbiamo mantenuto il profilo **High** a 1440p con limite di 30 Mb/s e statistiche nascoste.

| Campione | FPS PC | FPS superficie TV | Intervallo massimo PC | Intervallo massimo TV | Intervalli TV oltre 45 ms | Aumento XRuns | Potenza media scheda |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 80 s | 59,90 | 56,27 | 22,09 ms | 50,05 ms | 2 | 0 | 227 W |
| 60 s | 59,90 | 56,62 | 18,96 ms | 33,57 ms | 0 | 0 | 231 W |

Durante il primo campione Windows ha rilevato movimenti e attacchi da entrambi i tablet, senza sovrapposizioni fra i comandi dei due. Anche nel secondo campione i comandi sono arrivati a turno. In entrambi i campioni i due gamepad sono rimasti collegati. Questi contatori indicano i comandi letti sul PC. Per rilevarli insieme al video, avvia `.\windows\Computer.ps1 -ProvaDivano 60` in un’altra sessione di PowerShell mentre esegui `ConfrontaTV.ps1`. I numeri WinMM possono differire dai numeri P1 e P2 assegnati dal gioco.

In una prova separata, a personaggi fermi e con la pagina **Tasti** aperta su entrambi i tablet, abbiamo simulato su Android due pressioni simultanee di due secondi sul tasto **L2**. Windows ha registrato 127 letture con entrambi i grilletti attivi in un intervallo di 1,98 secondi, poi entrambi rilasciati. Sulla TCL entrambe le barre sono passate alla seconda serie di abilità e sono tornate alla prima al rilascio. La prova verifica il comando simultaneo. Rimane da valutare la risposta durante un combattimento prolungato con entrambi i giocatori attivi.

Durante l’ingresso in zona, prima dei campioni, il client Steam Link ha segnalato un fotogramma rimasto nel decoder per 278 ms e un recupero dopo sette fotogrammi. Il registro del PC contiene anche avvisi `VBV underflow` dell’encoder x264. Questi avvisi da soli non permettono di attribuire gli scatti alla rete.

## Ripetere le letture

Per la diagnosi serve una TCL autorizzata via ADB e selezionata tramite `$dispositivo`. Con il gioco in primo piano e le statistiche spente, evita di acquisire schermate durante la misura.

```powershell
.\windows\LatenzaTV.ps1 -Dispositivo $dispositivo -Campioni 100
.\windows\ConfrontaTV.ps1 -Dispositivo $dispositivo -Secondi 60 | ConvertTo-Json -Depth 6
```

[LatenzaTV](../windows/LatenzaTV.ps1) richiede lo stesso gateway IPv4 privato su PC e TV. [ConfrontaTV](../windows/ConfrontaTV.ps1) avvia PresentMon, legge i tempi della superficie video di Steam Link e controlla i contatori audio AAudio. Le letture dipendono dal formato dei dati del firmware Android.
