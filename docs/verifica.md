# Prova dei due tablet

Esilio [v0.1.0](https://github.com/AntoCanza/po2-2-family/releases/tag/v0.1.0) su Samsung Galaxy Tab A11 e Galaxy Tab A7 Lite, entrambi a 1340 × 800. I tablet erano collegati allo stesso PC Windows come gamepad Bluetooth HID. L’USB serviva a riprodurre i gesti sui due schermi tramite ADB.

## Comandi ricevuti da Windows

Con il gioco chiuso, [VerificaDue.ps1](../windows/VerificaDue.ps1) ha superato **142 prove su 142**. Ha raccolto 11.178 coppie di letture WinMM. In ciascuna prova ha osservato lo stato previsto su entrambi i controller per almeno 30 letture consecutive e il ritorno a riposo al termine. Non sono stati osservati comandi sul controller sbagliato o tasti rimasti premuti.

| Gruppo | Prove | Esempi |
| --- | ---: | --- |
| Riconoscimento e controlli iniziali | 4 | Identificazione dei due ingressi, comandi contemporanei e rilascio sfalsato |
| Combattimento con mira automatica | 54 | Movimento, attacco, schivata, fiasche, interazione, abilità, seconda barra, inventario e menu |
| Pagina Tasti | 64 | Pulsanti, croce e diagonali, levette, grilletti e dorsali |
| Impostazioni di mira | 20 | Mira manuale su un solo tablet, poi su entrambi e ritorno alla mira automatica |

Una prova tiene premuto l’attacco su entrambi i tablet, poi lo rilascia sul primo mentre il secondo continua ad attaccare. Altre combinano due tocchi per tablet, ad esempio movimento e schivata in due direzioni diverse. Per ripetere la sequenza segui le [istruzioni per Windows](../windows/Leggimi.md#prova-automatica-di-indipendenza).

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

Con vita e mana pieni non è stato verificato l’effetto delle fiasche. I personaggi non avevano ancora abilità su X e Y. Il test iniziale non copre il danno contro avversari, l’aggancio dei bersagli con l’arco, lo streaming o la facilità di ritrovare i tasti al tatto. Per quest’ultima serve una [prova con due persone](comandi.md#prova-a-due-senza-guardare-il-tablet).
