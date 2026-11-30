import math, sys
DEPTH=[15,40,80,140]; RICH=[1,2.5,5.5,11]; POOLD=[6,8,10,12]; POOLS=[3000,6000,10000,5000]
CLIMB=1.8; WALK=3.5; RIM=12; OFF=6; SLOW=0.5
CAPS=[10,15,22,33,49,73,110]; FILL=[5,7,10,14,20]; WB=[0,.25,.5,.75,1.0]; CB=[0,.5,1,1.5,2,2.5,3.0]
PULSPD=[3,5,8]
import os
def cfg(price_mult=1.0, rope=(150,1200,6000), pulley=(1,), pul_base=(150,500,1500,4000), k=1.0, machine=True, tm=1.0):
    return dict(pm=price_mult, rope=rope, pulb=pul_base, k=k, machine=machine)
def price(base,n,pm): return round(base*pm*1.6**(n-1))
def rate(s,L,c):
    C=CAPS[s['b']];F=FILL[s['f']];wb=WB[s['w']];cb=CB[s['g']]
    wd=RIM+L*OFF+POOLD[L]
    fill=C/F
    d=DEPTH[L]; down=d/(CLIMB*(1+cb))+wd/(WALK*(1+wb))
    if c['machine'] and s['pul'][L]:
        spd=PULSPD[s['ps']]; haul=2*d/spd
        local=2*POOLD[L]/(WALK*(1+wb))
        cyc=max(fill+1.5+local, haul)
    else:
        m=1-SLOW; up=d/(CLIMB*(1+cb)*m)+wd/(WALK*(1+wb)*m)
        cyc=down+up+fill+0.6
    return C/cyc, cyc
def items(s,c):
    pm=c['pm']; out=[]
    if s['b']<6: out.append(('secchio',price(8,s['b']+1,pm)))
    if s['f']<4: out.append(('pala',price(15,s['f']+1,pm)))
    if s['w']<4: out.append(('scarpe',price(20,s['w']+1,pm)))
    if s['g']<6: out.append(('guanti',price(25,s['g']+1,pm)))
    for i in (1,2,3):
        if not s['rope'][i]: out.append((f'corda{i+1}',round(c['rope'][i-1]*pm)))
    if c['machine']:
        for L in range(4):
            if not s['pul'][L] and (L==0 or s['rope'][L]): out.append((f'carrucola{L+1}',round(c['pulb'][L]*pm)))
        if s['ps']<2: out.append(('verricello',price(300,s['ps']+1,pm)))
    return out
def apply(s,name):
    if name=='secchio': s['b']+=1
    elif name=='pala': s['f']+=1
    elif name=='scarpe': s['w']+=1
    elif name=='guanti': s['g']+=1
    elif name.startswith('corda'): s['rope'][int(name[5])-1]=True
    elif name.startswith('carrucola'): s['pul'][int(name[9])-1]=True
    elif name=='verricello': s['ps']+=1
def best(s,c,pools):
    bl=None;bv=-1
    for L in range(4):
        if s['rope'][L] and pools[L]>0:
            v=rate(s,L,c)[0]*RICH[L]
            if v>bv: bv=v;bl=L
    return bl,bv
def run(c,T=16200,verbose=True,hf=1.0):
    import copy
    s=dict(b=0,f=0,w=0,g=0,ps=0,rope=[True,False,False,False],pul=[False]*4)
    pools=list(POOLS); coins=0;t=0;log=[];spent=0;delivered=0;
    while t<T and sum(pools)>0:
        L,v0=best(s,c,pools)
        if L is None: break
        # choose purchase by marginal value rate / cost
        bi=None;br=0;cand=[]
        for name,pr in items(s,c):
            s2=copy.deepcopy(s);apply(s2,name);pl=[p if p>0 else 0 for p in pools]
            L2,v2=best(s2,c,pools)
            gain=v2-v0
            if name.startswith('corda'):
                L3=int(name[5])-1; gain=max(gain,0.5*rate(s2,L3,c)[0]*RICH[L3]) if pools[L3]>0 else 0
            r=gain/pr
            cand.append((r,name,pr))
        cand.sort(reverse=True)
        income=max(v0*c['k'],1e-9)
        for r,name,pr in cand:
            if r<=0: continue
            if coins>=pr: bi=(name,pr);break
            if (pr-coins)/income<150: bi=(name,pr);break
        if bi and coins>=bi[1]:
            name,pr=bi;coins-=pr;spent+=pr;apply(s,name)
            # shop trip: go up empty and back down
            L_,_=best(s,c,pools)
            d=DEPTH[L_];wd=RIM+L_*OFF+POOLD[L_]
            t+=d/(CLIMB*(1+CB[s['g']]))+wd/(WALK*(1+WB[s['w']]))
            log.append((round(t),name,pr)); continue
        r,cyc=rate(s,L,c); C=CAPS[s['b']]
        u=min(C,pools[L]); pools[L]-=u; delivered+=u
        t+=cyc*hf; coins+=round(u*RICH[L]*c['k'])
    ok=sum(pools)==0
    if verbose:
        for e in log: print(f"  t={e[0]:6d}s ({e[0]/180:5.1f} g) {e[1]:12s} {e[2]}")
    return ok,t,coins,spent,sum(pools),s
if __name__=='__main__':
    for label,c in [('SENZA macchine',dict(pm=1,rope=(150,1200,6000),pulb=(),k=1,machine=False)),
                    ('CON carrucola',dict(pm=1,rope=(150,1200,6000),pulb=(150,500,1500,4000),k=1,machine=True))]:
        print('==',label); ok,t,co,sp,rem,s=run(c)
        print(f'  svuotato={ok} tempo={t:.0f}s ({t/180:.1f} giorni) lava_rimasta={rem} monete_spese={sp} monete_avanzo={co}')
