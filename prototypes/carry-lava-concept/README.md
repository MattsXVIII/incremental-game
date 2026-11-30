<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: il giocatore che fa tutto a mano (secchiello, discesa, consegna) sotto scadenza sente la crescita da zero ed e' attivo senza ansia? -->
<!-- Date: 2026-11-30 -->

# Carry Lava Prototype

**Hypothesis:** se il giocatore porta il secchiello di persona, scende nel vulcano per lava piu' ricca, consegna e compra strumenti con 90 giorni di scadenza (15 minuti reali), sente la crescita da zero ed e' attivo e coinvolto senza ansia. Vero se compra almeno 4 tipi di strumento, arriva alla fine con tensione ma senza stress e vuole riprovare.

**How to run:** Godot 4.7.2, Project Manager > Import > `project.godot` in questa cartella, F5. Frecce o WASD per muoverti e scendere nel pozzo (a destra), SPAZIO tenuto a uno strato di lava per riempire il secchio, torna al carro (a sinistra) per consegnare; ai tasti 1-5 compri al carro.

**Status:** concluded (2026-11-30) as a 2D concept test. Numeri mai bilanciati (costanti in cima a `main.gd`).

**Findings:** PROCEED sul loop attivo (il giocatore fa tutto: porta il secchiello, scende nel vulcano per lava piu' ricca, consegna, compra strumenti; le macchine solo facilitano). Feedback dell'utente: "deve essere una cosa cosi", ma in 3D. Il codice 2D non migra: la produzione si riscrive in 3D. Bilanciamento e durata della run (4-5 ore) ancora da provare.
