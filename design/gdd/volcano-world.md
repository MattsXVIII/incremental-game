# Volcano World e zone di profondità

> **Status**: Revised (da rivedere di nuovo con `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30 (revisione dopo `/design-review`)
> **Last Verified**: 2026-11-30
> **Implements Pillar**: Le tue mani sulla lava, Parti dal poco, Pressione leggibile

## Summary

Volcano World è il luogo del gioco: un grande pozzo verticale dentro il vulcano, con quattro cornici (strati) a profondità crescenti, ognuna con pozze di lava più ricca della precedente. In cima c'è il bordo del cratere con il carro e il negozio. Scendere è una questione di quanta corda hai e quanta fatica sei disposto a fare per risalire con il secchio pieno.

> **Quick reference** — Category: `Core` · Layer: `Core` · Priority: `MVP` · Key deps: `Game Data Config`

## Overview

Volcano World descrive lo spazio 3D in cui si gioca e i dati che lo definiscono. Il vulcano è un unico pozzo cilindrico: in alto il bordo del cratere (punto di partenza, carro, negozio), sotto una serie di cornici a forma di anello lungo la parete, ognuna a una profondità fissa, collegate da corde. Ogni cornice ha le sue pozze di lava e una "ricchezza" (quanto vale la lava di quello strato). Più si scende, più la lava vale, ma più si cammina e si risale col peso. Il centro del pozzo è vuoto e sul fondo c'è un lago di lava: chi cade sul fondo riappare nell'ultima posizione stabile col secchio intatto (nessuna lava persa). Non ci sono nemici né pericoli: il vulcano è un luogo da attraversare, non da combattere. Volcano World possiede forma, quote, posizioni e ricchezza degli strati; Lava e Secchiello possiede la quantità di lava e le regole di riempimento, Discesa e Traversata possiede le regole delle corde. Tutti i numeri stanno in `assets/data/volcano_layers.json`; la scelta di come costruire le scene è un ADR.

## Detailed Design

### Core Rules

1. **Forma.** Un solo pozzo verticale: un cilindro di raggio `shaft_radius_m` e bordo del cratere in alto (quota 0). La profondità si misura in metri sotto il bordo. Non ci sono altre stanze, grotte o gallerie nell'MVP.
2. **Cornici (strati).** Ogni strato è una cornice ad anello lungo la parete, larga `ledge_width_m`, a profondità `depth_m`. Gli strati sono ordinati dal più alto al più profondo. Lo strato 1 è il più vicino al bordo.
3. **Bordo del cratere (superficie).** È la zona di partenza: punto di inizio della run, carro (consegna), negozio. È a distanza `rim_to_shaft_m` metri a piedi dall'attacco della prima corda. Non contiene lava. Il suo orlo interno, verso il pozzo, ha la stessa barriera delle cornici (regola 8), interrotta solo all'attacco della prima corda.
4. **Pozze di lava.** Ogni strato ha `lava_points` punti di prelievo, posti sulla cornice a distanza `pool_distance_m` (a piedi) dall'attacco della corda che sale (non dalla corda che scende). **Posizione:** sulla linea mediana della cornice (raggio `shaft_radius_m − ledge_width_m / 2`) i percorsi si misurano lungo quell'arco. Le pozze stanno dal lato opposto alla corda che scende: la corda che scende è a `+rope_offset_m` dall'attacco della corda che sale in senso orario, le pozze sono a `−pool_distance_m` in senso antiorario. I `lava_points` punti stanno tutti alla stessa distanza lungo l'arco e sono distribuiti a intervalli regolari sulla larghezza della cornice (in direzione radiale), ognuno a almeno `pool_spacing_m` dal vicino. **Esaurimento.** Ogni pozza parte con `pool_units` unità di lava e non si ricarica mai (decisione di Teo: per vincere si svuota tutto il vulcano). Una pozza esaurita resta nel mondo ma si spegne visivamente. La lava totale del vulcano è la somma di `pool_units` × `lava_points` su tutti gli strati. Il numero e la posizione sono di Volcano World; quanta lava c'è e come si riempie il secchio è di Lava e Secchiello.
5. **Ricchezza.** Ogni strato ha `lava_richness`, un moltiplicatore (1,0 = lava base) che Lava e Secchiello e Economia usano per il valore della lava presa lì. Scendere deve rendere di più: le ricchezze non decrescono con la profondità (nell'MVP crescono a ogni strato).
6. **Corde.** Tra il bordo e lo strato 1 e tra due strati consecutivi c'è una corda (o scala) appesa alla parete, con punto di attacco in alto e in basso (sulle cornici o sul bordo). La lunghezza è la differenza di profondità. Le regole (agganciarsi, salire, scendere) sono di Discesa e Traversata e Player Controller. Su ogni cornice la corda che scende parte a `rope_offset_m` metri a piedi da quella che sale (stesso valore per tutte le cornici): chi risale da una cornice intermedia cammina quella distanza tra le due corde.
7. **Accesso agli strati.** Ogni strato dallo strato 2 in poi richiede un accesso, `access_id`, che il giocatore acquista nel negozio (la corda più lunga). Finché non lo ha, la corda verso quello strato non c'è e il giocatore non può scendere sotto lo strato precedente. Lo strato 1 non richiede nulla (`access_id` assente). Il negozio decide cosa sia un accesso e quanto costi.
8. **Bordo interno.** L'orlo interno di ogni cornice ha una barriera di collisione alta `rail_height_m`, sempre maggiore del salto massimo del Player Controller (`jump_height` massimo 1.5 m) con un margine per la capsula del personaggio (predefinito 2,0 m): non si cade per sbaglio guardando altrove. La barriera si interrompe solo agli attacchi delle corde. **Collisione e aspetto sono separati**: in prima persona (occhi a circa 1,6 m) l'aspetto è un corrimano basso e aperto (circa 1 m), che lascia vedere il pozzo; la parte alta della barriera è una collisione invisibile.
9. **Fondo e caduta.** Sotto lo strato più profondo c'è un lago di lava a `abyss_margin_m` metri sotto di esso. Quella quota è la quota minima del vulcano (`min_height`): se il personaggio la raggiunge, il Player Controller lo fa riapparire nell'ultima posizione stabile con il secchio intatto (decisione di Teo, Player Controller regola 10). **Decisione di Teo: la caduta è solo una rete di sicurezza** (per esempio un errore di collisione), non un meccanismo di gioco. Non esiste un punto in cui buttarsi di proposito: l'unico modo di scendere sono le corde. Se la rete scatta non si perde nulla: si riappare dove si era, quindi cadere non è mai una scorciatoia.
10. **Nessun pericolo.** Nessun nemico, calore che fa danno o timer d'area nell'MVP. La pressione viene solo dal Run Clock.
11. **Luce e lettura.** Ogni strato ha un aspetto riconoscibile (colore e intensità della lava, luce) per far capire a colpo d'occhio a che profondità si è. Il dettaglio è di Visual lava e feedback; qui conta solo che ogni strato abbia un'identità propria.
12. **Contenuto dell'MVP.** 4 strati. Valori di partenza (provvisori, da bilanciare):

| id | name | depth_m | lava_richness | lava_points | pool_distance_m | access_id | pool_units |
|----|------|---------|---------------|-------------|-----------------|-----------|------------|
| layer_1 | Cornice alta | 15 | 1.0 | 3 | 6 | — | 1000 |
| layer_2 | Cornice media | 40 | 2.5 | 3 | 8 | access_rope_2 | 2000 |
| layer_3 | Cornice bassa | 80 | 5.5 | 4 | 10 | access_rope_3 | 2500 |
| layer_4 | Cornice profonda | 140 | 11.0 | 4 | 12 | access_rope_4 | 1250 |

13. **Schema di `volcano_layers.json`** (posseduto da Volcano World; schema richiesto da Game Data Config):

| Chiave | Tipo | Intervallo | Predefinito |
|--------|------|-----------|-------------|
| `data_version` | int | ≥ 1 | 1 |
| `shaft_radius_m` | float (m) | 10–60 | 25 |
| `ledge_width_m` | float (m) | 4–20 | 8 |
| `rail_height_m` | float (m) | 1.6–3.0 | 2.0 |
| `pool_spacing_m` | float (m) | 1–4 | 1.5 |
| `rope_offset_m` | float (m) | 0–30 | 6 |
| `rim_to_shaft_m` | float (m) | 3–60 | 12 |
| `abyss_margin_m` | float (m) | 5–100 | 15 |
| `layers` | lista di record | 1–8 record | i 4 della tabella |

Record di `layers`: `id` (testo unico), `name` (testo), `depth_m` (float, 5–1000), `lava_richness` (float, 0,5–100), `lava_points` (int, 1–12), `pool_units` (int, 10–100000, unità di lava di ogni pozza dello strato, non si ricarica), `pool_distance_m` (float, 2–60, e ≤ metà della circonferenza della linea mediana della cornice, cioè il percorso a piedi più lungo), `access_id` (testo oppure assente).

**Vincoli tra chiavi** (verificati da Game Data Config): `depth_m` strettamente crescente da uno strato al successivo; `lava_richness` non decrescente; `rail_height_m` maggiore del limite massimo consentito per `jump_height` in `player_stats.json` (1.5): se quel limite sale, il minimo di `rail_height_m` sale con lui; `rope_offset_m` ≤ metà della circonferenza della linea mediana della cornice, e `pool_distance_m` + `rope_offset_m` ≤ tutta la circonferenza (pozze e corda che scende non si sovrappongono); `lava_points` × `pool_spacing_m` ≤ `ledge_width_m`; lo strato 1 senza `access_id`; ogni `access_id` presente è unico e fa riferimento a un accesso esistente in `shop_tools.json` (riferimento a un id inesistente = errore).

### States and Transitions

Il mondo è statico (non cambia durante la run). L'unico stato che cambia è l'accesso agli strati:

| Stato di uno strato | Descrizione | Transizioni |
|---------------------|-------------|-------------|
| Bloccato | `access_id` non ancora acquistato; la corda per scendere non c'è | → Sbloccato (acquisto, con tutti gli strati sopra Sbloccati) · → Acquistato, non raggiungibile (acquisto fuori ordine) |
| Acquistato, non raggiungibile | L'accesso è stato acquistato fuori ordine: lo strato sopra non è ancora Sbloccato | → Sbloccato (quando tutti gli strati sopra sono Sbloccati) |
| Sbloccato | La corda c'è, lo strato è raggiungibile | — (non si richiude nella run) |

"Acquistato, non raggiungibile" non è salvato: si ricava dagli accessi acquistati e dallo stato degli strati sopra. Salvataggio registra solo gli accessi acquistati.

Lo strato 1 è sempre Sbloccato. Il primo avvio di una run parte con tutti gli altri Bloccati; i bonus permanenti possono cambiare lo stato di partenza (Meta-progressione).

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---------|-----------|------|--------------|
| Game Data Config | in → | `volcano_layers.json` | Game Data Config valida |
| Player Controller | out → | Punto di partenza, quota minima (`min_height`), collisioni e parapetti | Volcano World espone, il Player lo usa |
| Lava e Secchiello | out → | Elenco punti di prelievo per strato, `lava_richness` | Lava e Secchiello decide la lava |
| Discesa e Traversata | out → | Posizione degli attacchi delle corde, lunghezza | Discesa decide le regole |
| Consegna (carro) | out → | Posizione del carro sul bordo | Consegna |
| Strumenti e Negozio | in/out | Elenco degli `access_id`; il negozio segnala l'acquisto di un accesso | Negozio |
| Visual lava e feedback, Audio | out → | Identità visiva e sonora di ogni strato | Visual / Audio |
| Salvataggio | out → | Quali strati sono Sbloccati | Salvataggio |

Questi sistemi non hanno ancora un GDD: le interfacce sono provvisorie e vanno confermate quando verranno scritti.

## Formulas

**ledge_gap** — distanza verticale tra una cornice e quella sopra (la prima è misurata dal bordo).

`gap_k = depth_m[k] − depth_m[k−1]`, con `depth_m[0] = 0`

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| depth_m[k] | float (m) | 5–1000 | data file | Profondità dello strato k |

**Output Range:** > 0 grazie al vincolo di crescita. **Example:** con i valori di partenza i gap sono 15, 25, 40, 60 m.

**min_height** — quota minima del vulcano (sotto cui il personaggio riappare nell'ultima posizione stabile).

`min_height = −(depth_m[ultimo strato] + abyss_margin_m)`

**Output Range:** da −10 m a −1.100 m. **Example:** −(140 + 15) = −155 m.

**climb_time_one_way** — tempo stimato per percorrere una corda (serve a bilanciare e a controllare il ritmo; non è una regola di gioco).

`climb_time_k = gap_k / effective_climb_speed` (dove `effective_climb_speed` è la formula del Player Controller)

**Example:** corda da 40 m, climb 1.8 m/s senza bonus e `load_multiplier` 0.7: 40 / (1.8 × 0.7) = 31,7 s. Con +300% di bonus: 40 / (1.8 × 4 × 0.7) = 7,9 s.

**walk_distance(L)** — metri a piedi tra il bordo e la pozza dello strato L (stessa distanza in andata e al ritorno).

`walk_distance(L) = rim_to_shaft_m + (L − 1) × rope_offset_m + pool_distance_m[L]`

Una sola pozza (quella dello strato L) e una camminata `rope_offset_m` per ogni cornice intermedia attraversata. **Example:** L = 4: 12 + 3 × 6 + 12 = 42 m.

**trip_time_up(L)** — stima del viaggio di ritorno dalla pozza dello strato L al carro con il secchio pieno.

`trip_time_up(L) = depth_m[L] / effective_climb_speed + walk_distance(L) / effective_walk_speed`

**Example:** L = 4, carico pieno (`load_ratio` 1, `load_slow_factor` 0.5, `load_multiplier` 0.5), nessun bonus: salita 140 / (1.8 × 0.5) = 155,6 s; camminata 42 / (3.5 × 0.5) = 24,0 s; totale ≈ 180 s = 1 giorno di gioco. Con `climb_bonus` 3.0 e `walk_bonus` 1.0: 140 / (1.8 × 4 × 0.5) = 38,9 s più 42 / (3.5 × 2 × 0.5) = 12,0 s ≈ 51 s. Un viaggio al fondo passa da un giorno intero a meno di un terzo di giorno.

**trip_time_down(L)** — discesa dal carro alla pozza dello strato L a secchio vuoto (`load_multiplier` 1).

`trip_time_down(L) = depth_m[L] / (climb_speed × (1 + climb_bonus)) + walk_distance(L) / (walk_speed × (1 + walk_bonus))`

**Example:** L = 4, nessun bonus: 140 / 1,8 = 77,8 s più 42 / 3,5 = 12,0 s ≈ 90 s; con i bonus sopra: 19,4 + 6,0 ≈ 25 s.

**cycle_time(L)** — ciclo completo, senza il tempo di riempimento e di consegna (di altri sistemi): `cycle_time(L) = trip_time_down(L) + trip_time_up(L)`. **Example:** L = 4: 90 + 180 = 270 s = 1,5 giorni, quindi al massimo 60 cicli a pieno carico in una run di 90 giorni. È la base per il GDD Economia: con i valori di partenza la ricchezza cresce di 11× tra strato 1 e 4, mentre il ciclo cresce di circa 7× (strato 1: 13,5 + 27,0 ≈ 40 s con la stessa formula).

## Edge Cases

- **If due strati hanno la stessa `depth_m` o una profondità non crescente**: in debug l'avvio si ferma, in release il file è considerato non valido (Game Data Config).
- **If `layers` ha più di 8 record o nessuno**: fuori intervallo; debug ferma l'avvio.
- **If `access_id` fa riferimento a un accesso inesistente in `shop_tools.json`**: errore di riferimento, trattato da Game Data Config come valore fuori intervallo (debug ferma l'avvio); in release, in più, lo strato resta Bloccato. **Finché Strumenti e Negozio non ha il suo GDD e `shop_tools.json` non esiste**, il controllo è saltato con un avviso nel log e l'accesso si considera acquistabile (per il prototipo basta un `shop_tools.json` provvisorio con `access_rope_2..4`).
- **If il giocatore ha acquistato un accesso ma lo strato precedente non è Sbloccato** (ordine di acquisto fuori sequenza): l'accesso resta registrato; lo strato diventa raggiungibile solo quando tutti i precedenti sono Sbloccati.
- **If il giocatore tenta di scendere su una corda non ancora presente**: l'attacco non esiste, `interact` non ha bersaglio e non succede nulla (messaggio di Discesa e Traversata).
- **If il giocatore raggiunge la quota minima** (per esempio un errore di collisione): riappare nell'ultima posizione stabile in Camminata con il secchio intatto (Player Controller, regola 10).
- **If la cornice è troppo stretta per contenere `lava_points` punti distanziati di `pool_spacing_m`** (`lava_points` × `pool_spacing_m` > `ledge_width_m`) **o troppo corta per `pool_distance_m` e `rope_offset_m`**: errore di validazione dei dati (vedi vincoli tra chiavi); in debug ferma l'avvio.
- **If si ricarica il file a caldo (F9) mentre il giocatore è in un strato che sparisce o cambia profondità**: il giocatore resta alla sua quota assoluta; se la nuova `min_height` è sopra di lui riappare nell'ultima posizione stabile (regola 9). Comportamento solo di sviluppo.
- **If un bonus permanente sblocca strati all'inizio della run**: lo stato iniziale di quegli strati è Sbloccato e le corde sono presenti dal primo frame.
- **If il giocatore salta sul parapetto o lo scavalca con un errore di collisione**: valgono le regole di caduta (fondo, quota minima, riapparizione nell'ultima posizione stabile).
- **If viene caricato un salvataggio con uno strato Sbloccato che nei dati attuali non esiste più**: lo stato viene ignorato con un avviso nel log; il giocatore riprende al carro.

## Dependencies

| Sistema | Tipo | Interfaccia |
|---------|------|-------------|
| **Depends on** Game Data Config | Hard | Legge `volcano_layers.json` |
| **Depends on** Player Controller | Soft | `jump_height` massimo (vincolo sul parapetto) e velocità (solo per i tempi stimati) |
| **Depends on** Strumenti e Negozio | Soft | Gli `access_id` fanno riferimento ad accessi del negozio |
| **Depended on by** Player Controller | Hard | Punto di partenza, quota minima, collisioni |
| **Depended on by** Lava e Secchiello | Hard | Punti di prelievo, `lava_richness` |
| **Depended on by** Discesa e Traversata | Hard | Attacchi e lunghezza delle corde |
| **Depended on by** Consegna (carro) | Hard | Posizione del carro |
| **Depended on by** Visual lava e feedback, Audio, Salvataggio | Soft | Identità degli strati, stato di sblocco |

Nota di coerenza: l'indice dei sistemi elenca solo Game Data Config tra le dipendenze di Volcano World; la dipendenza dai riferimenti del negozio è soft (solo per la validazione) e il negozio non è ancora disegnato. Il Player Controller già cita Volcano World; gli altri GDD dovranno citarlo.

## Cross-References

| Questo documento fa riferimento a | Documento | Valore o regola citata | Natura |
|-----------------------------------|-----------|------------------------|--------|
| Caduta e quota minima | `design/gdd/player-controller.md` | Regola 10: sotto la quota minima si riappare nell'ultima posizione stabile con il secchio intatto | Regola ereditata |
| Velocità di arrampicata e camminata | `design/gdd/player-controller.md` | `effective_climb_speed`, `effective_walk_speed` (per i tempi stimati) | Formula citata |
| Parapetto e salto | `design/gdd/player-controller.md` | `jump_height` massimo 1.5 m (il parapetto è ≥ 1.6 m) | Vincolo |
| Caricamento e validazione dati | `design/gdd/game-data-config.md` | `volcano_layers.json`, vincoli tra chiavi, riferimenti a `id` | Dipendenza dati |
| Concept | `design/gdd/game-concept.md` | Scendere più in profondità per lava più ricca, MVP con 1 vulcano | Valore di concept |
| Posizione nell'ordine di design | `design/gdd/systems-index.md` | Sistema 4, Core, MVP | Indice |

## Acceptance Criteria

- **GIVEN** `volcano_layers.json` con i 4 strati di partenza, **WHEN** il gioco si avvia, **THEN** i dati si caricano senza errori e le profondità lette sono 15, 40, 80, 140 m, le ricchezze 1.0, 2.5, 5.5, 11.0 e `rope_offset_m` 6.
- **GIVEN** gli stessi dati, **WHEN** si calcola il gap, **THEN** i gap sono 15, 25, 40, 60 m.
- **GIVEN** lo strato più profondo a 140 m e `abyss_margin_m` 15, **WHEN** si calcola `min_height`, **THEN** vale −155 m.
- **GIVEN** un file con due strati alla stessa `depth_m` in una build di debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave nel messaggio.
- **GIVEN** un file con `lava_richness` decrescente (per esempio 2.5 poi 1.0) in debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave.
- **GIVEN** (rimandato: serve il GDD Strumenti e Negozio) uno strato con `access_id` inesistente in `shop_tools.json`, **WHEN** i dati vengono caricati, **THEN** viene segnalato come errore di riferimento con file e id.
- **GIVEN** l'inizio di una run, **WHEN** il giocatore prova a scendere oltre lo strato 1, **THEN** non c'è alcuna corda verso lo strato 2 e `interact` all'attacco non fa nulla.
- **GIVEN** l'acquisto di `access_rope_2`, **WHEN** il giocatore torna al bordo, **THEN** la corda verso lo strato 2 è presente e lo strato 2 è raggiungibile.
- **GIVEN** `access_rope_3` acquistato ma `access_rope_2` no, **WHEN** il giocatore prova a scendere, **THEN** lo strato 3 non è raggiungibile.
- **GIVEN** il personaggio che cammina lungo l'orlo interno di una cornice, **WHEN** preme verso il vuoto (anche con il salto massimo di 1.5 m), **THEN** non cade: il parapetto alto almeno 1.6 m lo ferma.
- **GIVEN** il personaggio che raggiunge la quota −155 m (fondo), **WHEN** il passo fisico successivo è eseguito, **THEN** riappare nell'ultima posizione stabile e il secchio è ancora pieno.
- **GIVEN** il bordo del cratere, **WHEN** il personaggio preme verso il pozzo anche con il salto massimo, **THEN** non cade: la barriera lo ferma, tranne all'attacco della prima corda.
- **GIVEN** il personaggio in piedi su una cornice, **WHEN** si guarda verso il vuoto, **THEN** il pozzo è visibile e l'altezza del corrimano visibile è ≤ 1,2 m (screenshot in `production/qa/evidence/`).
- **GIVEN** ogni strato, **WHEN** il giocatore vi si trova, **THEN** nella scena sono presenti `lava_points` punti di prelievo, tutti a `pool_distance_m` ± 1 m dalla corda che sale, entro la cornice.
- **GIVEN** il profilo con valori di partenza e il carico pieno, **WHEN** si calcola `trip_time_up(4)`, **THEN** il risultato è 180 s ± 5 s (nessun bonus) e 51 s ± 3 s con `climb_bonus` 3.0 e `walk_bonus` 1.0; `trip_time_down(4)` senza bonus è 90 s ± 3 s.
- **GIVEN** ogni strato, **WHEN** lo si confronta con gli altri a parità di luce, **THEN** in uno screenshot per strato (salvato in `production/qa/evidence/`) almeno 4 tester su 5 indicano lo strato giusto vedendo solo l'immagine, e la luminanza media di strati consecutivi differisce di almeno il 15%.
- **GIVEN** (rimandato: serve il GDD Salvataggio) un salvataggio con strati 1-3 Sbloccati, **WHEN** la run riprende, **THEN** le corde verso gli strati 2 e 3 sono presenti e quella verso lo strato 4 no.

## Open Questions

- **Quantità di lava (`pool_units`).** Con i valori di partenza il vulcano ha 24.000 unità (3×1.000 + 3×2.000 + 4×2.500 + 4×1.250 per pozza, per strato) e un secchio da 10 unità: a mano servirebbero 2.400 viaggi. Provvisorio, da bilanciare con Lava e Secchiello e con il GDD Economia.
- **Resa per strato.** `lava_yield(L) = lava_richness[L] / cycle_time(L)` con i valori di partenza (senza riempimento e senza bonus): strato 1 0,0247, strato 2 0,0281 (+14%), strato 3 0,0338 (+20%), strato 4 0,0407 (+20%). Soddisfa l'obiettivo "ogni strato rende almeno il 10% in più del precedente" (regola 5). Va riverificato con i tempi di riempimento e consegna nel GDD Economia.
- **Ritmo del viaggio.** I tempi di viaggio (circa 1 giorno di gioco di salita e 1,5 giorni di ciclo al fondo senza bonus) sono provvisori. Va provato con il prototipo 3D del pozzo (rischio alto). Responsabile: GDD Economia e prototipo.
- **Calore e pericoli.** Nell'MVP non c'è alcun pericolo. Vale la pena avere un calore (per esempio il secchio si svuota se fai troppo tempo) a partire dallo strato 3? Va rivalutato dopo il primo playtest, tenendo conto dell'anti-pillar "niente combattimento" e di "pressione leggibile".
- **Più vulcani.** Il concept parla di più vulcani come visione futura. Il formato dei dati supporta un solo file per ora; con più vulcani si useranno più file `volcano_*.json`. Da rivalutare in Full Vision.
- **Aspetto e luce degli strati.** Palette, illuminazione e suono per strato. Responsabile: Art Bible e Visual lava e feedback.
- **Accessi e strati nel negozio.** Il nome e il costo degli accessi (`access_rope_2`…) li decide Strumenti e Negozio.
- **Costruzione delle scene** (un'unica scena a più livelli o più scene) e prestazioni del pozzo: ADR (`/architecture-decision`).
