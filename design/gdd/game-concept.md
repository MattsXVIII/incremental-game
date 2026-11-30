# Game Concept: Magma Descent (titolo di lavoro, da rivedere)

*Created: 2026-11-30 (riscritto dopo il PIVOT del prototipo lava-flow)*
*Status: Draft (camera: prima persona, 3D)*

---

## Elevator Pitch

> Un vulcano sta per eruttare: hai 90 giorni di gioco (4-5 ore reali) per svuotarlo e salvare il pianeta. In prima persona fai tutto con le tue mani: parti con un secchiello, prendi lava, scendi sempre più in profondità nel vulcano e ottieni strumenti migliori; le macchine arrivano dopo solo per facilitarti.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Incrementale attivo a run con scadenza, in 3D prima persona |
| **Platform** | PC (Steam) |
| **Target Audience** | Giocatori di incrementali che amano la crescita da zero (vedi Target Player Profile) |
| **Player Count** | Single-player |
| **Session Length** | Una run dura 4-5 ore reali, giocate in più sessioni (salvataggio e ripresa obbligatori); una sessione 30-120 minuti |
| **Monetization** | Premium (goal: sell su Steam); nessun timer di attesa né microtransazioni |
| **Estimated Scope** | Small-Medium (1 settimana - 2 mesi, solo), da definire; nessuna data di rilascio |
| **Comparable Titles** | Non ricercato. Riferimento citato dal creatore: Asteroids (incrementale a scadenza); altri titoli citati: Moon Sweeper, CS2 (non analizzati) |

---

## Core Fantasy

Salvare il pianeta partendo da un secchiello, con le proprie mani. Il giocatore sente prima la fatica di iniziare da zero con pochissimo, poi il momento in cui i mezzi ingranano e tutto diventa potente. Ogni run ripropone questo arco con più esperienza.

---

## Unique Hook

È come Asteroids (incrementale a scadenza), E ANCHE la minaccia è un vulcano concreto da svuotare: la lava rimossa è l'unico progresso che conta, e ogni mezzo (secchiello, pala, pompa, trivella, macchine automatiche) cambia il modo in cui la togli. Una run di 4-5 ore con scadenza a 90 giorni rende ogni scelta di investimento pesante.

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics (What the player FEELS)

| Aesthetic | Priority | How We Deliver It |
| ---- | ---- | ---- |
| **Sensation** | 2 | Lava che scende, macchine che accelerano, feedback sonoro soddisfacente |
| **Fantasy** | 1 | Salvare il pianeta svuotando il vulcano |
| **Narrative** | 5 | Cornice minima: il vulcano, il conto alla rovescia, il pianeta |
| **Challenge** | 3 | Arrivare in tempo; pressione leggibile, non punitiva |
| **Fellowship** | N/A | Single-player |
| **Discovery** | 4 | Scoprire nuovi mezzi e bonus permanenti tra una run e l'altra |
| **Expression** | N/A | Poche scelte di stile; le scelte sono di investimento |
| **Submission** | 2 | Flusso rilassante dentro una pressione gestibile |

### Key Dynamics

- Il giocatore pianifica quanto investire in mezzi migliori contro quanto estrarre subito.
- A metà run riconosce il momento "ora ingranano" e lo cerca nelle run successive.
- Nell'ultimo 15-20% della run le automazioni fanno quasi tutto, ma il giocatore resta sempre attivo.

### Core Mechanics

1. Estrazione manuale in prima persona: immergi il secchiello nella lava, lo porti al punto di consegna, scendi più in profondità per lava più ricca (la fatica è la parte centrale del gioco).
2. Strumenti acquistabili in sequenza (secchio più grande, corda, guanti, stivali) e macchine che facilitano il lavoro (carrucola, pompa, carrello) senza sostituire il giocatore.
3. Conto alla rovescia di 90 giorni di gioco (circa 3 minuti reali per giorno) con lava residua visibile.
4. Fine run: salvezza se la lava è tutta fuori entro il giorno 90, eruzione altrimenti.
5. Bonus permanenti guadagnati a fine run (anche perdendo) che rendono più forte la partenza successiva.

---

## Player Motivation Profile

### Primary Psychological Needs Served

| Need | How This Game Satisfies It | Strength |
| ---- | ---- | ---- |
| **Autonomy** | Scegli come investire e in quale ordine comprare i mezzi | Core |
| **Competence** | Ogni run supera la precedente; si vede il miglioramento | Core |
| **Relatedness** | Assente per scelta | Minimal |

