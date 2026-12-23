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

Questa verifica riguarda la scelta dei personaggi. Per valutare le abilità in combattimento, lo streaming e la possibilità di giocare guardando sempre il televisore, serve una [prova con due persone](comandi.md#prova-a-due-senza-guardare-il-tablet).
