#!/usr/bin/env python3
"""Simulazione di bilanciamento di Magma Descent (economia + macchine).

Allineata ai GDD: strumenti-e-negozio, macchine, economia, volcano-world,
player-controller, discesa-e-traversata. Ogni numero sotto ha il suo GDD
accanto; se cambi un GDD, cambia qui e rilancia (il controllo iniziale
fallisce se i prezzi non coincidono piu' con le tabelle del GDD).

Riproducibile: nessun caso, nessun hash, stesso input -> stesso output.
Uso:  python3 tools/balance/simulazione-economia-macchine.py [--ordine]

Cosa simula: un giocatore che segue un ORDINE DI ACQUISTO (trovato con una
ricerca locale deterministica per hf=1) e lavora sempre lo strato che rende
di piu'. hf = quanto il giocatore e' piu' lento del giocatore ideale
(tutti i tempi delle sue azioni x hf; la cassa non rallenta).
Non modella (prudente: il gioco reale sara' un po' piu' veloce): scatto,
salto, borraccia, tempi morti del giocatore, pause nel negozio (tempo fermo).
"""
import math
import sys

# ---- Volcano World (design/gdd/volcano-world.md) -----------------------------
# Lo strato 1 sta in cima al cratere (decisione di Teo): profondita' 0, nessuna
# corda. Le profondita' degli strati 2-4 restano 40/80/140.  [da propagare a VW]
DEPTH = [0, 40, 80, 140]                 # depth_m
RICH = [1.0, 2.5, 5.5, 11.0]             # lava_richness
POOL_D = [6, 8, 10, 12]                  # pool_distance_m
UNITS = [3000, 6000, 10000, 5000]        # lava_points x pool_units per strato
RIM, OFFSET = 12, 6                      # rim_to_shaft_m, rope_offset_m
# walk_distance: strato 1 invariato (12 + 6 = 18 m dal carro); strato L>=2:
# rim + (L-2) cornici intermedie x offset + pool_distance
WALK_D = [RIM + POOL_D[0]] + [RIM + (L - 2) * OFFSET + POOL_D[L - 1] for L in (2, 3, 4)]
RUN_S = 16200                            # 90 giorni x 180 s (Run Clock)
DAY_S = 180

# ---- Player Controller (design/gdd/player-controller.md) ----------------------
CLIMB, WALK, LOAD_SLOW = 1.8, 3.5, 0.5   # climb_speed, walk_speed, load_slow_factor

# ---- Economia (design/gdd/economia.md) ----------------------------------------
CPV, GROWTH = 0.5, 1.6                   # coin_per_value, price_growth_default
DELIVER_S = 0.0                          # consegna istantanea (cross-review C11)

# ---- Macchine (design/gdd/macchine.md) ----------------------------------------
POUR_S = 2.5                             # pour_time_s
CRATE_UNITS = 150                        # crate_capacity_units: la cassa parte quando non ci sta un altro secchio pieno
HAUL = [1.5, 2.5, 4.0]                   # haul_speed_levels (livello verricello 0/1/2)

# ---- Strumenti e Negozio (design/gdd/strumenti-e-negozio.md) ------------------
def rnd(x):                              # round() del GDD: mezzo verso l'alto
    return int(math.floor(x + 0.5))

def geo(base, n, g=GROWTH):
    return rnd(base * g ** (n - 1))

# valore ASSOLUTO dopo il livello n (indice 0 = livello 0, cioe' di partenza)
CAPS = [10, 15, 22, 33, 49]              # bucket_capacity
FILL = [5, 6, 7, 8, 10]                  # fill_rate (unita'/s)
WALKB = [0, .25, .5, .75, 1.0]           # walk_bonus
CLIMBB = [0, .5, 1, 1.5, 2, 2.5, 3.0]    # climb_bonus
# (id, base_price, livelli, growth); corde/carrucole: prezzi fissi
TOOLS = {'bucket': (12, 4), 'shovel': (22, 4), 'boots': (30, 4), 'gloves': (38, 6),
         'flask': (25, 4), 'winch': (450, 2)}
FIXED = {'jump': [135], 'sprint': [90],
         'rope_2': [225], 'rope_3': [1800], 'rope_4': [9000],
         'pulley_2': [750], 'pulley_3': [2250], 'pulley_4': [6000]}
REQUIRES = {'rope_3': 'rope_2', 'rope_4': 'rope_3', 'pulley_2': 'rope_2',
            'pulley_3': 'rope_3', 'pulley_4': 'rope_4', 'winch': 'pulley_2'}
PRICES = {k: [geo(b, n) for n in range(1, lv + 1)] for k, (b, lv) in TOOLS.items()}
PRICES.update(FIXED)
EFFECTFUL = ['bucket', 'shovel', 'boots', 'gloves', 'rope_2', 'rope_3', 'rope_4',
             'pulley_2', 'pulley_3', 'pulley_4', 'winch']   # il resto: solo spesa