### Player Type Appeal (Bartle Taxonomy)

- [x] **Achievers** — salvare il pianeta, battere la run precedente
- [x] **Explorers** — scoprire mezzi e bonus
- [ ] **Socializers** — non servito
- [ ] **Killers/Competitors** — non servito

### Flow State Design

- **Onboarding curve**: da definire; i primi minuti sono solo il secchiello e il numero che scende.
- **Difficulty scaling**: la scadenza è fissa, il giocatore diventa più forte; la sfida cala o cresce con i bonus permanenti.
- **Feedback clarity**: lava residua e giorni rimasti sempre visibili.
- **Recovery from failure**: perdere dà bonus permanenti e si riparte subito; da definire quanto dura il "perso dopo 4-5 ore".

---

## Core Loop

### Moment-to-Moment (30 seconds)
In prima persona immergi il secchiello nella lava, lo riempi e lo porti verso l'uscita; il peso del secchiello ti rallenta. Vedi la lava residua scendere a ogni consegna.

### Short-Term (5-15 minutes)
Fai una consegna dopo l'altra, compri lo strumento successivo e scendi di un livello più in profondità; ogni acquisto accorcia il viaggio o riempie di più il secchio.

### Session-Level (30-120 minutes)
Una sessione fa avanzare la run di qualche giorno di gioco; si può salvare e riprendere. Ogni sessione ha un traguardo (un nuovo mezzo, una soglia di lava).

### Long-Term Progression
Una run è di 4-5 ore con 90 giorni di gioco; tra le run i bonus permanenti ti fanno partire più forte. L'obiettivo finale è salvare il pianeta, poi eventuali vulcani più difficili (da definire).

### Retention Hooks
- **Curiosity**: il mezzo successivo, la run successiva con più bonus.
- **Investment**: la run in corso e i bonus permanenti.
- **Social**: assente.
- **Mastery**: arrivare al giorno 90 con margine.

---

## Game Pillars

### Pillar 1: Parti dal poco
Ogni run riparte con un secchiello e molto da costruire.

*Design test*: tra "più comodo" e "più da zero", vince da zero.

### Pillar 2: Pressione leggibile
La scadenza di 90 giorni è sempre visibile e mai improvvisa; la tensione è chiara, non stressante.

*Design test*: tra "più sorpresa" e "più chiaro", vince più chiaro.

### Pillar 3: Le tue mani sulla lava
Il giocatore fa tutto di persona; le macchine facilitano il lavoro (soprattutto verso la fine della run) ma non lo sostituiscono.

*Design test*: se una scelta toglie decisioni al giocatore, si scarta.

### Pillar 4: Il momento in cui scatta
Il punto in cui i mezzi ingranano si vede e si sente.

*Design test*: se una feature indebolisce quel momento, si taglia.

### Pillar 5: Perdere insegna
Perdere non cancella tutto: dà bonus e una run successiva più forte.

*Design test*: se una sconfitta ti lascia a mani vuote, si rivede.

### Anti-Pillars (What This Game Is NOT)

- **NOT idle da lasciare aperto**: romperebbe "Le tue mani sulla lava"; il giocatore deve sempre essere attivo.
- **NOT combattimento o nemici**: sposterebbe il tono dalla gestione alla sfida d'azione.
- **NOT microtransazioni o timer di attesa reali**: è un gioco premium da vendere su Steam.
- **NOT sconfitta punitiva**: perdere dopo 4-5 ore non deve cancellare i progressi permanenti.

---

## Inspiration and References

| Reference | What We Take From It | What We Do Differently | Why It Matters |
| ---- | ---- | ---- | ---- |
| Asteroids (incrementale a scadenza, citato) | Scadenza a giorni come cornice | Vulcano da svuotare, run lunga | Da analizzare, non ricercato |
| Moon Sweeper, CS2 (citati) | Da analizzare | Da analizzare | Non ricercato |

**Non-game inspirations**: da definire.

---

## Target Player Profile

| Attribute | Detail |
| ---- | ---- |
| **Age range** | Da definire |
| **Gaming experience** | Casual / Mid-core |
| **Time availability** | Sessioni da 30-120 minuti; run lunghe su più sessioni |
| **Platform preference** | PC (Steam) |
| **Current games they play** | Da ricercare |
| **What they're looking for** | Un incrementale con una missione chiara e la crescita da zero |
| **What would turn them away** | Puzzle di layout (provato nel prototipo lava-flow), combattimento, attese forzate |

