# Strumenti e Negozio

> **Status**: Revised 2026-12-02 (corregge la revisione NEEDS REVISION; in attesa di nuova `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-12-02
> **Implements Pillar**: Parti dal poco, Il momento in cui scatta

## Summary

Il negozio sul bordo del cratere è dove le monete diventano potenza: il giocatore compra strumenti a livelli (secchio, pala, scarpe, guanti, borraccia), abilità (salto, scatto), accessi agli strati (corde) e le macchine del GDD Macchine. Questo sistema possiede l'elenco di tutto ciò che si compra, l'effetto di ogni livello e **tutti i prezzi**, corde e carrucole comprese.

> **Quick reference** — Category: `Progression` · Priority: `MVP` · Key deps: `Economia, Lava e Secchiello, Discesa e Traversata, Player Controller, Macchine`

## Overview

Strumenti e Negozio legge `assets/data/shop_tools.json` (elenco degli oggetti) e, a ogni acquisto riuscito (`try_purchase` di Economia), applica l'effetto. Gli effetti arrivano ai sistemi come pochi valori: `bucket_capacity` e `fill_rate` (Lava e Secchiello), `walk_bonus`, `climb_bonus`, `stamina_max_bonus`, flag `jump_unlocked` e `sprint_unlocked` (Player Controller), accessi agli strati (Volcano World), carrucole e livello del verricello (Macchine). Un oggetto ha uno o più livelli. **Ogni livello dichiara il valore totale che l'effetto ha dopo quel livello** (non un incremento): chi legge il valore corrente guarda solo l'ultimo livello comprato. Si compra solo al negozio, sul bordo del cratere, con il tempo fermo (Run Clock: pausa in negozio). Ogni livello si compra una volta sola; nessun rimborso. Il catalogo è provvisorio: Teo vuole uno studio approfondito sugli oggetti dopo il prototipo 3D.

## Player Fantasy

Ogni ritorno al bordo con le monete è una scelta: più secchio o scarpe migliori? La corda verso lo strato ricco o la carrucola che mi risparmia la salita? Dopo ogni acquisto il viaggio successivo è *sentito* diverso: si carica di più, si cammina più veloci, si sale più in fretta.

## Detailed Design

### Core Rules

1. **Catalogo.** Ogni oggetto ha: `id`, nome, `kind` (`tool_level`, `ability`, `access`, `machine`), numero di livelli, prezzo di ogni livello (da `base_price` e `growth`, oppure elenco fisso `prices`), `effects` (un elemento per livello) e `requires` (id di un oggetto che deve essere già comprato, almeno al livello 1).
2. **Acquisto.** Il giocatore apre il negozio con `interact` al banco. Per ogni oggetto vede il prossimo livello, il prezzo e "mancano N monete". Il click chiama `try_purchase(item_id, prezzo)` di Economia. Se riesce, l'effetto è applicato subito e `item_purchased(item_id, livello)` è emesso. Un livello non si può saltare né rivendere.
3. **Prezzo.** Oggetti a livelli con curva: `price(n) = round(base_price × growth^(n−1))`, con `round` = mezzo verso l'alto (come il `round` di GDScript) e `growth` predefinito `price_growth_default` (Economia). Oggetti con `prices` fissi (corde, carrucole, salto, scatto): il prezzo del livello n è l'n-esimo elemento dell'elenco. **I prezzi stanno solo in `shop_tools.json`**: Economia fissa la curva e gli obiettivi di ritmo, non i prezzi.
4. **Effetti: valore assoluto.** `effects[n]` è il valore totale dopo il livello n (per esempio `bucket` livello 3 → `bucket_capacity: 33`). Il livello 0 (nulla comprato) ha i valori di partenza dei sistemi (secchio 10, `fill_rate` 5, bonus 0, abilità bloccate). Quando due oggetti diversi cambiano la stessa chiave, i bonus (`walk_bonus`, `climb_bonus`, `stamina_max_bonus`) si sommano e il Negozio consegna al sistema un solo valore; `bucket_capacity` e `fill_rate` hanno un solo oggetto ciascuno. Chiavi ammesse in `effects`: `bucket_capacity`, `fill_rate`, `walk_bonus`, `climb_bonus`, `stamina_max_bonus`, `jump_unlocked`, `sprint_unlocked`, `unlock_layer` (id strato), `machine` (id carrucola), `haul_level` (0–2).
5. **Accessi: solo in ordine.** Le corde sono tre (`access_rope_2..4`, che aprono gli strati 2–4). Si vendono **solo in ordine**: `access_rope_3` ha `requires: access_rope_2`, `access_rope_4` ha `requires: access_rope_3`. L'acquisto fuori ordine non è possibile (l'oggetto è mostrato bloccato), quindi non esiste il caso "corda comprata e inutilizzabile". Le corde sono sempre acquistabili: la vittoria non può diventare impossibile (Lava e Secchiello, domanda aperta chiusa). **Lo strato 1 sta in cima al cratere** (decisione di Teo): non ha corda né accesso da comprare e la sua lava si prende senza scendere.
6. **Macchine.** Le carrucole sono `pulley_2..4` (una per strato sotto il bordo; per lo strato 1 non esiste, perché non c'è niente da sollevare). `pulley_N` ha `requires: access_rope_N`. Il verricello (`winch`, 2 livelli) ha `requires: pulley_2` (non serve a nulla senza almeno una carrucola). L'effetto delle macchine è definito in Macchine.
7. **Il negozio non è un limite di tempo.** Il tempo di gioco è fermo mentre il negozio è aperto (Run Clock). Tornare al bordo per comprare però costa il viaggio di risalita (con una carrucola il giocatore manda prima la cassa: Macchine).
8. **Prezzi dai dati.** `shop_tools.json` definisce tutto; nessun prezzo nel codice.

### Catalogo di partenza (provvisorio, 32 acquisti)

Valori con `coin_per_value` 0,5 e `price_growth_default` 1,6 (Economia). Tarati con `tools/balance/simulazione-economia-macchine.py` (vedi Formulas).

| Oggetto | Tipo | Livelli | Valore dopo ogni livello (da quello di partenza) | Prezzi dei livelli |
|---|---|---|---|---|
| Secchio più grande (`bucket`) | tool_level | 4 | `bucket_capacity` 15, 22, 33, 49 (da 10) | 12, 19, 31, 49 |
| Pala (`shovel`) | tool_level | 4 | `fill_rate` 6, 7, 8, 10 (da 5/s) | 22, 35, 56, 90 |
| Scarpe (`boots`) | tool_level | 4 | `walk_bonus` 0,25, 0,5, 0,75, 1,0 | 30, 48, 77, 123 |
| Guanti da arrampicata (`gloves`) | tool_level | 6 | `climb_bonus` 0,5, 1,0, 1,5, 2,0, 2,5, 3,0 | 38, 61, 97, 156, 249, 398 |
| Borraccia (`flask`) | tool_level | 4 | `stamina_max_bonus` 0,25, 0,5, 0,75, 1,0 | 25, 40, 64, 102 |
| Salto (`jump`) | ability | 1 | `jump_unlocked` | 135 |
| Scatto (`sprint`) | ability | 1 | `sprint_unlocked` | 90 |
| Corda strato 2 (`access_rope_2`) | access | 1 | apre lo strato 2 | 225 |
| Corda strato 3 (`access_rope_3`) | access | 1 | apre lo strato 3 (richiede la corda 2) | 1.800 |
| Corda strato 4 (`access_rope_4`) | access | 1 | apre lo strato 4 (richiede la corda 3) | 9.000 |
| Carrucola strato 2 (`pulley_2`) | machine | 1 | vedi Macchine (richiede `access_rope_2`) | 750 |
| Carrucola strato 3 (`pulley_3`) | machine | 1 | vedi Macchine (richiede `access_rope_3`) | 2.250 |
| Carrucola strato 4 (`pulley_4`) | machine | 1 | vedi Macchine (richiede `access_rope_4`) | 6.000 |
| Verricello (`winch`) | machine | 2 | `haul_level` 1, 2 (richiede `pulley_2`) | 450, 720 |

Totale: **23.242 monete** in 32 acquisti. La lava vale 64.000 monete (128.000 × 0,5, Economia): a fine run restano circa 41.000 monete in avanzo, voluto da Teo come spazio per lo studio sugli oggetti (nuovi strumenti e sink di fine run). Il prezzo di ogni livello a curva è quello della formula; i vecchi valori delle pale (36, 58, 92) e dei guanti (60, 96, 154, 246, 394) erano sbagliati e sono stati rifatti.

### States and Transitions

| Stato | Descrizione | Transizioni |
|---|---|---|
| Chiuso | Il giocatore gioca | → Aperto (`interact` al banco, con tempo fermo) |
| Aperto | Lista oggetti, tempo fermo | → Aperto (acquisto), → Chiuso (`cancel`/uscita) |

Un livello ha stato `Non comprato` / `Bloccato` (un `requires` non soddisfatto) / `Comprato` (permanente nella run).

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---|---|---|---|
| Economia | out → / in | Out: `try_purchase(id, prezzo)`. In: `purchase_completed`, saldo | Negozio chiede, Economia decide |
| Lava e Secchiello | out → | `bucket_capacity`, `fill_rate` | Negozio calcola |
| Player Controller | out → | `walk_bonus`, `climb_bonus`, `stamina_max_bonus`, flag di salto e scatto | Negozio calcola |
| Volcano World | out → | Accessi acquistati (`access_rope_N`) | Negozio |
| Macchine | out → | Carrucole comprate (`pulley_N`) e `haul_level` del verricello | Macchine definisce gli effetti |
| Run Clock | in → | Tempo fermo in negozio | Run Clock |
| UI Negozio | out → | Elenco, prezzi, stato di ogni oggetto | UI Negozio |
| Salvataggio | out → | Livelli comprati | Salvataggio |
| Game Data Config | in → | `shop_tools.json` | Game Data Config valida |

## Formulas

**price(n)** = `round(base_price × growth^(n−1))`, `round` mezzo verso l'alto. **Example:** `shovel` base 22, growth 1,6: 22, 35 (35,2), 56 (56,3), 90 (90,1). `gloves` base 38: 38, 61, 97, 156, 249, 398.

**Valore corrente di un effetto** = `effects[n]` dell'ultimo livello n comprato (livello 0: valore di partenza). **Example:** `bucket` livello 3 → `bucket_capacity` 33; `boots` livello 2 → `walk_bonus` 0,5.

**walk_bonus** = valore di `boots`; **climb_bonus** = valore di `gloves`. Intervalli del Player Controller: walk_bonus 0–2,0, climb_bonus 0–3,0. **Example:** `boots` 2 livelli, `gloves` 3 livelli: walk_bonus 0,5, climb_bonus 1,5.

**catalog_cost_total** = Σ di tutti i prezzi del catalogo. **Example:** 23.242 monete (32 acquisti) con i valori di partenza; `catalog_cost_total` / `lava_value_total` = 23.242 / 64.000 ≈ 36%.

**Simulazione di controllo** (`tools/balance/simulazione-economia-macchine.py`; vedi lo script per le ipotesi). Il giocatore segue un ordine di acquisto trovato dallo script (ricerca locale deterministica) e lavora lo strato che rende di più; `hf` = fattore dei tempi delle sue azioni (1,0 giocatore ideale, 1,3 "30% più lento", 1,6 "60% più lento"; la cassa non rallenta). Esiti con il catalogo qui sopra e Macchine:

| Giocatore | Lava finita al giorno (su 90) | Senza macchine |
|---|---|---|
| ideale (hf 1,0) | 62,4 | 128 (non vince) |
| normale (hf 1,3) | 71,1 | 167 (non vince) |
| lento (hf 1,6) | 79,8 | 205 (non vince) |

Monete in avanzo a fine run: 41.257. **Obiettivo di design:** ideale 58–64, normale 70–80, lento entro 90. Senza macchine nessuno vince: la macchina nell'MVP è necessaria (decisione di Teo 2026-11-30, confermata dai numeri). Ordine di acquisto del giocatore ideale (giorno di ogni acquisto): secchio 1–3 (giorni 0,3–0,8), scarpe 1, secchio 4, pala 1–4 (giorno 2,7), corda 2 (3,4), guanti 1–2, carrucola 2 (6,4), verricello 1–2 (8–9,6), guanti 3–5, scarpe 4, corda 3 (13), carrucola 3 (16), corda 4 (24,6), carrucola 4 e guanti 6 (30,4). I numeri della prima versione di questo GDD (giorno 55/72/88, 41.000 avanzo) venivano da uno script con prezzi e velocità diversi da quelli del GDD e non si riproducevano; sono sostituiti da questi.

## Edge Cases

- **If il saldo non basta**: nessun acquisto, il negozio mostra "mancano N monete" (Economia regola 3).
- **If un livello ha un `requires` non soddisfatto** (corda 3 senza corda 2, carrucola senza corda, verricello senza carrucola): l'oggetto è mostrato come bloccato, con il motivo ("serve la corda dello strato 2"); non si può comprare.
- **If il giocatore ha già comprato l'ultimo livello**: l'oggetto è mostrato come "al massimo" e non si può comprare.
- **If due oggetti cambiano lo stesso bonus**: il Negozio somma prima di consegnare (Player Controller).
- **If un valore supera l'intervallo del sistema che lo legge** (per esempio `climb_bonus` oltre 3,0): Game Data Config rifiuta il file (debug ferma l'avvio).
- **If `bucket_capacity` aumenta con il secchio parzialmente pieno**: `carried_units` resta uguale e `load_ratio` scende (Lava e Secchiello). Una cassa già carica (Macchine) non cambia.
- **If il giocatore apre il negozio mentre cade o scala**: il negozio si apre solo al banco, quindi solo a terra sul bordo.
- **If un oggetto del catalogo punta a un `requires` inesistente o circolare**: errore di riferimento, debug ferma l'avvio.
- **If `effects` ha un numero di elementi diverso da `levels`, o una chiave non ammessa**: Game Data Config rifiuta il file.
- **If si carica un salvataggio**: i livelli comprati sono ripristinati e gli effetti riapplicati; nessun costo è addebitato di nuovo.

## Dependencies

| Sistema | Tipo | Interfaccia |
|---|---|---|
| **Depends on** Economia | Hard | `try_purchase`, `purchase_completed` |
| **Depends on** Game Data Config | Hard | `shop_tools.json` |
| **Depends on** Player Controller | Hard | Intervalli di bonus, flag salto e scatto |
| **Depends on** Lava e Secchiello | Hard | `bucket_capacity`, `fill_rate` |
| **Depends on** Volcano World | Hard | Accessi agli strati (strati 2–4) |
| **Depended on by** Macchine | Hard | `pulley_N`, `winch` |
| **Depended on by** UI Negozio, Salvataggio, Tutorial | Soft | Elenco, livelli |

## Tuning Knobs

| Chiave | Tipo | Intervallo | Predefinito | Effetto |
|---|---|---|---|---|
| `base_price` per oggetto a curva | int | 1–100.000 | vedi catalogo | Costo del primo livello |
| `growth` per oggetto | float | 1,05–3,0 | 1,6 (`price_growth_default`) | Ripidità dei prezzi |
| `bucket` `bucket_capacity` per livello | int | 10–1.000 | 15, 22, 33, 49 | Quantità per viaggio. Con la cassa a 150 unità (Macchine) il massimo attuale (49) fa 3 versate per viaggio: cambiarlo cambia il ritmo delle macchine |
| `shovel` `fill_rate` per livello | float | 0,5–100 | 6, 7, 8, 10 | Velocità di riempimento |
| `boots` `walk_bonus` per livello | float | 0–2,0 totale | 0,25 … 1,0 | Camminata |
| `gloves` `climb_bonus` per livello | float | 0–3,0 totale | 0,5 … 3,0 | Arrampicata |
| `flask` `stamina_max_bonus` per livello | float | 0–5,0 totale | 0,25 … 1,0 | Stamina |
| prezzi di corde, carrucole, verricello | int | 10–1.000.000 | 225 / 1.800 / 9.000; 750 / 2.250 / 6.000; 450 / 720 | Ritmo di apertura degli strati e delle macchine |

**Schema di `shop_tools.json`**: `data_version` (int ≥1, 1); `items` (array di oggetti con `id` (string, unico), `kind`, `levels` (int 1–10), `base_price` (int) e `growth` (float, facoltativo) **oppure** `prices` (array di `levels` interi), `effects` (array di `levels` oggetti `{chiave: valore assoluto}`, chiavi ammesse in Core Rules 4), `requires` (string, facoltativo)). Prezzo massimo di un acquisto: 10.000.000 (Economia).

## Acceptance Criteria

- **GIVEN** `bucket` livello 0 e saldo 12, **WHEN** il giocatore compra il livello 1, **THEN** il saldo è 0 e `bucket_capacity` vale 15.
- **GIVEN** `base_price` e `growth` del catalogo, **WHEN** si calcolano tutti i livelli a curva, **THEN** `bucket` vale 12, 19, 31, 49; `shovel` 22, 35, 56, 90; `boots` 30, 48, 77, 123; `gloves` 38, 61, 97, 156, 249, 398; `flask` 25, 40, 64, 102; `winch` 450, 720.
- **GIVEN** saldo 11, **WHEN** il giocatore tenta di comprare `bucket` livello 1 (12), **THEN** non cambia nulla e il negozio mostra "mancano 1 monete".
- **GIVEN** `boots` livello 4 e `gloves` livello 6, **WHEN** il Player Controller legge i bonus, **THEN** `walk_bonus` 1,0 e `climb_bonus` 3,0.
- **GIVEN** `access_rope_2` non comprata, **WHEN** il giocatore apre il negozio, **THEN** `access_rope_3` e `pulley_2` appaiono bloccate con il motivo e non si possono comprare.
- **GIVEN** `pulley_2` non comprata, **WHEN** il giocatore apre il negozio, **THEN** `winch` è bloccato ("serve una carrucola").
- **GIVEN** il catalogo di partenza, **WHEN** si cerca `pulley_1`, **THEN** non esiste (lo strato 1 sta in cima al cratere).
- **GIVEN** un catalogo con un `requires` inesistente in debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave.
- **GIVEN** un salvataggio con `bucket` livello 3, **WHEN** si carica, **THEN** `bucket_capacity` vale 33 e il saldo non cambia.
- **GIVEN** i valori di partenza, **WHEN** si calcola `catalog_cost_total`, **THEN** vale 23.242 monete e gli acquisti sono 32.
- **GIVEN** i valori di partenza, **WHEN** si esegue `tools/balance/simulazione-economia-macchine.py` due volte, **THEN** l'output è identico, l'ideale (hf 1,0) finisce tra il giorno 58 e il 64, il normale (hf 1,3) tra 70 e 80, il lento (hf 1,6) entro il 90, e senza macchine nessuno finisce.
- **GIVEN** il negozio aperto, **WHEN** passano 10 secondi reali, **THEN** il tempo di gioco non avanza (Run Clock).

## Open Questions

- **Studio approfondito sugli oggetti** (voluto da Teo): nuovi strumenti, abilità, sink di fine run (41.257 monete restano inutilizzate con il catalogo di partenza). Dopo il prototipo 3D del pozzo.
- **La simulazione non modella** scatto, salto e borraccia (sono solo spesa): il gioco reale sarà un po' più veloce dei numeri qui sopra. Da rivedere quando se ne misura l'effetto nel prototipo.
- **Salto e scatto**: i prezzi (135 e 90) vengono dalla bozza (90/60 × 1,5). Vanno provati: il salto serve davvero per le cornici?
- **Borraccia** (`flask`): oggetto nuovo, per dare un uso alla stamina; da verificare se serve davvero.
- **Secchio massimo 49** (era 110 nella prima versione): con la cassa da 150 unità i due numeri vanno tarati insieme (vedi Macchine). Da provare nel prototipo se 49 unità "sembrano" abbastanza.
- **Ritmo reale** da verificare nel prototipo 3D: la simulazione è un giocatore ideale con un ordine di acquisto ottimizzato, non un test con persone.
- **Da propagare** (fuori da questo GDD): Economia (prezzi degli accessi 225 / 1.800 / 9.000 e obiettivi di ritmo, che ora stanno qui; lava 64.000 monete), Volcano World e Discesa (strato 1 in cima al cratere, niente `rope_1`, accessi solo in ordine), Lava e Secchiello (capacità massima 49, `fill_rate` massimo 10).
