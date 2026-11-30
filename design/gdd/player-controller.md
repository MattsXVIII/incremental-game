# Player Controller

> **Status**: Designed (rivisto dopo `/design-review`, in attesa di nuova revisione)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Last Verified**: 2026-11-30
> **Implements Pillar**: Le tue mani sulla lava, Parti dal poco, Pressione leggibile
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Il Player Controller è il personaggio in prima persona: cammina, guarda, si arrampica su corde e scale, lavora col secchiello e, quando sbloccati, salta e scatta con una stamina limitata. Il peso della lava lo rallenta, così la fatica fisica del trasporto è il centro del gioco. Esiste perché il gioco è attivo: tutto ciò che il giocatore fa passa da qui.

> **Quick reference** — Category: `Core` · Layer: `Foundation` · Priority: `MVP` · Key deps: `Game Data Config`

## Overview

Il Player Controller trasforma l'input di mouse e tastiera in movimento e sguardo in prima persona e gestisce gli stati del personaggio: Camminata, Scatto, In aria, Arrampicata, Lavoro e Bloccato. La velocità dipende dal peso del secchiello (più è pieno, più si va piano) e dai bonus degli strumenti acquistati. All'inizio della run il giocatore può solo camminare, guardare e arrampicarsi: **salto, scatto e stamina sono potenziamenti** che si sbloccano nel negozio, in linea con "Parti dal poco". Non gestisce le regole della lava (di Lava e Secchiello), né dove ci si può arrampicare (di Discesa e Traversata): fornisce lo stato del personaggio e le azioni a quei sistemi. I numeri stanno in `player_stats.json` (via Game Data Config). Le scelte di implementazione (nodo `CharacterBody3D`, struttura degli stati) diventano un ADR.

## Detailed Design

### Core Rules

