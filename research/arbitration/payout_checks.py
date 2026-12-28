"""Compare Lean and pinned Rust exact_outputs by destination index."""
import os
import sys
sys.dont_write_bytecode = True
from compare import extract, sp, TemporaryDirectory, Path, argparse

LEAN = """
import Dust
open Bitaid.Payout

def main : IO Unit := do
  for v in [0,1,329,330,331,659,660,661,988,989,990,1000,3604,3605,400000,100000000] do
    for a in List.range 6 do
      for b in List.range 6 do
        for c in List.range 6 do
          if a + b + c > 0 then
            let ys := pay v 330 [(0,a),(1,b),(2,c)]
            IO.println s!"{v} {a} {b} {c} {amount ys 0} {amount ys 1} {amount ys 2}"
"""

RUST = """
#[no_mangle]
pub fn seat(v:u32,a:u32,b:u32,c:u32,i:u32)->u32 {
    let nums=[a as u64,b as u64,c as u64];
    let rows=exact_outputs(v as u64,&nums,nums.iter().sum(),&[0,1,2]);
    for (j,&(value,id)) in rows.iter().enumerate() {
        assert!(id<3 && nums[id as usize]>0 && value>0);
        assert!(v<330 || value>=330);
        assert!(rows[..j].iter().all(|other| other.1!=id));
    }
    rows.into_iter().find(|x|x.1==i).map_or(0,|x|x.0 as u32)
}
"""

JS = r"""
const fs = require('fs');
const {seat} = new WebAssembly.Instance(
  new WebAssembly.Module(fs.readFileSync('test.wasm'))).exports;
const lines = fs.readFileSync('vectors.txt','utf8').trim().split(/\r?\n/);
const seen = new Set();
for (const line of lines) {
  const [v,a,b,c,...want] = line.split(' ').map(Number);
  const got = [0,1,2].map(i=>seat(v,a,b,c,i));
  if (want.length!==3 || got.some((x,i)=>x!==want[i]) ||
      got.reduce((x,y)=>x+y,0)!==v) throw Error(line+' vs '+got);
  seen.add([v,a,b,c].join(','));
}
if (seen.size!==3440 || lines.length!==seen.size) throw Error('incomplete grid');
console.log(seen.size+' payout vectors matched Rust, including output membership, uniqueness and cutoff');
"""

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path,help='directory containing pinned payouts.rs')
    parser.add_argument('--rustc',default='rustc')
    parser.add_argument('--sysroot')
    parser.add_argument('--lean',default='lean')
    args=parser.parse_args()
    root=Path(__file__).resolve().parent
    with TemporaryDirectory() as tmp:
        work=Path(tmp)
        env=dict(os.environ,LEAN_PATH=tmp)
        for name in ('Payout','Dust'):
            src=name+'.lean'
            (work/src).write_bytes((root/src).read_bytes())
            sp.run([args.lean,'-DwarningAsError=true','-o',name+'.olean',src],cwd=tmp,env=env,check=True)
        (work/'Generate.lean').write_text(LEAN,encoding='utf-8')
        with (work/'vectors.txt').open('wb') as out:
            sp.run([args.lean,'-DwarningAsError=true','--run','Generate.lean'],
                   cwd=tmp,env=env,stdout=out,check=True)
        body='type ScriptBuf=u32;\n'+extract(args.source,'payouts.rs',11,11)
        body+=extract(args.source,'payouts.rs',64,112)+RUST
        (work/'test.rs').write_text(body,encoding='utf-8')
        cmd=[args.rustc,'--edition=2021','--crate-type=cdylib','--target=wasm32-unknown-unknown',
             '-C','opt-level=1','test.rs','-o','test.wasm']
        if args.sysroot:
            cmd.extend(['--sysroot',args.sysroot])
        sp.run(cmd,cwd=tmp,check=True)
        sp.run(['node','-e',JS],cwd=tmp,check=True)


if __name__=='__main__':
    main()
