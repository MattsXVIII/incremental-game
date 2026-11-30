# Game Concept: Magma Descent (working title)

*Created: 2026-11-30*
*Status: Draft*

---

## Elevator Pitch

> Un incrementale rilassante in cui scendi nel vulcano strato dopo strato: in ogni strato disegni i canali di lava che alimentano forge e macchine, parti con poco e costruisci tutto da zero, finché la rete funziona da sola e tu la guardi scorrere.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Incrementale / automation-builder, chill |
| **Platform** | PC (Steam) |
| **Target Audience** | Giocatori rilassati che amano ottimizzare e costruire sistemi (vedi Target Player Profile) |
| **Player Count** | Single-player |
| **Session Length** | 30-120 minuti (da validare) |
| **Monetization** | Premium (goal: sell su Steam); nessun timer di attesa né microtransazioni |
| **Estimated Scope** | Small-Medium (1 settimana - 2 mesi, solo), da definire; nessuna data di rilascio |
| **Comparable Titles** | Non ricercato. Riferimenti citati dal creatore: Asteroids, Moon Sweeper, CS2 (non analizzati) |

---

## Core Fantasy

Dominare la lava, strato dopo strato. Il giocatore parte con quasi nulla e deve costruire tutto da zero; poi arriva il momento in cui le meccaniche si incastrano e tutto diventa potente. La promessa emotiva: la sensazione dell'inizio di un incrementale ("tutto nuovo, poca roba") ripetuta a ogni strato, con la ricompensa di vedere la rete lavorare da sola.

---

## Unique Hook

È come un incrementale classico, E ANCHE la lava scorre davvero lungo canali che disegni tu, e ogni strato ha una regola di lava diversa (densa, veloce, fredda, esplosiva): i canali imparati vanno ripensati, quindi ogni discesa sembra di nuovo "da zero". Il prestigio è scendere più in profondità, non un reset secco.

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics (What the player FEELS)

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Sensation** | 1 | Lava che scorre, forge che si accendono, audio rilassante |
| **Fantasy** | 2 | Dominare la lava, strato dopo strato |
| **Narrative** | N/A | Nessuna storia prevista |
| **Challenge** | 4 | Ottimizzare il flusso; mai sopravvivenza o punizione |
| **Fellowship** | N/A | Single-player |
| **Discovery** | 3 | Scoprire come cambia la lava nello strato successivo |
| **Expression** | 5 | Come disegni e sistemi la rete |
| **Submission** | 1 | Loop a basso stress, ritmo senza fretta |

### Key Dynamics

- I giocatori sperimentano layout diversi per sfruttare la regola di lava dello strato.
- Quando la rete funziona, si fermano a guardarla scorrere prima di scendere.
- Nell'ultimo 15-20% di ogni strato l'automazione prende quasi tutto in carico, ma il giocatore resta sempre attivo.

### Core Mechanics

1. Griglia di canali di lava: piazzi e correggi tratti, la lava scorre in modo fluido (simulazione leggera).
2. Macchine e forge (3-4 tipi in MVP) che trasformano la lava in risorse.
3. Acquisti e potenziamenti incrementali che sbloccano rami e macchine.
4. Strati con regole di lava diverse; scendere è il prestigio.
5. Automazione: porta il peso del finale di strato senza togliere decisioni.

---

## Player Motivation Profile

### Primary Psychological Needs Served

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** | Disegni tu la rete di canali | Core |
| **Competence** | Il flusso migliora visibilmente con le tue scelte | Core |
| **Relatedness** | Assente per scelta | Minimal |

### Player Type Appeal (Bartle Taxonomy)

- [x] **Achievers** — completare gli strati, migliorare la resa
- [x] **Explorers** — scoprire le regole del prossimo strato
- [ ] **Socializers** — non servito
- [ ] **Killers/Competitors** — non servito

### Flow State Design

- **Onboarding curve**: da definire; i primi minuti partono con pochi strumenti e un solo canale.
- **Difficulty scaling**: la complessità cresce con le regole degli strati, non con la pressione.
- **Feedback clarity**: numeri e animazioni che salgono, resa visibile della rete.
- **Recovery from failure**: nessun fallimento punitivo; correggere un canale è sempre possibile.

---

## Core Loop

### Moment-to-Moment (30 seconds)
Piazzi un tratto di canale, la lava parte e un numero sale. Feedback visivo e sonoro (lava che scorre, forge che si accendono).

### Short-Term (5-15 minutes)
Raccogli risorse, compri una macchina o un ramo, noti la resa migliorata. Qui nasce il "ancora uno".

### Session-Level (30-120 minutes)
Completi uno strato; l'automazione regge da sola; scendi allo strato dopo, dove le regole cambiano e riparti con poca roba.

### Long-Term Progression
Gli strati sono la progressione lunga; il gioco finisce al nucleo del vulcano. Il prestigio è la discesa.

### Retention Hooks
- **Curiosity**: la regola di lava dello strato successivo.
- **Investment**: la rete costruita e i potenziamenti.
- **Social**: assente.
- **Mastery**: ottimizzare il flusso.

---

## Game Pillars

