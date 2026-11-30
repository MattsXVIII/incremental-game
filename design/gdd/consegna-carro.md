# Consegna (carro)

> **Status**: Designed (in attesa di `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Implements Pillar**: Le tue mani sulla lava, Il momento in cui scatta

## Summary

Il carro, sul bordo del cratere, è il punto dove la lava diventa progresso: il giocatore ci arriva con il secchio, preme `interact` e consegna tutto. Questo sistema è il ponte tra la fatica del viaggio e l'economia.

> **Quick reference** — Category: `Economy` · Priority: `MVP` · Key deps: `Lava e Secchiello`

## Overview

Consegna (carro) possiede il gesto di consegnare e il registro delle consegne. Vicino al carro, `interact` svuota l'intero secchio: Lava e Secchiello restituisce le unità e il valore (`deliver_all()`), Consegna emette `delivery_completed(units, value)` e aggiorna il registro (numero di consegne, unità totali, valore totale). Economia trasforma `value` in monete; Consegna non conosce prezzi né monete. Si consegna sempre tutto (nessuna consegna parziale) e solo a secchio non vuoto. Il carro sta sul bordo del cratere, vicino al negozio e al punto di partenza.

## Player Fantasy

Il momento in cui scatta: arrivi in cima stremato col secchio pieno, premi, e vedi la lava rovesciarsi nel carro e il conto salire. Ogni consegna è una piccola vittoria che ripaga la fatica.

## Detailed Design

### Core Rules

1. **Posizione.** Il carro sta sul bordo del cratere (Volcano World), a distanza `rim_to_shaft_m` a piedi dall'attacco della prima corda (Volcano World: il bordo con carro, negozio e punto di partenza è un'unica zona).
2. **Consegnare.** Vicino al carro (entro `interact_range` del Player Controller), `interact` chiama `deliver_all()` di Lava e Secchiello. È istantaneo per le regole del gioco; l'animazione (`deliver_anim_s`) non blocca il movimento.
3. **Solo secchio non vuoto.** Con `carried_units` = 0, `interact` al carro non fa nulla (nessun evento, solo un breve feedback di Audio/Visual).
4. **Sempre tutto.** Si consegna l'intero contenuto: nessuna consegna parziale, nessun mantenere lava nel secchio.
5. **Evento.** Dopo `deliver_all()` (o dopo `deliver_from_machine(units, value)` chiamata da Macchine all'arrivo della cassa della carrucola, con le stesse regole di registro) Consegna emette `delivery_completed(units, value)` una sola volta; Economia lo ascolta e accredita le monete.
6. **Registro.** `delivery_count`, `delivered_units_total`, `delivered_value_total` (solo lettura per gli altri sistemi; letti da HUD, Esito run e Salvataggio).
7. **Nessun limite.** Non c'è un tetto di consegne né un tempo di attesa.
8. **Priorità di `interact`.** Se carro e corda sono nel mirino, vince il più vicino al mirino (Player Controller regola 12).
9. **Dati.** `assets/data/delivery.json` (posseduto da questo sistema): `data_version` (int ≥1, 1), `deliver_anim_s` (float 0–3, 0,6).

### States and Transitions

Consegna non ha stati propri: ogni pressione di `interact` è un evento indipendente. Il registro cresce solo.

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile |
|---------|-----------|------|--------------|
| Lava e Secchiello | in → | `deliver_all()` → unità e valore, secchio azzerato | Lava e Secchiello |
| Economia | out → | `delivery_completed(units, value)` | Economia converte in monete |
| Player Controller | in → | `interact`, `interact_range` | Player Controller |
| Volcano World | in → | Posizione del carro sul bordo | Volcano World |
| HUD, Esito run, Salvataggio | out → | Registro delle consegne | Quei sistemi |
| Audio, Visual lava e feedback | out → | Evento di consegna (e di rifiuto) | Quei sistemi |

Economia, HUD e Salvataggio non hanno ancora un GDD: interfacce provvisorie.

## Formulas

Consegna non definisce numeri di gioco. Il registro è una somma: `delivered_units_total += units`, `delivered_value_total += value`, `delivery_count += 1`. **Example:** due consegne da 10 unità dello strato 1 (valore 10 e 10) e una da 10 unità dello strato 2 (valore 25): `delivery_count` 3, `delivered_units_total` 30, `delivered_value_total` 45.

## Edge Cases

- **If `interact` al carro con secchio vuoto**: nessun effetto, nessun evento.
- **If due pressioni di `interact` nello stesso passo fisico**: la seconda trova il secchio già vuoto e non fa nulla.
- **If il carro e una corda sono entrambi nel mirino**: vince il più vicino al mirino, a parità il più vicino al personaggio.
- **If l'ultima consegna porta `lava_remaining` a 0**: l'evento `delivery_completed` è emesso prima di `volcano_emptied` (Lava e Secchiello).
- **If si carica un salvataggio**: il registro è ripristinato; le consegne non si ripetono.
- **If `deliver_anim_s` è fuori da 0–3**: Game Data Config rifiuta il file (debug ferma l'avvio).
- **If il giocatore si allontana durante l'animazione**: la consegna è già avvenuta, l'animazione prosegue senza conseguenze.

## Dependencies

| Sistema | Tipo | Interfaccia |
|---------|------|-------------|
| **Depends on** Lava e Secchiello | Hard | `deliver_all()` |
| **Depends on** Player Controller | Hard | `interact` |
| **Depends on** Volcano World | Hard | Posizione del carro |
| **Depends on** Game Data Config | Hard | `delivery.json` |
| **Depended on by** Economia | Hard | `delivery_completed` |
| **Depended on by** HUD, Esito run, Salvataggio | Soft | Registro |
| **Depended on by** Audio, Visual lava e feedback | Soft | Evento |

## Tuning Knobs

| Chiave | Tipo | Intervallo | Predefinito | Effetto |
|--------|------|-----------|-------------|---------|
| `deliver_anim_s` | float (s) | 0–3 | 0,6 | Durata dell'animazione, senza effetti sulle regole |

## Acceptance Criteria

- **GIVEN** il secchio con 10 unità dello strato 1, **WHEN** il giocatore preme `interact` al carro, **THEN** `delivery_completed(10, 10)` è emesso una volta e il secchio è vuoto.
- **GIVEN** il secchio con 6 unità dello strato 1 e 4 dello strato 2, **WHEN** si consegna, **THEN** il valore è 16 e `delivered_units_total` è 10.
- **GIVEN** il secchio vuoto, **WHEN** si preme `interact` al carro, **THEN** non è emesso alcun evento e il registro non cambia.
- **GIVEN** due pressioni di `interact` nello stesso passo fisico con il secchio pieno, **WHEN** il passo è eseguito, **THEN** `delivery_count` aumenta di 1.
- **GIVEN** l'ultima lava consegnata, **WHEN** la consegna termina, **THEN** `delivery_completed` precede `volcano_emptied`.
- **GIVEN** le tre consegne dell'esempio, **WHEN** si legge il registro, **THEN** `delivery_count` 3, `delivered_units_total` 30 e `delivered_value_total` 45.
- **GIVEN** un file `delivery.json` con `deliver_anim_s` 5 in debug, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave.

## Open Questions

- **Animazione e feedback** della consegna (lava che si rovescia, suono, conto che sale): Visual lava e feedback e Audio.
- **Consegna in movimento o meno**: oggi basta premere `interact` vicino al carro; si può valutare un secondo di consegna tenuta se risulta troppo facile.
- **Macchine** (carrello automatico) che consegnano senza giocatore: Macchine (vertical slice).
- **Distanza carro-corda**: oggi vale `rim_to_shaft_m` (12 m); da verificare nel prototipo 3D.
