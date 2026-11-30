# Revisione incrociata dei GDD — Magma Descent

Data: 2026-11-30
GDD letti: 8 su 8 presenti (game-data-config, player-controller, run-clock, volcano-world, lava-e-secchiello, discesa-e-traversata, consegna-carro, economia), più game-concept e systems-index
Non letti: nessuno
Focus: completo (coerenza + design)
Branch letto: `claude/project-thread-tomgyg` (commit 64a5192)
Registro entità (`design/registry/entities.yaml`): vuoto. I controlli di coerenza si basano solo sulla lettura completa dei GDD.

> **Attenzione: il GDD di Strumenti e Negozio non è nel repository.** Non c'è su nessun branch e non è nei file del progetto, anche se la memoria del progetto lo dà per scritto. Molti GDD gli affidano decisioni (prezzi, bonus, flag di salto e scatto, `shop_tools.json`), quindi l'economia completa non si può valutare finché non ricompare.

---

## In breve

**Verdetto: FAIL.** Ci sono 3 problemi bloccanti. Due sono correzioni veloci (un numero sbagliato e una frase vecchia). Il terzo è una scelta di design: con i numeri di oggi il vulcano non si può svuotare in 90 giorni, e le macchine che dovrebbero renderlo possibile non sono nell'MVP.

---

## Problemi di coerenza

### Bloccanti

🔴 **C1. Ricchezza dello strato 2: 2,5 o 2,0?**
Volcano World (tabella regola 12) ed Economia (regola 8) dicono **2,5**. Lava e Secchiello (formula `carried_value` e criterio "6 unità dello strato 1 e 4 dello strato 2 → 14") usa **2,0**. Consegna usa 2,0 in un criterio (valore 14) e 2,5 in un altro esempio (10 unità dello strato 2 = 25), quindi è incoerente anche al suo interno.
Correzione: con 2,5 il valore è 6×1 + 4×2,5 = **16**. Va aggiornato in Lava e Secchiello (formula e criterio) e in Consegna (criterio di accettazione).

🔴 **C2. Volcano World dice ancora che chi cade torna al carro col secchio vuoto.**
L'Overview di Volcano World: "chi cade sul fondo torna al carro col secchio vuoto". La regola 9 dello stesso GDD, il Player Controller (regola 10) e Lava e Secchiello (regola 8) dicono invece: si riappare nell'ultima posizione stabile col secchio intatto (decisione di Teo). La frase nell'Overview è rimasta dalla versione vecchia.
Correzione: riscrivere quella frase nell'Overview.

### Avvisi

⚠️ **C3. Due segnali per la stessa consegna.** Lava e Secchiello emette `bucket_delivered(units, value)` dentro `deliver_all()`; Consegna emette `delivery_completed(units, value)` subito dopo. Economia ascolta solo il secondo. Consiglio: tenerne uno solo (`delivery_completed` di Consegna) e togliere `bucket_delivered`.

⚠️ **C4. Ordine tra ultima consegna e vittoria.** Consegna dice che `delivery_completed` arriva prima di `volcano_emptied`. Ma Lava e Secchiello azzera il secchio dentro `deliver_all()` e a quel punto `lava_remaining` è già 0, quindi emetterebbe `volcano_emptied` prima che Consegna possa emettere il suo segnale. Consiglio: Lava e Secchiello controlla la vittoria ascoltando `delivery_completed`, non dentro `deliver_all()`.

⚠️ **C5. Due `max_frame_delta` diversi.** Run Clock 0,25 s (`run_clock.json`), Player Controller 0,1 s (`player_stats.json`). Durante un blocco il tempo della run conta 0,25 s mentre il personaggio si muove solo 0,1 s: il giocatore perde un po' di tempo a ogni scatto del computer. Consiglio: stesso valore, oppure rinominarne uno.

⚠️ **C6. Nomi dei file di dati.** Game Data Config (regola 1) vuole `[sistema]_[nome].json`. `bucket.json`, `delivery.json`, `ropes.json` ed `economy.json` non seguono la regola. Consiglio: rinominarli (es. `lava_bucket.json`) oppure allentare la regola.

⚠️ **C7. Chi possiede i prezzi degli accessi.** Economia li elenca tra le sue manopole (150 / 1.200 / 6.000) ma dice che stanno in `shop_tools.json`, file di Strumenti e Negozio. Va deciso un solo proprietario.

