"""Compare Lean to independent outpoint and priority calculations."""
import argparse
import itertools
import os
from pathlib import Path
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parent
EVENTS=[
    ('authorize',0,1,2), ('authorize',0,2,8),
    ('reserve',0,10,1,2), ('reserve',0,11,2,8),
    ('confirm',0,10), ('confirm',0,11),
    ('authorize',1,2,10), ('reserve',1,12,2,8), ('confirm',1,12)
]

LEAN="""
import Renewal
import Priority
open Bitaid.Renewal Bitaid.Priority

def events : List Event := [EVENTS]
def tracePool (s : Pool) : Nat → IO Unit
  | 0 => do
    let (k,x) := s.pend.getD (0,0)
    IO.println s!"{s.generation} {s.value} {s.paid} {k} {x} {ready s 1} {ready s 2}"
  | n+1 => do
    for e in events do tracePool (step s e) n

def traceRows (xs : List (Row × Bool)) : Nat → IO Unit
  | 0 => IO.println s!"{run true true xs} {run false true xs}"
  | n+1 => do
    for amount in [:4] do
      for own in [0,2] do
        for common in [0,2] do
          for p in [false,true] do
            traceRows (xs ++ [(⟨amount,own,common⟩,p)]) n

def main : IO Unit := do
  tracePool (initial 10) 5
  for e in events do
    let s := [Event.authorize 0 1 2,.reserve 0 10 1 2,.confirm 0 10,
              .authorize 1 2 10,.reserve 1 12 2 8,.confirm 1 12,e].foldl step (initial 10)
    tracePool s 0
  traceRows [] 3
  for a in [1:11] do
    for b in [a+1:13] do
      for d in [1:13] do
        for p in [false,true] do
          IO.println s!"{lastPayment a b d p}"
"""


def snapshot(history):
    amounts=[10]
    policies={}
    pending=None
    for kind,g,*args in history:
        if g!=len(amounts)-1:
            continue
        if kind=='authorize' and pending is None:
            i,cap=args
            policies[g,i]=cap
        elif kind=='reserve' and pending is None:
            case,i,x=args
            if 0<x<=min(amounts[-1],policies.get((g,i),0)):
                pending=(case,x)
        elif kind=='confirm' and pending and pending[0]==args[0]:
            amounts.append(amounts[-1]-pending[1])
            pending=None
    g=len(amounts)-1
    ready=[0 if pending else min(amounts[-1],policies.get((g,i),0)) for i in [1,2]]
    return ' '.join(map(str,[g,amounts[-1],10-amounts[-1],*(pending or (0,0)),*ready]))


def pay(rows,own_first):
    spent=set()
    paid=[]
    for i,(amount,own,common,p) in enumerate(rows):
        stack=[(i,own),('shared',common)]
        if not (p or own_first):
            stack.reverse()
        left=amount
        for key,cap in stack:
            if key not in spent and cap and left:
                left-=min(cap,left)
                spent.add(key)
        paid.append(amount-left)
    return paid


def expected():
    for seq in itertools.product(EVENTS,repeat=5):
        yield snapshot(seq)
    for event in EVENTS:
        yield snapshot([EVENTS[i] for i in (0,2,4,6,7,8)]+[event])
    options=list(itertools.product(range(4),[0,2],[0,2],[False,True]))
    for rows in itertools.product(options,repeat=3):
        a,b=pay(rows,True),pay(rows,False)
        if any(x<y for x,y in zip(a,b)):
            raise ValueError(rows)
        yield f"{a} {b}"


    # Replay successive renewals on a clock. A shared spend clears all
    # authorizations. The middle customer's backup always covers two.
    for a in range(1,11):
        for b in range(a+1,13):
            for delay in range(1,13):
                for dedicated in (False,True):
                    due=delay
                    cash=8
                    active=False
                    for t in range(1,b+1):
                        if t==due:
                            active=True
                        if t==a and active and not dedicated:
                            cash-=2
                            active=False
                            due=t+delay
                    yield str(min(cash,6) if active else 0)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--lean',default='lean')
    exe=parser.parse_args().lean
    with tempfile.TemporaryDirectory() as tmp:
        work=Path(tmp)
        env=dict(os.environ,LEAN_PATH=tmp)
        for name in ('Coverage','Portfolio','Priority','Renewal'):
            src=name+'.lean'
            (work/src).write_bytes((ROOT/src).read_bytes())
            subprocess.run([exe,'-DwarningAsError=true','-o',name+'.olean',src],
                           cwd=tmp,env=env,check=True)
        choices=", ".join("."+" ".join(map(str,e)) for e in EVENTS)
        (work/'Generate.lean').write_text(LEAN.replace("EVENTS",choices),encoding='utf-8')
        out=subprocess.run([exe,'-DwarningAsError=true','--run','Generate.lean'],
                           cwd=tmp,env=env,stdout=subprocess.PIPE,encoding='utf-8')
        if out.returncode:
            raise ValueError(out.stdout[:1000])
        for n,(got,want) in enumerate(itertools.zip_longest(out.stdout.splitlines(),expected())):
            if got!=want:
                raise ValueError((n,got,want))
        print(len(EVENTS)**5+len(EVENTS),'renewal histories and',32**3,'layer order comparisons and',sum(12-i for i in range(1,11))*24,'timing checks agreed')


if __name__=='__main__':
    main()
