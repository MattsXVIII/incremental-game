# Lava e Secchiello

> **Status**: Designed (bozza approvata da Teo, in attesa di `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Implements Pillar**: Le tue mani sulla lava, Parti dal poco

## Summary

Il giocatore porta la lava dalle pozze del vulcano al carro con un secchiello. La lava è finita: ogni pozza ha una quantità propria che non si ricarica, e si vince svuotando tutto il vulcano entro la scadenza.

> **Quick reference** — Category: `Gameplay` · Priority: `MVP` · Key deps: `Game Data Config, Player Controller, Volcano World`

## Overview

Lava e Secchiello possiede la quantità di lava del mondo, il secchiello del giocatore e la regola di riempimento. Alle pozze di Volcano World si tiene premuto `action_primary`: il secchio si riempie a `fill_rate` unità al secondo e la pozza perde le stesse unità. Il secchio ha una capacità (`bucket_capacity`) che il negozio può aumentare, e il peso rallenta il giocatore (il Player Controller usa `load_ratio`). Alla consegna (sistema Consegna) le unità diventano monete, pesate dalla ricchezza dello strato. La lava non si crea e non si perde mai: scende solo con le consegne, e la vittoria è `lava_remaining = 0`. La decisione di vittoria o sconfitta spetta a Esito run e riavvio. I numeri stanno in `volcano_layers.json` (quantità per pozza) e `bucket.json` (secchio).

## Player Fantasy

Un gesto semplice e fisico: ti metti sul bordo di una pozza, tieni premuto, vedi il secchio riempirsi e senti il peso quando ti rimetti in cammino. Ogni pozza svuotata è un pezzo di vulcano che non c'è più: il progresso si vede nel mondo.

## Detailed Design

### Core Rules

1. **Unità.** La lava si misura in unità. Ogni pozza ha `pool_units` all'inizio della run (dato di Volcano World) e non si ricarica.
2. **Secchiello.** Ha `bucket_capacity` unità di capienza (parte da 10; la aumenta il negozio). Contiene `carried_units` e, per il valore, le unità divise per strato. `load_ratio = carried_units / bucket_capacity` (dato che il Player Controller usa per rallentare).
3. **Riempire.** Vicino a una pozza non esaurita (entro `fill_range_m`), tenere premuta `action_primary` (l'azione "immergere" del Player Controller, distinta da `interact`) riempie il secchio a `fill_rate` unità al secondo (parte da 5/s). La pozza perde le stesse unità. Il giocatore entra in stato Lavoro (Player Controller): il movimento è fermo e lo sguardo libero. Non si può muoversi mentre si riempie.
4. **Fine del riempimento.** Si ferma quando il secchio è pieno, la pozza è esaurita o si rilascia il tasto (o si apre un menu: Bloccato). `fill_range_m` conta solo per iniziare. Le unità già prese restano nel secchio. `action_primary` e `interact` sono azioni diverse, quindi pozza e corda vicine non entrano in conflitto: la corda si usa con `interact`, la pozza con `action_primary`.
5. **Ultime gocce.** Se la pozza ha meno unità del posto libero nel secchio, il secchio prende tutto il resto e la pozza si esaurisce. Una pozza esaurita non si può più usare e si spegne visivamente.
6. **Più pozze.** Si può completare il secchio in un'altra pozza, anche di un altro strato. Il valore è la somma di `unità × lava_richness` del strato di origine (`carried_value`).
7. **Consegna.** Consegna (carro) chiama `deliver_all()` su Lava e Secchiello. La funzione ritorna `carried_units` e `carried_value`, azzera il secchio nello stesso passo ed emette `bucket_delivered(units, value)`. Solo due sistemi svuotano il secchio: Consegna (`deliver_all()`) e Macchine (`pour_into_crate()`, stessa regola: ritorna unità e valore, azzera il secchio nello stesso passo ed emette `bucket_poured(units, value)`).
8. **Caduta.** Il segnale `fell_out_of_volcano` del Player Controller non cambia nulla: il giocatore riappare nell'ultima posizione stabile con il secchio com'era (decisione di Teo). Nessuna lava si perde.
9. **Vittoria.** `lava_remaining = Σ unità nelle pozze + carried_units`. Quando non resta lava (`lava_remaining = 0`) Lava e Secchiello emette `volcano_emptied`. Esito run e riavvio decide cosa succede, anche in relazione alla scadenza.
10. **Valori dai dati.** Tutti i numeri vengono da Game Data Config.

### States and Transitions

| Stato del secchio | Descrizione | Transizioni |
|-------------------|-------------|-------------|
| Vuoto | `carried_units` = 0 | → In riempimento (tasto premuto vicino a una pozza) |
| In riempimento | Il giocatore tiene premuto vicino a una pozza | → Parziale o Pieno (si ferma), → Vuoto non è possibile senza consegna |
| Parziale | Ha unità ma non è pieno | → In riempimento, → Vuoto (consegna) |
| Pieno | `carried_units` = `bucket_capacity` | → Vuoto (consegna) |

| Stato di una pozza | Descrizione | Transizioni |
|--------------------|-------------|-------------|
| Attiva | Ha unità | → Esaurita (unità a zero) |
| Esaurita | Nessuna unità, spenta | — (non si ricarica) |

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---------|-----------|------|--------------|
| Game Data Config | in → | `bucket.json`, `pool_units` da `volcano_layers.json` | Game Data Config valida |
| Player Controller | out → / in | Out: `load_ratio`, stato Lavoro. In: azione `action_primary` | Player Controller |
| Volcano World | in → | Pozze, `lava_richness`, `pool_units` | Volcano World |
| Consegna (carro) | out → | `carried_value`, `carried_units` | Consegna |
| Strumenti e Negozio | in → | Aumenti di `bucket_capacity` e `fill_rate` | Negozio |
| Esito run e riavvio | out → | `volcano_emptied`, `lava_remaining` | Esito run |
| HUD | out → | `carried_units`, `bucket_capacity`, `lava_remaining` | HUD |
| Salvataggio | out → | Unità rimaste per pozza, contenuto del secchio | Salvataggio |

Gli altri sistemi non hanno ancora un GDD: le interfacce sono provvisorie.

## Formulas

**lava_total** = `Σ pool_units × lava_points` su tutti gli strati. **Example:** 24.000 unità con i dati di partenza (3×1.000 + 3×2.000 + 4×2.500 + 4×1.250 = 3.000 + 6.000 + 10.000 + 5.000).

**fill_time** = `bucket_capacity / fill_rate`. **Example:** 10 / 5 = 2 s.

**load_ratio** = `carried_units / bucket_capacity` (range 0–1).

**carried_value** = `Σ unità_s × lava_richness_s` per ogni strato s da cui viene la lava nel secchio. **Example:** 6 unità dallo strato 1 e 4 dallo strato 2: 6×1,0 + 4×2,5 = 16.

**trips_to_empty** = `lava_total / bucket_capacity`. **Example:** 24.000 / 10 = 2.400 viaggi. A mano, con un viaggio medio di 100 s, sarebbero 240.000 s contro i 16.200 s della run: servono capacità, velocità e macchine (vedi Open Questions).

## Edge Cases

- **If la pozza ha meno unità del posto libero**: il secchio prende il resto e la pozza si esaurisce (regola 5).
- **If il giocatore preme `action_primary` vicino a una pozza esaurita**: non succede nulla, nessun feedback di riempimento.
- **If il secchio è pieno e il giocatore tiene premuto**: non succede nulla.
- **If il giocatore cade sotto la quota minima con lava nel secchio**: riappare nell'ultima posizione stabile con il secchio intatto (regola 8).
- **If si apre un menu a metà riempimento**: Bloccato; le unità prese restano nel secchio e la pozza ha perso quelle unità; il riempimento riprende solo se l'azione è ancora tenuta alla chiusura del menu.
- **If `bucket_capacity` aumenta con il secchio parzialmente pieno**: `carried_units` resta uguale e `load_ratio` scende.
- **If l'ultima pozza si esaurisce con il secchio non vuoto**: `lava_remaining` resta uguale a `carried_units` finché non si consegna, poi arriva a 0 e parte `volcano_emptied`.
- **If si carica un salvataggio con unità in una pozza che nei dati non esiste più**: lo stato viene ignorato con un avviso nel log.
- **If `pool_units` è 0 nei dati**: fuori intervallo (minimo 10), Game Data Config lo rifiuta.

## Dependencies

| Sistema | Tipo | Interfaccia |
|---------|------|-------------|
| **Depends on** Game Data Config | Hard | `bucket.json`, `pool_units` |
| **Depends on** Player Controller | Hard | Azione `action_primary`, stato Lavoro, `load_ratio` |
| **Depends on** Volcano World | Hard | Pozze, ricchezza |
| **Depended on by** Consegna (carro) | Hard | `carried_value` |
| **Depended on by** Esito run e riavvio | Hard | `volcano_emptied`, `lava_remaining` |
| **Depended on by** HUD, Salvataggio | Soft | Valori da mostrare e salvare |
| **Depended on by** Strumenti e Negozio | Soft | Capacità e velocità da aumentare |

## Tuning Knobs

| Chiave | Tipo | Intervallo | Predefinito |
|--------|------|-----------|-------------|
| `bucket_capacity` (di partenza) | int | 1–1000 | 10 |
| `fill_rate` (di partenza) | float (unità/s) | 0,5–100 | 5 |
| `fill_range_m` | float (m) | 1–5 | 2 |

**Schema di `bucket.json`** (posseduto da Lava e Secchiello): `data_version` (int, ≥1, 1), `bucket_capacity` (int, 1–1000, 10), `fill_rate` (float, 0,5–100, 5), `fill_range_m` (float, 1–5, 2). Vincolo: `carried_units` è sempre un intero tra 0 e `bucket_capacity`.
| `pool_units` per strato | int | 10–100000 | vedi Volcano World |

## Acceptance Criteria

- **GIVEN** (passo fisico fisso a 60 Hz) una pozza con 1.000 unità e il secchio vuoto di 10 unità, **WHEN** si tiene premuto `action_primary` per 120 passi, **THEN** il secchio contiene 10 unità e la pozza 990 (`carried_units` è intero: il resto frazionario del passo si accumula e non si perde).
- **GIVEN** una pozza con 3 unità e il secchio vuoto, **WHEN** si tiene premuto finché si ferma, **THEN** il secchio contiene 3 unità e la pozza è esaurita.
- **GIVEN** una pozza esaurita, **WHEN** si preme `action_primary` vicino, **THEN** il secchio non cambia.
- **GIVEN** il secchio a 6 unità dello strato 1 e 4 dello strato 2, **WHEN** si legge `carried_value`, **THEN** vale 16.
- **GIVEN** `carried_units` 10 e `bucket_capacity` 10, **WHEN** il Player Controller legge `load_ratio`, **THEN** vale 1,0.
- **GIVEN** il personaggio con il secchio pieno che cade sotto la quota minima, **WHEN** riappare, **THEN** il secchio contiene ancora 10 unità.
- **GIVEN** tutte le pozze esaurite e il secchio vuoto dopo una consegna, **WHEN** si legge `lava_remaining`, **THEN** vale 0 ed è emesso `volcano_emptied` una sola volta.
- **GIVEN** un file con `pool_units` 0 in debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave.
- **GIVEN** il giocatore che tiene `action_primary` a una pozza, **WHEN** rilascia il tasto dopo 1 s, **THEN** il secchio contiene 5 unità e la pozza ha perso 5 unità.

## Open Questions

- **Scala delle quantità.** 24.000 unità e un secchio da 10 danno 2.400 viaggi a mano: impossibile da solo, quindi la run si vince con capacità, velocità e macchine. Va provato con il prototipo 3D e il GDD Economia.
- **Ultime gocce.** Svuotare tutto può rendere noioso l'ultimo pezzo: le macchine di fine run (Macchine) dovrebbero aiutare. Da rivalutare dopo il primo playtest.
- **Lava non raggiungibile.** Se un accesso (strato) non viene mai comprato, la lava di quello strato non si svuota e la vittoria è impossibile: Strumenti e Negozio deve garantire che tutti gli accessi siano acquistabili.
- **Visual e audio** del riempimento e dell'esaurimento: Visual lava e feedback e Audio.