⚠️ **C8. Dipendenze non reciproche.** Esempi: Game Data Config non elenca Consegna (`delivery.json`) né Discesa (`ropes.json`) tra chi lo usa; il Player Controller non elenca Consegna (usa `interact`); Run Clock dice che Economia legge `run_progress`, Economia non cita il Run Clock; Economia legge `lava_richness` da Volcano World, che non la elenca. Il systems index ha dipendenze incomplete (Consegna, Economia, Discesa) e il contatore è vecchio ("4 GDD avviati, 4/12 MVP": sono 8).

⚠️ **C9. Lavoro durante l'arrampicata.** Il Player Controller permette di passare da Arrampicata a Lavoro, ma le pozze stanno solo sulle cornici (Volcano World, Lava e Secchiello). È una transizione che non succede mai: si può togliere.

⚠️ **C10. Concept e indice non d'accordo sull'MVP.** Il concept mette nell'MVP "una macchina semplice" e "un bonus permanente semplice"; il systems index mette Macchine e Meta-progressione nella Vertical Slice.

⚠️ **C11. Tempo di consegna nella formula di Economia.** `income_rate` aggiunge 0,6 s di consegna, ma Consegna dice che l'animazione non blocca il movimento. Differenza piccola; per coerenza `deliver_time` dovrebbe essere 0.

ℹ️ Nota: la tabella Tuning Knobs di Lava e Secchiello è spezzata (la riga `pool_units` è finita sotto il paragrafo dello schema).

---

## Problemi di design

### Bloccanti

🔴 **D1. Con i numeri di oggi il vulcano non si svuota in 90 giorni.**
Per vincere bisogna togliere 24.000 unità in 16.200 s, cioè in media **1,48 unità al secondo** per tutta la run. Con il secchio da 10 e nessun bonus:

| Strato | Ciclo completo (Volcano World + riempimento) | Unità/s | Unità nello strato | Tempo per svuotarlo |
|---|---|---|---|---|
| 1 | ≈ 43 s | 0,23 | 3.000 | ≈ 3,5 ore |
| 2 | ≈ 91 s | 0,11 | 6.000 | ≈ 15 ore |
| 3 | ≈ 164 s | 0,06 | 10.000 | ≈ 46 ore |
| 4 | ≈ 273 s | 0,037 | 5.000 | ≈ 38 ore |

Calcolato con `trip_time_down` + `trip_time_up` di Volcano World (secchio pieno in salita, `load_multiplier` 0,5) più 2 s di riempimento. Totale: circa 100 ore di lavoro contro le 4,5 della run.

