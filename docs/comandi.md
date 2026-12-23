# Giocare guardando la TV

Appoggia il tablet in orizzontale sulle gambe. Nella pagina **Gioca** trascina l’indice sinistro in **Muovi** partendo da un punto comodo. Con il destro premi **Attacca**. Appoggia i pollici sul bordo inferiore per raggiungere **Vita** a sinistra e **Schiva** a destra. Lascia libero il centro per **Interagisci**. Esilio riconosce le dita separatamente, anche se durante il gesto escono dal tasto iniziale.

Con Esilio 0.3.0 trovi anche **L1** e **R2** in alto quando leggi **PC collegato**. Puoi usarli senza lasciare **Gioca**. Per ritrovare tutti i comandi del gamepad, solleva le dita e tocca [Tasti](#pagina-tasti) nella barra superiore.

## Pagina Tasti

[![Pagina Tasti con le levette al centro, la croce a sinistra e i quattro pulsanti colorati a destra](tasti.png)](tasti.png)

Tieni gli indici sopra le due levette centrali. Trascina su **L** per muoverti e su **R** per orientare la mira o scegliere una voce nei menu radiali. I due pulsanti **Premi L** e **Premi R** subito sotto simulano il clic delle levette.

A sinistra trovi la croce direzionale. A destra trovi **Y** in alto, **A** in basso, **X** verso il centro del tablet e **B** verso il bordo destro. Sopra la croce ci sono **L2** e **L1**. Sopra i pulsanti colorati ci sono **R1** e **R2**. I due grilletti **L2** e **R2** sono quindi alle estremità della fila. **Zaino** e **Menu** restano in alto a destra.

| Dita | Gesto da provare guardando la TV |
| --- | --- |
| Una | Da fermo, premi **R2** con l’indice destro per usare l’abilità assegnata alla prima barra. |
| Due | Tieni **L2** con la sinistra e osserva la seconda barra del tuo personaggio. Premi **R2** con la destra, poi solleva prima il dito da **R2** e infine quello da **L2**. |
| Tre | Trascina l’indice sinistro su **L**. Mentre continui a muoverti, tieni **L2** con un altro dito della mano sinistra e tocca **R2** con la destra. Rilascia i grilletti lasciando l’indice su **L**. |

Controlla sulla TV quale abilità occupa **R2** su ciascuna barra. Sul druido provato, **R2** ha attivato la forma d’orso. Il risultato dipende dalle assegnazioni di ogni personaggio. Per tornare alla schermata di combattimento, solleva le dita e tocca **Gioca**.

La [guida Microsoft ai comandi tattili](https://learn.microsoft.com/en-us/gaming/gdk/docs/features/common/game-streaming/building-touch-layouts/game-streaming-tak-designers-guide?view=gdk-2604) ha ispirato la scelta di dedicare una pagina ai comandi più usati in combattimento. Il [gamepad virtuale di Moonlight](https://github.com/moonlight-stream/moonlight-android/blob/v12.2/app/src/main/java/com/limelight/binding/input/virtual_controller/VirtualControllerConfigurationLoader.java) è stato un riferimento per la disposizione della croce e dei pulsanti colorati. Le [zone di tocco di Esilio](../android/src/it/po2family/pad/PadLayout.java) sono state progettate per il tablet appoggiato sulle gambe. Il codice è originale.

## Scrivere un nome

Per scrivere da un tablet avvia prima il [ricevitore su Windows](../windows/Leggimi.md#tastiera-del-tablet). Il collegamento è manuale. Esilio non rileva da solo quando compare un campo di testo.

1. Seleziona il campo su PoE 2 e premi **A**. Verifica sulla TV che il campo sia attivo. Scrivete a turno, perché Windows usa un solo campo per entrambi.
2. Sul tablet apri **Tasti → Scrivi**. Si apre la tastiera Android. Mentre il pannello è aperto il gamepad di questo tablet resta a riposo.
3. Digita e correggi la bozza sul tablet. Il tasto di fine della tastiera Android la nasconde. Solo **Inserisci sulla TV** trasferisce il testo. Controlla cosa appare sul televisore.
4. **Cancella 1 sulla TV** richiede la cancellazione del carattere precedente nel gioco. Usa **Tieni per Invio** solo quando vuoi confermare. Si abilita dopo il trasferimento. **Chiudi** elimina la bozza locale e torna a **Tasti**.

Il limite è di 96 caratteri per invio, con lettere, cifre, spazi e alcuni segni di punteggiatura. Il gioco applica le proprie regole ai nomi. Evita credenziali e informazioni private. Se manca la conferma, controlla il campo sulla TV prima di riprovare. La prova effettuata riguarda il trasferimento Bluetooth. L’accettazione da parte del gioco è ancora da verificare.

## Prova al tatto

Da Esilio 0.2.0 puoi imparare la posizione dei tasti ascoltando il tablet. Puoi provare anche a gioco chiuso. Ciascun tablet entra ed esce dalla prova in modo indipendente.

1. Se hai cambiato la mira o i nomi delle abilità, premi prima **Salva**. La prova usa le impostazioni salvate.
2. Su entrambi i tablet aprite **Giocatore ⚙ → Prova al tatto**. Controllate che in alto compaia **Nessun invio al PC**. Il Bluetooth può restare collegato. Anche **Zaino** e **Menu** restano sul tablet.
3. Aspettate che compaia **Voce italiana**. Il tablet usa una voce offline già installata. Se compare **Solo toni**, il tablet emette brevi segnali sonori. Se non sentite nulla, controllate il volume multimediale.
4. Guardate la TV. A turno, toccate **Muovi**, poi mantenete il dito a sinistra e cercate **Attacca**, **Schiva**, **Vita** e **Mana**. Fate una breve pausa tra i tocchi per sentire ogni nome. Un nuovo tocco interrompe la parola precedente. Ripetete insieme per verificare se distinguete i due tablet.
5. Per provare i grilletti, sollevate le dita e toccate **Tasti**. Durante la prova la fascia superiore di **Gioca** ospita il messaggio di stato e il pulsante di uscita. **L1** e **R2** sono disponibili nella pagina **Tasti**.
6. **Sollevate tutte le dita**. Toccate **Fine prova** in alto con un solo dito, poi sollevatelo. Si torna a **Gioca**. Dal tocco successivo il tablet collegato comanda di nuovo il personaggio. Tenete le mani sul bordo finché entrambi siete pronti.

Per continuare a sentire i nomi durante la partita, apri **Giocatore ⚙**, seleziona **In partita pronuncia i tasti al posto dei suoni** e premi **Salva**. L’opzione è disattivata all’inizio e vale solo per quel tablet. La voce indica il comando toccato. Controlla sulla TV l’effetto dell’abilità.

## Preparare la cooperativa sul PC

Se P1 è già in partita da solo, sul suo tablet premi **Menu**. Seleziona **Exit to Character Selection** e conferma con **A**. Lascia Steam Link aperto. Quando in alto a destra appare **P2 · Press A to Join**, riparti dal punto 3. Le due colonne possono inizialmente mostrare lo stesso personaggio. Muovi la selezione su P2 per scegliere il secondo.

1. Associa via Bluetooth un tablet alla volta al PC. In Windows apri `joy.cpl` e controlla nelle proprietà di ciascun gamepad che risponda solo al proprio tablet.
2. Avvia Path of Exile 2 dalla libreria di Steam dopo aver [configurato i controller](#riconoscimento-dei-controller). Utilizza il primo tablet per navigare. Alla scelta dei personaggi attendi **P2 · Press A to Join** in alto a destra.
3. Sul secondo tablet tocca **Interagisci** (A). Se sei nella pagina **Tasti**, premi **A**. Con **Couch Co-op Mode Enabled** vedrai due colonne, P1 in giallo a sinistra e P2 in azzurro a destra. **X** apre invece l’accesso a un altro account.
4. Muovete le levette una alla volta per identificare chi controlla ciascuna colonna. Scegliete due personaggi diversi della stessa lega. Potete crearli entrambi [sullo stesso account](https://www.pathofexile.com/forum/view-thread/3587981). Se avete un solo personaggio lo vedrete in entrambe le colonne. Per P2 selezionate **Create Character**.
5. In ogni colonna **tenete premuto Interagisci per circa un secondo**. Quando compare **Waiting on other player**, confermate anche sull’altro tablet. Per creare un nuovo personaggio scegliete la classe, premete **A** sul campo del nome e usate [Scrivi](#scrivere-un-nome) o la tastiera del PC. Controllate la lega prima di confermare con **Invio**.
6. Controllate il riquadro **R1** nella barra di ciascun personaggio. Se è vuoto, seguite la procedura per [assegnare l’attacco](#assegnare-lattacco).

## Assegnare l’attacco

Il grande pulsante **Attacca** di Esilio corrisponde a **R1** nella barra di PoE 2. Il gioco memorizza le abilità per personaggio. Un riquadro vuoto non produce attacchi, anche se il tablet è collegato.

1. Tocca **Zaino** e poi **Tasti** nell’app. Partendo da **Inventory**, premi **L1** per aprire **Skills**.
2. Seleziona l’attacco che vuoi usare e premi **Y** su **Set Skill Bind**. A mani nude, l’attacco disponibile è **Punch**.
3. Porta il cursore sulla casella **R1** della prima barra e premi **A** su **Place**. Prima di confermare controlla quale abilità c’è già. Premi **B** per uscire dai pannelli, poi **Gioca** in Esilio.
4. Quando raccogli un’arma verifica di nuovo l’icona su **R1**. Scegli quale attacco usare con la nuova arma. Per iniziare bastano **Muovi**, **Attacca**, **Schiva** e **Interagisci**.

## Riconoscimento dei controller

Sul PC di prova il client autonomo avviato direttamente non rilevava i gamepad. Con **Steam Input** ha riconosciuto entrambi. La configurazione iniziale si fa a gioco chiuso.

1. In **Steam → Impostazioni → Controller** controlla che appaiano due **PO2 Family Exile Pad**. Se Steam propone **Inizia la configurazione**, apri **Tasti** in Esilio e segui le richieste su un solo tablet alla volta.
2. Usa **L1** e **R1** per i dorsali, **L2** e **R2** per i grilletti. Trascina **L** e **R** per gli assi. Per il clic delle levette usa **Premi L** e **Premi R**. Per Indietro e Start usa **Zaino** e **Menu**. Salta Home e Cattura. Controlla anche il secondo tablet, che può avere già ereditato lo stesso profilo.
3. Se usi il client autonomo, [aggiungi alla libreria un gioco non di Steam](https://help.steampowered.com/it/faqs/view/4B8B-9697-2338-40EC) e scegli il client installato di Path of Exile 2. Se lo hai già nella libreria di Steam, apri la sua scheda.
4. Nella scheda del gioco apri l’icona del gamepad. Attiva **Usa traduzione di Steam Input** per entrambi i controller e verifica il layout **Controller**. Puoi mantenere invariate le impostazioni globali.
5. Premi **Gioca** in Steam. In PoE 2 usa una levetta per passare ai comandi da gamepad. Nelle opzioni degli ingressi, sul PC provato i dispositivi compaiono come **Steam Controller #1** e **Steam Controller #2**. Torna alla selezione dei personaggi per far entrare P2.

Valve documenta il supporto ai [gamepad DirectInput](https://partner.steamgames.com/doc/features/steam_controller/device?language=english) e l’[emulazione dei controller su Windows](https://partner.steamgames.com/doc/features/steam_controller/steam_input_gamepad_emulation_bestpractices?language=english). Per ripetere la prova vedi i [risultati sui due tablet](verifica.md).

## Comandi di combattimento

| In Gioca | In Tasti | Gesto |
| --- | --- | --- |
| Muovi | L | Mantieni il dito in appoggio e cambia direzione. |
| Attacca | R1 | Premi per attaccare. Con la mira automatica il gioco sceglie il bersaglio anche se il dito scivola. |
| Schiva | B | Tocca per rotolare. Tieni premuto per scattare dopo la rotolata. |
| Vita · Mana | Croce sinistra · destra | Usa la fiasca corrispondente anche mentre ti muovi. |
| Interagisci | A | Raccogli, parla o conferma. |
| Fuoco · Gelo | X · Y | Nomi di esempio. Finché i riquadri sono vuoti, il gioco non esegue abilità. |
| Barra II | L2 | Tieni premuto mentre usi un’abilità della seconda barra. Rilascia per tornare alla prima. |
| L1 · R2 | L1 · R2 | Usa le scorciatoie in alto quando il tablet è collegato al PC. |
| Zaino · Menu | Zaino · Menu | Zaino apre il proprio inventario. Menu mette in pausa la partita per entrambi nella zona iniziale. |

**Giocatore ⚙** apre le impostazioni del singolo tablet. Qui puoi cambiare la corsa delle levette, attivare i suoni brevi al tocco e rinominare i tre tasti **R1**, **X** e **Y**. Il cambio di nome è locale. Assegna le abilità nel gioco.

## Scegliere la mira

Con **Mira automatica** attiva, il valore iniziale, in combattimento il tablet tiene a riposo la [levetta destra](https://www.pathofexile.com/forum/view-thread/3526594). Anche durante uno spostamento o premendo più abilità insieme la direzione è affidata al gioco. La pressione dell’attacco è immediata.

Nella schermata **Set Skill Bind**, a destra della prima barra, seleziona **Targeting Preferences** per controllare le [preferenze di ogni abilità](https://www.pathofexile.com/forum/view-thread/3740562). Con **L1** e **R1** puoi confrontare **Melee Settings** e **Ranged Settings**. Nel client provato il primo profilo dà priorità alla direzione di movimento, il secondo all’orientamento del personaggio. Il profilo a distanza ha un’area ampia (**Wide**) e l’aggancio **Softlock** attivo. Queste opzioni sono nel gioco e non cambiano premendo **Salva** in Esilio.

L’effetto di alcune abilità dipende dalla posizione o dall’orientamento del personaggio. [Lo scatto interrompe l’aggancio](https://www.pathofexile.com/forum/view-thread/3840893). La levetta destra è accessibile nella pagina **Tasti** per i menu radiali.

Per la **mira manuale**, apri **Giocatore ⚙**, disattiva **Mira automatica** e premi **Salva**. Trascina nella zona **R** e usa un altro dito sul pulsante **Attacca** subito sotto. Il secondo giocatore può continuare a usare la mira automatica. Riattiva la spunta per tornare al pulsante grande.

[![Mira manuale sul tablet del primo giocatore](mira-manuale.png)](mira-manuale.png)

## Prova a due senza guardare il tablet

Dopo la [prova al tatto](#prova-al-tatto), controllate che entrambi i tablet siano tornati a **Gioca**. Quando vedete i due personaggi sulla TV, raggiungete una zona sicura. Potete avviare il [conteggio delle pressioni](../windows/Leggimi.md#prova-dal-divano) sul PC. Guardando la TV, continuate a muovervi ed eseguite cinque volte **Attacca → Schiva → Vita → Mana**. Partite insieme, poi procedete a ritmi diversi per distinguere i due personaggi. Con vita o mana al massimo, usate il conteggio per verificare se il PC ha ricevuto il comando della fiasca.

Per ciascun giocatore annotate gli sguardi al tablet, i tocchi errati o mancati su 20 e le interruzioni involontarie del movimento. Segnate a parte ogni comando ricevuto dal personaggio sbagliato. L’obiettivo per entrambi è zero sguardi, zero errori e movimento continuo. Se un errore si ripete, annotate il tasto e il dito usato.
