# Systems Index: Magma Descent

> **Status**: Draft
> **Created**: 2026-11-30
> **Last Updated**: 2026-11-30
> **Source Concept**: design/gdd/game-concept.md

---

## Overview

Magma Descent è un incrementale attivo in 3D prima persona: il giocatore svuota a mano un vulcano che erutterà tra 90 giorni di gioco (run di 4-5 ore reali). Il loop è: immergere il secchiello nella lava, portarlo al carro, guadagnare monete, comprare strumenti e scendere più in profondità. Le macchine arrivano dopo solo per facilitare. Servono quindi sistemi di movimento e traversata, interazione con la lava, economia e progressione, una scadenza leggibile, e persistenza per le run lunghe. I pilastri "Parti dal poco", "Pressione leggibile", "Le tue mani sulla lava", "Il momento in cui scatta" e "Perdere insegna" guidano le priorità: l'MVP contiene solo ciò che serve a provare la fatica e la crescita del singolo viaggio, le macchine e la meta-progressione vengono dopo.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Game Data Config (inferred) | Core | MVP | Designed | design/gdd/game-data-config.md | — |
| 2 | Player Controller (prima persona) | Core | MVP | Designed | design/gdd/player-controller.md | Game Data Config |
| 3 | Run Clock e scadenza | Core | MVP | Designed | design/gdd/run-clock.md | Game Data Config |
| 4 | Volcano World e zone di profondità | Core | MVP | In Review | design/gdd/volcano-world.md | Game Data Config, Player Controller (soft) |
| 5 | Lava e Secchiello | Gameplay | MVP | Designed | design/gdd/lava-e-secchiello.md | Game Data Config, Player Controller, Volcano World |
| 6 | Discesa e Traversata | Gameplay | MVP | Designed | design/gdd/discesa-e-traversata.md | Player Controller, Volcano World |
| 7 | Consegna (carro) | Economy | MVP | Designed | design/gdd/consegna-carro.md | Lava e Secchiello |
| 8 | Economia | Economy | MVP | Designed | design/gdd/economia.md | Game Data Config, Consegna |
| 9 | Strumenti e Negozio | Progression | MVP | Designed | design/gdd/strumenti-e-negozio.md | Player Controller, Lava e Secchiello, Discesa e Traversata, Economia |
| 10 | Esito run e riavvio | Core | MVP | Not Started | — | Run Clock, Lava e Secchiello |
| 11 | Macchine (carrucola, pompa, carrello) | Gameplay | MVP (carrucola, verricello) | Designed | design/gdd/macchine.md | Strumenti e Negozio, Economia |
| 12 | Meta-progressione (bonus permanenti) | Progression | Vertical Slice | Not Started | — | Esito run, Economia |
| 13 | Salvataggio e ripresa run (inferred) | Persistence | Vertical Slice | Not Started | — | Run Clock, Economia, Strumenti e Negozio, Esito run |
| 14 | HUD | UI | MVP | Not Started | — | Run Clock, Lava e Secchiello, Economia, Discesa e Traversata |
| 15 | UI Negozio | UI | MVP | Not Started | — | Strumenti e Negozio |
| 16 | Visual lava e feedback (inferred) | Visual | Vertical Slice | Not Started | — | Lava e Secchiello |
| 17 | Audio | Audio | Vertical Slice | Not Started | — | Lava e Secchiello, Consegna |
| 18 | Menu e Impostazioni | UI | Alpha | Not Started | — | Salvataggio e ripresa run |
| 19 | Tutorial / Onboarding | Meta | Alpha | Not Started | — | Lava e Secchiello, Discesa e Traversata, Strumenti e Negozio |
| 20 | Accessibilità | Meta | Alpha | Not Started | — | Player Controller, HUD, Menu e Impostazioni |

---

## Categories

| Category | Description | Typical Systems |
|----------|-------------|-----------------|
| **Core** | Foundation systems everything depends on | Player controller, run clock, volcano world, game data |
| **Gameplay** | The systems that make the game fun | Lava e secchiello, discesa, macchine |
| **Progression** | How the player grows over time | Strumenti, meta-progressione |
| **Economy** | Resource creation and consumption | Consegna, economia |
| **Persistence** | Save state and continuity | Salvataggio e ripresa run |
| **UI** | Player-facing information displays | HUD, UI negozio, menu |
| **Audio** | Sound and music systems | Audio |
| **Visual** | Aspetto e feedback visivo (categoria personalizzata) | Visual lava e feedback |
| **Meta** | Systems outside the core game loop | Tutorial, accessibilità |

---

## Priority Tiers

| Tier | Definition | Target Milestone | Design Urgency |
|------|------------|------------------|----------------|
| **MVP** | Required for the core loop to function. Without these, you can't test "is this fun?" | First playable prototype | Design FIRST |
| **Vertical Slice** | Required for one complete, polished area. Demonstrates the full experience. | Vertical slice / demo | Design SECOND |
| **Alpha** | All features present in rough form. Complete mechanical scope, placeholder content OK. | Alpha milestone | Design THIRD |
| **Full Vision** | Polish, edge cases, nice-to-haves, and content-complete features. | Beta / Release | Design as needed |

