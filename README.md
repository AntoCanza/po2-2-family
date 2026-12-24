# Esilio · PoE 2 in famiglia

Due tablet Android diventano due gamepad Bluetooth per **Path of Exile 2 in cooperativa locale su PC**. Appoggia il tablet in orizzontale sulle gambe. Tieni un dito nella metà sinistra per muoverti e l’altro nella metà destra per attaccare. I tasti per la vita e la schivata arrivano fino agli angoli inferiori per ritrovarli al tatto.

[![Schermata dell’app con la mira automatica attiva sul primo tablet](docs/combattimento.png)](docs/combattimento.png)

In **Esilio 0.3.1**, apri [Tasti](docs/comandi.md#pagina-tasti) per trovare **L1, L2, R1, R2, A, B, X, Y**, la croce e le due levette con i relativi clic. Le posizioni sono pensate per usare da uno a tre dita. Per inserire un nome usa [Tasti → Scrivi](docs/comandi.md#scrivere-un-nome). Questa funzione sperimentale richiede il [ricevitore Bluetooth di Windows](windows/Leggimi.md#tastiera-del-tablet).

**Tutto spento e vuoi giocare?** Segui i [cinque passaggi per avviare la partita](docs/fluidita.md#da-tutto-spento) con i dispositivi già configurati.

## Prima partita

1. Installa lo stesso [APK di prova](https://github.com/AntoCanza/po2-2-family/releases) sui due tablet. Servono Android 12 o successivo, multitocco e supporto Bluetooth HID in modalità periferica. Il layout è progettato per gli schermi da 1340 × 800 dei Samsung Galaxy Tab A11 e A7 Lite.
2. Segui la [configurazione per Windows](windows/Leggimi.md). Abbina un tablet alla volta al PC e conferma i codici sui due dispositivi se coincidono. In **Giocatore ⚙** seleziona il numero del giocatore. La configurazione USB può compilare il profilo e l’indirizzo del PC al primo avvio.
3. Esegui la [prova a due](windows/Leggimi.md#verifica-in-due). Tieni Esilio in primo piano su entrambi i tablet. I comandi viaggiano via Bluetooth direttamente al PC. Sulla TCL usa [Salotto a 1440p con Steam Link](docs/fluidita.md). Leggi anche le [verifiche in caso di riavvii](docs/riavvii.md).
4. [Configura Steam Input](docs/comandi.md#riconoscimento-dei-controller) e avvia il gioco dalla libreria di Steam. Alla scelta dei personaggi, quando compare **P2 · Press A to Join**, tocca **Interagisci** sul secondo tablet. Scegliete due personaggi diversi della stessa lega e [assegnate le abilità](docs/comandi.md#comandi-di-combattimento).

**Mira automatica** è attiva all’installazione. La levetta destra resta a riposo e PoE 2 decide il bersaglio secondo l’abilità. Per orientare i colpi vai in **Giocatore ⚙**, togli la spunta a **Mira automatica** e premi **Salva**. Compare una [zona di mira separata](docs/mira-manuale.png). Ciascuno può scegliere in autonomia.

## Profilo Salotto

[![SofaStream sulla TV con il simbolo Play e le onde di trasmissione](docs/sofastream.png)](docs/fluidita.md)

Durante la [prima configurazione](docs/fluidita.md#prima-configurazione) crea il collegamento desktop con `.\windows\Partita.ps1 -CreaCollegamento` da PowerShell 7. Per le partite successive fai doppio clic su **PoE 2 - Salotto**. Il collegamento applica il [profilo](config/Salotto.psd1) a 2560 × 1440 con dettagli alti e limite di 60 FPS, poi avvia il gioco tramite Steam e controlla che occupi tutto il [monitor HDMI](docs/fluidita.md#monitor-2-e-immagine-a-pieno-schermo). Puoi riaprire il collegamento anche a partita avviata per riallineare la finestra.

Sulla TCL scegli **SofaStream → Avvia Steam Link**. Sui due tablet continua a usare **Esilio**. La [guida](docs/fluidita.md) contiene i parametri del client, il ripristino sul PC e le misure in cooperativa.

## Giocare guardando la TV

Prima di entrare in partita scegli **Giocatore ⚙ → Prova al tatto**. Appoggia le dita sui comandi e ascolta i loro nomi. In questa modalità i gesti restano sul tablet. Solleva le dita e tocca **Fine prova** per tornare al gioco. Per continuare ad ascoltare i nomi anche mentre giochi puoi [attivare la voce in partita](docs/comandi.md#prova-al-tatto).

## Compatibilità

Windows riconosce due gamepad Bluetooth HID generici. Sul PC provato il client autonomo di PoE 2 li riconosce entrambi avviandolo tramite Steam Input. Il progetto non installa driver. Le [prove sui due tablet](docs/verifica.md) comprendono i comandi in Windows e la selezione indipendente di P1 e P2 nella cooperativa locale.

Il numero in **Giocatore ⚙** è un’etichetta locale. L’ordine nel gioco può cambiare dopo una riconnessione. Prima di scegliere i personaggi muovete un cursore alla volta per identificare P1 e P2.

## Sviluppo

| Componente | Contenuto |
| --- | --- |
| [Android](android/src/it/po2family/pad) | Schermate, tasti, puntamento, riconnessione e rapporti HID |
| [Windows](windows) | Installazione, diagnostica, [ricevitore di testo](windows/Scrivi.ps1) e [prova di indipendenza](windows/VerificaDue.ps1) |
| [SofaStream](tv) | App per Android TV 14 o successivo, gestione dell’ascolto Wi-Fi Direct, [misure audio e video](docs/fluidita.md) |
| [Test](android/tests) | Multitocco, codifica del rapporto e gesti di verifica sui tablet |
| [Grafica](design) | Sfondo modificabile e [illustrazioni](design/illustrazioni.md) |

Su Windows usa PowerShell 7, JDK 17 o successivo e Android SDK. Imposta `JAVA_HOME` e `ANDROID_HOME`. Lo script usa la piattaforma `android-37.2` e i Build Tools `37.0.0`, selezionabili anche tramite `-Platform` e `-ToolsVersion`.

```powershell
.\android\build.ps1 -TestsOnly
.\android\build.ps1
.\tv\build.ps1
```

La prima riga esegue i test del tocco e della scrittura con il solo JDK. La seconda esegue anche quelli del protocollo HID, crea e verifica `android/out/Esilio.apk`. La chiave di firma viene generata nella cartella personale `.android`. Conserva la stessa chiave per gli aggiornamenti. Il comando facoltativo `node tools/render.cjs` rigenera lo sfondo da [SVG](design/tattile.svg) con Playwright Core e Chromium. Lo sfondo è già incluso nel progetto.

Il terzo comando crea `tv/out/SofaStream.apk` con la stessa chiave. Dalla [pagina dei rilasci](https://github.com/AntoCanza/po2-2-family/releases) scarica **Esilio.apk** per entrambi i tablet e **SofaStream.apk** solo per il televisore. Il nome precedente dell’app TV era Esilio TV. La nuova versione mantiene il pacchetto Android `it.po2family.tv` e può essere installata come aggiornamento.

Progetto amatoriale indipendente. Path of Exile 2 appartiene a Grinding Gear Games. Le illustrazioni sono originali.
