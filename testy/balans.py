"""Estimate outcomes by route for the board. python testy/balans.py [games_per_path]"""
from pathlib import Path
import numpy as np
from collections import defaultdict
import json, sys

def enumerate_routes(nodes, idx=0, label=(), seq=()):
    node=nodes[idx]
    if node['tryb']=='meta':
        yield label, seq
    elif node['tryb']=='stop':
        for opt, item in zip(node['opcje'], node['dalej'], strict=True):
            assert opt['etykieta']==item['wybór']
            yield from enumerate_routes(nodes,item['pole'],label+(opt['etykieta'],),seq+((idx,opt['efekt']),))
    else:
        assert len(node['dalej'])==1
        yield from enumerate_routes(nodes,node['dalej'][0]['pole'],label,seq+((idx,None),))

def simulate(nodes, path, n, rng):
    cash=np.full(n,20,np.int32)
    salary=np.zeros(n,np.int16)
    stars=np.zeros(n,np.int16)
    shield=np.zeros(n,bool)
    neg=np.zeros(n,bool)
    turns=np.zeros(n,np.int16)
    pending=np.zeros(n,np.int8)
    dice=rng.integers(1,7,(len(path),n),dtype=np.int8)
    def apply(effect,mask, protect=False):
        if 'wyplata' in effect:
            cash[mask]+=salary[mask]
        if 'kasa' in effect or 'los' in effect:
            diff=effect.get('kasa',0)
            if 'los' in effect: diff=diff+rng.choice(effect['los'],size=n)
            if protect:
                hit=mask & (diff<0) & shield
                diff=np.where(hit,0,diff)
                shield[hit]=False
            cash[:]+=diff*mask
            neg[:]|=(cash<0)
        if 'pensja' in effect: salary[mask]+=effect['pensja']
        if 'gwiazdki' in effect: stars[mask]+=effect['gwiazdki']
        if 'oslona' in effect: shield[mask]=True
    for j,(idx,choice) in enumerate(path):
        node=nodes[idx]
        mask=pending==0
        if choice is not None: apply(choice,np.ones(n,bool))
        elif node['tryb']=='mijanie': apply(node['efekt'],np.ones(n,bool))
        elif node['tryb']=='postoj':
            if node['opcje']:
                selected=rng.integers(0,len(node['opcje']),size=n,dtype=np.int8)
                for k,op in enumerate(node['opcje']):apply(op['efekt'],mask & (selected==k))
            else: apply(node['efekt'],mask,True)
        turns+=mask
        pending[:]=np.where(mask,dice[j],pending)-1
    return np.column_stack((cash+stars*5,turns,neg))
if __name__=='__main__':
    data=json.loads((Path(__file__).resolve().parents[1]/'pola.json').read_text())
    routes=list(enumerate_routes(data))
    n=int(sys.argv[1]) if len(sys.argv)>1 else 2500
    print(len(routes),'routes,',len(routes)*n,'games;',min(len(p) for _,p in routes),max(len(p) for _,p in routes),'steps')
    rng=np.random.default_rng(515)
    groups=defaultdict(list)
    avg=[]
    for labels,path in routes:
        games=simulate(data,path,n,rng)
        avg.append((round(games[:,0].mean(),2),labels))
        for label in ('TOTAL',)+labels:groups[label].append(games)
    # Empirical win share against 1 or 3 opponents sampled from all routes.
    # Split ties evenly as a statistical measure (the board itself permits a draw).
    totals=np.concatenate(groups['TOTAL'])[:,0]
    keys,counts=np.unique(totals,return_counts=True)
    lo=(np.cumsum(counts)-counts)/len(totals)
    hi=np.cumsum(counts)/len(totals)
    shares=[(hi**k-lo**k)/(k*(hi-lo)) for k in (2,4)]
    print('Route | mean | std | p10 | p90 | turns | negative cash % | win share 2P% | 4P%')
    for label,results in groups.items():
        scores,turns,neg=np.concatenate(results).T
        ids=np.searchsorted(keys,scores)
        wins=[prob[ids].mean()*100 for prob in shares]
        print(label,*(round(v,2) for v in (scores.mean(),scores.std(),*np.percentile(scores,[10,90]),turns.mean(),neg.mean()*100,*wins)))
        if label=='TOTAL':print('turns p10 p50 p90',np.percentile(turns,[10,50,90]))
    print('lowest',min(avg),'highest',max(avg))
