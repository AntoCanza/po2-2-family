# Da PoE 2 alla TV

Per avviare una partita o confrontare i dati misurati sul televisore vai alla [guida a Sunshine e Moonlight](tv.md). Qui trovi i controlli preliminari sul PC.

L’emulatore HDMI permette di dedicare un secondo schermo 16:9 al gioco e tenere il monitor principale alla sua risoluzione. Per vedere la partita sulla TV servono anche un programma che trasmetta il video e un ricevitore sulla TV. I due tablet continuano a inviare i comandi direttamente al PC via Bluetooth.

## Verificare il secondo schermo

Con l’emulatore collegato alla scheda video, seleziona **Estendi** in Windows. Dalla radice del progetto esegui in PowerShell 7 il [controllo degli schermi](../windows/Schermi.ps1). Aggiungi `-Dati` per ottenere le frequenze come elenchi numerici.

```powershell
.\windows\Schermi.ps1
.\windows\Schermi.ps1 -Dati | ConvertTo-Json
```

Sul PC di prova, con Radeon RX 7900 XT, abbiamo letto le seguenti uscite attive tramite [QueryDisplayConfig](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-querydisplayconfig).

| Schermo | Ruolo | Desktop e segnale | Frequenza del segnale |
| --- | --- | --- | --- |
| LG Ultrawide su DisplayPort | Principale | 3440 × 1440 | 160 Hz |
| Emulatore 28E850 su HDMI | Esteso | 3840 × 2160 | 59,94 Hz (60000/1001) |

Per l’emulatore Windows elenca modalità progressive a 32 bit fino a 60 Hz a 1920 × 1080, 2560 × 1440 e 3840 × 2160. Gli elenchi usano valori interi. La frequenza attiva può essere frazionaria. Questi dati riguardano il collegamento fra scheda video ed emulatore. Gli FPS sul televisore dipendono anche da gioco, codifica, rete e ricevitore.

## Misurare la sola finestra

Apri una sola finestra di **Path of Exile 2** e lasciala visibile e della stessa dimensione per la durata della prova. [ProvaVideo.ps1](../windows/ProvaVideo.ps1) richiede Windows, una GPU AMD compatibile e FFmpeg con [gfxcapture](https://ffmpeg.org/ffmpeg-filters.html#gfxcapture), `vpp_amf` e l’encoder scelto fra `h264_amf` e `hevc_amf`. Se FFmpeg non è nel PATH, aggiungi `-FFmpeg 'C:\percorso\ffmpeg.exe'` a ogni comando.

```powershell
.\windows\ProvaVideo.ps1 -Secondi 5
foreach ($formato in '1080p','1440p','2160p') {
    foreach ($codec in 'H264','HEVC') {
        .\windows\ProvaVideo.ps1 -Secondi 5 -SimulaUscita $formato -Codec $codec
    }
}
```

La prima prova mantiene le dimensioni della finestra. Le successive usano `-SimulaUscita` per ridimensionare l’immagine conservando le proporzioni. Il comando seleziona la finestra del gioco tramite il suo identificatore e non passa al desktop se la perde. Il video viene convertito sulla GPU in NV12 BT.709 e codificato con AMF in modalità a bassissima latenza. Il flusso viene scartato sul PC. Nessun audio, file video o invio in rete.

## Risultati sul PC

La finestra misurava **1280 × 800** sul monitor principale, con limite di gioco impostato a 80 FPS. Con FFmpeg 9.1 ogni prova ha prodotto **300 fotogrammi codificati per 5 secondi di video**. La durata comprende l’avvio del processo di codifica ed esclude i due controlli delle dimensioni della finestra.

| Uscita | Codec | Mb/s richiesti | Mb/s misurati | Ingresso filtro | Scarti | Duplicati | Durata (s) |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1280 × 800 | HEVC | 20 | 17,06 | 402 | 114 | 13 | 5,214 |
| 1920 × 1080¹ | H.264 | 20 | 10,91 | 402 | 110 | 9 | 5,211 |
| 1920 × 1080¹ | HEVC | 20 | 12,76 | 401 | 111 | 11 | 5,205 |
| 2560 × 1440¹ | H.264 | 40 | 19,03 | 401 | 108 | 8 | 5,227 |
| 2560 × 1440¹ | HEVC | 40 | 21,44 | 401 | 115 | 15 | 5,229 |
| 3840 × 2160¹ | H.264 | 80 | 36,57 | 401 | 112 | 12 | 5,216 |
| 3840 × 2160¹ | HEVC | 80 | 41,81 | 401 | 111 | 11 | 5,211 |

¹ Formato simulato a partire dalla finestra a 1280 × 800. L’aumento della risoluzione in uscita non aggiunge dettagli alla scena. Per verificare la cattura di una finestra del gioco in 4K, ripeti la prima prova con il gioco a 3840 × 2160 e controlla che `FinestraGioco` e `FormatoVideo` coincidano. Verifica anche le impostazioni grafiche del gioco per conoscere la risoluzione di rendering interna.

Il [filtro fps](https://ffmpeg.org/ffmpeg-filters.html#fps-1) adatta la cadenza a 60 FPS, scartando o duplicando fotogrammi. Qui ha prodotto 301 fotogrammi, di cui 300 entro il limite di tempo della codifica. Scarti e duplicati descrivono questa conversione. I Mb/s misurati sono calcolati sui pacchetti video codificati e variano con la scena. I campioni brevi non bastano per scegliere il codec in base alla fluidità o alla qualità percepita.

## Prova dal divano

1. Prima di spostare il gioco, verifica di poter vedere il secondo schermo sulla TV o in un’anteprima sul PC. La trasmissione dell’intero secondo schermo può mostrare qualsiasi finestra che vi compare. Per isolare il gioco seleziona un trasmettitore che catturi solo la sua finestra e il suo audio.
2. Avvia PoE 2 con [Steam Input](comandi.md#riconoscimento-dei-controller), porta il gioco in primo piano sul secondo schermo e scegli una modalità 16:9 senza bordi. Prova prima 1920 × 1080 a 60 FPS, poi confronta 2560 × 1440 e 3840 × 2160 nella stessa zona di gioco.
3. Controlla sulla TV la leggibilità delle icone di entrambi i giocatori. Confronta gli FPS ricevuti e visualizzati, gli eventuali fotogrammi persi e il tempo di decodifica indicati dal ricevitore. Prova una schivata mentre l’altro personaggio è in movimento.
4. Esegui la [prova a due senza guardare i tablet](comandi.md#prova-a-due-senza-guardare-il-tablet) e confronta le pressioni intenzionali con il [conteggio sul PC](../windows/Leggimi.md#prova-dal-divano).