### Pillar 1: Parti dal poco
Ogni strato riparte con pochi strumenti e molto da costruire.

*Design test*: tra "più comodo" e "più da zero", vince da zero.

### Pillar 2: Flusso, non fretta
Nessun timer punitivo, nessun fallimento; la sfida è ottimizzare.

*Design test*: tra tensione e calma, vince la calma.

### Pillar 3: Le tue mani sulla lava
Disegni e correggi tu la rete; l'automazione completa il lavoro ma non lo sostituisce.

*Design test*: se una scelta toglie decisioni al giocatore, si scarta.

### Pillar 4: Il momento in cui scatta
Alla fine di ogni strato la rete funziona da sola e si vede e si sente.

*Design test*: se una feature indebolisce quel momento, si taglia.

### Anti-Pillars (What This Game Is NOT)

- **NOT morte o game over**: romperebbe "Flusso, non fretta".
- **NOT gioco idle da lasciare aperto**: romperebbe "Le tue mani sulla lava"; il giocatore deve sempre essere attivo.
- **NOT combattimento o nemici**: sposterebbe il tono dal chill alla sfida.
- **NOT microtransazioni o timer di attesa**: è un gioco premium da vendere su Steam.

---

## Inspiration and References

| Reference | What We Take From It | What We Do Differently | Why It Matters |
| ---- | ---- | ---- | ---- |
| Asteroids, Moon Sweeper, CS2 (citati dal creatore) | Da analizzare | Da analizzare | Non ricercato |

**Non-game inspirations**: da definire.

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Age range** | Da definire |
| **Gaming experience** | Casual / Mid-core |
| **Time availability** | Sessioni da 30-120 minuti |
| **Platform preference** | PC (Steam) |
| **Current games they play** | Da ricercare |
| **What they're looking for** | Un incrementale rilassante in cui sentirsi sempre attivi e vedere il sistema crescere |
| **What would turn them away** | Combattimento, timer di attesa, sfida punitiva |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Recommended Engine** | Godot (scelta del creatore); versione da fissare con `/setup-engine` |
| **Key Technical Challenges** | Simulazione di flusso di lava leggera e leggibile; salvataggio della rete |
| **Art Style** | Da definire con `/art-bible` (semplice e leggibile) |
| **Art Pipeline Complexity** | Da definire |
| **Audio Needs** | Moderate (ambiente rilassante, feedback di forge e lava) |
| **Networking** | None |
| **Content Volume** | MVP: 3 strati, 3-4 macchine; visione piena: 8-10 strati |
| **Procedural Systems** | Nessuno previsto |

---

## Risks and Open Questions

### Design Risks
- Bilanciare quanto aiuta l'automazione senza togliere decisioni.
- Il layout dei canali deve restare rilassante e non diventare un puzzle.

### Technical Risks
- Simulazione del flusso di lava leggera in Godot (non verificato; TD-FEASIBILITY non eseguito in Lean mode, fattibilità non valutata).

### Market Risks
- Non ricercato: nessuna analisi di mercato, concorrenti o dimensione del pubblico.

### Scope Risks
- Tempi non fissati (da 1 settimana a 2 mesi); PR-SCOPE non eseguito in Lean mode.
- Contenuto per strato potrebbe gonfiarsi.

### Open Questions
- Il momento "da zero a tutto funziona" è soddisfacente? Risposta: prototipo del primo strato.
- Quanto deve essere attivo il giocatore nell'ultimo 15-20% di ogni strato?

---

## MVP Definition

**Core hypothesis**: il passaggio da "poca roba, tutto da costruire" a "la rete lavora da sola" è soddisfacente e invoglia a scendere allo strato dopo.

**Required for MVP**:
1. 3 strati giocabili con regole di lava diverse.
2. Griglia di canali con lava che scorre.
3. 3-4 tipi di macchina.
4. Automazione che prende il 15-20% finale di ogni strato.

**Explicitly NOT in MVP**:
- Strati oltre il terzo e la progressione di meta.
- Musica e audio completi (solo feedback essenziale).

### Scope Tiers

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **MVP** | 3 strati | Loop base e automazione finale | Da definire |
| **Vertical Slice** | 1 strato rifinito | Core + progressione | Da definire |
| **Alpha** | 8-10 strati, placeholder | Tutte le feature, grezze | Da definire |
| **Full Vision** | Contenuto completo | Tutte le feature, rifinite | Da definire |

---

## Visual Identity Anchor

Non scelto. Da definire con `/art-bible`; CD-PILLARS e AD-CONCEPT-VISUAL non eseguiti in Lean mode.

---

## Next Steps

- [ ] Fissare Godot e la sua versione (`/setup-engine`)
- [ ] `/art-bible` solo se il gioco ha stories di asset visivi (a rigor standard)
- [ ] `/design-review design/gdd/game-concept.md`
- [ ] **Prototipo del nucleo** (`/prototype [flusso di lava]`) per validare il loop
- [ ] Se PROCEED: `/map-systems`, poi `/design-system`
- [ ] `/create-architecture`, `/architecture-decision`, `/architecture-review`
- [ ] `/gate-check` prima di Production