Anche con i bonus massimi di velocità (`climb_bonus` 3, `walk_bonus` 1) il ciclo dello strato 4 scende a circa 78 s: 5.000 unità richiederebbero comunque 10,8 ore con un secchio da 10. Servono secchi molto più grandi (nell'ordine di 80-100 unità per lo strato 4) e/o macchine. Ma i secchi sono di Strumenti e Negozio (GDD mancante) e le macchine sono in Vertical Slice, quindi **l'MVP così come è disegnato non si può vincere**, e non può provare l'ipotesi del concept ("partire da zero e diventare potente").
Scelta da fare (di Teo):
- (a) ridurre `pool_units` nell'MVP finché una run buona svuota il vulcano con i soli strumenti, oppure
- (b) portare una macchina semplice nell'MVP, come dice il concept, oppure
- (c) definire subito in Strumenti e Negozio una curva del secchio che renda la vittoria possibile, e verificarla con una piccola simulazione.

### Avvisi

⚠️ **D2. A metà run le monete non servono più.** La lava vale in tutto 128.000 monete; gli accessi costano 7.350 in totale (e il catalogo del negozio di cui parla la memoria ne costava 8.704). Dopo il primo 10% circa del valore del vulcano il giocatore non ha più nulla da comprare: Economia smette di contare e il pilastro "Il momento in cui scatta" si spegne nella seconda metà. Consiglio: dimensionare il catalogo sul valore totale (per esempio prezzi che arrivano al 60-80% di 128.000), oppure abbassare la ricchezza degli strati profondi. È lo "studio approfondito sugli oggetti" già in programma.

⚠️ **D3. Monete e vittoria misurano cose diverse.** Le monete premiano la profondità (lo strato 4 vale 11 volte lo strato 1), ma la vittoria conta le unità, e un'unità dello strato 4 costa circa 6 volte più tempo di una dello strato 1. Risultato: la fine della run rischia di essere la parte più lenta (le ultime unità profonde) proprio quando le monete non servono più. Consiglio: decidere se il contatore della lava residua e la vittoria devono pesare la lava per valore, o rendere gli strati profondi più piccoli.

⚠️ **D4. "Pressione leggibile" senza indicazione del ritmo.** Il giocatore vede giorni rimasti e lava residua, ma non sa se è in tempo. Consiglio per il GDD HUD: mostrare il ritmo necessario (unità al giorno) accanto a quello attuale.

⚠️ **D5. Salto e scatto potrebbero non servire.** Con i parapetti alti 2 m e un percorso piatto, il salto non ha uso (lo dice già il Player Controller). Un oggetto del negozio senza uso è rumore. Da verificare nel prototipo 3D prima di metterli in vendita.

⚠️ **D6. "Perdere insegna" non ha ancora un sistema nell'MVP.** Il concept chiede un bonus permanente semplice nell'MVP, ma Esito run non è scritto e Meta-progressione è Vertical Slice. Consiglio: il GDD Esito run include un bonus minimo.

ℹ️ **Carico di attenzione:** basso e coerente (cammina, riempi, sali, consegna, compra). Nessun conflitto tra sistemi attivi. Bene per il pilastro "Le tue mani sulla lava".
ℹ️ **Strategia dominante:** comprare subito gli accessi e scendere (ogni strato rende circa +15-20% di monete al secondo). È voluta e non rompe nulla. Il negozio ferma il tempo e la caduta non fa guadagnare nulla: nessun exploit trovato.

---

## Scenari tra più sistemi

Scenari percorsi: 6 — ultima consegna che svuota il vulcano; scadenza col secchio pieno; acquisto di un accesso fuori ordine; caduta col secchio pieno; blocco del computer durante un viaggio; secchio riempito in due strati diversi.

⚠️ **Ultima consegna** (Consegna, Lava e Secchiello, Esito run): ordine dei segnali sbagliato (vedi C4). In più, se l'ultima consegna e la scadenza cadono nello stesso frame, nessun GDD dice chi vince. Da decidere in Esito run (consiglio: vince la consegna).
⚠️ **Accesso fuori ordine** (Negozio, Economia, Volcano World): si può comprare la corda 3 prima della 2; resta inutilizzabile e non si rimborsa (Economia regola 6). È una trappola per il giocatore. Consiglio: il negozio vende gli accessi solo in ordine.
⚠️ **Blocco del computer** (Run Clock, Player Controller): vedi C5.
⚠️ **Secchio da due strati** (Lava e Secchiello, Consegna, Economia): il valore dipende dalla ricchezza sbagliata (vedi C1).
ℹ️ **Scadenza col secchio pieno**: la lava nel secchio conta come lava residua, quindi è sconfitta anche con le pozze vuote. È chiaro e coerente; va solo mostrato bene nell'HUD.
ℹ️ **Caduta col secchio pieno**: coerente in tutti i GDD tranne l'Overview di Volcano World (C2).

---

## GDD da rivedere

| GDD | Motivo | Tipo | Priorità |
|---|---|---|---|
| lava-e-secchiello.md | Ricchezza 2,0 invece di 2,5 (C1); vittoria dentro `deliver_all` (C4); segnale doppio (C3) | Coerenza | Bloccante |
| consegna-carro.md | Criterio con valore 14 invece di 16 (C1) | Coerenza | Bloccante |
| volcano-world.md | Overview con la vecchia regola della caduta (C2) | Coerenza | Bloccante |
| economia.md | Monete in eccesso (D2); prezzi accessi (C7); `deliver_time` (C11) | Design | Avviso |
| run-clock.md / player-controller.md | `max_frame_delta` diversi (C5); Lavoro da Arrampicata (C9) | Coerenza | Avviso |
| game-data-config.md | Nomi file e dipendenze (C6, C8) | Coerenza | Avviso |
| systems-index.md | Dipendenze e contatori vecchi; MVP diverso dal concept (C8, C10) | Coerenza | Avviso |

---

## Verdetto: FAIL

### Cosa fare prima di rilanciare la revisione

1. Lava e Secchiello e Consegna: usare 2,5 per lo strato 2 e correggere i criteri (14 → 16).
2. Volcano World: correggere la frase sulla caduta nell'Overview.
3. Decidere come si rende vincibile la run nell'MVP (D1: meno lava, una macchina nell'MVP, o una curva del secchio verificata).
4. Ritrovare o riscrivere il GDD di Strumenti e Negozio: senza di lui D1 e D2 non si possono chiudere.