---

## Technical Considerations

| Consideration | Assessment |
| ---- | ---- |
| **Recommended Engine** | Godot 4.7.2, GDScript, 3D (scelta del creatore) |
| **Key Technical Challenges** | Movimento e camera in prima persona, scene del vulcano a più livelli di profondità, lava (aspetto e interazione), salvataggio e ripresa di run da 4-5 ore, bilanciamento a lungo termine |
| **Art Style** | 3D prima persona; stile da definire con `/art-bible` |
| **Art Pipeline Complexity** | Medium-High (3D); da definire con `/art-bible` |
| **Audio Needs** | Moderate (feedback di estrazione e macchine) |
| **Networking** | None |
| **Content Volume** | MVP: 5-6 mezzi per una run; visione piena: più mezzi e più vulcani |
| **Procedural Systems** | Nessuno previsto |

---

## Risks and Open Questions

### Design Risks
- Una run di 4-5 ore con scadenza può risultare stressante o frustrante se si perde alla fine: serve un modo per non perdere tutto.
- Bilanciare economia e scadenza su 90 giorni: facile troppo corta o troppo lunga.
- Il prototipo ha mostrato che il giocatore rifiuta i puzzle di layout: evitare scelte che sembrano un puzzle.

### Technical Risks
- Gestione di numeri molto grandi e del salvataggio in Godot (non verificato; TD-FEASIBILITY non eseguito in Lean mode, fattibilità non valutata).

### Market Risks
- Non ricercato: nessuna analisi di mercato, concorrenti o dimensione del pubblico.

### Scope Risks
- Tempi non fissati (da 1 settimana a 2 mesi); PR-SCOPE non eseguito in Lean mode.
- Una run da 4-5 ore chiede molto contenuto e tuning.

### Open Questions
- Cosa succede a chi perde a ore 4? Bonus permanenti bastano? (Prototipo: run accelerata di 15-20 minuti.)
- Il conto alla rovescia di 90 giorni è motivante o ansiogeno?
- Quanto deve essere attivo il giocatore nell'ultimo 15-20% della run?

---

## MVP Definition

**Core hypothesis**: dare al giocatore un secchiello e 90 giorni di scadenza crea la sensazione di partire da zero e diventare potente in modo soddisfacente e motivante.

**Required for MVP**:
1. Una run con scadenza (anche accelerata a 15-20 minuti per i test).
2. Prima persona: camminare, scendere nel vulcano, riempire il secchiello e consegnare (grafica placeholder).
3. 3-4 strumenti acquistabili e una macchina semplice.
4. Lava residua e giorni rimasti visibili.
5. Vittoria e sconfitta con riavvio e un bonus permanente semplice.

**Explicitly NOT in MVP**:
- Run di 4-5 ore complete e salvataggio completo.
- Più vulcani, meta-progressione ampia, audio completo.

### Scope Tiers

| Tier | Content | Features | Timeline |
| ---- | ---- | ---- | ---- |
| **MVP** | 1 vulcano, run accelerata | Loop di estrazione, mezzi, scadenza | Da definire |
| **Vertical Slice** | 1 run completa da 4-5 ore | Core + bonus permanenti + salvataggio | Da definire |
| **Alpha** | Più mezzi e vulcani, placeholder | Tutte le feature, grezze | Da definire |
| **Full Vision** | Contenuto completo | Tutte le feature, rifinite | Da definire |

---

## Visual Identity Anchor

Non scelto. Da definire con `/art-bible`; CD-PILLARS e AD-CONCEPT-VISUAL non eseguiti in Lean mode.

---

## Next Steps

- [ ] `/design-review design/gdd/game-concept.md`
- [x] Prototipi 2D: carry-lava-concept = PROCEED sul loop attivo (vedi `prototypes/carry-lava-concept/README.md`)
- [ ] `/map-systems`, poi `/design-system` (movimento in prima persona, estrazione, economia e progressione sono le prime)
- [ ] `/art-bible` solo se il gioco ha stories di asset visivi (a rigor standard)
- [ ] `/create-architecture`, `/architecture-decision`, `/architecture-review`
- [ ] `/gate-check` prima di Production
