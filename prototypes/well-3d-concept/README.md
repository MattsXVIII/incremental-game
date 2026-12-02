# Prototipo 3D del pozzo (PROTOTYPE - NOT FOR PRODUCTION)

**Stato:** in corso. Scritto senza poterlo eseguire (nel cloud non c'è Godot): al primo avvio potrebbero uscire errori, mandali a Claude e si correggono.

## Ipotesi da testare
1. Scendere con la corda, riempire tenendo premuto e risalire col secchio pieno è un ciclo piacevole in prima persona.
2. Il viaggio di risalita dal fondo (circa 1 giorno di gioco = 180 s a velocità normale; ora con corda 3 m/s, ~95 s dal fondo) pesa il giusto, né noioso né troppo breve.

## Come provarlo (Godot 4.7.2)
1. Aggiorna il branch di Git sul tuo computer (pull).
2. Apri Godot → **Import** → scegli `prototypes/well-3d-concept/project.godot` → **Import & Edit**.
3. Premi **F5**. Clicca nella finestra per catturare il mouse.

Primo strato: 3 pozze sul bordo accanto al carro (non si scende). Si scende solo per gli strati dopo (40, 80, 140 m).

## Comandi
WASD muovi · mouse guarda · **click sinistro tenuto** riempie il secchio vicino a una pozza arancione · **E** afferra la corda (palline gialle) o consegna al carro (cassa marrone) · sulla corda **W** sali, **S** scendi · **1/2/3** acceleratore ×1/×3/×10 · **U** sblocca salto (Spazio) e scatto (Shift) · **Esc** libera il mouse.

## Cosa guardare
- Il gesto di riempimento è soddisfacente o lento? (secchio da 10 a 5/s = 2 s)
- Il peso del secchio si sente? (rallenta fino a metà)
- A ×1, quanto dura la risalita dal fondo? L'HUD scrive tempi di ciclo e di risalita dopo ogni consegna.
- Il carro a 12 m dalla corda è troppo vicino/lontano? La corda gratis (senza stamina) rende la salita troppo facile?

I numeri sono in `data/prototype.json` (presi dai GDD): cambiali e rilancia.

## Risultati
(da compilare dopo la prova)
