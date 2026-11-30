# Macchine

> **Status**: Designed (MVP: solo carrucola e verricello; in attesa di `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Implements Pillar**: Le tue mani sulla lava, Il momento in cui scatta

## Summary

Le macchine facilitano il viaggio, non lo sostituiscono. Nell'MVP c'è una sola macchina: la **carrucola**, una per ogni strato. Il giocatore riempie il secchio a mano, lo versa nella cassa della carrucola, e la cassa sale da sola fino al carro e consegna. Il giocatore non risale: resta al lavoro, ma riempie e versa sempre lui. Il **verricello** rende la carrucola più veloce.

> **Quick reference** — Category: `Gameplay` · Priority: `MVP` (carrucola e verricello) · Key deps: `Strumenti e Negozio, Economia, Lava e Secchiello, Consegna`

## Overview

Una carrucola è installata, dopo l'acquisto, all'attacco della corda dello strato (la cornice dove il giocatore scende). Ha una **cassa** che sale e scende lungo la corda a `haul_speed` m/s. Il giocatore, con il secchio non vuoto, preme `interact` alla carrucola: il secchio si svuota nella cassa (`pour_time_s` secondi, stato Lavoro) e la cassa parte verso il carro. Quando arriva, la lava è consegnata come se il giocatore l'avesse portata (Consegna emette `delivery_completed(units, value)`), poi la cassa ridiscende da sola. Se la cassa è ancora in viaggio, il giocatore non può versare e deve aspettare. Il giocatore fa sempre il lavoro di riempire e versare: la macchina risparmia solo la salita (la parte più lunga e faticosa del viaggio a strati profondi). Il verricello si compra a livelli e aumenta `haul_speed`. Le altre macchine (pompa, carrello automatico, macchine di fine run) sono fuori dall'MVP.

## Player Fantasy

La prima volta che versi il secchio e vedi la cassa partire verso l'alto senza di te, capisci che sei diventato più grande del tuo secchio. Non fai meno fatica per sempre: fai un altro tipo di fatica, più veloce, più ritmica: riempi, versa, riempi, versa, e senti la cassa scendere e salire come un battito. Ma la macchina non lavora da sola: se ti fermi, si ferma.

## Detailed Design

### Core Rules

1. **Una carrucola per strato.** Si compra nel negozio una per strato (`pulley_1..4`); la carrucola dello strato N richiede la corda dello strato N (la carrucola dello strato 1 non richiede nulla). Dopo l'acquisto appare alla cornice, vicino all'attacco della corda.
2. **Versare.** Vicino alla carrucola (entro `interact_range`), `interact` con `carried_units > 0` e cassa **a riposo** (alla cornice) avvia la versata: stato Lavoro per `pour_time_s`, poi Lava e Secchiello svuota il secchio tramite `pour_into_crate()` (ritorna unità e valore, secchio a zero, emette `bucket_poured(units, value)`), e la cassa parte. Se si interrompe la versata prima della fine (menu, caduta), non succede nulla.
3. **Cassa in viaggio.** Con la cassa non a riposo, `interact` alla carrucola non fa nulla; il giocatore vede un indicatore di quanto manca al ritorno.
4. **Viaggio della cassa.** Sale e scende a `haul_speed` m/s sulla `depth_m` dello strato (Volcano World). Tempo di andata e ritorno: `haul_rt = 2 × depth_m / haul_speed`.
5. **Consegna automatica.** All'arrivo della cassa al carro, Consegna riceve `deliver_from_machine(units, value)` (nuova interfaccia di Consegna), aggiorna il registro ed emette `delivery_completed(units, value)`. Nessuna monetizzazione immediata diversa dal giocatore.
6. **Capacità della cassa.** La cassa porta una sola versata alla volta (≤ `bucket_capacity` unità). Non esiste un accumulo.
7. **Verricello.** Oggetto a 2 livelli; i livelli portano `haul_speed` da 1,5 a 2,5 e 4,0 m/s. Vale per tutte le carrucole.
8. **La macchina non lavora da sola.** Non ci sono macchine che riempiono, versano o consegnano senza il giocatore nell'MVP. Se il giocatore non versa, non succede nulla.
9. **Caduta e riapparizione.** La cassa non è influenzata dalla caduta del giocatore.
10. **Dati.** `assets/data/machines.json` (posseduto da questo sistema): `data_version` (int ≥1, 1), `pour_time_s` (float 0,5–5, 1,5), `haul_speed_levels` (array di 3 float, 0,5–20; 1,5 / 2,5 / 4,0), `crate_return_delay_s` (float 0–5, 0).

### States and Transitions

| Stato della cassa | Descrizione | Transizioni |
|---|---|---|
| A riposo | Alla cornice, pronta | → In salita (versata completata) |
| In salita | Porta lava al carro | → Consegna (arrivata al bordo) |
| Consegna | Arrivata, `delivery_completed` emesso | → In discesa |
| In discesa | Ritorna alla cornice | → A riposo |

La carrucola dello strato non comprata ha stato `Assente`.

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---|---|---|---|
| Strumenti e Negozio | in → | Presenza di `pulley_N`, livello del verricello | Negozio |
| Lava e Secchiello | out → / in | `pour_into_crate()` svuota il secchio e ritorna unità e valore | Lava e Secchiello (nuova funzione) |
| Consegna (carro) | out → | `deliver_from_machine(units, value)` | Consegna (nuova interfaccia) |
| Economia | indiretta | `delivery_completed` | Economia |
| Volcano World | in → | `depth_m` dello strato, posizione dell'attacco della corda | Volcano World |
| Player Controller | in → | `interact`, stato Lavoro | Player Controller |
| Run Clock | in → | La cassa si ferma con il tempo (pausa, negozio) | Run Clock |
| HUD | out → | Stato della cassa (in viaggio, a riposo) | HUD |
| Salvataggio | out → | Stato e posizione della cassa | Salvataggio |
| Game Data Config | in → | `machines.json` | Game Data Config valida |

**Modifiche richieste agli altri GDD** (da propagare, vedi Open Questions): (1) Lava e Secchiello regola 7: la consegna non è più l'unico svuotamento del secchio, `pour_into_crate()` svuota anche il secchio; (2) Consegna regola 5: `delivery_completed` può arrivare anche da `deliver_from_machine`; (3) Player Controller: `climb_bonus` non include più "la carrucola" (era un esempio).

## Formulas

**haul_rt** = `2 × depth_m / haul_speed`. **Example:** strato 4 (140 m), 1,5 m/s: 186,7 s; con verricello al massimo (4 m/s): 70 s. Strato 1 (15 m) a 1,5 m/s: 20 s.

**player_cycle(L)** (giocatore con carrucola) = `fill_time + pour_time_s + local_walk`, con `fill_time = bucket_capacity / fill_rate` (Lava e Secchiello) e `local_walk = 2 × pool_distance_m[L] / effective_walk_speed`. **Example:** strato 1, secchio 10, pala 5/s, nessun bonus: 2 + 1,5 + 2 × 6/3,5 = 6,9 s.

**machine_cycle(L)** = `max(player_cycle(L), haul_rt(L))`: il ciclo è limitato dalla più lenta tra le mani del giocatore e la cassa. **Example:** strato 4, secchio 110, `fill_rate` 20, nessun bonus di camminata: player_cycle = 5,5 + 1,5 + 6,9 = 13,9 s, ma `haul_rt` = 187 s a 1,5 m/s: la cassa limita; con 4 m/s `haul_rt` = 70 s.

**units_per_second** (con macchina) = `bucket_capacity / machine_cycle(L)`. **Example:** strato 4, secchio 110, 4 m/s: 110 / 70 ≈ 1,6 unità/s. Per confronto, lo stesso strato a mano (secchio 110, nessun bonus) richiede un ciclo di circa 270 s più il riempimento (Volcano World), cioè meno di 0,4 unità/s.

**Obiettivo di ritmo** (per la simulazione): con tutte le macchine e un giocatore perfetto, la lava finisce al giorno 55–60 su 90; con un giocatore del 30% meno efficiente, al giorno 72–80.

## Edge Cases

- **If `interact` alla carrucola con il secchio vuoto**: nessun effetto (nessun evento, breve feedback di Audio/Visual).
- **If `interact` con la cassa in viaggio**: nessun effetto, l'indicatore mostra il tempo mancante.
- **If il giocatore apre un menu o il negozio a metà versata**: stato Bloccato; la versata riprende o si annulla alla chiusura (se `interact` non è più tenuto, annullata): il secchio non cambia finché la versata non finisce.
- **If il tempo è fermo (pausa, negozio)**: la cassa resta ferma.
- **If l'ultima lava è versata e la cassa non è ancora arrivata**: `lava_remaining` resta uguale finché non arriva la consegna; `volcano_emptied` parte dopo `delivery_completed`.
- **If la cassa arriva al carro mentre il giocatore consegna a mano**: le due consegne sono elaborate in ordine nello stesso passo, ognuna emette il suo evento (Consegna registro).
- **If si compra il verricello con la cassa in viaggio**: la nuova velocità vale dal viaggio successivo.
- **If si carica un salvataggio con la cassa in viaggio**: la cassa riprende dalla posizione salvata; le unità trasportate non si perdono e non si consegnano due volte.
- **If `haul_speed_levels` non ha 3 valori o ne ha uno fuori dall'intervallo**: Game Data Config rifiuta il file (debug ferma l'avvio).
- **If la carrucola è comprata ma lo strato è esaurito**: resta lì, senza effetto.

## Dependencies

| Sistema | Tipo | Interfaccia |
|---|---|---|
| **Depends on** Strumenti e Negozio | Hard | `pulley_1..4`, `winch` |
| **Depends on** Lava e Secchiello | Hard | `pour_into_crate()` |
| **Depends on** Consegna (carro) | Hard | `deliver_from_machine` |
| **Depends on** Volcano World | Hard | `depth_m`, attacco della corda |
| **Depends on** Player Controller | Hard | `interact`, stato Lavoro |
| **Depends on** Game Data Config | Hard | `machines.json` |
| **Depends on** Run Clock | Soft | Tempo fermo |
| **Depended on by** HUD, Salvataggio | Soft | Stato della cassa |

## Tuning Knobs

| Chiave | Tipo | Intervallo | Predefinito | Effetto |
|---|---|---|---|---|
| `pour_time_s` | float (s) | 0,5–5 | 1,5 | Quanto si lavora a ogni versata |
| `haul_speed_levels` | array float (m/s) | 0,5–20 | 1,5 / 2,5 / 4,0 | Velocità della cassa: il ritmo principale dell'MVP |
| `crate_return_delay_s` | float (s) | 0–5 | 0 | Attesa extra a cornice prima di una nuova versata |
| prezzi di `pulley_1..4` e `winch` | int | 10–1.000.000 | 225 / 750 / 2.250 / 6.000; 450, 720 | Quando la macchina arriva (in `shop_tools.json`) |

## Acceptance Criteria

- **GIVEN** `pulley_1` comprata e cassa a riposo, secchio con 10 unità, **WHEN** il giocatore preme `interact` alla carrucola e aspetta 1,5 s, **THEN** il secchio è vuoto e la cassa parte.
- **GIVEN** la cassa in viaggio, **WHEN** il giocatore preme `interact` alla carrucola, **THEN** non cambia nulla.
- **GIVEN** strato 4 (140 m) e `haul_speed` 1,5, **WHEN** si calcola `haul_rt`, **THEN** vale 186,7 s ± 1 s.
- **GIVEN** verricello al livello 2 (4,0 m/s), **WHEN** si calcola `haul_rt` per lo strato 4, **THEN** vale 70 s ± 1 s.
- **GIVEN** una versata da 10 unità dello strato 2 (valore 25), **WHEN** la cassa arriva al carro, **THEN** `delivery_completed(10, 25)` è emesso una volta e il registro cresce di 1.
- **GIVEN** il tempo di gioco fermo (negozio aperto), **WHEN** passano 10 s reali, **THEN** la cassa non si muove.
- **GIVEN** un salvataggio con la cassa a metà salita, **WHEN** si carica, **THEN** la cassa riprende da lì e consegna una sola volta.
- **GIVEN** `pulley_2` e `access_rope_2` non comprata, **WHEN** il giocatore apre il negozio, **THEN** `pulley_2` è bloccata.
- **GIVEN** una run simulata con giocatore perfetto e tutti i valori di partenza, **WHEN** si esegue `tools/balance/simulazione-economia-macchine.py`, **THEN** la lava è esaurita tra il giorno 50 e il 62.
- **GIVEN** un `machines.json` con 2 valori in `haul_speed_levels` in debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave.

## Open Questions

- **Propagare le modifiche** a Lava e Secchiello (regola 7), Consegna (regola 5) e Player Controller (esempio di `climb_bonus`): da fare con `/propagate-design-change` dopo l'ok di Teo.
- **Altre macchine** (pompa, carrello automatico, macchine di fine run per le "ultime gocce"): Vertical Slice, nello studio sugli oggetti.
- **Le mani limitano troppo?** Con la cassa lenta (strato 4 a 1,5 m/s il giocatore aspetta quasi 3 minuti): rischio di tempi morti. Se il playtest lo conferma, si può aggiungere una seconda cassa o un verricello più economico.
- **Sensazione**: ritmo "riempi, versa, aspetta" va provato nel prototipo 3D del pozzo prima di fissare `haul_speed_levels`.
- **Visual e audio** della cassa e della carrucola: Visual lava e feedback e Audio.
- **Valutare un limite di spessore**: se serve a mantenere il giocatore "motore", valutare che la carrucola funzioni solo vicino al giocatore (non nell'MVP).
