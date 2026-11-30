# Discesa e Traversata

> **Status**: Designed (in attesa di `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Implements Pillar**: Parti dal poco, Le tue mani sulla lava

## Summary

Le corde sono l'unico modo di scendere e risalire il pozzo. Questo sistema decide dove sono gli attacchi, quando una corda esiste, cosa succede ai due capi e come il giocatore sa dove si trova.

> **Quick reference** — Category: `Gameplay` · Priority: `MVP` · Key deps: `Player Controller, Volcano World`

## Overview

Discesa e Traversata è il contratto tra il movimento (Player Controller) e il mondo (Volcano World). Il Player Controller sa agganciarsi, salire e scendere; Volcano World sa dove sono cornici e quote. Qui si definisce: una corda per ogni coppia di livelli consecutivi (bordo→strato 1, strato 1→2, …); la corda k esiste solo se lo strato k è Sbloccato; gli attacchi sono disposti a spirale, così in cima a una corda si cammina `rope_offset_m` metri sulla cornice per prendere la successiva; ai due capi si esce in Camminata. Il sistema espone anche la profondità e lo strato corrente per HUD e Tutorial. Non decide quanto costa un accesso (Strumenti e Negozio) né la velocità di arrampicata (Player Controller).

## Player Fantasy

Scendere è una decisione, risalire è una fatica. Ogni corda in più che compri apre una profondità nuova e un viaggio più lungo da sostenere con il secchio pieno. Si sente la profondità: la parete che sale, la luce che cambia, il tonfo quando si arriva sulla cornice.

## Detailed Design

### Core Rules

1. **Una corda per tratto.** Esistono `rope_1` (bordo → strato 1) e `rope_k` (strato k−1 → strato k) per ogni strato di `volcano_layers.json`. La lunghezza è `gap_k` (Volcano World, formula `ledge_gap`).
2. **Attacchi a spirale.** La corda è verticale. L'attacco alto di `rope_k` sta sul livello superiore nel punto "corda che scende" (a `rope_offset_m` dall'attacco della corda che sale di quel livello; per `rope_1`, a `rim_to_shaft_m` dal carro). L'attacco basso di `rope_k` sta sullo strato k nel punto "corda che sale", da cui si misura `pool_distance_m`. Per la verticalità, i due punti hanno lo stesso angolo sul pozzo, quindi ogni cornice è ruotata di `rope_offset_m` rispetto alla precedente.
3. **Esistenza.** `rope_1` c'è sempre. `rope_k` (k ≥ 2) c'è solo se lo strato k è Sbloccato (stato di Volcano World): compare nel mondo appena l'accesso è acquistato. Con la corda assente non c'è alcun attacco, quindi `interact` non ha bersaglio.
4. **Permesso di ingresso.** Un attacco è valido (il Player Controller può agganciarsi) se la corda esiste e il personaggio è a terra entro `interact_range`.
5. **Salita e discesa.** La velocità è `effective_climb_speed` del Player Controller (rallentata dal peso del secchio). Nell'MVP l'arrampicata non consuma stamina (provvisorio, da provare nel prototipo).
6. **Uscita.** Raggiunta un'estremità, il personaggio esce in Camminata a `exit_offset_m` metri dall'attacco, sulla piattaforma di quel capo, rivolto verso la cornice (o il bordo).
7. **Una corda alla volta.** Non si cambia corda a mezza altezza; non si lascia la corda a metà (Player Controller regola 7).
8. **Traversata.** Camminare lungo la cornice tra due attacchi o verso le pozze usa le regole normali del Player Controller (Camminata, Scatto). Il percorso è sempre l'arco della linea mediana, protetto dalla barriera (Volcano World regola 8).
9. **Posizione per gli altri sistemi.** Il sistema espone `current_depth_m` (profondità del personaggio, 0 al bordo) e `current_layer` (l'ultimo strato calpestato, 0 per il bordo; durante la corda resta quello di partenza). Emette `rope_entered(rope_id)`, `rope_exited(rope_id, estremità)` e `rope_unlocked(rope_id)` (quando lo strato diventa Sbloccato).
10. **Dati.** `assets/data/ropes.json` (posseduto da questo sistema): `data_version` (int ≥1, 1), `exit_offset_m` (float 0,3–2, 0,8). Posizioni e lunghezze derivano da `volcano_layers.json`.

### States and Transitions

| Stato di una corda | Descrizione | Transizioni |
|--------------------|-------------|-------------|
| Assente | Lo strato di arrivo è Bloccato (o acquistato non raggiungibile): nessun attacco | → Presente (strato Sbloccato) |
| Presente | Attacchi validi | — (non si rimuove nella run) |

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---------|-----------|------|--------------|
| Player Controller | out → / in | Out: permesso di ingresso, punto di uscita. In: stato Arrampicata, posizione | Player Controller muove |
| Volcano World | in → | Quote, attacchi, `rope_offset_m`, stato di sblocco degli strati | Volcano World |
| Strumenti e Negozio | in → | Acquisto dell'accesso (sblocca la corda) | Negozio |
| HUD, Tutorial | out → | `current_depth_m`, `current_layer`, segnali | HUD, Tutorial |
| Salvataggio | out → | Quali corde esistono (si ricava dagli strati Sbloccati) | Salvataggio |

Gli altri sistemi non hanno ancora un GDD: le interfacce sono provvisorie.

## Formulas

**rope_length(k)** = `gap_k = depth_m[k] − depth_m[k−1]` (Volcano World). **Example:** 15, 25, 40, 60 m.

**climb_time(k)** = `rope_length(k) / effective_climb_speed` (Player Controller). **Example:** corda 40 m, secchio pieno (`load_multiplier` 0,5), nessun bonus: 40 / (1,8 × 0,5) ≈ 44,4 s; a vuoto 40 / 1,8 ≈ 22,2 s.

**current_depth_m** = `−y` del personaggio (m, ≥0 sopra `min_height`). **Example:** a metà della corda 2 (quota −27,5 m) vale 27,5 m.

I tempi complessivi dei viaggi (`trip_time_up`, `trip_time_down`, `cycle_time`) sono in Volcano World.

## Edge Cases

- **If il giocatore preme `interact` all'attacco di una corda assente**: l'attacco non esiste, nessun effetto.
- **If l'accesso di uno strato viene acquistato mentre il giocatore è su una corda**: la nuova corda compare, ma non si cambia corda a metà (regola 7). `rope_unlocked` è emesso subito.
- **If si acquista un accesso fuori ordine** (strato 3 senza 2): la corda 3 resta Assente finché lo strato 2 non è Sbloccato.
- **If il giocatore arriva in cima con il secchio pieno e non c'è spazio** (collisione con la barriera): `exit_offset_m` deve stare dentro `ledge_width_m`; la posizione è spostata verso l'interno.
- **If il giocatore cade sotto la quota minima**: riappare nell'ultima posizione stabile (Player Controller regola 10), mai su una corda.
- **If il Player Controller emette `fell_out_of_volcano` mentre si è agganciati**: non è possibile, ci si può solo agganciare a terra; durante l'arrampicata non c'è gravità.
- **If si carica un salvataggio con uno strato Sbloccato non più presente nei dati**: la corda corrispondente non esiste e lo stato è ignorato con un avviso.
- **If `exit_offset_m` è fuori da 0,3–2**: Game Data Config rifiuta il file (debug ferma l'avvio).

## Dependencies

| Sistema | Tipo | Interfaccia |
|---------|------|-------------|
| **Depends on** Player Controller | Hard | Arrampicata, `effective_climb_speed`, `interact_range` |
| **Depends on** Volcano World | Hard | Quote, attacchi, stato di sblocco |
| **Depends on** Game Data Config | Hard | `ropes.json` |
| **Depended on by** Strumenti e Negozio | Soft | Sblocco corde (acquisto dell'accesso) |
| **Depended on by** HUD, Tutorial | Soft | `current_depth_m`, `current_layer`, segnali |
| **Depended on by** Salvataggio | Soft | Stato delle corde |

## Tuning Knobs

| Chiave | Tipo | Intervallo | Predefinito | Effetto |
|--------|------|-----------|-------------|---------|
| `exit_offset_m` | float (m) | 0,3–2 | 0,8 | Distanza di uscita dall'attacco |

La velocità di arrampicata e il costo di stamina sono del Player Controller; `rope_offset_m` e le profondità sono di Volcano World.

## Acceptance Criteria

- **GIVEN** i 4 strati di partenza, **WHEN** si calcola `rope_length`, **THEN** valgono 15, 25, 40, 60 m.
- **GIVEN** l'inizio di una run, **WHEN** si cerca `rope_2`, **THEN** è Assente e `interact` all'attacco previsto non fa nulla.
- **GIVEN** l'acquisto di `access_rope_2` con lo strato 1 Sbloccato, **WHEN** il giocatore arriva sulla cornice 1, **THEN** `rope_2` è Presente e `rope_unlocked` è stato emesso una volta.
- **GIVEN** `access_rope_3` acquistato e `access_rope_2` no, **WHEN** il giocatore è sulla cornice 1, **THEN** `rope_3` è Assente.
- **GIVEN** `rope_1` e il giocatore a terra entro `interact_range` dall'attacco alto, **WHEN** preme `interact`, **THEN** entra in Arrampicata e `rope_entered("rope_1")` è emesso.
- **GIVEN** il giocatore su `rope_1` che raggiunge l'estremità bassa, **WHEN** esce, **THEN** è in Camminata a 0,8 m ± 0,1 dall'attacco, sulla cornice 1, e `rope_exited("rope_1", "bottom")` è emesso.
- **GIVEN** la corda 2 da 25 m con secchio pieno (`load_multiplier` 0,5), **WHEN** la si sale a velocità costante, **THEN** il tempo è 27,8 s ± 1 s.
- **GIVEN** il personaggio a quota −27,5 m, **WHEN** si legge `current_depth_m`, **THEN** vale 27,5 m e `current_layer` vale lo strato dell'ultima cornice calpestata.
- **GIVEN** gli attacchi di `rope_1` e `rope_2` in un livello intermedio, **WHEN** se ne misura la distanza lungo la linea mediana, **THEN** vale `rope_offset_m` ± 0,5 m.
- **GIVEN** un file `ropes.json` con `exit_offset_m` 3 in debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave.

## Open Questions

- **Stamina in arrampicata.** Nell'MVP è gratuita. Se il prototipo 3D mostra che salire è troppo facile, valutare un costo di stamina (Player Controller).
- **Corda visibile prima dell'acquisto.** Nel mondo c'è solo il punto di attacco o un gancio vuoto? È una scelta visiva (Visual lava e feedback).
- **Più strati nello stesso viaggio.** Se si può comprare più accessi con la corda già giù (carrucole che accorciano i tempi): Macchine (vertical slice).
- **Accessibilità dell'arrampicata** (tenere premuto contro automatico): Accessibilità.
