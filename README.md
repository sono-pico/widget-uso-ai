# Widget Uso delle AI

Un widget sul desktop di **Windows** che mostra quanto usi **Claude Code**, **Codex** e **Gemini CLI**: token, messaggi, giorni attivi e spesa stimata.

<img src="docs/widget.png" width="347" alt="Il widget con dati di esempio">

Con un doppio clic si apre la dashboard, con calendario, modelli, progetti e chat più pesanti.

![La dashboard con dati di esempio](docs/dashboard.png)

## Installazione

Servono Windows e [Node.js](https://nodejs.org) 24 o più recente.

1. **Code**, **Download ZIP**, poi **Estrai tutto** in una cartella non sincronizzata con OneDrive o simili.
2. Doppio clic su `Widget.vbs`. I primi numeri arrivano dopo qualche secondo.
3. Per farlo partire con Windows: **Windows + R**, scrivi `shell:startup` e metti lì un collegamento a `Widget.vbs`.

Per toglierlo: tasto destro, **Chiudi il widget**, poi elimina il collegamento e la cartella.

## Come si usa

| Azione | Come |
| --- | --- |
| Vedere un giorno | Clic su un quadratino |
| Spostarlo | Trascinalo |
| Cambiare misura | Tasto destro, **Cambia misura**, poi rotella o angolo in basso a destra |
| Aprire la dashboard | Doppio clic |

## Da dove vengono i numeri

Legge i log che i tre programmi salvano sul PC, ogni 15 minuti, e **non invia nulla**. Le chat fatte sui siti, sul telefono o su altri PC non ci sono. La lettura di Gemini CLI non è ancora stata provata su dati veri.

La spesa è una stima a prezzo API, con i prezzi del 25 dicembre 2026: con un abbonamento paghi solo il canone. I modelli senza prezzo contano 0 $. I prezzi si cambiano nella tabella `PREZZI` di `genera.mjs`.

**Attenzione:** `dashboard.html` e `riepilogo.json`, creati dal widget, contengono i tuoi consumi. La dashboard ha anche i titoli delle tue chat: non pubblicarli.

## Altri progetti

Video e novità su TikTok: [@sono.pico](https://www.tiktok.com/@sono.pico). Se il widget ti è utile, lascia una stella ⭐ e segui [sono-pico](https://github.com/sono-pico) su GitHub.

## Licenza

[MIT](LICENSE). Progetto personale, non affiliato ad Anthropic, OpenAI o Google.