def selftest():
    """Numeri che il GDD cita: se falliscono, GDD e script non sono allineati."""
    assert PRICES['bucket'] == [12, 19, 31, 49], PRICES['bucket']
    assert PRICES['shovel'] == [22, 35, 56, 90], PRICES['shovel']
    assert PRICES['boots'] == [30, 48, 77, 123], PRICES['boots']
    assert PRICES['gloves'] == [38, 61, 97, 156, 249, 398], PRICES['gloves']
    assert PRICES['flask'] == [25, 40, 64, 102], PRICES['flask']
    assert PRICES['winch'] == [450, 720], PRICES['winch']
    assert WALK_D == [18, 20, 28, 36], WALK_D
    n = sum(len(v) for v in PRICES.values())
    assert n == 32, n                                  # acquisti del catalogo
    assert rnd(2.5) == 3 and rnd(0.5) == 1             # mezzo verso l'alto
selftest()

# ---- modello ------------------------------------------------------------------
class S:
    """Stato dei livelli comprati."""
    def __init__(self):
        self.n = {k: 0 for k in PRICES}
    def has(self, k): return self.n.get(k, 0) > 0
    def lv(self, k): return self.n.get(k, 0)

def avail(s, L):                          # strato raggiungibile?
    return L == 0 or s.has(f'rope_{L + 1}')

def legs(s, L, load):
    """(tempo di salita/discesa, tempo di camminata) verso/da lo strato L, a un carico 0..1."""
    lm = 1 - LOAD_SLOW * load
    climb = DEPTH[L] / (CLIMB * (1 + CLIMBB[s.lv('gloves')]) * lm)
    walk = WALK_D[L] / (WALK * (1 + WALKB[s.lv('boots')]) * lm)
    return climb + walk

def haul_rt(s, L):
    return 2 * DEPTH[L] / HAUL[s.lv('winch')]

def has_machine(s, L):
    return L > 0 and s.has(f'pulley_{L + 1}')

def local_walk(s, L, load):               # dalla pozza all'attacco della corda e ritorno
    wb = 1 + WALKB[s.lv('boots')]
    return POOL_D[L] / (WALK * wb * (1 - LOAD_SLOW * load)) + POOL_D[L] / (WALK * wb)