1. **Movimento.** Camminata con quattro direzioni relative allo sguardo. La velocità raggiunge il valore target con accelerazione e decelerazione costanti (nessuna inerzia scivolosa). Direzioni opposte premute insieme si annullano.
2. **Sguardo.** Il mouse ruota l'asse orizzontale senza limiti e quello verticale tra `-look_pitch_limit_deg` e `+look_pitch_limit_deg` (85° di partenza). Lo sguardo non ha smussamento. Campo visivo e sensibilità sono impostazioni del giocatore; i valori di default (`default_fov`, `default_mouse_sensitivity`) stanno in `player_stats.json`.
3. **Peso.** La velocità di camminata e di arrampicata è moltiplicata per un fattore che diminuisce col riempimento del secchiello (`load_ratio`, da Lava e Secchiello). Al massimo del peso il fattore resta sopra zero: non si resta mai fermi.
4. **Salto (potenziamento).** Bloccato a inizio run. Una volta sbloccato (flag da Strumenti e Negozio), l'azione `jump` fa saltare solo da terra, con altezza fissa e un costo di stamina. Non si salta mentre si è in Arrampicata, in Lavoro o in Bloccato.
5. **Scatto (potenziamento).** Bloccato a inizio run. Sbloccato, tenere `sprint` mentre si cammina aumenta la velocità e consuma stamina. Lo scatto vale solo mentre `move_forward` è tenuto (non si scatta di lato o all'indietro). Quando la stamina arriva a zero lo scatto si interrompe e può ripartire solo dopo che la stamina ha ripreso `sprint_resume_threshold`.
6. **Stamina (potenziamento).** Esiste e si mostra solo quando almeno uno tra salto e scatto è sbloccato. Si consuma con scatto e salto, e si rigenera in ogni stato tranne Scatto (e in Bloccato non cambia, perché il gioco è fermo), dopo `regen_delay` secondi dall'ultimo consumo. Anche un salto fa ripartire la pausa. Il peso del secchiello aumenta il consumo dello scatto. Massimo e rigenerazione crescono con gli strumenti.
7. **Arrampicata (ingresso, discesa, uscita).** Ogni corda o scala ha un punto di attacco in alto e uno in basso (definiti da Discesa e Traversata). Ingresso: vicino a un punto di attacco, entro `interact_range`, il giocatore preme `interact`: il personaggio si aggancia alla corda in quel punto. Da agganciato `move_forward` sale e `move_back` scende alla velocità di arrampicata; destra e sinistra non fanno nulla. Non c'è gravità e non si cade finché si è agganciati. Uscita: raggiungendo l'estremità (alto o basso) il personaggio scende dalla corda da solo e si ritrova in Camminata sulla piattaforma di quel punto di attacco. `interact` a metà corda non fa nulla (nessun lasciarsi cadere per sbaglio). Non si può agganciarsi mentre si è In aria.
8. **Lavoro.** Tenendo premuta l'azione primaria a un punto di lava (regola di Lava e Secchiello), il personaggio entra in Lavoro: lo sguardo resta libero, il movimento è fermo. Rilasciando l'azione si torna allo stato precedente.
9. **Bloccato.** Menu, negozio o fine run: il movimento e lo sguardo sono fermi, il cursore è libero. Si esce chiudendo la schermata.
10. **Caduta e quota minima (decisione di Teo, rivista 2026-11-30).** Non c'è danno da caduta. Se il personaggio scende sotto la quota minima del vulcano (definita da Volcano World), riappare nell'ultima posizione stabile su cui ha toccato terra (cornice o bordo, mai su una corda), in Camminata, a velocità zero, **con il secchio com'era** (la lava portata non si perde) e la stamina com'era. Il Player Controller emette `fell_out_of_volcano`; Lava e Secchiello non fa nulla. Con i parapetti di Volcano World la caduta è solo una rete di sicurezza: non esiste un punto in cui buttarsi di proposito e non conviene come scorciatoia, perché si riappare dove si era.
11. **Azioni di input.** `move_forward`, `move_back`, `move_left`, `move_right`, `jump`, `sprint`, `action_primary` (immergere), `interact` (agganciarsi alla corda, consegnare, usare il negozio), `pause`. Sono rimappabili e distinte dall'hardware; mouse e tastiera sono primari, il gamepad arriva in Alpha.
12. **Priorità di `interact`.** `interact` agisce su un solo bersaglio: quello al centro del mirino entro `interact_range`; se più bersagli si sovrappongono vince il più vicino al mirino, a parità il più vicino al personaggio. I bersagli validi li definiscono Discesa e Traversata (corda), Consegna (carro) e Strumenti e Negozio (negozio); il Player Controller trasmette solo la pressione e ciò che si sta guardando.
13. **Passo fisico.** Movimento, gravità e stamina sono calcolati nel passo fisico fisso del motore (`delta` fisso); `max_frame_delta` limita il passo in caso di picchi. Lo sguardo del mouse è invece applicato a ogni frame renderizzato.
14. **Schema di `player_stats.json`.** File posseduto dal Player Controller (schema richiesto da Game Data Config):

| Chiave | Tipo | Intervallo | Predefinito |
|--------|------|-----------|-------------|
| `data_version` | int | ≥ 1 | 1 |
| `walk_speed` | float (m/s) | 1.0–8.0 | 3.5 |
| `climb_speed` | float (m/s) | 0.5–4.0 | 1.8 |
| `sprint_multiplier` | float | 1.2–2.5 | 1.6 |
| `acceleration` | float (m/s²) | 5.0–30.0 | 12 |
| `deceleration` | float (m/s²) | 5.0–40.0 | 16 |
| `air_control` | float | 0.0–1.0 | 0.4 |
| `gravity` | float (m/s²) | 5.0–20.0 | 9.8 |
| `terminal_velocity` | float (m/s) | 10–40 | 25 |
| `jump_height` | float (m) | 0.3–1.5 | 0.6 |
| `load_slow_factor` | float | 0.0–0.8 | 0.5 |
| `load_drain_factor` | float | 0.0–2.0 | 0.5 |
| `stamina_max` | float | 20–300 | 100 |
| `stamina_regen` | float (punti/s) | 2–40 | 12 |
| `sprint_drain` | float (punti/s) | 5–60 | 20 |
| `jump_cost` | float | 0–50 | 15 |
| `regen_delay` | float (s) | 0–3 | 1.0 |
| `sprint_resume_threshold` | float | 0–100 | 25 |
| `interact_range` | float (m) | 1.0–4.0 | 2.0 |
| `look_pitch_limit_deg` | float (°) | 60–89 | 85 |
| `default_fov` | float (°) | 60–110 | 80 |
| `default_mouse_sensitivity` | float (°/pixel) | 0.05–0.5 | 0.12 |
| `max_frame_delta` | float (s) | 0.05–0.25 | 0.1 |

**Vincoli tra chiavi** (verificati da Game Data Config, vedi la sua regola 4): `jump_cost ≤ stamina_max` e `sprint_resume_threshold ≤ stamina_max`. Senza questi vincoli, con `stamina_max` 20 un `jump_cost` di 50 non permetterebbe mai di saltare e una soglia di 100 non permetterebbe mai di ripartire con lo scatto.

### States and Transitions

| Stato | Descrizione | Entra da | Esce verso |
|-------|-------------|----------|-----------|
| Camminata | Stato base a terra | Avvio; uscita da altri stati | Scatto, In aria (`jump` o fuori terra), Arrampicata (`interact` a un attacco), Lavoro, Bloccato |
| Scatto | Camminata veloce, consuma stamina | Camminata (sprint e `move_forward` tenuti, sbloccato, stamina sopra soglia) | Camminata (sprint o `move_forward` rilasciati, o stamina a zero); In aria (`jump` o fuori terra); Arrampicata (`interact` a un attacco: lo scatto termina); Lavoro (`action_primary` a un punto di lava: lo scatto termina); Bloccato |
| In aria | Salto o caduta | Camminata o Scatto (`jump` sbloccato, o si perde il terreno) | Camminata (atterraggio); Bloccato; (sotto la quota minima: riappare nell'ultima posizione stabile in Camminata). Non va in Arrampicata né in Lavoro |
| Arrampicata | Movimento verticale su corda o scala, senza gravità | Camminata o Scatto (`interact` a un attacco) | Camminata (raggiunta un'estremità); Lavoro (`action_primary` a un punto di lava); Bloccato |
| Lavoro | Movimento fermo, sguardo libero | Camminata o Scatto o Arrampicata (`action_primary` tenuto a un punto di lava) | Stato precedente (Camminata o Arrampicata) quando l'azione è rilasciata; Bloccato |
| Bloccato | Input di gioco sospeso, il mondo e il personaggio sono fermi | Qualunque stato (menu, negozio, fine run, finestra senza focus) | Stato precedente (anche In aria: la caduta riprende da dove era ferma) |

**Controllo in aria.** In aria il movimento orizzontale mantiene la velocità del momento e si può correggere con l'input a `air_control × acceleration` (nessuna correzione se `air_control` è 0). La velocità di caduta cresce con `gravity` fino al massimo `terminal_velocity`.

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile dell'interfaccia |
|---------|-----------|------|-------------------------------|
| Game Data Config | in → | Legge `player_stats.json` (velocità, fattori, stamina, campo visivo) | Game Data Config |
| Lava e Secchiello | in → / out | In: `load_ratio` (0-1). Out: stato Lavoro, azione primaria premuta, segnale `fell_out_of_volcano` (informativo: il secchio resta com'è) | Lava e Secchiello |
| Discesa e Traversata | in → / out | In: permesso di ingresso/uscita dall'Arrampicata. Out: posizione e stato | Discesa e Traversata |
| Volcano World | in → | Punto di partenza, quota minima, collisioni | Volcano World |
| Strumenti e Negozio | in → | Bonus di velocità e arrampicata, flag di salto e scatto sbloccati, bonus di stamina | Strumenti e Negozio |
| HUD | out → | Stato, stamina (solo se sbloccata) | HUD |
| Salvataggio e ripresa run | out → | Posizione e stato, per riprendere la run | Salvataggio |
| Run Clock e scadenza | indirettamente | In Bloccato per menu o negozio il gioco è fermo e il tempo di run è fermo (motivi `pause_menu` e `shop`, `focus_lost` se perde il fuoco); a fine run Esito run mette Bloccato | Menu, Negozio, Esito run |

I sistemi sopra non hanno ancora un GDD: le interfacce sono provvisorie.

## Formulas

**load_multiplier** — fattore di rallentamento dal peso del secchiello.

`load_multiplier = 1 − load_slow_factor × clamp(load_ratio, 0, 1)`

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| load_slow_factor | float | 0.0–0.8 (inclusi) | data file (`player_stats.json`) | Quanto il peso pieno rallenta |
| load_ratio | float | 0.0–1.0 | calcolata (Lava e Secchiello) | Riempimento del secchio, 0 vuoto, 1 pieno |

**Output Range:** da 1.0 (vuoto) a `1 − load_slow_factor` (pieno); con il limite 0.8 il fattore minimo è 0.2, mai zero. **Example:** load_slow_factor 0.5, load_ratio 0.6 → 1 − 0.5 × 0.6 = 0.7.

**effective_walk_speed** — velocità orizzontale target.

`effective_walk_speed = walk_speed × (1 + walk_bonus) × load_multiplier × (sprint_multiplier se in Scatto, altrimenti 1)`

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| walk_speed | float (m/s) | 1.0–8.0 | data file | Velocità di base (partenza: 3.5) |
| walk_bonus | float | 0.0–2.0 | calcolata (Strumenti e Negozio) | Somma dei bonus degli strumenti |
| load_multiplier | float | 0.2–1.0 | calcolata | Vedi sopra |
| sprint_multiplier | float | 1.2–2.5 | data file | Moltiplicatore dello scatto (partenza: 1.6) |

**Output Range:** dai limiti dei dati: minimo 1.0 × 1 × 0.2 = 0.2 m/s, massimo teorico 8.0 × 3.0 × 1.0 × 2.5 = 60 m/s (non raggiungibile in gioco: sono limiti di sicurezza, non valori da usare). Con i valori di partenza (walk_speed 3.5, sprint 1.6, bonus fino a +200%): da 3.5 × 1 × 0.2 = 0.7 m/s (peso massimo, nessun bonus) a 3.5 × 3.0 × 1.0 = 10.5 m/s a piedi, 16.8 m/s in Scatto. **Example:** 3.5 × (1 + 0.25) × 0.7 = 3.06 m/s; in Scatto 3.06 × 1.6 = 4.9 m/s.

**effective_climb_speed** — velocità verticale in Arrampicata.

`effective_climb_speed = climb_speed × (1 + climb_bonus) × load_multiplier`

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| climb_speed | float (m/s) | 0.5–4.0 | data file | Base (partenza: 1.8) |
| climb_bonus | float | 0.0–3.0 | calcolata (Strumenti e Negozio, Macchine) | Bonus degli strumenti (guanti); la carrucola non passa di qui, vedi Macchine |

**Example:** 1.8 × (1 + 0.6) × 0.7 = 2.02 m/s.

**velocity_step** — accelerazione e decelerazione sull'asse orizzontale, per ogni frame.

`velocity = move_toward(velocity, target_velocity, rate × delta)` dove `rate = acceleration` se `target_velocity` ha modulo maggiore di `velocity`, altrimenti `deceleration`.

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| acceleration | float (m/s²) | 5.0–30.0 | data file | Partenza: 12 |
| deceleration | float (m/s²) | 5.0–40.0 | data file | Partenza: 16 |
| delta | float (s) | 0–`max_frame_delta` | calcolata | Passo fisico, limitato a `max_frame_delta` (0.1 s di partenza) |

**Example:** da 0 a 3.06 m/s con accelerazione 12 → 3.06 / 12 = 0.255 s; da 3.06 m/s a 0 con decelerazione 16 → 3.06 / 16 = 0.191 s.

**jump_velocity** — velocità verticale iniziale del salto.

`jump_velocity = sqrt(2 × gravity × jump_height)`

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| gravity | float (m/s²) | 5.0–20.0 | data file | Partenza: 9.8 |
| jump_height | float (m) | 0.3–1.5 | data file | Altezza del salto (partenza: 0.6) |

**Example:** sqrt(2 × 9.8 × 0.6) = 3.43 m/s.

**stamina** — consumo e rigenerazione (valori per secondo, stamina in punti).

`sprint_drain_eff = sprint_drain × (1 + load_drain_factor × clamp(load_ratio, 0, 1))`
`stamina_max_eff = stamina_max × (1 + stamina_max_bonus)`
`regen_eff = stamina_regen × (1 + stamina_regen_bonus)`

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| sprint_drain | float (punti/s) | 5–60 | data file | Consumo dello scatto (partenza: 20) |
| load_drain_factor | float | 0.0–2.0 | data file | Quanto il peso aumenta il consumo (partenza: 0.5) |
| stamina_max | float (punti) | 20–300 | data file | Massimo base (partenza: 100) |
| stamina_max_bonus | float | 0.0–5.0 | calcolata (Strumenti e Negozio) | Bonus al massimo |
| stamina_regen | float (punti/s) | 2–40 | data file | Rigenerazione base (partenza: 12) |
| stamina_regen_bonus | float | 0.0–5.0 | calcolata (Strumenti e Negozio) | Bonus alla rigenerazione |
| jump_cost | float (punti) | 0–min(50, `stamina_max`) | data file | Costo di un salto (partenza: 15). Vincolo tra chiavi |
| regen_delay | float (s) | 0–3 | data file | Pausa prima di rigenerare (partenza: 1.0) |
| sprint_resume_threshold | float (punti) | 0–`stamina_max` | data file | Soglia per riprendere lo scatto dopo l'esaurimento (partenza: 25). Vincolo tra chiavi |

**Output Range:** stamina tra 0 e `stamina_max_eff`; mai negativa. Con `stamina_max` 100 e `jump_cost` 15 si fanno al massimo 6 salti di fila; rigenerazione completa da zero in 100 / 12 = 8,3 s più `regen_delay`. **Example:** load_ratio 0.6 → drain 20 × 1.3 = 26/s; da 100 punti lo scatto dura circa 3.8 s.

## Edge Cases

- **If due direzioni opposte sono premute insieme**: si annullano, il target di velocità è zero su quell'asse.
- **If `load_ratio` è fuori da 0-1 per un errore a monte**: viene limitato (clamp) tra 0 e 1.
- **If `load_slow_factor` nei dati è fuori da 0.0–0.8** (incluso qualsiasi valore sopra 0.8, come 0.9 o 1): Game Data Config lo rifiuta (debug ferma l'avvio, release usa 0.5), perché ridurrebbe troppo la velocità minima.
- **If `jump_cost` o `sprint_resume_threshold` sono maggiori di `stamina_max`**: Game Data Config lo rifiuta con errore su file e chiave (stesso trattamento di un valore fuori intervallo).
- **If lo scatto è tenuto ma la stamina scende a zero**: lo scatto si interrompe; per ripartire la stamina deve raggiungere `sprint_resume_threshold`, anche se il tasto resta premuto.
- **If il giocatore preme `jump` senza stamina sufficiente (meno di `jump_cost`)**: il salto non parte e non si consuma nulla.
- **If salto o scatto non sono sbloccati**: l'azione viene ignorata senza messaggi di errore; la stamina non è mostrata.
- **If si passa in Arrampicata o in Lavoro durante uno Scatto**: lo scatto termina; la stamina riprende a rigenerarsi dopo `regen_delay`.
- **If si preme `jump` in Arrampicata, in Lavoro o in Bloccato**: ignorato, nessun costo.
- **If `sprint` è tenuto senza `move_forward`**: nessuno scatto e nessun consumo.
- **If si preme `interact` a metà corda**: nessun effetto (si esce solo dalle estremità).
- **If `interact` ha più bersagli nel mirino** (per esempio corda e carro vicini): vince il più vicino al mirino, a parità il più vicino al personaggio (regola 12).
- **If si preme `action_primary` mentre si è In aria**: ignorato; il Lavoro parte solo a terra o in Arrampicata.
- **If si apre un menu mentre si è in Arrampicata, in Lavoro o In aria**: si passa a Bloccato; chiudendo il menu si torna allo stato precedente, ma Lavoro riparte solo se l'azione è ancora tenuta (altrimenti Camminata o Arrampicata).
- **If la finestra perde il focus**: stato Bloccato, cursore libero; al ritorno il giocatore deve cliccare per riprendere il controllo del mouse.
- **If il passo fisico dura più di `max_frame_delta`** (picco di prestazioni): il passo è limitato a `max_frame_delta` secondi, per non teletrasportare il personaggio. Lo sguardo del mouse non è limitato.
- **If il personaggio scende sotto la quota minima**: nello stesso passo fisico riappare nell'ultima posizione stabile in stato Camminata, emette `fell_out_of_volcano`; secchio e stamina restano com'erano (nessuna lava persa). Se non esiste ancora una posizione stabile (primo frame), riappare al punto di partenza sul bordo.
- **If si carica un salvataggio**: posizione e stato sono ripristinati; se lo stato salvato era Lavoro o In aria, si riparte in Camminata nella stessa posizione; se era Arrampicata, si riparte agganciati alla corda; se era Bloccato, lo stato prima del blocco.
- **If due upgrade cambiano lo stesso bonus**: Strumenti e Negozio somma i bonus prima di passarli; il Player Controller riceve un solo valore.

## Dependencies

| Sistema | Tipo | Interfaccia |
|---------|------|-------------|
| Game Data Config | Hard (in ingresso) | `player_stats.json` |
| Lava e Secchiello | Hard (in ingresso) | `load_ratio` |
| Volcano World | Hard (in ingresso) | Punto di partenza, quota minima |
| Strumenti e Negozio | Hard (in ingresso) | Bonus e flag di sblocco di salto, scatto e stamina |
| Discesa e Traversata | Hard (in ingresso) | Permessi di Arrampicata |
| **Depended on by** Lava e Secchiello, Discesa e Traversata, HUD, Accessibilità, Tutorial, Salvataggio | Hard | Stato, posizione, stamina |

Nota: l'indice dei sistemi elencava Player Controller senza dipendenze; legge `player_stats.json`, quindi dipende da Game Data Config (aggiornato nell'indice). Le dipendenze in ingresso da Lava e Secchiello, Volcano World, Strumenti e Negozio e Discesa e Traversata sono **provvisorie** (GDD non ancora scritti): vanno riconfermate lì. Potrebbe emergere un ciclo con Lava e Secchiello e Strumenti e Negozio, da risolvere nei loro GDD con un contratto sui dati scambiati (`load_ratio`, bonus).

## Cross-References

| Questo documento fa riferimento a | Documento | Valore o regola citata | Natura |
|-----------------------------------|-----------|------------------------|--------|
| Dati di gioco | `design/gdd/game-data-config.md` | JSON in `assets/data/`, validazione, `player_stats.json` | Dipendenza |
| Concept | `design/gdd/game-concept.md` | Pilastri "Le tue mani sulla lava", "Parti dal poco", "Pressione leggibile" | Allineamento |
| Systems index | `design/gdd/systems-index.md` | Sistema 2, Foundation, MVP | Posizione |
| Riferimento motore | `docs/engine-reference/godot/modules/input.md` | Azioni, `Input.get_vector`, eventi mouse/tastiera 4.7 | Fattibilità |

## Game Feel

- **Risposta all'input:** il movimento parte nello stesso frame in cui si preme; l'accelerazione dà una partenza netta (circa 0.25 s per la velocità piena).
- **Peso:** col secchiello pieno il personaggio deve sentirsi visibilmente più lento e pesante, senza diventare frustrante (limite di 0.2 sul fattore).
- **Camera:** nessuno smussamento dello sguardo e nessun head bob di default (comfort); l'oscillazione, se aggiunta, è un'opzione.
- **Atterraggi e scatto:** piccoli feedback di camera sono ammessi ma opzionali; i dettagli di presentazione sono di Visual lava e feedback e di Audio.

## Acceptance Criteria

Tolleranza dei test di movimento: ±1 passo fisico (1/60 s) e ±2% sui valori.

- **GIVEN** il personaggio fermo a terra senza carico né bonus, **WHEN** si tiene `move_forward`, **THEN** la velocità arriva a 3.5 m/s (`walk_speed`) in 3.5 / 12 ≈ 0.29 s e la direzione è quella dello sguardo.
- **GIVEN** il personaggio a 3.06 m/s, **WHEN** si rilasciano gli input, **THEN** la velocità è 0 entro 3.06 / 16 ≈ 0.19 s e lo spazio percorso dopo il rilascio è al massimo 0.30 m.
- **GIVEN** `load_ratio` 0.6 e `load_slow_factor` 0.5, **WHEN** si cammina senza bonus, **THEN** la velocità a regime è 3.5 × 0.7 = 2.45 m/s.
- **GIVEN** `load_ratio` 1.0 e `load_slow_factor` 0.8, **WHEN** si cammina, **THEN** la velocità a regime è 0.7 m/s (3.5 × 0.2), mai zero.
- **GIVEN** `load_ratio` 1.5 (errore a monte), **WHEN** si cammina, **THEN** viene trattato come 1.0.
- **GIVEN** il mouse mosso verso l'alto o il basso, **WHEN** lo sguardo supera il limite, **THEN** l'angolo verticale resta entro ±`look_pitch_limit_deg` (±85°).
- **GIVEN** salto non sbloccato, **WHEN** si preme `jump`, **THEN** il personaggio non salta e non compare alcun errore.
- **GIVEN** salto sbloccato e stamina 100, **WHEN** si preme `jump` a terra, **THEN** il punto più alto è 0.6 m ± 0.02 m sopra il suolo e la stamina scende di 15.
- **GIVEN** salto sbloccato e stamina 10 (meno di `jump_cost`), **WHEN** si preme `jump`, **THEN** non succede nulla e la stamina resta 10.
- **GIVEN** scatto sbloccato, stamina 100 e `load_ratio` 0, **WHEN** si tengono `sprint` e `move_forward`, **THEN** la velocità a regime è 3.5 × 1.6 = 5.6 m/s e la stamina scende di 20 punti al secondo.
- **GIVEN** `sprint` tenuto senza `move_forward`, **WHEN** passa 1 s, **THEN** nessuno scatto e la stamina non cala.
- **GIVEN** lo scatto in corso, **WHEN** la stamina arriva a 0, **THEN** lo scatto termina e riparte solo quando la stamina raggiunge 25, anche con il tasto sempre premuto.
- **GIVEN** la stamina a 40 e lo scatto appena concluso, **WHEN** passano 0.9 s, **THEN** la stamina è ancora 40; **WHEN** passano altri 1.0 s, **THEN** è circa 52 (rigenerazione 12 punti al secondo dopo `regen_delay` di 1.0 s).
- **GIVEN** un salto appena fatto, **WHEN** passa meno di `regen_delay`, **THEN** la stamina non si rigenera.
- **GIVEN** il personaggio vicino a un attacco di corda entro `interact_range`, **WHEN** si preme `interact`, **THEN** il personaggio è in Arrampicata agganciato a quel punto.
- **GIVEN** il personaggio agganciato in alto, **WHEN** si tiene `move_back`, **THEN** scende a `effective_climb_speed` (con valori di partenza e senza carico 1.8 m/s) senza movimento orizzontale e senza gravità.
- **GIVEN** il personaggio che raggiunge l'estremità bassa della corda, **WHEN** continua a premere, **THEN** passa a Camminata sulla piattaforma in basso.
- **GIVEN** il personaggio a metà corda, **WHEN** si preme `interact`, **THEN** resta agganciato.
- **GIVEN** il personaggio In aria, **WHEN** passa accanto a una corda e si preme `interact`, **THEN** non si aggancia.
- **GIVEN** il personaggio In aria con velocità orizzontale 3 m/s e `air_control` 0.4, **WHEN** non preme nulla, **THEN** la velocità orizzontale non cambia; **WHEN** preme una direzione, **THEN** la accelera a 0.4 × 12 = 4.8 m/s².
- **GIVEN** una caduta libera lunga, **WHEN** la velocità verticale supera `terminal_velocity`, **THEN** resta a 25 m/s.
- **GIVEN** `action_primary` tenuto a un punto di lava, **WHEN** il personaggio entra in Lavoro, **THEN** il movimento è fermo, lo sguardo resta libero e al rilascio si torna allo stato precedente.
- **GIVEN** il personaggio in Scatto, **WHEN** tiene `action_primary` a un punto di lava, **THEN** lo scatto termina, il personaggio è in Lavoro e al rilascio è in Camminata.
- **GIVEN** il personaggio con il secchio pieno sotto la quota minima, **WHEN** il passo fisico successivo è eseguito, **THEN** il personaggio è nell'ultima posizione stabile in Camminata, `fell_out_of_volcano` è emesso e il secchio è ancora pieno.
- **GIVEN** un menu aperto, **WHEN** si preme un tasto di movimento, **THEN** il personaggio non si muove, né salta o cade, e il cursore è libero.
- **GIVEN** la finestra che perde il focus, **WHEN** il giocatore torna, **THEN** il personaggio è in Bloccato finché non clicca per riprendere il mouse.
- **GIVEN** `player_stats.json` con `jump_cost` 50 e `stamina_max` 20, **WHEN** il gioco si avvia in debug, **THEN** l'avvio si ferma con file e chiave nel messaggio.

## Open Questions

- **Contratto con Lava e Secchiello e Strumenti e Negozio.** I flag di sblocco di salto e scatto, la stamina come potenziamento e `load_ratio` devono essere confermati nei loro GDD (rischio di ciclo di dipendenza). Responsabile: GDD Strumenti e Negozio e GDD Lava e Secchiello.
- **Costo dei potenziamenti.** Quanto costano salto, scatto e stamina, e in che ordine si sbloccano? Responsabile: Strumenti e Negozio e Economia.
- **Utilità del salto nel vulcano.** Serve davvero a superare gradini e ledge, o va tolto se il livello non lo richiede? Da verificare col prototipo 3D del pozzo.
- **Gamepad.** Rimandato ad Alpha (Accessibilità, Menu e Impostazioni).
- **Salvataggio di Scatto.** Se si salva durante lo Scatto si riparte in Camminata (da confermare nel GDD Salvataggio).
- **Sblocco potenziamenti e flag.** Il nome dei flag di sblocco (`jump_unlocked`, `sprint_unlocked`, `stamina_unlocked`) va fissato nel GDD Strumenti e Negozio.
- **Implementazione** (struttura degli stati, nodo del personaggio): ADR (`/architecture-decision`).
