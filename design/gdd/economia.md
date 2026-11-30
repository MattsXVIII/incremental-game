# Economia

> **Status**: Designed (in attesa di `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Implements Pillar**: Parti dal poco, Il momento in cui scatta

## Summary

L'Economia trasforma la lava consegnata in monete e fissa la curva dei prezzi con cui il giocatore compra strumenti e accessi. È ciò che fa sentire la crescita: poco all'inizio, tanto quando "ingranano" i mezzi.

> **Quick reference** — Category: `Economy` · Priority: `MVP` · Key deps: `Game Data Config, Consegna`

## Overview

Economia ascolta `delivery_completed(units, value)` di Consegna e accredita `coins = round(value × coin_per_value)`. Le monete servono solo a comprare nel negozio (Strumenti e Negozio): non c'è altra fonte né altro uso nell'MVP, e non c'è un limite di tempo per spenderle. Gli strumenti si comprano a livelli e il prezzo di ogni livello sale con una curva geometrica; gli accessi agli strati (corde) sono acquisti singoli con prezzo proprio. Economia possiede il saldo monete, la formula dei prezzi, le regole di acquisto e gli obiettivi di ritmo (quanto ci vuole a comprare ogni cosa). Strumenti e Negozio possiede l'elenco degli strumenti, gli effetti dei livelli e i prezzi base. I numeri stanno in `assets/data/economy.json`.

## Player Fantasy

Parti con poche monete e ogni consegna sembra un passo vero. Poi il secchio più grande, le scarpe, la corda più lunga: ogni acquisto accorcia il viaggio o riempie di più, e si vede il contatore delle monete correre. Sai sempre quale è il prossimo acquisto e quanto manca.

## Detailed Design

### Core Rules

1. **Monete.** Il saldo `coins` è un intero ≥ 0, parte da `starting_coins` (0). Non c'è debito.
2. **Guadagno.** A ogni `delivery_completed(units, value)`: `coins += round(value × coin_per_value)`. Economia emette `coins_changed(saldo, variazione)`.
3. **Acquisto.** Il negozio chiede `try_purchase(item_id, prezzo)`. Se `coins ≥ prezzo`, il saldo scende di `prezzo`, l'acquisto è confermato e Economia emette `purchase_completed(item_id, prezzo)`. Altrimenti non succede nulla e il negozio mostra "mancano N monete".
4. **Prezzo dei livelli.** Per uno strumento con `base_price` e `growth`: `price(n) = round(base_price × growth^(n − 1))`, con n = livello da comprare (1 = primo acquisto). `base_price` e `growth` stanno nel record dello strumento (Strumenti e Negozio); `growth` ha un predefinito `price_growth_default` (1,6) se omesso.
5. **Prezzo degli accessi.** Ogni accesso (`access_rope_2..4`) ha un prezzo fisso nel suo record in `shop_tools.json`. Obiettivi di partenza (provvisori, con `coin_per_value` 0,5): 225, 1.800, 9.000 monete.
6. **Nessun rimborso e nessuna vendita.** Gli acquisti non si annullano nella run.
7. **Riavvio.** A inizio di ogni run `coins = starting_coins`. I bonus permanenti (Meta-progressione) possono modificare `starting_coins` o `coin_per_value`.
8. **Valore della lava.** Il valore di ogni unità lo decide la ricchezza dello strato (Lava e Secchiello): 1; 2,5; 5,5; 11. Con `coin_per_value` 1 una unità dello strato 1 vale 1 moneta; con il predefinito 0,5 ne vale 0,5 (le monete sono più rare, decisione di Teo 2026-11-30).
9. **Dati.** `assets/data/economy.json`: `data_version` (int ≥1, 1), `coin_per_value` (float 0,1–10, 0,5), `starting_coins` (int 0–1000, 0), `price_growth_default` (float 1,05–3,0, 1,6).

### States and Transitions

Economia non ha stati oltre il saldo. Il saldo cresce con le consegne e scende con gli acquisti, mai sotto zero.

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---------|-----------|------|--------------|
| Consegna | in → | `delivery_completed(units, value)` | Consegna emette |
| Strumenti e Negozio | in/out | In: `try_purchase`. Out: `purchase_completed`, saldo | Negozio |
| Game Data Config | in → | `economy.json` | Game Data Config valida |
| HUD | out → | `coins`, `coins_changed` | HUD |
| Esito run e riavvio | in → | Reset del saldo a inizio run | Esito run |
| Meta-progressione | in → | Bonus a `starting_coins` e `coin_per_value` | Meta-progressione |
| Salvataggio | out → | Saldo | Salvataggio |

Strumenti e Negozio, HUD, Esito run, Meta-progressione e Salvataggio non hanno ancora un GDD: interfacce provvisorie.

## Formulas

**coins_earned** = `round(value × coin_per_value)`. **Example:** consegna da 10 unità dello strato 2 (value 25), `coin_per_value` 1: 25 monete.

**price(n)** = `round(base_price × growth^(n − 1))`. **Example:** `base_price` 8, growth 1,6: 8, 13, 20, 33, 52.

**trip_income(L)** — monete per viaggio al livello L, a secchio pieno e senza bonus: `bucket_capacity × lava_richness[L] × coin_per_value`. **Example:** L = 1: 10 × 1,0 = 10; L = 2: 25; L = 3: 55; L = 4: 110.

**income_rate(L)** — monete al secondo: `trip_income(L) / (cycle_time(L) + fill_time + deliver_time)` (`cycle_time` in Volcano World, `fill_time` in Lava e Secchiello). **Example:** L = 1: 10 / (40,5 + 2 + 0,6) ≈ 0,23 monete/s ≈ 14 monete/min. L = 4: 110 / (270 + 2 + 0,6) ≈ 0,40 monete/s ≈ 24 monete/min.

**time_to_afford(prezzo, L)** = `prezzo / income_rate(L)`. **Example:** prima corda (150) con L = 1: 150 / 0,23 ≈ 650 s ≈ 3,6 giorni di gioco (10,8 minuti reali).

**lava_value_total** = `Σ pool_units × lava_points × lava_richness × coin_per_value`. **Example:** 3.000 × 1 + 6.000 × 2,5 + 10.000 × 5,5 + 5.000 × 11 = 3.000 + 15.000 + 55.000 + 55.000 = 128.000 monete se si consegna tutta la lava.

## Edge Cases

- **If `value × coin_per_value` non è intero**: si arrotonda al più vicino (`round`); un'unica consegna da meno di 0,5 monete vale 0, ma il saldo non scende.
- **If `try_purchase` con `coins` esattamente uguale al prezzo**: l'acquisto riesce e il saldo va a 0.
- **If `try_purchase` con `coins` minore del prezzo**: nessun effetto, nessun evento di acquisto.
- **If due acquisti arrivano nello stesso passo fisico**: sono elaborati in ordine; il secondo può fallire se il saldo non basta più.
- **If il prezzo calcolato supera il massimo intero**: il file è fuori intervallo (vedi Tuning Knobs); in debug l'avvio si ferma.
- **If un bonus permanente aumenta `coin_per_value`**: vale per tutte le consegne successive, non per le passate.
- **If si carica un salvataggio**: il saldo è ripristinato; le consegne già contabilizzate non si ripetono.
- **If `economy.json` ha `price_growth_default` fuori da 1,05–3,0**: Game Data Config rifiuta il file.

## Dependencies

| Sistema | Tipo | Interfaccia |
|---------|------|-------------|
| **Depends on** Consegna | Hard | `delivery_completed` |
| **Depends on** Game Data Config | Hard | `economy.json` |
| **Depends on** Volcano World | Soft | `lava_richness`, `cycle_time` (solo per le stime) |
| **Depended on by** Strumenti e Negozio | Hard | `try_purchase`, saldo |
| **Depended on by** HUD, Esito run, Meta-progressione, Salvataggio | Soft | Saldo, reset, bonus |

## Tuning Knobs

| Chiave | Tipo | Intervallo | Predefinito | Effetto |
|--------|------|-----------|-------------|---------|
| `coin_per_value` | float | 0,1–10 | 0,5 | Quanto vale la lava in monete (scala tutta l'economia) |
| `starting_coins` | int | 0–1000 | 0 | Monete a inizio run |
| `price_growth_default` | float | 1,05–3,0 | 1,6 | Ripidità dei prezzi dei livelli |
| prezzi degli accessi | int | 10–1.000.000 | 225 / 1.800 / 9.000 | Ritmo con cui si aprono gli strati (in `shop_tools.json`) |

Il prezzo massimo di qualsiasi acquisto è 10.000.000 monete (controllato da Game Data Config).

## Acceptance Criteria

- **GIVEN** `coin_per_value` 1,0 e saldo 0, **WHEN** arriva `delivery_completed(10, 25)`, **THEN** il saldo è 25 e `coins_changed(25, +25)` è emesso.
- **GIVEN** `coin_per_value` 1,5 e `value` 5, **WHEN** arriva la consegna, **THEN** il saldo guadagna 8 monete (7,5 arrotondato).
- **GIVEN** `base_price` 8 e `growth` 1,6, **WHEN** si calcolano i prezzi dei livelli 1-5, **THEN** valgono 8, 13, 20, 33, 52.
- **GIVEN** saldo 100 e prezzo 100, **WHEN** il negozio chiama `try_purchase`, **THEN** l'acquisto riesce e il saldo è 0.
- **GIVEN** saldo 99 e prezzo 100, **WHEN** il negozio chiama `try_purchase`, **THEN** nessun cambiamento e nessun `purchase_completed`.
- **GIVEN** saldo 100 e due `try_purchase` da 60 nello stesso passo, **WHEN** il passo è eseguito, **THEN** il primo riesce, il secondo fallisce e il saldo è 40.
- **GIVEN** i valori di partenza, **WHEN** si calcola `lava_value_total`, **THEN** vale 128.000.
- **GIVEN** un giocatore senza bonus al livello 1 con secchio da 10, **WHEN** si calcola `time_to_afford(150, 1)`, **THEN** vale 650 s ± 30 s.
- **GIVEN** un file con `price_growth_default` 5 in debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave.
- **GIVEN** una nuova run, **WHEN** parte, **THEN** il saldo è `starting_coins`.

## Open Questions

- **Ritmo reale.** Prima corda dopo circa 11 minuti reali, ultima corda con 6.000 monete: da verificare con una simulazione e il prototipo 3D. Se i tempi sono troppo lunghi o corti si agisce su `coin_per_value` e sui prezzi, non sulla lava.
- **Prezzi degli strumenti.** `base_price` e livelli di ogni strumento sono di Strumenti e Negozio; qui servono solo la curva e gli obiettivi di ritmo.
- **Meta-progressione.** Come i bonus permanenti cambiano `starting_coins` e `coin_per_value` (Meta-progressione, vertical slice).
- **Aggiornamento 2026-11-30.** `coin_per_value` è sceso a 0,5 e il catalogo è stato allargato (vedi Strumenti e Negozio): lava totale 64.000 monete contro circa 23.000 di catalogo. Gli esempi con `coin_per_value` 1,0 restano validi come esempi di formula; gli obiettivi di ritmo vanno rifatti con la simulazione.
- **Monete in eccesso.** Con 128.000 monete totali e una run che deve svuotare tutto, il giocatore a fine run potrebbe avere monete inutili: valutare un sink (strumenti costosi di fine run) in Strumenti e Negozio.
