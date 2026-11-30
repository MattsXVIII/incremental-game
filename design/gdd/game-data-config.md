# Game Data Config

> **Status**: Designed (in attesa di `/design-review`)
> **Author**: Teo + Claude
> **Last Updated**: 2026-11-30
> **Last Verified**: 2026-11-30
> **Implements Pillar**: Parti dal poco, Pressione leggibile (il bilanciamento si fa cambiando numeri, non codice)
> **Creative Director Review (CD-GDD-ALIGN)**: skipped — Lean mode

## Summary

Game Data Config è il punto unico da cui il gioco legge tutti i suoi numeri (strati del vulcano, costi degli strumenti, velocità, durata della run) da file JSON esterni. Il giocatore non lo vede, ma gli permette di avere un bilanciamento stabile su una run da 4-5 ore, e a chi sviluppa di cambiare un valore senza toccare il codice. Esiste perché gli standard del progetto vietano di scrivere i valori di gioco nel codice.

> **Quick reference** — Layer: `Foundation` · Priority: `MVP` · Key deps: `None`

## Overview

Game Data Config è un livello di dati interno: all'avvio carica tutti i file `.json` della cartella `assets/data/`, li valida contro lo schema documentato dal sistema che li possiede e li espone agli altri sistemi in sola lettura. Non contiene mai valori propri: ogni file appartiene a un sistema (per esempio `run_clock.json` al Run Clock, `volcano_layers.json` al Volcano World, `shop_tools.json` a Strumenti e Negozio, `player_stats.json` al Player Controller) e il suo schema è documentato nel GDD di quel sistema. Game Data Config possiede solo le regole comuni: dove stanno i file, come si chiamano, come si validano, cosa succede se sono sbagliati e come si ricaricano durante lo sviluppo. Il giocatore lo sente solo in modo indiretto: un gioco stabile e un bilanciamento che cresce senza bug. Le scelte di implementazione (autoload o classe statica, tipizzazione dei record) diventano un ADR (`/architecture-decision`), non stanno qui.

## Detailed Design

### Core Rules

1. **Posizione e nomi.** Tutti i dati di gioco stanno in `assets/data/` come file JSON con nome `[sistema]_[nome].json`, minuscolo con underscore. Nessun valore di gioco è scritto nel codice, tranne le costanti tecniche che non servono al bilanciamento (per esempio una dimensione di buffer).
2. **Chiavi.** Le chiavi dentro i file sono in `snake_case`.
3. **Busta comune.** Ogni file ha al livello superiore una chiave intera `data_version` (parte da 1 e aumenta a ogni cambio incompatibile di schema) e il suo contenuto. Una tabella è una lista di record e ogni record ha un `id` testuale unico, in `snake_case`.
4. **Proprietà dello schema.** Il sistema che possiede un file ne documenta nel proprio GDD le chiavi, i tipi, gli intervalli minimo e massimo e i valori predefiniti. Game Data Config applica quello schema; non lo inventa. Lo schema può dichiarare anche **vincoli tra chiavi dello stesso file** (per esempio `jump_cost ≤ stamina_max`): un vincolo violato è trattato come un valore fuori intervallo (regole 7 e 8).
5. **Caricamento all'avvio.** All'avvio legge tutti i file della cartella, controlla la validità del JSON, la busta e lo schema, e solo dopo il caricamento completo senza errori il gioco può iniziare.
6. **Sola lettura.** I dati sono immutabili a runtime. Gli altri sistemi li leggono tramite il punto di accesso (valore per chiave, tabella intera, record per `id`) e non li modificano mai. I valori che cambiano durante la run (monete, lava rimasta) vivono negli stati dei sistemi, non nei file.
7. **Errori in debug.** Nelle build di debug, un file mancante, un JSON non valido, una chiave obbligatoria assente, un valore fuori intervallo, un `id` duplicato o un riferimento a un `id` inesistente ferma l'avvio con un messaggio che indica file, chiave e problema.
8. **Errori in release.** Nelle build di release gli stessi errori non bloccano il gioco: il valore errato è sostituito dal valore predefinito dello schema (quando esiste), l'errore è scritto nel log, e se un file obbligatorio manca del tutto il gioco mostra un messaggio d'errore e si chiude in modo pulito.
9. **Ricarica a caldo (solo debug).** Nelle build di debug un tasto dedicato (F9) rilegge tutti i file senza riavviare. Se la nuova lettura contiene errori, vengono mostrati e restano in uso i dati validi precedenti. Serve a bilanciare la run mentre si gioca.
10. **Chiavi sconosciute.** Una chiave non prevista dallo schema non è un errore: viene segnalata con un avviso nel log (probabile refuso) e ignorata.

