# Esilio · PoE 2 in famiglia

Due tablet Android diventano due gamepad Bluetooth per **Path of Exile 2 in cooperativa locale su PC**. Appoggia il tablet in orizzontale sulle gambe. Tieni un dito nella metà sinistra per muoverti e l’altro nella metà destra per attaccare. I tasti per la vita e la schivata arrivano fino agli angoli inferiori per ritrovarli al tatto.

[![Schermata dell’app con la mira automatica attiva sul tablet del secondo giocatore](docs/combattimento.png)](docs/combattimento.png)

## Prima partita

1. Installa lo stesso [APK di prova](https://github.com/AntoCanza/po2-2-family/releases) sui due tablet. Servono Android 12 o successivo, multitocco e supporto Bluetooth HID in modalità periferica. Il layout è progettato per gli schermi da 1340 × 800 dei Samsung Galaxy Tab A11 e A7 Lite.
2. Segui la [configurazione per Windows](windows/Leggimi.md). Abbina un tablet alla volta al PC e conferma i codici sui due dispositivi se coincidono. In **Giocatore ⚙** seleziona il numero del giocatore. La configurazione USB può compilare il profilo e l’indirizzo del PC al primo avvio.
3. Controlla che ciascuno muova una levetta diversa nella [prova a due](windows/Leggimi.md#verifica-in-due). Per giocare bastano Bluetooth ed Esilio in primo piano. Il gioco gira sul PC. Lo streaming del video verso la TV si configura separatamente.
4. Verifica che il gioco veda entrambi i controller, scegli due personaggi e [assegna le abilità](docs/comandi.md). Windows rileva due gamepad HID generici. La numerazione può cambiare alla riconnessione. Il profilo scelto sul tablet è un’etichetta locale. Il gioco decide l’ordine dei giocatori.

**Mira automatica** è attiva all’installazione. La levetta destra resta a riposo e PoE 2 decide il bersaglio secondo l’abilità. Per orientare i colpi vai in **Giocatore ⚙**, togli la spunta a **Mira automatica** e premi **Salva**. Compare una [zona di mira separata](docs/mira-manuale.png). Ciascuno può scegliere in autonomia.

## Compatibilità

La lettura dei comandi in Windows e il riconoscimento nel client di gioco sono due verifiche distinte. Esilio usa il profilo HID Bluetooth standard. Se il gioco richiede XInput, consulta la [procedura Steam Input](docs/comandi.md#riconoscimento-dei-controller). Il progetto non installa driver sul PC.

## Sviluppo

| Componente | Contenuto |
| --- | --- |
| [Android](android/src/it/po2family/pad) | Schermate, tasti, puntamento, riconnessione e rapporti HID |
| [Windows](windows) | Installazione, diagnostica e [prova di indipendenza](windows/VerificaDue.ps1) |
| [Test](android/tests) | Multitocco, codifica del rapporto e gesti di verifica sui tablet |
| [Grafica](design) | Bozze storiche, disegni modificabili e [illustrazioni](design/illustrazioni.md) |

Su Windows usa PowerShell 7, JDK 17 o successivo e Android SDK. Imposta `JAVA_HOME` e `ANDROID_HOME`. Lo script usa la piattaforma `android-37.2` e i Build Tools `37.0.0`, selezionabili anche tramite `-Platform` e `-ToolsVersion`.

```powershell
.\android\build.ps1 -TestsOnly
.\android\build.ps1
```

La prima riga esegue i test del tocco con il solo JDK. La seconda esegue anche quelli del protocollo, crea e verifica `android/out/Esilio.apk`. La chiave di firma viene generata nella cartella personale `.android`. Conserva la stessa chiave per gli aggiornamenti. Il comando facoltativo `node tools/render.cjs` rigenera lo sfondo da [SVG](design/tattile.svg) con Playwright Core e Chromium. Lo sfondo è già incluso nel progetto.

Progetto amatoriale indipendente. Path of Exile 2 appartiene a Grinding Gear Games. Le illustrazioni sono originali.