def cycle(s, L, u, C, hf):
    """Secondi per portare u unita' (u <= capacita' C) dallo strato L."""
    fill = u / FILL[s.lv('shovel')]
    if has_machine(s, L):
        return max(hf * (fill + POUR_S + local_walk(s, L, u / C)), haul_rt(s, L) / max(1, CRATE_UNITS // C))
    return hf * (legs(s, L, 0) + fill + legs(s, L, u / C) + DELIVER_S)

def vrate(s, L, C, hf):                   # monete al secondo
    return C / cycle(s, L, C, C, hf) * RICH[L] * CPV

def urate(s, L, C, hf):                   # unita' al secondo
    return C / cycle(s, L, C, C, hf)

def run(order, hf=1.0, machines=True, log=None, stay=0.85, stats=None):
    """Una run. order = lista di id di acquisto (n-esima occorrenza = livello n)."""
    s = S(); pools = list(UNITS); coins = 0; t = 0.0; pend = []     # pend = (tempo, monete)
    queue = [k for k in order if machines or not (k.startswith('pulley') or k == 'winch')]
    last = 0.0; at = None; cf = {}; load = {}                                            # at = strato dove aspetta
    def settle():
        nonlocal coins
        while pend and pend[0][0] <= t:
            coins += pend.pop(0)[1]
    def send(L):                         # manda la cassa con quello che ha (interact al partire)
        ld = load.get(L, [0, 0])
        if ld[0] > 0:
            nonlocal last
            arrive = t + DEPTH[L] / HAUL[s.lv('winch')]
            pend.append((arrive, ld[1])); pend.sort(); last = max(last, arrive)
            cf[L] = t + haul_rt(s, L); load[L] = [0, 0]
    def price_next():
        k = queue[0]; return k, PRICES[k][s.lv(k)]
    for _ in range(200000):
        settle()
        # --- acquisto: solo se il prossimo oggetto e' pagabile; il negozio e' al bordo
        while queue and coins >= price_next()[1] and REQUIRES.get(queue[0]) in (None,) + tuple(
                k for k in s.n if s.has(k)):
            k, p = price_next()
            if at is not None:               # in cima per comprare: salita a vuoto (+ ritorno)
                send(at)
                t += hf * legs(s, at, 0) * 2 ; at = None
                settle()
                if not (queue and coins >= price_next()[1]): break
                k, p = price_next()
            coins -= p; s.n[k] += 1; queue.pop(0)
            if log is not None: log.append((t, k, s.lv(k), p))
        if sum(pools) == 0: break
        # --- scelta dello strato: valore (fase 1) o unita' (fase 2, nessun acquisto utile)
        f = vrate if queue else urate
        cands = [L for L in range(4) if avail(s, L) and pools[L] > 0]
        if not cands:                        # bloccato: nessuna lava raggiungibile
            if pend: t = pend[0][0]; continue
            return math.inf, s, coins, log
        best = max(cands, key=lambda L: f(s, L, CAPS[s.lv('bucket')], hf))
        L = best
        if at in cands and has_machine(s, at):
            if f(s, at, CAPS[s.lv('bucket')], hf) >= stay * f(s, best, CAPS[s.lv('bucket')], hf):
                L = at
        C = CAPS[s.lv('bucket')]; u = min(C, pools[L]); pools[L] -= u; t0 = t
        if has_machine(s, L):
            if at != L:                      # raggiunge lo strato (da bordo o da altro strato)
                if at is not None: send(at); t += hf * legs(s, at, 0)
                t += hf * legs(s, L, 0); at = L
            t += hf * u / FILL[s.lv('shovel')]                      # riempie
            t += hf * POOL_D[L] / (WALK * (1 + WALKB[s.lv('boots')]) * (1 - LOAD_SLOW * u / C))
            if cf.get(L, 0) > t:                                    # cassa in viaggio: aspetta
                if stats is not None: stats['attesa'] += cf[L] - t
                t = cf[L]
            t += hf * POUR_S                                        # versa
            ld = load.get(L, [0, 0]); ld[0] += u; ld[1] += round(u * RICH[L] * CPV); load[L] = ld
            if ld[0] + C > max(CRATE_UNITS, C) or pools[L] == 0:          # piena (o ultimo secchio): parte
                arrive = t + DEPTH[L] / HAUL[s.lv('winch')]
                pend.append((arrive, ld[1])); pend.sort(); last = max(last, arrive)
                cf[L] = t + haul_rt(s, L); load[L] = [0, 0]
            t += hf * POOL_D[L] / (WALK * (1 + WALKB[s.lv('boots')]))   # torna alla pozza
            if stats is not None: stats[L] += t - t0
        else:
            if at is not None: send(at); t += hf * legs(s, at, 0); at = None   # torna al bordo
            t += cycle(s, L, u, C, hf)
            coins += round(u * RICH[L] * CPV); last = max(last, t)
            if stats is not None: stats[L] += t - t0
    settle()
    return max(t, last), s, coins + sum(c for _, c in pend), log

# ---- ordine di acquisto: ricerca locale deterministica ---------------------------
def valid(order):
    seen = set()
    for k in order:
        r = REQUIRES.get(k)
        if r and r not in seen: return False
        seen.add(k)
    return True

def base_order():
    items = [(PRICES[k][n], k) for k in EFFECTFUL for n in range(len(PRICES[k]))]
    items.sort(key=lambda x: (x[0], x[1]))
    order = []
    pending = items[:]
    while pending:                           # dal piu' economico, rispettando i requisiti
        for i, (_, k) in enumerate(pending):
            if valid(order + [k]) or REQUIRES.get(k) in order:
                order.append(k); pending.pop(i); break
        else:
            raise RuntimeError('requisiti circolari')
    return order

def optimize(machines=True, hf=1.0):
    order = base_order(); best = run(order, hf, machines)[0]
    improved = True
    while improved:
        improved = False
        for i in range(len(order)):
            for j in range(len(order)):
                if i == j: continue
                cand = order[:]; cand.insert(j, cand.pop(i))
                if not valid(cand): continue
                # una stessa famiglia deve restare in ordine di livello: scambi identici sono equivalenti
                if cand == order: continue
                t = run(cand, hf, machines)[0]
                if t < best - 1e-9:
                    best, order, improved = t, cand, True
    return order, best

def report(hf_list=(1.0, 1.3, 1.6), show_order=False):
    out = {}
    for machines in (True, False):
        order, tbest = optimize(machines)
        row = []
        for hf in hf_list:
            lg = []
            st = {'attesa': 0.0, 0: 0.0, 1: 0.0, 2: 0.0, 3: 0.0}
            T, s, left, lg = run(order, hf, machines, lg, stats=st)
            row.append((hf, T, left, st['attesa'] / T if T else 0))
        out[machines] = (order, row)
    total = sum(sum(v) for v in PRICES.values())
    print(f'Lava: {sum(UNITS)} unita\' = {sum(u * r for u, r in zip(UNITS, RICH)) * CPV:.0f} monete '
          f'| catalogo: {sum(len(v) for v in PRICES.values())} acquisti, {total} monete')
    for machines, label in ((True, 'CON macchine'), (False, 'SENZA macchine')):
        order, row = out[machines]
        print(f'\n== {label}')
        for hf, T, left, wait in row:
            g = T / DAY_S
            print(f'  hf {hf:.1f}: ' + ('NON FINISCE' if math.isinf(T) else
                  f'lava finita al giorno {g:5.1f}/90 ' + ('(entro la scadenza)' if T <= RUN_S else '(OLTRE la scadenza)')) +
                  ('' if math.isinf(T) else f', monete in avanzo {left}' + (f', attesa cassa {wait:.0%} del tempo' if machines else '')))
        if show_order or machines:
            lg = []; run(order, 1.0, machines, lg)[0]
            print('  Acquisti del giocatore ideale (hf 1,0):')
            for tt, k, lv, p in lg:
                print(f'    giorno {tt / DAY_S:5.1f}  {k} liv.{lv}  {p}')
    return out

if __name__ == '__main__':
    report(show_order='--ordine' in sys.argv)
