"""Compare Lean against independent settlement replay and small joint-loss scenarios."""
import argparse
from fractions import Fraction
from itertools import permutations, product
import os
from pathlib import Path
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parent
PROGRAM="""
import Resilience
open Bitaid.Portfolio Bitaid.Resilience

def orders := [[1,2,3],[1,3,2],[2,1,3],[2,3,1],[3,1,2],[3,2,1]]

def main : IO Unit := do
  for a in [:7] do
    for b in [:7] do
      for c in [:7] do
        for ids in orders do
          for mk in [pooled,individual] do
            let rows := ids.map fun i => mk i (if i == 1 then a else if i == 2 then b else c)
            let paid := payments live rows
            IO.println s!"{a} {b} {c} {ids} {paid} {inputs live rows}"
"""


def replay(amounts,ids,shared):
    used=[]
    paid=[]
    for i in ids:
        need=amounts[i-1]
        layers=[(i,2),(9,4)] if shared else [(i,4)]
        left=need
        for key,limit in layers:
            if key not in used and left:
                left-=min(left,limit)
                used.append(key)
        paid.append(need-left)
    return paid,used


def vectors():
    for amounts in product(range(7),repeat=3):
        for ids in permutations([1,2,3]):
            for shared in (True,False):
                paid,used=replay(amounts,ids,shared)
                yield f"{amounts[0]} {amounts[1]} {amounts[2]} {list(ids)} {paid} {used}"


def scenarios():
    # Keep every client's marginal loss distribution fixed.
    for y in range(101):
        x=100-y
        events=[(tuple(6 if j==i else 0 for j in range(3)),Fraction(x,300))
                for i in range(3)]
        events.extend([((6,6,6),Fraction(y,300)),((0,0,0),Fraction(2*y,300))])
        for i in range(3):
            if sum(p for a,p in events if a[i])!=Fraction(1,3):
                raise ValueError('Marginal changed')
        results=[]
        for shared in (True,False):
            results.append(sum(p*sum(replay(a,ids,shared)[0])/6
                               for a,p in events for ids in permutations([1,2,3])))
        if results != [Fraction(18*x+10*y,300),Fraction(4)]:
            raise ValueError(results)
        if y in (0,75,100):
            print(y,'percent common-shock mixture:',*results)
    print('101 equal-marginal distributions checked')


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--lean',default='lean')
    exe=parser.parse_args().lean
    with tempfile.TemporaryDirectory() as tmp:
        work=Path(tmp)
        env=dict(os.environ,LEAN_PATH=tmp)
        for name in ('Coverage','Portfolio','Resilience'):
            src=name+'.lean'
            (work/src).write_bytes((ROOT/src).read_bytes())
            subprocess.run([exe,'-DwarningAsError=true','-o',name+'.olean',src],
                           cwd=tmp,env=env,check=True)
        (work/'Generate.lean').write_text(PROGRAM,encoding='utf-8')
        rows=subprocess.check_output([exe,'-DwarningAsError=true','--run','Generate.lean'],
                                     cwd=tmp,env=env,encoding='utf-8').splitlines()
        expected=list(vectors())
        if len(rows)!=len(expected):
            raise ValueError((len(rows),len(expected),rows[:2]))
        for actual,want in zip(rows,expected):
            if actual!=want:
                raise ValueError((actual,want))
        print(len(rows),'ordered insurance histories agreed with Lean')
    scenarios()


if __name__=='__main__':
    main()
