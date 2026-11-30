# Strumenti e Negozio

> **Status**: Designed (in attesa di `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Implements Pillar**: Parti dal poco, Il momento in cui scatta

## Summary

Il negozio sul bordo del cratere è dove le monete diventano potenza: il giocatore compra strumenti a livelli (secchio, pala, scarpe, guanti, borraccia), abilità (salto, scatto), accessi agli strati (corde) e le macchine del GDD Macchine. Questo sistema possiede l'elenco di tutto ciò che si compra, l'effetto di ogni livello e i prezzi.

> **Quick reference** — Category: `Progression` · Priority: `MVP` · Key deps: `Economia, Lava e Secchiello, Discesa e Traversata, Player Controller`

## Overview

Strumenti e Negozio legge `assets/data/shop_tools.json` (elenco degli oggetti) e, a ogni acquisto riuscito (`try_purchase` di Economia), applica l'effetto. Gli effetti si sommano in pochi valori che gli altri sistemi leggono: `bucket_capacity` e `fill_rate` (Lava e Secchiello), `walk_bonus`, `climb_bonus`, `stamina_max_bonus`, flag `jump_unlocked` e `sprint_unlocked` (Player Controller), accessi agli strati (Volcano World), livelli delle macchine (Macchine). Un oggetto ha uno o più livelli; il livello n costa `price(n)` secondo la curva di Economia. Si compra solo al negozio, sul bordo del cratere, con il tempo fermo (Run Clock: pausa in negozio). Tutto si compra una volta sola per livello; nessun rimborso. Il catalogo è provvisorio: Teo vuole uno studio approfondito sugli oggetti dopo il primo prototipo 3D.

## Player Fantasy

Ogni ritorno al bordo con le monete è una scelta: più secchio o scarpe migliori? La corda verso lo strato ricco o la carrucola che mi risparmia la salita? Dopo ogni acquisto il viaggio successivo è *sentito* diverso: si carica di più, si cammina più veloci, si sale più in fretta.

## Detailed Design

### Core Rules

1. **Catalogo.** Ogni oggetto ha: `id`, nome, `kind` (`tool_level`, `ability`, `access`, `machine`), numero di livelli, `base_price`, `growth` (facoltativo; predefinito `price_growth_default`), effetti per livello, `requires` (id di un altro oggetto o livello che deve essere già comprato).
2. **Acquisto.** Il giocatore apre il negozio con `interact` al banco. Per ogni oggetto vede il prossimo livello, il prezzo e "mancano N monete". Il click chiama `try_purchase(item_id, prezzo)` di Economia. Se riesce, l'effetto è applicato subito e `item_purchased(item_id, livello)` è emesso. Un livello non si può saltare né rivendere.
3. **Prezzo del livello n:** `price(n) = round(base_price × growth^(n−1))` (Economia regola 4). Corde e carrucole hanno prezzi fissi propri (non geometrici).
4. **Effetti.** Gli effetti dei livelli di uno stesso strumento si sommano (livello 3 = somma dei livelli 1–3, o valore assoluto dato nella tabella). Strumenti e Negozio somma tutti i bonus e li consegna ai sistemi come un solo valore (Player Controller, Edge Cases: "due upgrade cambiano lo stesso bonus").
5. **Accessi garantiti.** Le tre corde (`access_rope_2..4`) sono sempre acquistabili e non hanno prerequisiti oltre alla corda precedente: la vittoria non può diventare impossibile (Lava e Secchiello, domanda aperta chiusa).
6. **Macchine.** Le macchine (carrucola per ogni strato, verricello) sono oggetti del catalogo con `kind: machine`; l'effetto è definito in Macchine. Una carrucola richiede la corda dello stesso strato (`requires`).
7. **Il negozio non è un limite di tempo.** Il tempo di gioco è fermo mentre il negozio è aperto (Run Clock). Tornare al bordo per comprare però costa il viaggio di risalita.
8. **Prezzi dai dati.** `shop_tools.json` definisce tutto; nessun prezzo nel codice.

### Catalogo di partenza (provvisorio, 30 acquisti)

Valori con `coin_per_value` 0,5 (Economia) e `price_growth_default` 1,6. Una prima passata di simulazione (vedi Formulas) li ha calibrati.

| Oggetto | Tipo | Livelli | Effetto per livello | Prezzo base | Prezzi dei livelli |
|---|---|---|---|---|---|
| Secchio più grande (`bucket`) | tool_level | 6 | capacità 15, 22, 33, 49, 73, 110 (da 10) | 12 | 12, 19, 31, 49, 79, 126 |
| Pala (`shovel`) | tool_level | 4 | `fill_rate` 7, 10, 14, 20 (da 5/s) | 22 | 22, 36, 58, 92 |
| Scarpe (`boots`) | tool_level | 4 | `walk_bonus` +0,25 a livello (max +1,0) | 30 | 30, 48, 77, 123 |
| Guanti da arrampicata (`gloves`) | tool_level | 6 | `climb_bonus` +0,5 a livello (max +3,0) | 38 | 38, 60, 96, 154, 246, 394 |
| Borraccia (`flask`) | tool_level | 4 | `stamina_max_bonus` +0,25 a livello (max +1,0) | 25 | 25, 40, 64, 102 |
| Salto (`jump`) | ability | 1 | sblocca `jump_unlocked` | 135 | 135 |
| Scatto (`sprint`) | ability | 1 | sblocca `sprint_unlocked` | 90 | 90 |
| Corda strato 2 (`access_rope_2`) | access | 1 | apre lo strato 2 | 225 | 225 |
| Corda strato 3 (`access_rope_3`) | access | 1 | apre lo strato 3 | 1.800 | 1.800 |
| Corda strato 4 (`access_rope_4`) | access | 1 | apre lo strato 4 | 9.000 | 9.000 |
| Carrucola strato 1–4 (`pulley_1..4`) | machine | 1 ciascuna | vedi Macchine | — | 225, 750, 2.250, 6.000 |
| Verricello (`winch`) | machine | 2 | velocità della carrucola, vedi Macchine | 450 | 450, 720 |

Totale: circa 23.000 monete. La lava vale 64.000 monete (128.000 × 0,5): il giocatore avanza con le monete per tutta la prima metà della run e poi ne ha in avanzo. Il sink di fine run (oggetti costosi) è la prima voce dello studio sugli oggetti (vedi Open Questions).

### States and Transitions

| Stato | Descrizione | Transizioni |
|---|---|---|
| Chiuso | Il giocatore gioca | → Aperto (`interact` al banco, con tempo fermo) |
| Aperto | Lista oggetti, tempo fermo | → Aperto (acquisto), → Chiuso (`cancel`/uscita) |

Un livello ha stato `Non comprato` / `Comprato` (permanente nella run).

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---|---|---|---|
| Economia | out → / in | Out: `try_purchase(id, prezzo)`. In: `purchase_completed`, saldo | Negozio chiede, Economia decide |
| Lava e Secchiello | out → | `bucket_capacity`, `fill_rate` | Negozio calcola |
| Player Controller | out → | `walk_bonus`, `climb_bonus`, `stamina_max_bonus`, flag di salto e scatto | Negozio calcola |
| Volcano World | out → | Accessi acquistati (`access_rope_N`) | Negozio |
| Macchine | out → | Livelli e presenza delle macchine | Macchine definisce gli effetti |
| Run Clock | in → | Tempo fermo in negozio | Run Clock |
| UI Negozio | out → | Elenco, prezzi, stato di ogni oggetto | UI Negozio |
| Salvataggio | out → | Livelli comprati | Salvataggio |
| Game Data Config | in → | `shop_tools.json` | Game Data Config valida |

## Formulas

**price(n)** = `round(base_price × growth^(n−1))`. **Example:** `bucket` base 12, growth 1,6: 12, 19, 31, 49, 79, 126.

**bucket_capacity(n)** = valore assoluto del livello n dalla tabella (10 al livello 0). **Example:** livello 3 → 33.

**walk_bonus** = Σ degli effetti dei livelli di `boots` comprati; **climb_bonus** = Σ di `gloves`. Intervalli dei dati del Player Controller: walk_bonus 0–2,0, climb_bonus 0–3,0. **Example:** `boots` 2 livelli, `gloves` 3 livelli: walk_bonus 0,5, climb_bonus 1,5.

**catalog_cost_total** = Σ di tutti i prezzi del catalogo. **Example:** circa 23.000 monete con i valori di partenza.

**Simulazione di controllo** (`tools/balance/simulazione-economia-macchine.py`, giocatore che compra sempre l'acquisto con miglior rapporto effetto/prezzo; `hf` = quanto il giocatore è più lento del giocatore perfetto): con questo catalogo e le macchine di Macchine, la lava finisce al giorno 55 (hf 1,0), 72 (hf 1,3), 88 (hf 1,6) su 90. Senza macchine: 70 / 90 non finito / non finito. Obiettivo di design: giocatore perfetto 55–60, normale 72–80.

## Edge Cases

- **If il saldo non basta**: nessun acquisto, il negozio mostra "mancano N monete" (Economia regola 3).
- **If un livello ha un `requires` non soddisfatto**: l'oggetto è mostrato come bloccato, con il motivo ("serve la corda dello strato 2").
- **If il giocatore ha già comprato l'ultimo livello**: l'oggetto è mostrato come "al massimo" e non si può comprare.
- **If due oggetti cambiano lo stesso bonus**: il Negozio somma prima di consegnare (Player Controller).
- **If un bonus supera l'intervallo del Player Controller**: il file è fuori intervallo, Game Data Config lo rifiuta (debug ferma l'avvio).
- **If `bucket_capacity` aumenta con il secchio parzialmente pieno**: `carried_units` resta uguale e `load_ratio` scende (Lava e Secchiello).
- **If il giocatore apre il negozio mentre cade o scala**: il negozio si apre solo al banco, quindi solo a terra sul bordo.
- **If un oggetto del catalogo punta a un `requires` inesistente**: errore di riferimento, debug ferma l'avvio.
- **If si carica un salvataggio**: i livelli comprati sono ripristinati e gli effetti riapplicati; nessun costo è addebitato di nuovo.

## Dependencies

| Sistema | Tipo | Interfaccia |
|---|---|---|
| **Depends on** Economia | Hard | `try_purchase`, `purchase_completed` |
| **Depends on** Game Data Config | Hard | `shop_tools.json` |
| **Depends on** Player Controller | Hard | Intervalli di bonus, flag salto e scatto |
| **Depends on** Lava e Secchiello | Hard | `bucket_capacity`, `fill_rate` |
| **Depends on** Volcano World | Hard | Accessi agli strati |
| **Depended on by** Macchine | Hard | Presenza e livelli delle macchine |
| **Depended on by** UI Negozio, Salvataggio, Tutorial | Soft | Elenco, livelli |

## Tuning Knobs

| Chiave | Tipo | Intervallo | Predefinito | Effetto |
|---|---|---|---|---|
| `base_price` per oggetto | int | 1–100.000 | vedi catalogo | Costo del primo livello |
| `growth` per oggetto | float | 1,05–3,0 | 1,6 (`price_growth_default`) | Ripidità dei prezzi dei livelli |
| `bucket` capacità per livello | int | 10–1.000 | 10→110 | Quantità per viaggio |
| `shovel` `fill_rate` per livello | float | 0,5–100 | 5→20 | Velocità di riempimento |
| `boots` `walk_bonus` per livello | float | 0–0,5 | 0,25 | Camminata |
| `gloves` `climb_bonus` per livello | float | 0–1,0 | 0,5 | Arrampicata |
| `flask` `stamina_max_bonus` per livello | float | 0–0,5 | 0,25 | Stamina |
| prezzi delle corde e delle carrucole | int | 10–1.000.000 | vedi catalogo | Ritmo di apertura degli strati |

**Schema di `shop_tools.json`**: `data_version` (int ≥1, 1); `items` (array di oggetti con `id` (string, unico), `kind`, `levels` (int 1–10), `base_price` (int), `growth` (float, facoltativo), `effects` (lista, un elemento per livello), `requires` (string, facoltativo)). Prezzo massimo di un acquisto: 10.000.000 (Economia).

## Acceptance Criteria

- **GIVEN** `bucket` livello 0 e saldo 12, **WHEN** il giocatore compra il livello 1, **THEN** il saldo è 0 e `bucket_capacity` vale 15.
- **GIVEN** `base_price` 12 e growth 1,6, **WHEN** si calcolano i livelli 1–6 di `bucket`, **THEN** valgono 12, 19, 31, 49, 79, 126.
- **GIVEN** saldo 11, **WHEN** il giocatore tenta di comprare `bucket` livello 1 (12), **THEN** non cambia nulla e il negozio mostra "mancano 1 monete".
- **GIVEN** `boots` livello 4 e `gloves` livello 6, **WHEN** il Player Controller legge i bonus, **THEN** `walk_bonus` 1,0 e `climb_bonus` 3,0.
- **GIVEN** `access_rope_2` non comprata, **WHEN** il giocatore apre il negozio, **THEN** `pulley_2` appare bloccata con il motivo.
- **GIVEN** un catalogo con un `requires` inesistente in debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave.
- **GIVEN** un salvataggio con `bucket` livello 3, **WHEN** si carica, **THEN** `bucket_capacity` vale 33 e il saldo non cambia.
- **GIVEN** i valori di partenza, **WHEN** si calcola `catalog_cost_total`, **THEN** vale circa 23.000 monete (± 3%).
- **GIVEN** il negozio aperto, **WHEN** passano 10 secondi reali, **THEN** il tempo di gioco non avanza (Run Clock).

## Open Questions

- **Studio approfondito sugli oggetti** (voluto da Teo): nuovi strumenti, abilità, sink di fine run (circa 41.000 monete restano inutilizzate con il catalogo di partenza). Dopo il prototipo 3D del pozzo.
- **Salto e scatto**: i prezzi (135 e 90) vengono dalla bozza (90/60 × 1,5). Vanno provati: il salto serve davvero per le cornici?
- **Borraccia** (`flask`): oggetto nuovo, per dare un uso alla stamina; da verificare se serve davvero.
- **Nomi e flag** di sblocco: `jump_unlocked`, `sprint_unlocked` (Player Controller, Open Questions): confermati qui; `stamina_unlocked` non serve (la stamina è sempre presente).
- **Ritmo reale** da verificare nel prototipo 3D: la simulazione è un giocatore ideale, non un test con persone.
