"""Cross-check a Lean credit ledger with an independent Python replay."""
import argparse
import itertools
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parent
# Activation, repayment, interest, duplicate receipt, over-allocation,
# independent output and collateral moves. Both outputs have capacity 10.
EVENTS = [
    ("activate",0,0,6,2), ("activate",1,0,4,0), ("activate",1,0,5,0),
    ("activate",1,1,5,0), ("pay",0,0,3,0), ("pay",1,0,4,0),
    ("pay",0,1,0,2), ("pay",0,2,6,2), ("pay",1,3,5,0),
    ("collateralMove",)
]

SOURCE = """
import Credit
open Bitaid.Credit

def events : List Event := [EVENTS]

def emit (b : Book) : Nat → IO Unit
  | 0 => do
    let x := (b.loan 0).getD ⟨0,0,0⟩
    let y := (b.loan 1).getD ⟨0,0,0⟩
    let mask := ([0,1,2,3].map fun i => if b.used i then 2^i else 0).sum
    IO.println s!"{b.advanced} {b.repaid} {b.outstanding} {x.principal} {x.charges} {y.principal} {b.allocated 0} {b.allocated 1} {mask}"
  | n+1 => do
    for e in events do emit (step (fun _ => 10) b e) n

def main : IO Unit := emit empty 4
"""


def replay(seq):
    accounts, seen = {}, set()
    assigned = [0,0]
    for event in seq:
        if len(event)==1:
            continue
        kind, loan, ref, principal, fees = event
        if kind=="activate":
            if loan not in accounts and principal>0 and assigned[ref]+principal<=10:
                accounts[loan]=[principal,fees]
                assigned[ref]+=principal
        elif loan in accounts and ref not in seen:
            p,c=accounts[loan]
            if principal<=p and fees<=c and principal+fees:
                accounts[loan]=[p-principal,c-fees]
                seen.add(ref)
    advanced=sum(assigned)
    outstanding=sum(p for p,_ in accounts.values())
    x,y=(accounts.get(i,[0,0]) for i in range(2))
    return (advanced,advanced-outstanding,outstanding,*x,y[0],*assigned,sum(2**i for i in seen))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lean",default="lean")
    args=parser.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        work=Path(tmp)
        env=dict(os.environ,LEAN_PATH=tmp)
        (work/"Credit.lean").write_bytes((ROOT/"Credit.lean").read_bytes())
        subprocess.run([args.lean,"-DwarningAsError=true","-o","Credit.olean","Credit.lean"],
                       cwd=tmp,env=env,check=True)
        choices=", ".join("."+" ".join(map(str,e)) for e in EVENTS)
        (work/"Replay.lean").write_text(SOURCE.replace("EVENTS",choices),encoding="utf-8")
        rows=subprocess.check_output([args.lean,"-DwarningAsError=true","--run","Replay.lean"],
                                     cwd=tmp,env=env).splitlines()
        if len(rows)!=len(EVENTS)**4:
            raise ValueError(len(rows))
        for seq,row in zip(itertools.product(EVENTS,repeat=4),rows):
            if tuple(map(int,row.split()))!=replay(seq):
                raise ValueError((seq,row,replay(seq)))
        print(len(rows),"four-event histories agreed with Lean")


if __name__=="__main__":
    main()
