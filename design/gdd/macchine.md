# Macchine

> **Status**: Revised 2026-12-02 (corregge la revisione NEEDS REVISION; MVP: solo carrucola e verricello; in attesa di nuova `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-12-02
> **Implements Pillar**: Le tue mani sulla lava, Il momento in cui scatta

## Summary

Le macchine facilitano il viaggio, non lo sostituiscono. Nell'MVP c'è una sola macchina: la **carrucola**, una per ogni strato sotto il bordo (strati 2–4; lo strato 1 sta in cima al cratere e non ne ha bisogno). Il giocatore riempie il secchio a mano, lo versa nella cassa della carrucola tenendo premuto `action_primary`, e la cassa, quando è piena o quando il giocatore la manda, sale da sola fino al carro e consegna. Il giocatore non risale: resta al lavoro, ma riempie e versa sempre lui. Il **verricello** rende tutte le carrucole più veloci.

> **Quick reference** — Category: `Gameplay` · Priority: `MVP` (carrucola e verricello) · Key deps: `Strumenti e Negozio, Economia, Lava e Secchiello, Consegna`

## Overview

Una carrucola è installata, dopo l'acquisto, all'attacco della corda dello strato (la cornice dove il giocatore scende). Ha una **cassa** che sale e scende lungo la corda a `haul_speed` m/s e porta fino a `crate_capacity_units` unità. Il giocatore, con il secchio non vuoto, vicino alla carrucola **tiene premuto `action_primary`** per `pour_time_s` secondi (stato Lavoro): a fine versata il secchio si svuota nella cassa. La cassa accumula le versate finché ne entra un'altra a secchio pieno; quando non ne entra più, o quando la lava dello strato è finita, parte da sola. Il giocatore può anche mandarla prima con `interact` alla carrucola. Arrivata al carro, la lava è consegnata come se il giocatore l'avesse portata (Consegna emette `delivery_completed(units, value)`); poi la cassa ridiscende da sola. Mentre la cassa è in viaggio il giocatore non può versare: riempie il secchio e aspetta. Il giocatore fa sempre il lavoro di riempire e versare: la macchina risparmia solo la salita, la parte più lunga e faticosa del viaggio agli strati profondi. Il verricello si compra a livelli e aumenta `haul_speed`. Le altre macchine (pompa, carrello automatico, macchine di fine run) sono fuori dall'MVP.

## Player Fantasy

La prima volta che versi il secchio e vedi la cassa partire verso l'alto senza di te, capisci che sei diventato più grande del tuo secchio. Non fai meno fatica per sempre: fai un altro tipo di fatica, più veloce, più ritmica: riempi, versa, riempi, versa, e senti la cassa salire e scendere come un battito. Ma la macchina non lavora da sola: se ti fermi, si ferma.

## Detailed Design

### Core Rules

1. **Una carrucola per strato sotto il bordo.** Si compra nel negozio una per strato (`pulley_2..4`); la carrucola dello strato N richiede la corda dello strato N (`access_rope_N`). Lo strato 1 non ha carrucola. Dopo l'acquisto la carrucola appare alla cornice, vicino all'attacco della corda che sale.
2. **Versare (gesto).** Vicino alla carrucola (entro `interact_range`), con `carried_units > 0` e la cassa **a riposo** (alla cornice, con spazio per questa versata), il giocatore **tiene premuto `action_primary`** (lo stesso tasto con cui riempie alle pozze: è il tasto del secchio; `interact` resta per la corda e per mandare la cassa, quindi corda e carrucola vicine non entrano in conflitto). Parte lo stato Lavoro. Se il tasto è tenuto per `pour_time_s` secondi, Lava e Secchiello svuota il secchio con `pour_into_crate()` (ritorna unità e valore, secchio a zero nello stesso passo, emette `bucket_poured(units, value)`) e la cassa le registra. **Se il tasto è rilasciato prima, o si apre un menu, o si cade, non succede nulla**: il secchio non cambia. La versata è tutto o niente (non esiste una versata parziale).
3. **Capacità e partenza.** La cassa porta al massimo `crate_capacity_units` unità. Dopo ogni versata la cassa **parte da sola** se non ci starebbe un altro secchio pieno (`unità nella cassa + bucket_capacity > crate_capacity_units`) o se lo strato non ha più lava nelle pozze. Il giocatore può mandarla prima premendo `interact` alla carrucola (con la cassa a riposo e almeno 1 unità dentro; con la cassa vuota non succede nulla). Con i valori di partenza (cassa 150, secchio massimo 49) la cassa parte dopo 3 versate piene; con un secchio da 10, dopo 14.
4. **Cassa in viaggio.** Con la cassa non a riposo, la versata non parte; il giocatore vede un indicatore di quanto manca al ritorno e può intanto riempire il secchio.
5. **Viaggio della cassa.** Sale e scende a `haul_speed` m/s lungo la `depth_m` dello strato (Volcano World). Tempo di andata e ritorno: `haul_rt = 2 × depth_m / haul_speed` (più `crate_return_delay_s`, 0 di partenza).
6. **Consegna automatica.** All'arrivo della cassa al carro, Consegna riceve `deliver_from_machine(units, value)` (nuova interfaccia di Consegna), aggiorna il registro ed emette `delivery_completed(units, value)` una sola volta. Nessuna monetizzazione diversa da quella del giocatore.
7. **La lava nella cassa conta come lava residua.** Per Lava e Secchiello `lava_remaining = Σ unità nelle pozze + carried_units + Σ unità nelle casse` (a riposo o in viaggio). Quindi versare l'ultimo secchio nella cassa **non** porta `lava_remaining` a 0 e **non** fa partire `volcano_emptied`: la vittoria arriva solo dopo l'ultimo `delivery_completed`, anche quando l'ultimo carico arriva da una cassa. Se la scadenza arriva con unità ancora nella cassa, contano come lava residua (sconfitta), come per il secchio pieno (Esito run). Questo chiude la vittoria anticipata della prima versione.
8. **Verricello.** Oggetto a 2 livelli (`winch`, richiede `pulley_2`); `haul_speed` vale 1,5 m/s senza verricello, 2,5 al livello 1, 4,0 al livello 2 (`haul_speed_levels`, indice = livello). Vale per tutte le carrucole.
9. **La macchina non lavora da sola.** Nell'MVP non ci sono macchine che riempiono, versano o consegnano senza il giocatore. Se il giocatore non versa, non succede nulla.
10. **Caduta e riapparizione.** La cassa non è influenzata dalla caduta del giocatore.
11. **Salire al bordo (negozio).** Il giocatore che sale con carico nella cassa non lo perde: il carico resta nella cassa e può essere mandato con `interact` prima di salire. La cassa non parte da sola solo perché il giocatore si allontana.
12. **Dati.** `assets/data/machines.json` (posseduto da questo sistema): `data_version` (int ≥1, 1), `pour_time_s` (float 0,5–5, 2,5), `crate_capacity_units` (int 10–1.000, 150), `haul_speed_levels` (array di 3 float, 0,5–20; 1,5 / 2,5 / 4,0), `crate_return_delay_s` (float 0–5, 0). Vincolo: `crate_capacity_units` ≥ la capacità massima del secchio (49) in `shop_tools.json`, altrimenti nessuna versata ci starebbe.

### States and Transitions

| Stato della cassa | Descrizione | Transizioni |
|---|---|---|
| A riposo | Alla cornice, con 0 o più unità dentro, pronta a ricevere | → A riposo (versata completata, c'è ancora posto) · → In salita (non c'è posto per un altro secchio pieno, lava dello strato finita, o `interact` del giocatore) |
| In salita | Porta lava al carro | → Consegna (arrivata al bordo) |
| Consegna | Arrivata, `delivery_completed` emesso | → In discesa |
| In discesa | Ritorna alla cornice | → A riposo (cassa vuota) |

La carrucola dello strato non comprata ha stato `Assente`.

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---|---|---|---|
| Strumenti e Negozio | in → | Presenza di `pulley_N`, livello del verricello | Negozio |
| Lava e Secchiello | out → / in | `pour_into_crate()` svuota il secchio e ritorna unità e valore; `crate_units` (somma delle casse) entra in `lava_remaining` | Lava e Secchiello (nuova funzione e nuova formula) |
| Consegna (carro) | out → | `deliver_from_machine(units, value)` | Consegna (nuova interfaccia) |
| Economia | indiretta | `delivery_completed` | Economia |
| Volcano World | in → | `depth_m` dello strato, posizione dell'attacco della corda | Volcano World |
| Player Controller | in → | `action_primary` tenuto (versata), `interact` (manda la cassa), stato Lavoro | Player Controller |
| Run Clock | in → | La cassa si ferma con il tempo (pausa, negozio) | Run Clock |
| HUD | out → | Stato e carico della cassa, tempo al ritorno | HUD |
| Salvataggio | out → | Stato, posizione e carico della cassa | Salvataggio |
| Game Data Config | in → | `machines.json` | Game Data Config valida |

**Modifiche richieste agli altri GDD** (da propagare, vedi Open Questions): (1) Lava e Secchiello regola 7 (`pour_into_crate()` svuota anche il secchio) e regola 9 / formula `lava_remaining` (somma anche le unità nelle casse; la vittoria si controlla dopo `delivery_completed`); (2) Consegna regola 5 (`delivery_completed` anche da `deliver_from_machine`); (3) Player Controller: `climb_bonus` non include più "la carrucola" (era un esempio), e `action_primary` serve anche a versare; (4) Volcano World e Discesa e Traversata: lo strato 1 in cima al cratere, niente `rope_1`.

## Formulas

Unità: `depth_m` in metri (Volcano World: strato 2 = 40, strato 3 = 80, strato 4 = 140), velocità in m/s, tempi in secondi.

**haul_rt(L)** = `2 × depth_m[L] / haul_speed` (+ `crate_return_delay_s`). **Example:** strato 4 (140 m) a 1,5 m/s: 186,7 s; con verricello al massimo (4 m/s): 70 s. Strato 2 (40 m): 53,3 s a 1,5 m/s, 20 s a 4 m/s. Strato 3 (80 m) a 4 m/s: 40 s.

**player_cycle(L)** (un secchio, giocatore con carrucola) = `fill_time + pour_time_s + local_walk(L)`, con `fill_time = bucket_capacity / fill_rate` e `local_walk(L) = pool_distance_m[L] / (walk_speed × (1 + walk_bonus) × load_multiplier) + pool_distance_m[L] / (walk_speed × (1 + walk_bonus))`: la andata dalla pozza alla carrucola è **con il secchio carico** (`load_multiplier` = 1 − `load_slow_factor` × `load_ratio`, Player Controller), il ritorno è a vuoto. **Example:** strato 2 (pozza a 8 m), secchio 10, pala 5/s, nessun bonus: 2 + 2,5 + 8/(3,5 × 0,5) + 8/3,5 = 2 + 2,5 + 4,57 + 2,29 = 11,4 s. Strato 4 (pozza a 12 m), secchio 49, pala 10/s, scarpe massime (walk_bonus 1,0): 4,9 + 2,5 + 12/(7 × 0,5) + 12/7 = 4,9 + 2,5 + 3,43 + 1,71 = 12,5 s; senza scarpe: 17,7 s.

**crate_pours** = `max(1, floor(crate_capacity_units / bucket_capacity))`: quante versate fa la cassa per viaggio. **Example:** 150 / 49 = 3 versate; 150 / 10 = 15; (il motore ferma la cassa quando `unità + bucket_capacity > crate_capacity_units`, quindi 14 versate da 10 se non si arriva a 150 esatti).

**machine_cycle(L)** (per versata, a regime) = `max(player_cycle(L), haul_rt(L) / crate_pours)`: il ciclo è limitato dalla più lenta tra le mani del giocatore e la cassa. **Example:** strato 4, secchio 49, 4 m/s, scarpe massime: `haul_rt / crate_pours` = 70 / 3 = 23,3 s contro `player_cycle` 12,5 s: la cassa limita; con 1,5 m/s: 186,7 / 3 = 62,2 s.

**units_per_second** (con macchina) = `bucket_capacity / machine_cycle(L)`. **Example:** strato 4, secchio 49, 4 m/s: 49 / 23,3 = 2,1 unità/s; a 1,5 m/s: 49 / 62,2 = 0,79 unità/s. Per confronto, lo stesso strato a mano (secchio 49, nessun bonus) richiede un ciclo di 269 s (88 s di discesa a vuoto, 4,9 s di riempimento, 176 s di salita carico), cioè 0,18 unità/s.

**Quota di attesa.** Con la cassa limitante il giocatore aspetta. Nella simulazione il giocatore ideale aspetta la cassa il 42% del tempo di gioco (34% a hf 1,3, 27% a hf 1,6). È il costo del limite di ritmo della cassa: vedi Open Questions.

**Simulazione** (`tools/balance/simulazione-economia-macchine.py`, stessi valori di questo GDD e di Strumenti e Negozio): lava finita al giorno **62,4** (ideale), **71,1** (hf 1,3), **79,8** (hf 1,6) su 90; senza macchine nessun giocatore vince (128, 167, 205). **Obiettivo di ritmo:** ideale 58–64, normale 70–80, lento entro 90.

## Edge Cases

- **If `action_primary` alla carrucola con il secchio vuoto**: nessun effetto (nessun evento, breve feedback di Audio/Visual).
- **If la cassa è in viaggio, o è a riposo ma non c'è posto per questa versata**: la versata non parte. Se la cassa è a riposo con carico e non ci sta il secchio, la cassa è già partita da sola per la regola 3; il giocatore aspetta il ritorno.
- **If il giocatore rilascia `action_primary` o apre un menu o il negozio a metà versata**: stato Bloccato o Camminata; la versata è annullata, il secchio e la cassa non cambiano. Alla chiusura del menu la versata riparte da zero solo se `action_primary` è ancora tenuto.
- **If `interact` alla carrucola con la cassa vuota o in viaggio**: nessun effetto; l'indicatore mostra il tempo mancante.
- **If il tempo è fermo (pausa, negozio)**: la cassa resta ferma.
- **If l'ultima lava dello strato è versata**: la cassa parte con quello che ha (regola 3), così nessuna lava resta dimenticata a riposo.
- **If il giocatore sale al bordo con carico nella cassa a riposo**: il carico resta lì (regola 11); `lava_remaining` lo conta. Il HUD mostra "cassa carica" per ricordarlo.
- **If l'ultima lava è versata e la cassa non è ancora arrivata**: `lava_remaining` resta maggiore di 0 (regola 7); `volcano_emptied` parte dopo l'ultimo `delivery_completed`.
- **If la cassa arriva al carro mentre il giocatore consegna a mano**: le due consegne sono elaborate in ordine nello stesso passo, ognuna emette il suo evento (registro di Consegna).
- **If si compra il verricello con la cassa in viaggio**: la nuova velocità vale dal viaggio successivo.
- **If `bucket_capacity` aumenta con la cassa già carica**: le unità già dentro restano; la regola di partenza usa la nuova capacità dalla versata successiva.
- **If si carica un salvataggio con la cassa carica o in viaggio**: stato, posizione e carico sono ripristinati; le unità non si perdono e non si consegnano due volte.
- **If `haul_speed_levels` non ha 3 valori, ne ha uno fuori intervallo, o `crate_capacity_units` è minore della capacità massima del secchio**: Game Data Config rifiuta il file (debug ferma l'avvio).
- **If la carrucola è comprata ma lo strato è esaurito**: resta lì, senza effetto.
- **If la scadenza arriva con unità nella cassa**: contano come lava residua (regola 7).

## Dependencies

| Sistema | Tipo | Interfaccia |
|---|---|---|
| **Depends on** Strumenti e Negozio | Hard | `pulley_2..4`, `winch` |
| **Depends on** Lava e Secchiello | Hard | `pour_into_crate()`, `lava_remaining` con le casse |
| **Depends on** Consegna (carro) | Hard | `deliver_from_machine` |
| **Depends on** Volcano World | Hard | `depth_m`, attacco della corda |
| **Depends on** Player Controller | Hard | `action_primary` (versata), `interact`, stato Lavoro |
| **Depends on** Game Data Config | Hard | `machines.json` |
| **Depends on** Run Clock | Soft | Tempo fermo |
| **Depended on by** HUD, Salvataggio | Soft | Stato e carico della cassa |
| **Depended on by** Lava e Secchiello, Esito run | Hard | `crate_units` per la vittoria e la sconfitta |

## Tuning Knobs

| Chiave | Tipo | Intervallo | Predefinito | Effetto |
|---|---|---|---|---|
| `pour_time_s` | float (s) | 0,5–5 | 2,5 | Quanto si lavora a ogni versata; più è alto, più i giocatori lenti perdono tempo |
| `crate_capacity_units` | int | 10–1.000 | 150 | Versate per viaggio (150 / 49 = 3): la leva principale tra ritmo e attesa. Con 100 (2 versate) l'ideale finisce al giorno 76 e il lento oltre la scadenza (91); con 220 (4 versate) l'ideale al giorno 56, il normale al 65, il lento al 74 (troppo facile); con 330 al giorno 49. Misurati con gli altri valori di partenza |
| `haul_speed_levels` | array float (m/s) | 0,5–20 | 1,5 / 2,5 / 4,0 | Velocità della cassa: la cassa è il collo di bottiglia agli strati 3 e 4 |
| `crate_return_delay_s` | float (s) | 0–5 | 0 | Attesa extra a cornice prima di una nuova versata |
| prezzi di `pulley_2..4` e `winch` | int | 10–1.000.000 | 750 / 2.250 / 6.000; 450 / 720 | Quando la macchina arriva (in `shop_tools.json`) |

## Acceptance Criteria

- **GIVEN** `pulley_2` comprata e cassa a riposo, secchio con 10 unità dello strato 2, **WHEN** il giocatore tiene premuto `action_primary` alla carrucola per 2,5 s, **THEN** il secchio è vuoto e la cassa contiene 10 unità.
- **GIVEN** la stessa situazione, **WHEN** il giocatore rilascia `action_primary` dopo 1,0 s, **THEN** il secchio ha ancora 10 unità e la cassa è vuota.
- **GIVEN** la cassa in viaggio, **WHEN** il giocatore tiene premuto `action_primary` alla carrucola, **THEN** non cambia nulla.
- **GIVEN** una cassa da 150 con 98 unità e un secchio da 49, **WHEN** il giocatore versa, **THEN** la cassa ha 147 unità e parte (147 + 49 > 150).
- **GIVEN** una cassa con 20 unità a riposo, **WHEN** il giocatore preme `interact` alla carrucola, **THEN** la cassa parte con 20 unità.
- **GIVEN** strato 4 (140 m) e `haul_speed` 1,5, **WHEN** si calcola `haul_rt`, **THEN** vale 186,7 s ± 1 s.
- **GIVEN** verricello al livello 2 (4,0 m/s), **WHEN** si calcola `haul_rt` per lo strato 4, **THEN** vale 70 s ± 1 s.
- **GIVEN** una cassa con 10 unità dello strato 2 (valore 25), **WHEN** arriva al carro, **THEN** `delivery_completed(10, 25)` è emesso una volta e il registro cresce di 1.
- **GIVEN** l'ultima lava del vulcano versata nella cassa e `lava_remaining` che conta le casse, **WHEN** la cassa è ancora in viaggio, **THEN** `lava_remaining` è maggiore di 0 e `volcano_emptied` non è emesso; **WHEN** la cassa arriva, **THEN** `delivery_completed` è emesso e subito dopo `volcano_emptied`, una volta sola.
- **GIVEN** il tempo di gioco fermo (negozio aperto), **WHEN** passano 10 s reali, **THEN** la cassa non si muove.
- **GIVEN** un salvataggio con la cassa a metà salita, **WHEN** si carica, **THEN** la cassa riprende da lì e consegna una sola volta.
- **GIVEN** `pulley_2` e `access_rope_2` non comprata, **WHEN** il giocatore apre il negozio, **THEN** `pulley_2` è bloccata.
- **GIVEN** il catalogo di partenza, **WHEN** si cerca una carrucola per lo strato 1, **THEN** non esiste.
- **GIVEN** una run simulata con tutti i valori di partenza, **WHEN** si esegue `tools/balance/simulazione-economia-macchine.py` (due volte), **THEN** l'output è identico, la lava dell'ideale è esaurita tra il giorno 58 e il 64, quella del giocatore con hf 1,3 tra 70 e 80, con hf 1,6 entro il 90, e senza macchine nessuno finisce.
- **GIVEN** un `machines.json` con 2 valori in `haul_speed_levels`, o con `crate_capacity_units` 40 (minore del secchio massimo 49), in debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave.

## Open Questions

- **Propagare le modifiche** agli altri GDD (elenco nelle Interactions): Lava e Secchiello, Consegna, Player Controller, Volcano World, Discesa e Traversata, Economia (prezzi e obiettivi di ritmo). Da fare con `/propagate-design-change` dopo l'ok di Teo.
- **Quanta attesa è accettabile?** A regime il giocatore ideale aspetta la cassa il 42% del tempo. Il collo di bottiglia è la cassa agli strati 3 e 4, non le mani. Leve già nei Tuning Knobs: `crate_capacity_units` più alto o `haul_speed_levels` più veloci riducono l'attesa ma fanno vincere troppo presto (con la cassa a 330 l'ideale finisce al giorno 49 e aspetta il 27% del tempo). Una soluzione di design (non provata): una seconda cassa per corda, o un lavoro da fare durante l'attesa. Da decidere dopo il prototipo 3D. Questa è una **scelta di Teo**.
- **La cassa accumula versate** (nuova regola rispetto alla prima versione, che ne portava una sola): con una versata per viaggio e il secchio fino a 110 il giocatore ideale aspettava il 62% del tempo e la sua abilità contava poco (giorno 52, 54, 58 per hf 1,0, 1,3, 1,6). Con il secchio massimo a 49 e una versata per viaggio (`crate_capacity_units` 49) nessuno vince in tempo (giorno 114 per l'ideale, attesa 66%). Se Teo preferisce "una versata per viaggio", serve un secchio più grande o una cassa più veloce e il bilanciamento va rifatto con la simulazione.
- **Altre macchine** (pompa, carrello automatico, macchine di fine run per le "ultime gocce"): Vertical Slice, nello studio sugli oggetti.
- **Sensazione**: ritmo "riempi, versa, aspetta" va provato nel prototipo 3D del pozzo prima di fissare `haul_speed_levels` e `pour_time_s`. Il gesto del versare (tenere premuto `action_primary` 2,5 s) va provato: se è fastidioso si può accorciare `pour_time_s`.
- **Visual e audio** della cassa e della carrucola: Visual lava e feedback e Audio.
- **Valutare un limite di spessore**: se serve a mantenere il giocatore "motore", valutare che la carrucola funzioni solo vicino al giocatore (non nell'MVP).