### States and Transitions

| Stato | Descrizione | Transizioni |
|-------|-------------|-------------|
| Non caricato | Prima dell'avvio, nessun dato disponibile | → Caricamento all'avvio |
| Caricamento | Lettura e validazione di tutti i file | → Pronto (nessun errore); → Errore (debug) o Pronto con valori predefiniti (release) |
| Pronto | Dati disponibili in sola lettura | → Ricarica (solo debug, tasto F9) |
| Ricarica | Rilettura e validazione | → Pronto (con i nuovi dati se validi, altrimenti con i dati precedenti e gli errori mostrati) |
| Errore | Avvio fermato con messaggio | Stato finale in debug; in release solo per file obbligatorio assente |

### Interactions with Other Systems

| Sistema | Direzione | Dato | Responsabile dell'interfaccia |
|---------|-----------|------|-------------------------------|
| Volcano World, Lava e Secchiello, Economia, Player Controller, Run Clock, Strumenti e Negozio e ogni sistema con numeri | Game Data Config → sistema | Valore per chiave, tabella, record per `id` | Game Data Config espone la lettura; ogni sistema possiede il proprio file e il proprio schema |
| Salvataggio e ripresa run | Game Data Config → Salvataggio | `data_version` di ogni file, per riconoscere un salvataggio fatto con dati diversi | Salvataggio decide cosa fare in caso di differenza (vedi Open Questions) |

I sistemi sopra non hanno ancora un GDD: le interfacce sono provvisorie e vanno confermate quando quei GDD verranno scritti.

## Edge Cases