> **Review gates**: TD-SYSTEM-BOUNDARY, PR-SCOPE and CD-SYSTEMS skipped — Lean mode.

---

## Dependency Map

### Foundation Layer (no dependencies)

1. Game Data Config — tutti i numeri (strati, costi, strumenti) in file esterni, richiesto dagli standard del progetto.
2. Player Controller — movimento e camera in prima persona, base di ogni interazione (depends on: Game Data Config per i propri valori).
3. Run Clock e scadenza — i 90 giorni e il conto alla rovescia, base della pressione leggibile (depends on: Game Data Config per i propri valori).

### Core Layer (depends on foundation)

1. Volcano World e zone di profondità — depends on: Game Data Config
2. Lava e Secchiello — depends on: Game Data Config, Player Controller, Volcano World
3. Discesa e Traversata — depends on: Player Controller, Volcano World
4. Consegna (carro) — depends on: Lava e Secchiello
5. Economia — depends on: Game Data Config, Consegna

### Feature Layer (depends on core)

1. Strumenti e Negozio — depends on: Player Controller, Lava e Secchiello, Discesa e Traversata, Economia
2. Esito run e riavvio — depends on: Run Clock, Lava e Secchiello
3. Macchine — depends on: Strumenti e Negozio, Economia
4. Meta-progressione — depends on: Esito run, Economia
5. Salvataggio e ripresa run — depends on: Run Clock, Economia, Strumenti e Negozio, Esito run

### Presentation Layer (depends on features)

1. HUD — depends on: Run Clock, Lava e Secchiello, Economia, Discesa e Traversata
2. UI Negozio — depends on: Strumenti e Negozio
3. Visual lava e feedback — depends on: Lava e Secchiello
4. Audio — depends on: Lava e Secchiello, Consegna
5. Menu e Impostazioni — depends on: Salvataggio e ripresa run

### Polish Layer (depends on everything)

1. Tutorial / Onboarding — depends on: Lava e Secchiello, Discesa e Traversata, Strumenti e Negozio
2. Accessibilità — depends on: Player Controller, HUD, Menu e Impostazioni

---

## Recommended Design Order

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | Game Data Config | MVP | Foundation | game-designer | S |
| 2 | Player Controller | MVP | Foundation | game-designer, gameplay-programmer | M |
| 3 | Run Clock e scadenza | MVP | Foundation | game-designer | S |
| 4 | Volcano World e zone di profondità | MVP | Core | level-designer | M |
| 5 | Lava e Secchiello | MVP | Core | game-designer | L |
| 6 | Discesa e Traversata | MVP | Core | game-designer | M |
| 7 | Consegna (carro) | MVP | Core | game-designer | S |
| 8 | Economia | MVP | Core | economy-designer | L |
| 9 | Strumenti e Negozio | MVP | Feature | game-designer, economy-designer | M |
| 10 | Esito run e riavvio | MVP | Feature | game-designer | S |
| 11 | HUD | MVP | Presentation | ux-designer | M |
| 12 | UI Negozio | MVP | Presentation | ux-designer | S |
| 13 | Macchine | Vertical Slice | Feature | systems-designer | M |
| 14 | Meta-progressione | Vertical Slice | Feature | economy-designer | M |
| 15 | Salvataggio e ripresa run | Vertical Slice | Feature | gameplay-programmer | M |
| 16 | Visual lava e feedback | Vertical Slice | Presentation | technical-artist | M |
| 17 | Audio | Vertical Slice | Presentation | audio-director | S |
| 18 | Menu e Impostazioni | Alpha | Presentation | ux-designer | S |
| 19 | Tutorial / Onboarding | Alpha | Polish | ux-designer | M |
| 20 | Accessibilità | Alpha | Polish | accessibility-specialist | S |

---

## Circular Dependencies

- None found.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|-----------------|------------|
| Lava e Secchiello | Design | In prima persona il gesto di immergere e portare deve sentirsi bene; è il cuore del gioco | Prototipo 3D del solo gesto, prima di bloccare il GDD |
| Volcano World | Technical | Livello verticale a più strati in 3D con discesa e visuale in prima persona | Prototipo 3D del pozzo con corda e profondità |
| Economia | Design | Bilanciare run da 4-5 ore con scadenza a 90 giorni | Simulazione numerica e run accelerata di 15-20 minuti |
| Salvataggio e ripresa run | Technical | Run da 4-5 ore spezzate in più sessioni | Definire presto cosa va salvato |
| Meta-progressione | Design | Perdere dopo ore deve dare qualcosa senza rompere la scadenza | Testare con la run accelerata |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 20 |
| Design docs started | 4 |
| Design docs reviewed | 0 |
| Design docs approved | 0 |
| MVP systems designed | 4/12 |
| Vertical Slice systems designed | 0/5 |

---

## Next Steps

- [ ] Review and approve this systems enumeration
- [ ] Design MVP-tier systems first (use `/design-system [system-name]`)
- [ ] Run `/design-review` on each completed GDD
- [ ] Run `/gate-check technical-setup` when MVP systems are designed
- [ ] Validate the highest-risk systems with `/vertical-slice` before committing to Production
