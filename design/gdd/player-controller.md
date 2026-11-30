# Player Controller

> **Status**: Designed (in attesa di `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Last Verified**: 2026-11-30
> **Implements Pillar**: Le tue mani sulla lava, Parti dal poco, Pressione leggibile
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Il Player Controller è il personaggio in prima persona: cammina, guarda, si arrampica su corde e scale, lavora col secchiello e, quando sbloccati, salta e scatta con una stamina limitata. Il peso della lava lo rallenta, così la fatica fisica del trasporto è il centro del gioco. Esiste perché il gioco è attivo: tutto ciò che il giocatore fa passa da qui.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `Game Data Config`

## Overview

Il Player Controller trasforma l'input di mouse e tastiera in movimento e sguardo in prima persona e gestisce gli stati del personaggio: Camminata, Scatto, In aria, Arrampicata, Lavoro e Bloccato. La velocità dipende dal peso del secchiello (più è pieno, più si va piano) e dai bonus degli strumenti acquistati. All'inizio della run il giocatore può solo camminare, guardare e arrampicarsi: **salto, scatto e stamina sono potenziamenti** che si sbloccano nel negozio, in linea con "Parti dal poco". Non gestisce le regole della lava (di Lava e Secchiello), né dove ci si può arrampicare (di Discesa e Traversata): fornisce lo stato del personaggio e le azioni a quei sistemi. I numeri stanno in `player_stats.json` (via Game Data Config). Le scelte di implementazione (nodo `CharacterBody3D`, struttura degli stati) diventano un ADR.

## Detailed Design

### Core Rules

1. **Movimento.** Camminata con quattro direzioni relative allo sguardo. La velocità raggiunge il valore target con accelerazione e decelerazione costanti (nessuna inerzia scivolosa). Direzioni opposte premute insieme si annullano.
2. **Sguardo.** Il mouse ruota l'asse orizzontale senza limiti e quello verticale tra -85° e +85°. Lo sguardo non ha smussamento. Campo visivo e sensibilità sono impostazioni del giocatore (valori di default in `player_stats.json`).
3. **Peso.** La velocità di camminata e di arrampicata è moltiplicata per un fattore che diminuisce col riempimento del secchiello (`load_ratio`, da Lava e Secchiello). Al massimo del peso il fattore resta sopra zero: non si resta mai fermi.
4. **Salto (potenziamento).** Bloccato a inizio run. Una volta sbloccato (flag da Strumenti e Negozio), l'azione `jump` fa saltare solo da terra, con altezza fissa e un costo di stamina. Non si salta mentre si è in Arrampicata, in Lavoro o in Bloccato.
5. **Scatto (potenziamento).** Bloccato a inizio run. Sbloccato, tenere `sprint` mentre si cammina aumenta la velocità e consuma stamina. Quando la stamina arriva a zero lo scatto si interrompe e può ripartire solo dopo che la stamina ha ripreso una soglia minima.
6. **Stamina (potenziamento).** Esiste e si mostra solo quando almeno uno tra salto e scatto è sbloccato. Si consuma con scatto e salto, e si rigenera quando non si scatta, dopo una breve pausa. Il peso del secchiello aumenta il consumo dello scatto. Massimo e rigenerazione crescono con gli strumenti.
7. **Arrampicata.** Quando Discesa e Traversata permette l'ingresso (il giocatore è su una corda o una scala e preme avanti), il personaggio passa in Arrampicata: si muove solo in verticale (avanti/indietro = su/giù) alla velocità di arrampicata. Per uscire, raggiunge un'estremità o preme `interact`.
8. **Lavoro.** Tenendo premuta l'azione primaria a un punto di lava (regola di Lava e Secchiello), il personaggio entra in Lavoro: lo sguardo resta libero, il movimento è fermo. Rilasciando l'azione si torna allo stato precedente.
9. **Bloccato.** Menu, negozio o fine run: il movimento e lo sguardo sono fermi, il cursore è libero. Si esce chiudendo la schermata.
10. **Caduta e quota minima.** Non c'è danno da caduta. Se il personaggio scende sotto la quota minima del vulcano (definita da Volcano World), torna al carro e conserva il secchio e il suo contenuto.
11. **Azioni di input.** `move_forward`, `move_back`, `move_left`, `move_right`, `jump`, `sprint`, `action_primary` (immergere), `interact` (consegnare, usare il negozio, uscire dalla corda), `pause`. Sono rimappabili e distinte dall'hardware; mouse e tastiera sono primari, il gamepad arriva in Alpha.

### States and Transitions

| Stato | Descrizione | Entra da | Esce verso |
|-------|-------------|----------|-----------|
| Camminata | Stato base a terra | Avvio, uscita da altri stati | Scatto, In aria, Arrampicata, Lavoro, Bloccato |
| Scatto | Camminata veloce, consuma stamina | Camminata (sprint tenuto, sbloccato, stamina sopra soglia) | Camminata (sprint rilasciato o stamina a zero) |
| In aria | Salto o caduta | Camminata/Scatto (jump, sbloccato) o fuori terra | Camminata (atterraggio) |
| Arrampicata | Movimento verticale su corda o scala | Camminata (ingresso consentito da Discesa e Traversata) | Camminata (estremità o `interact`) |
| Lavoro | Movimento fermo, sguardo libero | Camminata/Arrampicata (`action_primary` tenuto a un punto di lava) | Stato precedente (azione rilasciata) |
| Bloccato | Input di gioco sospeso | Qualunque stato (menu, negozio, fine run) | Stato precedente |

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile dell'interfaccia |
|---------|-----------|------|-------------------------------|
| Game Data Config | in → | Legge `player_stats.json` (velocità, fattori, stamina, campo visivo) | Game Data Config |
| Lava e Secchiello | in → / out | In: `load_ratio` (0-1). Out: stato Lavoro e azione primaria premuta | Lava e Secchiello |
| Discesa e Traversata | in → / out | In: permesso di ingresso/uscita dall'Arrampicata. Out: posizione e stato | Discesa e Traversata |
| Volcano World | in → | Punto di partenza, quota minima, collisioni | Volcano World |
| Strumenti e Negozio | in → | Bonus di velocità e arrampicata, flag di salto e scatto sbloccati, bonus di stamina | Strumenti e Negozio |
| HUD | out → | Stato, stamina (solo se sbloccata) | HUD |
| Salvataggio e ripresa run | out → | Posizione e stato, per riprendere la run | Salvataggio |

I sistemi sopra non hanno ancora un GDD: le interfacce sono provvisorie.

## Formulas

**load_multiplier** — fattore di rallentamento dal peso del secchiello.

`load_multiplier = 1 − load_slow_factor × clamp(load_ratio, 0, 1)`

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| load_slow_factor | float | 0.0–0.8 | data file (`player_stats.json`) | Quanto il peso pieno rallenta |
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

**Output Range:** da 0.7 m/s (peso massimo, nessun bonus) a circa 20 m/s nei casi estremi del limite di tuning; in gioco normale 1.75–9 m/s. **Example:** 3.5 × (1 + 0.25) × 0.7 = 3.06 m/s; in Scatto 3.06 × 1.6 = 4.9 m/s.

**effective_climb_speed** — velocità verticale in Arrampicata.

`effective_climb_speed = climb_speed × (1 + climb_bonus) × load_multiplier`

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| climb_speed | float (m/s) | 0.5–4.0 | data file | Base (partenza: 1.8) |
| climb_bonus | float | 0.0–3.0 | calcolata (Strumenti e Negozio, Macchine) | Bonus, per esempio la carrucola |

**Example:** 1.8 × (1 + 0.6) × 0.7 = 2.02 m/s.

**velocity_step** — accelerazione e decelerazione sull'asse orizzontale, per ogni frame.

`velocity = move_toward(velocity, target_velocity, rate × delta)` dove `rate = acceleration` se `target_velocity` ha modulo maggiore di `velocity`, altrimenti `deceleration`.

| Variable | Type | Range | Source | Description |
|----------|------|-------|--------|-------------|
| acceleration | float (m/s²) | 5.0–30.0 | data file | Partenza: 12 |
| deceleration | float (m/s²) | 5.0–40.0 | data file | Partenza: 16 |
| delta | float (s) | 0–0.1 | calcolata | Tempo del frame, limitato a 0.1 s |

**Example:** da 0 a 3.06 m/s con accelerazione 12 → circa 0.26 s.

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
| jump_cost | float (punti) | 0–50 | data file | Costo di un salto (partenza: 15) |
| regen_delay | float (s) | 0–3 | data file | Pausa prima di rigenerare (partenza: 1.0) |
| sprint_resume_threshold | float (punti) | 0–100 | data file | Soglia per riprendere lo scatto dopo l'esaurimento (partenza: 25) |

**Output Range:** stamina tra 0 e `stamina_max_eff`; mai negativa. **Example:** load_ratio 0.6 → drain 20 × 1.3 = 26/s; da 100 punti lo scatto dura circa 3.8 s.

## Edge Cases

- **If due direzioni opposte sono premute insieme**: si annullano, il target di velocità è zero su quell'asse.
- **If `load_ratio` è fuori da 0-1 per un errore a monte**: viene limitato (clamp) tra 0 e 1.
- **If `load_slow_factor` nei dati è 1 o più**: Game Data Config lo rifiuta (massimo 0.8), perché fermerebbe il personaggio.
- **If lo scatto è tenuto ma la stamina scende a zero**: lo scatto si interrompe; per ripartire la stamina deve raggiungere `sprint_resume_threshold`, anche se il tasto resta premuto.
- **If il giocatore preme `jump` senza stamina sufficiente (meno di `jump_cost`)**: il salto non parte e non si consuma nulla.
- **If salto o scatto non sono sbloccati**: l'azione viene ignorata senza messaggi di errore; la stamina non è mostrata.
- **If si passa in Arrampicata durante uno Scatto**: lo scatto termina, la stamina inizia a rigenerarsi dopo `regen_delay`.
- **If si preme `action_primary` mentre si è In aria**: ignorato; il Lavoro parte solo a terra o in Arrampicata.
- **If si apre un menu mentre si è in Arrampicata o in Lavoro**: si passa a Bloccato; chiudendo il menu si torna allo stato precedente, ma Lavoro riparte solo se l'azione è ancora tenuta.
- **If la finestra perde il focus**: stato Bloccato, cursore libero; al ritorno il giocatore deve cliccare per riprendere il controllo del mouse.
- **If il frame dura più di 0.1 s (picco di prestazioni)**: `delta` è limitato a 0.1 s, per non teletrasportare il personaggio.
- **If il personaggio scende sotto la quota minima**: torna al carro con secchio e contenuto, in stato Camminata.
- **If si carica un salvataggio**: posizione e stato sono ripristinati; se lo stato salvato era Lavoro o In aria, si riparte in Camminata nella stessa posizione.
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

- **GIVEN** il personaggio a terra e nessun input, **WHEN** si tiene `move_forward` per 1 secondo, **THEN** la velocità raggiunge `effective_walk_speed` entro il tempo previsto dall'accelerazione e il personaggio si muove nella direzione dello sguardo.
- **GIVEN** il personaggio in movimento, **WHEN** si rilascia l'input, **THEN** la velocità scende a zero secondo la decelerazione senza scivolare oltre.
- **GIVEN** il secchio con `load_ratio` 0.6 e `load_slow_factor` 0.5, **WHEN** si cammina senza bonus, **THEN** la velocità è 3.5 × 0.7 = 2.45 m/s.
- **GIVEN** `load_ratio` 1.0 e `load_slow_factor` 0.8, **WHEN** si cammina, **THEN** la velocità è maggiore di zero (3.5 × 0.2 = 0.7 m/s).
- **GIVEN** il mouse mosso verso l'alto, **WHEN** lo sguardo supera +85° (o -85° verso il basso), **THEN** l'angolo verticale resta limitato a ±85°.
- **GIVEN** salto non sbloccato, **WHEN** si preme `jump`, **THEN** il personaggio non salta e non compare alcun errore.
- **GIVEN** salto sbloccato e stamina almeno pari a `jump_cost`, **WHEN** si preme `jump` a terra, **THEN** il personaggio sale di `jump_height` (0.6 m) e la stamina scende di `jump_cost`.
- **GIVEN** scatto sbloccato e stamina piena, **WHEN** si tiene `sprint` e `move_forward`, **THEN** la velocità è moltiplicata per `sprint_multiplier` e la stamina scende secondo `sprint_drain_eff`.
- **GIVEN** lo scatto in corso, **WHEN** la stamina arriva a zero, **THEN** lo scatto termina e riparte solo quando la stamina raggiunge `sprint_resume_threshold`.
- **GIVEN** il personaggio in Arrampicata, **WHEN** si preme `move_forward`, **THEN** sale a `effective_climb_speed` e non si muove in orizzontale.
- **GIVEN** `action_primary` tenuto a un punto di lava, **WHEN** il personaggio entra in Lavoro, **THEN** il movimento è fermo, lo sguardo resta libero e al rilascio si torna allo stato precedente.
- **GIVEN** il personaggio sotto la quota minima, **WHEN** il controllo viene eseguito, **THEN** il personaggio è riportato al carro con il secchio invariato.
- **GIVEN** un menu aperto, **WHEN** si preme un tasto di movimento, **THEN** il personaggio non si muove.

## Open Questions

- **Contratto con Lava e Secchiello e Strumenti e Negozio.** I flag di sblocco di salto e scatto, la stamina come potenziamento e `load_ratio` devono essere confermati nei loro GDD (rischio di ciclo di dipendenza). Responsabile: GDD Strumenti e Negozio e GDD Lava e Secchiello.
- **Costo dei potenziamenti.** Quanto costano salto, scatto e stamina, e in che ordine si sbloccano? Responsabile: Strumenti e Negozio e Economia.
- **Utilità del salto nel vulcano.** Serve davvero a superare gradini e ledge, o va tolto se il livello non lo richiede? Da verificare col prototipo 3D del pozzo.
- **Gamepad.** Rimandato ad Alpha (Accessibilità, Menu e Impostazioni).
- **Implementazione** (struttura degli stati, nodo del personaggio): ADR (`/architecture-decision`).
