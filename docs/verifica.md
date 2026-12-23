# Prova dei due tablet

Le prove hanno coinvolto un Samsung Galaxy Tab A11 e un Galaxy Tab A7 Lite, entrambi a 1340 × 800. I tablet erano collegati allo stesso PC Windows come gamepad Bluetooth HID. L’USB serviva a riprodurre i gesti sui due schermi tramite ADB.

## Cooperativa su Steam Link

Con Esilio 0.3.1 la [prova a 1440p](fluidita.md#cooperativa-a-1440p) ha confermato il controllo dei due personaggi e il cambio simultaneo delle barre con L2.

## Prove precedenti con Esilio 0.3.0

Abbiamo aggiornato l’A11 e l’A7 Lite sopra la versione precedente. Il confronto SHA-256 dei due pacchetti installati con l’APK firmato ha dato lo stesso risultato. Dopo l’aggiornamento Windows ha rilevato di nuovo entrambi i controller.

Nella sessione di [prova del ricevitore](../windows/Leggimi.md#tastiera-del-tablet) sull’A11, il PC ha confermato una verifica e un testo. Il contatore ha registrato zero cancellazioni e zero conferme con Invio. Non è stato scritto nulla in PoE 2. La ricezione del testo dall’A7 Lite e la risposta dei campi del gioco restano da verificare. I [test Windows](../windows/tests/Scrivi.ps1) coprono anche errori, passaggio tra giocatori, tempo di attesa e conferma esplicita. Il [test Android](../android/tests/GameTextTest.java) controlla la codifica, gli accenti e i limiti.

I [test Java della gestione del tocco](../android/tests/TouchStateTest.java) sono passati sulla JVM. Verificano le posizioni dei comandi nella [pagina Tasti](comandi.md#pagina-tasti), la separazione delle zone attive e le scorciatoie **L1** e **R2** in **Gioca**. Su entrambe le pagine il test a tre dita simula movimento, **L2** e **R2** insieme. Rilascia prima **L2**, poi **R2** e verifica che il movimento continui fino al sollevamento dell’ultimo dito.

La [prova automatica sui due tablet](../windows/VerificaDue.ps1) prevede **164 casi ancora da eseguire** per questa versione. I 4 controlli iniziali sono seguiti da 64 prove di combattimento, 76 della pagina **Tasti** e 20 della mira. Le nuove prove coprono le due scorciatoie da sole, in movimento e con la seconda barra, oltre a entrambi i versi di ciascun asse delle levette. La sequenza completa usa fino a due dita su ciascun tablet. La combinazione a tre dita richiede anche una verifica manuale.

## Prova al tatto

Con **Esilio 0.2.0**, a gioco chiuso ed entrambi i tablet in [Prova al tatto](comandi.md#prova-al-tatto), [VerificaProva.ps1](../windows/VerificaProva.ps1) ha riprodotto sei gesti su ciascun tablet. La sequenza comprendeva **Muovi → Attacca → Schiva → Vita → Zaino → Menu**.

Nelle **149 coppie di letture WinMM** i sei assi di ciascun controller sono rimasti invariati. Windows non ha rilevato pulsanti premuti, direzioni della croce o interruzioni del collegamento durante la prova.

Su entrambi i dispositivi Esilio ha segnalato **Voce italiana** disponibile. Restano da verificare dal divano la comprensibilità dei nomi con l’audio del gioco e la possibilità di distinguere le due voci.

## Comandi ricevuti da Windows

Con Esilio 0.2.0 la ripetizione completa ha superato **142 prove su 142** con 10.164 coppie di letture, almeno 30 consecutive nello stato previsto e zero errori. Al termine entrambi i tablet sono tornati alla mira automatica. In questa sessione l’A11 corrispondeva al secondo ingresso WinMM e l’A7 Lite al primo.

Con Esilio 0.1.0 e il gioco chiuso, [VerificaDue.ps1](../windows/VerificaDue.ps1) ha superato **142 prove su 142**. Ha raccolto 11.178 coppie di letture WinMM. In ciascuna prova ha osservato lo stato previsto su entrambi i controller per almeno 30 letture consecutive e il ritorno a riposo al termine. Non sono stati osservati comandi sul controller sbagliato o tasti rimasti premuti.

| Gruppo | Prove | Esempi |
| --- | ---: | --- |
| Riconoscimento e controlli iniziali | 4 | Identificazione dei due ingressi, comandi contemporanei e rilascio sfalsato |
| Combattimento con mira automatica | 54 | Movimento, attacco, schivata, fiasche, interazione, abilità, seconda barra, inventario e menu |
| Pagina Tasti | 64 | Pulsanti, croce e diagonali, levette, grilletti e dorsali |
| Impostazioni di mira | 20 | Mira manuale su un solo tablet, poi su entrambi e ritorno alla mira automatica |

Una prova tiene premuto l’attacco su entrambi i tablet, poi lo rilascia sul primo mentre il secondo continua ad attaccare. Altre combinano due tocchi per tablet, ad esempio movimento e schivata in due direzioni diverse. Per la versione attuale segui le [istruzioni per Windows](../windows/Leggimi.md#prova-automatica-di-indipendenza). La sequenza completa controlla che entrambi i tablet abbiano Esilio 0.3.0 prima di inviare gesti alle nuove coordinate.

Letture consecutive dello stesso stato possono corrispondere allo stesso rapporto Bluetooth. Questi numeri non misurano la latenza o il tasso di perdita dei pacchetti. La prova sui dispositivi copre fino a due tocchi simultanei su ciascun tablet. I [test della logica di tocco](../android/tests/TouchStateTest.java) includono anche movimento, attacco e cura con tre dita.

## Cooperativa in Path of Exile 2

Con il client autonomo avviato direttamente, il gioco segnalava che non rilevava controller supportati. Avviando il medesimo client dalla libreria di Steam con [Steam Input](comandi.md#riconoscimento-dei-controller), il gioco ha elencato due controller.

1. L’A11 ha spostato la selezione del giocatore 1.
2. Sull’A7 Lite, **Interagisci** ha attivato la cooperativa locale sullo stesso account. La levetta dell’A7 Lite ha spostato solo la selezione del giocatore 2.
3. Muovendo le due levette in direzioni opposte e poi invertendole, ciascuna colonna ha seguito il tablet previsto.

## In partita

Il druido e la Ranger sono entrati insieme in **The Riverbank** sullo stesso account. In questa sessione l’A11 controllava P1 (giallo) e l’A7 Lite P2 (azzurro). I personaggi erano a mani nude. La casella R1 del druido era vuota e vi è stato [assegnato l’attacco base](comandi.md#assegnare-lattacco) prima della prova.

| Comando | Risultato osservato |
| --- | --- |
| Muovi, Attacca, Schiva | Ciascun tablet ha fatto muovere, colpire a vuoto e rotolare solo il proprio personaggio. |
| Barra II | Tenendo premuto il tasto sul primo tablet cambiava solo la barra di P1. Ripetendo sul secondo cambiava solo quella di P2. |
| Zaino | I pannelli si aprivano separatamente. Il druido si è mosso e ha attaccato mentre la Ranger teneva l’inventario aperto. Con entrambi gli inventari aperti il gioco si è messo in pausa. |
| Menu | Su ciascun tablet ha aperto il menu di pausa comune. |

Con vita e mana pieni non è stato verificato l’effetto delle fiasche. I personaggi non avevano ancora abilità su X e Y. Il test iniziale non copre il danno contro avversari o l’aggancio dei bersagli con l’arco.

### Grilletti e forma d’orso

In una successiva prova da remoto con **Esilio 0.2.0**, l’A11 controllava il druido di P1. **R2** ha attivato la forma d’orso. Tenendo premuto **L2** è comparsa la seconda barra di P1. Al rilascio è tornata la prima barra. Le abilità assegnate dipendono dal personaggio.

Windows ha letto i due grilletti su assi separati. Ciascun asse è passato da 0 a 65.535 alla pressione del rispettivo grilletto. Durante la prova non sono state rilevate pressioni sui tasti di P2.

## Prova dal divano

Con Esilio 0.2.0 e il gioco riavviato sullo schermo HDMI senza bordi, il primo tablet ha selezionato il druido. Il secondo è entrato in cooperativa e ha selezionato la Ranger. Sulla TCL erano visibili entrambi i personaggi e le barre dei comandi. I due giocatori hanno confermato di riuscire a giocare guardando il televisore senza abbassare lo sguardo sui tablet.

Durante 90 secondi con i tablet scollegati dall’USB, Windows ha letto entrambi i controller, con **105 letture di uso simultaneo e zero interruzioni**. Un dispositivo ha registrato nove inizi di movimento, l’altro un inizio di movimento, quattro schivate e due pressioni di Vita. Nessuna pressione di Attacca in quella finestra. Le 105 letture possono comprendere più campioni dello stesso gesto. La prova non conteggia le intenzioni né gli eventuali tocchi sbagliati.

## Latenza di L2

Esilio 0.3.1 dà priorità alle pressioni, ai rilasci e all’inizio e fine di un movimento. Durante il movimento [ReportPacer](../android/src/it/po2family/pad/ReportPacer.java) conserva il campione più recente della levetta entro un intervallo di 24 ms. Lo stato invariato viene ripetuto ogni 500 ms. Le posizioni dei tasti sono quelle della 0.3.0.

Misura esplorativa di sei pressioni valide per tablet e versione nella schermata **Tasti**. Sono riportati il tempo mediano e il massimo dall’avvio del gesto sintetico in Android al primo campione premuto in Windows.

| Tablet | Esilio 0.3.0 | Esilio 0.3.1 | Margine stimato degli orologi nella 0.3.1 |
| --- | ---: | ---: | ---: |
| A11 | 52,9 / 96,6 ms | 50,0 / 58,5 ms | ±6,1 ms |
| A7 Lite | 62,7 / 72,8 ms | 46,9 / 68,3 ms | ±5,1 ms |

Il tempo comprende UI Automator, Esilio, Bluetooth e il campionamento WinMM. Sono esclusi il sensore tattile, Steam Input, il motore di gioco e la trasmissione. Pochi campioni non bastano a dimostrare un miglioramento dovuto solo alla versione. Il percorso video è misurato [separatamente](fluidita.md).

Per ripetere la prova usa Android SDK, JDK e un tablet autorizzato via ADB a 1340 × 800. Apri **Tasti** o **Gioca**. Il primo comando verifica pagina e sincronizzazione senza pressioni. Il secondo preme davvero L2. Chiudi i giochi e lascia entrambi i controller a riposo.

```powershell
.\windows\ProvaL2.ps1 -Tablet $tablet -SoloVerifica
.\windows\ProvaL2.ps1 -Tablet $tablet -Campioni 6
```

[ProvaL2](../windows/ProvaL2.ps1) compila una [sonda temporanea](../android/tests/EsilioLatency.java) separata dal controller, la invia al tablet e la rimuove al termine. La stima fra gli orologi usa il viaggio più breve di 14 scambi prima e dopo il blocco di pressioni. Il parametro facoltativo `-ProvaInGioco` consente la pressione con PoE 2 aperto e va usato in una zona sicura.
