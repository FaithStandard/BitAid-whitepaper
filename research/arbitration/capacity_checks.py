"""Cross-check Lean seat sizing, allocation and liquidity against independent calculations."""
import itertools
import json
import os
import sys
sys.dont_write_bytecode = True
from compare import extract, sp, TemporaryDirectory, Path, argparse

LEAN = """
import Funding
open Bitaid.Capacity Bitaid.Funding

def amounts : List Nat := [0,1,7,10,331,1000,20000,900000,10000000]
def vectors (n : Nat) : List (List Nat) :=
  match n with
  | 0 => [[]]
  | i+1 => (vectors i).flatMap fun xs =>
      xs :: (([1,2,3,4].filter fun x => x >= xs.headD 0).map fun x => x :: xs)

def main : IO Unit := do
  for v in amounts do
    for f in amounts do
      for i in [4:257] do
        IO.println s!"U {v} {5*i} {f} {unit v (5*i) f}"
  let lists := (vectors 4).eraseDups
  for ns in lists do
    for fs in lists do
      IO.println s!"P {ns} | {fs} | {pair ns fs}"
  for n in [:4096] do
    let flows := ([0,1,2].map fun i => Flow.mk (n / (16^i) % 4) (n / (4*16^i) % 4))
    IO.println s!"L {n} {required flows}"
"""

JS = """
const fs=require('node:fs');
const m=new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync('test.wasm'))).exports;
let n=0;
for(const line of fs.readFileSync('vectors.txt','utf8').split(/\\r?\\n/)){
    if(!line.startsWith('U ')) continue;
    const [v,t,f,result]=line.slice(2).split(' ').map(BigInt);
    require('node:assert/strict').strictEqual(m.seat(v,t,f),result);
    n++;
}
require('node:assert/strict').strictEqual(n,20493);
console.log(n,'Rust unit values agreed with Lean');
"""


def validate(lines):
    pairs=flows=0
    for line in lines:
        if line.startswith("P "):
            ns,fs,actual=map(json.loads,line[2:].split(" | "))
            expected=any(all(x<=y for x,y in zip(ns,order))
                         for order in itertools.permutations(fs,len(ns)))
            if actual!=expected:
                raise ValueError(line)
            pairs+=1
        if line.startswith("L "):
            n,actual=map(int,line.split()[1:])
            balance=low=0
            for _ in range(3):
                balance+=n%4-(n//4)%4
                low=min(low,balance)
                n//=16
            if -low!=actual:
                raise ValueError(line)
            flows+=1
    if (pairs,flows)!=(4900,4096):
        raise ValueError((pairs,flows))
    print(pairs,'output allocations and',flows,'cash-flow histories agreed with Lean')


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path,help='directory containing pinned arb.rs')
    parser.add_argument('--rustc',default='rustc')
    parser.add_argument('--sysroot')
    parser.add_argument('--lean',default='lean')
    args=parser.parse_args()
    root=Path(__file__).resolve().parent
    with TemporaryDirectory() as tmp:
        work=Path(tmp)
        env=dict(os.environ,LEAN_PATH=tmp)
        for name in ('Capacity','Funding'):
            src=name+'.lean'
            (work/src).write_bytes((root/src).read_bytes())
            sp.run([args.lean,'-DwarningAsError=true','-o',name+'.olean',src],cwd=tmp,env=env,check=True)
        (work/'Generate.lean').write_text(LEAN,encoding='utf-8')
        with (work/'vectors.txt').open('wb') as out:
            sp.run([args.lean,'-DwarningAsError=true','--run','Generate.lean'],
                   cwd=tmp,env=env,stdout=out,check=True)
        validate((work/'vectors.txt').read_text('utf-8').splitlines())
        body=extract(args.source,'arb.rs',657,659)
        body+="#[no_mangle] pub fn seat(v:u64,t:u64,f:u64)->u64{unit_value(v,t,f)}"
        (work/'test.rs').write_text(body,encoding='utf-8')
        cmd=[args.rustc,'--edition=2021','--crate-type=cdylib','--target=wasm32-unknown-unknown',
             '-C','opt-level=1','test.rs','-o','test.wasm']
        if args.sysroot:
            cmd.extend(['--sysroot',args.sysroot])
        sp.run(cmd,cwd=tmp,check=True)
        sp.run(['node','-e',JS],cwd=tmp,check=True)


if __name__=='__main__':
    main()