- **If un file atteso manca**: in debug l'avvio si ferma indicando il file; in release il gioco mostra un errore e si chiude in modo pulito, perché senza quel file non ci sono valori predefiniti affidabili.
- **If un file contiene JSON non valido**: stesso trattamento del file mancante, con la riga dell'errore nel messaggio quando disponibile.
- **If `data_version` manca o non è un intero positivo**: il file è considerato non valido.
- **If `data_version` è maggiore di quella supportata dal codice**: in debug avvio fermato (dati più nuovi del gioco); in release si usano i valori predefiniti e si scrive un errore.
- **If una chiave obbligatoria manca**: in debug avvio fermato; in release si usa il valore predefinito dello schema, se esiste, altrimenti il file è trattato come non valido.
- **If un valore numerico è fuori intervallo, `NaN` o infinito**: in debug avvio fermato; in release si usa il valore predefinito e si scrive un errore.
- **If due record hanno lo stesso `id`**: in debug avvio fermato; in release resta il primo record e gli altri sono scartati con un errore.
- **If un record fa riferimento a un `id` inesistente in un altro file** (per esempio uno strumento che richiede uno strato che non c'è): errore di riferimento, trattato come un valore fuori intervallo.
- **If una ricarica a caldo trova errori**: i dati precedenti restano in uso e gli errori sono mostrati a schermo; il gioco non si ferma.
- **If una ricarica a caldo cambia un valore mentre la run è in corso**: il nuovo valore vale dalla lettura successiva; ciò che il giocatore ha già guadagnato non viene ricalcolato. Questo è un comportamento solo di sviluppo.
- **If un valore è molto grande** (per esempio costi di fine run): deve restare esatto in un numero a 64 bit in virgola mobile; valori sopra 1e15 sono fuori intervallo per gli schemi di questo gioco.
- **If una chiave non è prevista dallo schema**: avviso nel log e valore ignorato (regola 10).

## Dependencies

| Sistema | Tipo | Interfaccia |
|---------|------|-------------|
| Nessuna dipendenza in ingresso | — | Game Data Config è nel Foundation Layer |
| **Depended on by** Volcano World | Hard | Legge `volcano_layers.json` |
| **Depended on by** Economia | Hard | Legge valori e costi |
| **Depended on by** Lava e Secchiello | Hard | Legge capacità e velocità di riempimento |
| **Depended on by** Player Controller, Run Clock, Strumenti e Negozio, Macchine | Hard | Leggono i propri file |

Nota sulla coerenza: gli altri GDD non esistono ancora; quando verranno scritti devono elencare Game Data Config tra le loro dipendenze (relazione bidirezionale).

## Cross-References

| Questo documento fa riferimento a | Documento | Valore o regola citata | Natura |
|-----------------------------------|-----------|------------------------|--------|
| Standard dei dati | `.claude/rules/data-files.md` | JSON in `assets/data/`, nomi `[sistema]_[nome].json`, chiavi `snake_case`, schema documentato | Regola ereditata |
| Standard del progetto | `.claude/docs/coding-standards.md` | Valori di gioco guidati dai dati, mai nel codice | Regola ereditata |
| Systems index | `design/gdd/systems-index.md` | Sistema 1, Foundation, MVP | Posizione nell'ordine di design |

## Acceptance Criteria

Questo sistema non definisce regole numeriche (nessuna formula): i criteri vengono dalle regole di Detailed Design.

- **GIVEN** una cartella `assets/data/` con tutti i file validi, **WHEN** il gioco si avvia, **THEN** il caricamento si completa senza errori e ogni valore è leggibile dal punto di accesso.
- **GIVEN** un file che chiama `GameData` per un valore, **WHEN** un sistema prova a modificarlo a runtime, **THEN** il dato letto resta invariato (sola lettura).
- **GIVEN** una build di debug e un file con JSON non valido, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con un messaggio che nomina il file.
- **GIVEN** una build di debug e un valore fuori intervallo, **WHEN** il gioco si avvia, **THEN** l'avvio si ferma con file e chiave nel messaggio.
- **GIVEN** una build di release e un valore fuori intervallo con valore predefinito, **WHEN** il gioco si avvia, **THEN** il gioco parte con il valore predefinito e l'errore è nel log.
- **GIVEN** una build di release e un file obbligatorio mancante, **WHEN** il gioco si avvia, **THEN** compare un messaggio d'errore e il gioco si chiude in modo pulito.
- **GIVEN** due record con lo stesso `id`, **WHEN** i dati vengono caricati, **THEN** in debug l'avvio si ferma e in release resta il primo record con un errore nel log.
- **GIVEN** un record che cita un `id` inesistente, **WHEN** i dati vengono caricati, **THEN** viene segnalato come errore di riferimento con file e `id`.
- **GIVEN** una build di debug in esecuzione, **WHEN** si cambia un valore valido in un file e si preme F9, **THEN** il nuovo valore è in uso senza riavviare.
- **GIVEN** una build di debug in esecuzione, **WHEN** si introduce un errore in un file e si preme F9, **THEN** gli errori sono mostrati e i dati precedenti restano in uso.
- **GIVEN** uno schema con vincolo tra chiavi (per esempio `jump_cost ≤ stamina_max`) e valori che lo violano, **WHEN** i dati vengono caricati, **THEN** in debug l'avvio si ferma con file e chiavi nel messaggio e in release si usano i valori predefiniti con errore nel log.
- **GIVEN** una chiave non prevista da uno schema, **WHEN** i dati vengono caricati, **THEN** il log contiene un avviso e la chiave è ignorata.

## Open Questions

- **Salvataggio e dati cambiati.** Se un salvataggio è stato fatto con una `data_version` diversa da quella attuale (per esempio dopo una modifica di bilanciamento), cosa fa il gioco? Responsabile: GDD Salvataggio e ripresa run. Da risolvere prima di quel GDD.
- **Dati e statistiche della run.** I valori ricaricati a caldo devono comparire nelle statistiche di una run? Probabilmente no, solo in sviluppo. Responsabile: GDD Esito run e riavvio.
- **Modding o dati esterni al gioco.** Non previsti. Rivalutare solo se emerge la richiesta (Full Vision).
- **Come si scrive in codice** (autoload o classe, record tipizzati): diventa un ADR (`/architecture-decision`).
