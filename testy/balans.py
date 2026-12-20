"""Each of 192 paths gets the same number of players. python testy/balans.py 2500"""
from pathlib import Path
from collections import defaultdict
import sys
import json
import numpy as np

def routes(data, i=0, names=(), path=()):
    field = data[i]
    if field['tryb'] == 'meta':
        yield names, path
    elif field['tryb'] == 'stop':
        for opt, link in zip(field['opcje'], field['dalej'], strict=True):
            assert opt['etykieta'] == link['wybór']
            yield from routes(data,link['pole'],names+(opt['etykieta'],),path+[(True,opt['efekt'])])
    else:
        yield from routes(data,field['dalej'][0]['pole'],names,path+[(field['tryb']=='mijanie',field['efekt'])])

def sim(path,n,rng,smart):
    badges=np.zeros((3,n),dtype=np.int16)
    cash=np.ones(n,dtype=np.int16)
    turns=np.zeros(n,dtype=np.int16)
    left=np.zeros(n,dtype=np.int16)
    purchases=np.zeros(n,dtype=np.int16)
    track=rng.integers(1,7,(len(path),n),dtype=np.int16)
    for k,(passed,action) in enumerate(path):
        landed=left==0
        mask=True if passed else landed
        if 'moneta' in action:
            cash=np.maximum(0,cash+action['moneta']*mask)
            take=np.flatnonzero(cash>=3)
            if take.size:
                cash[take]-=3
                purchases[take]+=1
                if smart:
                    which=np.argmin(badges[:,take]+rng.random((3,len(take))),axis=0)
                else:
                    which=rng.integers(3,size=len(take))
                badges[which,take]+=1
        elif 'los' in action:
            ids=np.flatnonzero(landed)
            badges[rng.integers(3,size=ids.size),ids]+=1
        else:
            for j,name in enumerate(('serce','puchar','gory')):
                if name in action: badges[j]+=action[name]*mask
        turns+=landed
        left=np.where(landed,track[k],left)-1
    sets=badges.min(axis=0)
    return np.column_stack((badges.sum(axis=0)+sets*2, turns, sets, purchases,cash))

if __name__=='__main__':
    data=json.loads((Path(__file__).resolve().parents[1]/'pola.json').read_text())
    paths=list(routes(data,path=[]))
    n=int(sys.argv[1]) if len(sys.argv)>1 else 2500
    rng=np.random.default_rng(42)
    groups=defaultdict(list)
    means=[]
    for labels,path in paths:
        games=sim(path,n,rng,'--random' not in sys.argv)
        means.append((round(games[:,0].mean(),2),labels))
        for label in ('TOTAL',)+labels:groups[label].append(games)
    print(len(paths)*n,'partii. Średnie wyniki, odchylenie, rzuty, komplety, zakupy, reszta')
    for label,game in groups.items():
        score,turns,sets,purchases,cash=np.concatenate(game).T
        print(label,*(round(a,2) for a in (score.mean(),score.std(),turns.mean(),sets.mean(),purchases.mean(),cash.mean())))
    print(min(means),max(means))
