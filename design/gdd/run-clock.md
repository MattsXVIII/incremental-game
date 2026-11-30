# Run Clock e scadenza

> **Status**: Designed (in attesa di `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Last Verified**: 2026-11-30
> **Implements Pillar**: Pressione leggibile, Parti dal poco
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Il Run Clock conta i 90 giorni di gioco che mancano all'eruzione. Ogni giorno dura 3 minuti reali (la run intera dura 4,5 ore), il tempo scorre mentre giochi e si ferma in pausa e nel negozio. Quando i giorni finiscono avvisa gli altri sistemi, che decidono se hai vinto o perso. È la fonte unica di "quanto tempo resta" per tutto il gioco.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `Game Data Config`

## Overview

Il Run Clock è un contatore di tempo di gioco. Tiene il tempo trascorso della run (in secondi di gioco) e lo traduce in giorno corrente, giorni rimasti e percentuale di run completata. Non conosce la lava né le monete: sa solo quanto tempo è passato e se il conto alla rovescia è in corso, fermo o finito. Il giocatore lo vede attraverso l'HUD (giorni rimasti, sempre visibili) e lo sente quando la scadenza si avvicina (avvisi a soglie fisse). Il tempo scorre in tempo reale mentre si gioca, si ferma in pausa e nel negozio, e alla scadenza il clock segnala "tempo finito" una sola volta: la decisione di vittoria o sconfitta spetta a Esito run e riavvio. Tutti i numeri (90 giorni, 3 minuti per giorno, soglie di avviso) stanno in `assets/data/run_clock.json`. La scelta di come implementarlo (autoload o nodo) diventa un ADR.

## Detailed Design

### Core Rules

1. **Unità.** Il clock tiene `elapsed_run_seconds` (secondi di gioco trascorsi, numero in virgola mobile, parte da 0). Il giorno è un'unità derivata, non è contato a parte.
2. **Durata.** La run dura `run_days` giorni e ogni giorno dura `day_length_seconds` secondi reali di gioco. Valori iniziali: 90 giorni da 180 secondi, cioè 16.200 secondi = 4,5 ore.
3. **Avanza solo quando è in corso.** Ogni frame in stato *In corso* il clock aggiunge il tempo del frame (limitato a `max_frame_delta`) a `elapsed_run_seconds`. In ogni altro stato non avanza.
4. **Fermate (decisione di Teo).** Il tempo si ferma in pausa e quando il negozio è aperto, così leggere e scegliere cosa comprare non costa giorni. Si ferma anche quando la finestra perde il fuoco (per esempio Alt-Tab), per non perdere giorni senza giocare.
5. **Motivi di fermata.** Chi vuole fermare il tempo lo fa con un motivo con nome (`pause_menu`, `shop`, `focus_lost`, altri futuri). Il clock è fermo finché esiste almeno un motivo attivo. Rimuovere un motivo che non c'è non fa nulla. Così due sistemi che fermano il tempo insieme non si annullano a vicenda.
6. **Soglie di avviso.** `warning_days` è una lista di giorni rimasti (valori iniziali 30, 10, 3, 1). La prima volta in cui `days_remaining` scende a una soglia o sotto, il clock emette `warning_reached(soglia)`, una volta sola per run. Le soglie servono a HUD e audio per far crescere la tensione senza sorprese.
7. **Cambio giorno.** Ogni volta che il giorno corrente aumenta il clock emette `day_changed(giorno)`. Se un frame salta più giorni, emette un segnale per ciascun giorno, in ordine.
8. **Scadenza.** Quando `elapsed_run_seconds` raggiunge o supera `run_days × day_length_seconds` il clock passa a *Scaduto*, si blocca esattamente al totale e emette `deadline_reached` una sola volta. Non decide vittoria o sconfitta.
9. **Fine anticipata.** Esito run e riavvio può chiudere la run prima della scadenza (lava finita = vittoria) chiamando `stop(motivo)`: il clock passa a *Fermato* e non avanza più.
10. **Sola lettura per tutti.** Gli altri sistemi leggono giorno, giorni rimasti e progresso, e ascoltano i segnali. Non scrivono mai il tempo. Solo Salvataggio e ripresa run può impostare `elapsed_run_seconds` (per riprendere una run) e solo prima di riavviare il conteggio.
11. **Run accelerata di test.** Per le prove di 15-20 minuti si usa un profilo di dati con `day_length_seconds` più basso (esempio: 10 secondi per giorno = 15 minuti). Il tempo scorre alla stessa velocità reale, solo il giorno è più corto, quindi nessun sistema deve conoscere un "moltiplicatore di tempo".
12. **Schema di `run_clock.json`.** Possiede il file il Run Clock (schema richiesto da Game Data Config):

| Chiave | Tipo | Intervallo | Predefinito | Descrizione |
|--------|------|-----------|-------------|-------------|
| `data_version` | int | ≥ 1 | 1 | Versione dello schema |
| `run_days` | int | 1–365 | 90 | Giorni totali della run |
| `day_length_seconds` | float | 5–600 | 180 | Secondi di gioco per giorno |
| `warning_days` | lista di int | ognuno 1–`run_days`, senza doppioni | [30, 10, 3, 1] | Soglie di avviso in giorni rimasti |
| `max_frame_delta` | float | 0,05–1,0 | 0,25 | Tempo massimo (s) contato in un solo frame |

### States and Transitions

| Stato | Descrizione | Transizioni |
|-------|-------------|-------------|
| Non avviato | Nessuna run in corso, `elapsed_run_seconds` = 0 | → In corso (`start()`) |
| In corso | Il tempo avanza | → Fermo (un motivo di fermata attivo); → Scaduto (tempo ≥ totale); → Fermato (`stop`) |
| Fermo | Esiste almeno un motivo di fermata, il tempo non avanza | → In corso (ultimo motivo rimosso); → Fermato (`stop`) |
| Scaduto | Scadenza raggiunta, tempo bloccato al totale | → Non avviato (`reset()` al riavvio della run) |
| Fermato | Run chiusa in anticipo da Esito run | → Non avviato (`reset()`) |

Uno stato *Fermo* non è uno stato a sé: è *In corso* con almeno un motivo di fermata. Resta separato nella tabella per chiarezza.

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---------|-----------|------|--------------|
| Game Data Config | Config → Clock | `run_clock.json` | Clock legge, Config valida |
| Esito run e riavvio | Clock → Esito | `deadline_reached`; Esito → Clock: `start`, `stop(motivo)`, `reset` | Esito decide l'esito |
| HUD | Clock → HUD | giorno, giorni rimasti, progresso, `warning_reached`, `day_changed` | Clock espone, HUD mostra |
| Strumenti e Negozio / UI Negozio | Negozio → Clock | aggiunge/rimuove il motivo `shop` | Negozio |
| Menu e Impostazioni (pausa) | Menu → Clock | aggiunge/rimuove `pause_menu` | Menu |
| Salvataggio e ripresa run | Clock ↔ Salvataggio | legge e imposta `elapsed_run_seconds` | Salvataggio |
| Economia, Macchine, Audio | Clock → sistema | `run_progress` e soglie (per esempio fasi tarde della run, musica di tensione) | Clock espone, il sistema decide |

Questi sistemi non hanno ancora un GDD: le interfacce sono provvisorie e vanno confermate quando verranno scritti.

## Formulas

Tutte le formule usano valori da `run_clock.json`. Il tempo di gioco `elapsed_run_seconds` è l'unico stato.

**total_run_seconds**: `total_run_seconds = run_days × day_length_seconds`

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| run_days | int | 1–365 | data file | Giorni totali |
| day_length_seconds | float | 5–600 | data file | Secondi per giorno |

**Output Range:** da 5 s a 219.000 s (60,8 h); con valori iniziali 16.200 s (4,5 h).
**Example:** 90 × 180 = 16.200 s. Profilo accelerato: 90 × 10 = 900 s (15 minuti).

**Avanzamento del tempo**: `elapsed_run_seconds += min(delta, max_frame_delta)` solo in stato *In corso*, poi `elapsed_run_seconds = min(elapsed_run_seconds, total_run_seconds)`.

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| delta | float | ≥ 0 | calculated | Tempo reale del frame |
| max_frame_delta | float | 0,05–1,0 | data file | Tetto per frame |
| elapsed_run_seconds | float | 0–total_run_seconds | calculated | Stato del clock |

**Output Range:** 0 – `total_run_seconds`; mai oltre.
**Example:** frame da 2 s per un blocco del computer: si contano 0,25 s, non 2. (Un blocco lungo non fa perdere giorni al giocatore.)

**current_day**: `current_day = min(run_days, floor(elapsed_run_seconds / day_length_seconds) + 1)`
**Output Range:** 1 – `run_days`. **Example:** `elapsed` = 9.000 s → floor(50) + 1 = giorno 51. A `elapsed` = 16.200 s il valore sarebbe 91 ma viene limitato a 90.

**days_remaining**: `days_remaining = max(0, run_days − elapsed_run_seconds / day_length_seconds)`
L'HUD mostra `ceil(days_remaining)`. **Output Range:** 0,0 – `run_days`. **Example:** `elapsed` = 9.000 s → 90 − 50 = 40,0 giorni (HUD: 40). `elapsed` = 9.001 s → 39,994 (HUD: 40, mai "39" in anticipo di un giorno).

**run_progress**: `run_progress = elapsed_run_seconds / total_run_seconds`
**Output Range:** 0,0 – 1,0. **Example:** 9.000 / 16.200 = 0,556. L'ultimo 15-20% della run (macchine) corrisponde a `run_progress` ≥ 0,8-0,85 (giorni 72-77).

**Soglie**: un avviso con soglia `w` scatta quando `days_remaining ≤ w` la prima volta. **Example:** con soglie [30,10,3,1] il primo avviso arriva a `elapsed` = 10.800 s (giorno 61).

## Edge Cases

- **If un frame supera `max_frame_delta`** (blocco, trascinamento della finestra): si contano solo `max_frame_delta` secondi; il resto è ignorato, il giocatore non perde giorni.
- **If un frame attraversa più giorni o più soglie insieme** (accade solo con `day_length_seconds` molto bassi): i segnali partono tutti, in ordine crescente di giorno, uno per giorno e uno per soglia.
- **If la scadenza e una soglia cadono nello stesso frame**: prima `warning_reached`, poi `deadline_reached`.
- **If due sistemi aggiungono lo stesso motivo di fermata**: conta come un solo motivo; il tempo riparte quando il motivo viene rimosso una volta.
- **If viene rimosso un motivo di fermata mai aggiunto**: nessun effetto, nessun errore.
- **If si prova a fare `start()` con la run già in corso**: ignorato e scritto nel log.
- **If dopo `Scaduto` o `Fermato` qualcuno aggiunge o toglie motivi di fermata**: nessun effetto, lo stato resta finale fino a `reset()`.
- **If `reset()` viene chiamato**: `elapsed_run_seconds` = 0, soglie e giorni emessi azzerati, i motivi di fermata di sistema (`focus_lost`) restano, quelli di menu e negozio vengono rimossi dai loro sistemi.
- **If Salvataggio imposta un tempo oltre il totale**: viene limitato al totale; se coincide con il totale il clock passa subito a *Scaduto* e emette `deadline_reached`. Un tempo negativo è ignorato con errore nel log.
- **If Salvataggio riprende una run a metà**: le soglie e i giorni già superati non vengono riemessi (solo quelli ancora da raggiungere).
- **If `warning_days` contiene un valore maggiore di `run_days`, un doppione o un valore < 1**: in debug avvio fermato (Game Data Config); in release il valore errato è ignorato con errore nel log.
- **If `day_length_seconds` fuori intervallo**: gestito da Game Data Config (debug ferma l'avvio, release usa 180).
- **If il giocatore perde il fuoco della finestra durante la scadenza**: nulla cambia, il clock è già *Scaduto*.
- **If nessuna `start()` è stata mai chiamata**: il clock non avanza e le letture danno giorno 1, `days_remaining` = `run_days`, progresso 0.

## Dependencies

| Sistema | Tipo | Interfaccia |
|---------|------|-------------|
| **Depends on** Game Data Config | Hard | Legge `run_clock.json` |
| **Depended on by** Esito run e riavvio | Hard | Ascolta `deadline_reached`; chiama `start`, `stop`, `reset` |
| **Depended on by** HUD | Hard | Mostra giorno, giorni rimasti, soglie |
| **Depended on by** Salvataggio e ripresa run | Hard | Legge e imposta `elapsed_run_seconds` |
| **Depended on by** Strumenti e Negozio | Soft | Aggiunge il motivo di fermata `shop` |
| **Depended on by** Menu e Impostazioni | Soft | Aggiunge il motivo `pause_menu` |
| **Depended on by** Audio, Economia, Macchine | Soft | Leggono `run_progress` e soglie |

Nota di coerenza: Game Data Config già cita Run Clock tra i sistemi che leggono il proprio file. Gli altri GDD citati non esistono ancora e dovranno elencare il Run Clock tra le loro dipendenze.

## Cross-References

| Questo documento fa riferimento a | Documento | Valore o regola citata | Natura |
|-----------------------------------|-----------|------------------------|--------|
| Caricamento, validazione e errori dei dati | `design/gdd/game-data-config.md` | `run_clock.json`, `data_version`, errori debug/release, F9 | Dipendenza dati |
| Tasto di pausa | `design/gdd/player-controller.md` | Azione di input `pause` (apre il menu di pausa che aggiunge `pause_menu`) | Interfaccia futura |
| Durata della run | `design/gdd/game-concept.md` | 90 giorni, 4-5 ore reali, ~3 minuti per giorno | Valore di concept |
| Posizione nell'ordine di design | `design/gdd/systems-index.md` | Sistema 3, Foundation, MVP | Indice |

## Acceptance Criteria

- **GIVEN** `run_days` = 90 e `day_length_seconds` = 180, **WHEN** si calcola il totale, **THEN** `total_run_seconds` = 16.200.
- **GIVEN** il clock *In corso* con `elapsed` = 9.000 s, **WHEN** si legge, **THEN** `current_day` = 51, `days_remaining` = 40,0, `run_progress` ≈ 0,556.
- **GIVEN** il clock *In corso*, **WHEN** passano 10 s reali in frame da 0,1 s, **THEN** `elapsed` aumenta di 10,0 s (±0,001).
- **GIVEN** il clock *In corso*, **WHEN** un frame dura 2 s con `max_frame_delta` = 0,25, **THEN** `elapsed` aumenta di 0,25 s.
- **GIVEN** il clock *In corso*, **WHEN** viene aggiunto il motivo `shop` e passano 10 s, **THEN** `elapsed` non cambia.
- **GIVEN** i motivi `shop` e `pause_menu` attivi, **WHEN** viene rimosso solo `shop`, **THEN** il tempo resta fermo; **WHEN** viene rimosso anche `pause_menu`, **THEN** il tempo riparte.
- **GIVEN** la finestra in primo piano, **WHEN** perde il fuoco, **THEN** il tempo si ferma; **WHEN** lo riprende, **THEN** riparte.
- **GIVEN** soglie [30,10,3,1] e `days_remaining` che scende da 31 a 29, **WHEN** il frame viene processato, **THEN** `warning_reached(30)` è emesso una sola volta.
- **GIVEN** un `day_length_seconds` di 5 s e un frame che salta 2 giorni, **WHEN** viene processato, **THEN** `day_changed` è emesso 2 volte in ordine.
- **GIVEN** `elapsed` = 16.199,9 s, **WHEN** passano 0,25 s, **THEN** `elapsed` = 16.200, lo stato è *Scaduto* e `deadline_reached` è emesso una sola volta.
- **GIVEN** il clock *Scaduto*, **WHEN** passano 60 s e viene chiamato `start()`, **THEN** `elapsed` resta 16.200 e nessun segnale è riemesso.
- **GIVEN** il clock *In corso*, **WHEN** Esito run chiama `stop("lava_finita")`, **THEN** lo stato è *Fermato* e il tempo non avanza più.
- **GIVEN** `reset()`, **WHEN** viene chiamato, **THEN** `elapsed` = 0 e le soglie possono scattare di nuovo nella run successiva.
- **GIVEN** Salvataggio imposta `elapsed` = 5.000 s, **WHEN** la run riparte, **THEN** nessun segnale per giorni e soglie già superati è emesso.
- **GIVEN** il profilo accelerato (`day_length_seconds` = 10), **WHEN** la run è in corso senza fermate, **THEN** la scadenza arriva dopo 900 s (±1).
- **GIVEN** `warning_days` contiene un doppione in una build di debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave nel messaggio.

## Open Questions

- **Accelerare il tempo.** Un tasto per saltare avanti (cosa succede se non c'è nulla da fare)? Per ora no: sarebbe un modo di diventare idle (anti-pillar). Da rivalutare in playtest.
- **Orario del giorno.** Mostrare un ciclo giorno/notte nel vulcano? Responsabile: Visual lava e feedback (Vertical Slice).
- **Eruzione a sorpresa.** Il vulcano può dare segnali prima della scadenza (tremori) per rendere la pressione leggibile? Responsabile: Audio e Visual, usando `warning_reached`.
- **Prova di ritmo.** 3 minuti per giorno è una stima: va validata con una run accelerata e poi con una completa. Responsabile: GDD Economia.
- **Come si scrive in codice** (autoload o nodo, logica testabile con tempo iniettato): diventa un ADR (`/architecture-decision`).
