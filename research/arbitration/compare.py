"""Compare Lean vectors with pinned Rust helper bodies, isolated from the node."""
import argparse
from hashlib import sha256
import os
from pathlib import Path
import subprocess as sp
import sys
sys.dont_write_bytecode = True
from review_counts import groups
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent
# FaithStandard/Bitaid-prototype a2df002f63b093ad6cd1ba2a704265cbac4ca439
FILES = {
    'arb.rs': 'f499286436ccd3e633641375e9236aaea232c3c0f549a9939b6e58588475b2a9',
    'layer0.rs': '5cc1588a70df8ff1d4750455c54a64163d415a4b00493748334d551adf7b42cd',
    'stall.rs': '3a1c87cf5ddd22549e085519c745adaca18947e637439bd17b3473e0fc8e8760',
    'stall_live.rs': '4763275e95990bafc12c33e6651ec60075b81da0fd956f06b6a040ec971628c4',
    'payouts.rs': '50d98bce122005c742dcaaf6583157b8f9ac400baef9f448ff7839764470353c',
}


def extract(src, name, first, last):
    data = (src / name).read_bytes()
    if sha256(data).hexdigest() != FILES[name]:
        raise ValueError(f'Unexpected bytes in {name}. Check revision and LF endings.')
    return '\n'.join(data.decode().splitlines()[first-1:last]) + '\n'


def harness(src):
    # The stand-in script type only needs identity, cloning and equality.
    return ('type ScriptBuf = u32;\n' + extract(src, 'stall.rs', 44, 51)
            + extract(src, 'arb.rs', 1417, 1475) + '}\n'
            + extract(src, 'arb.rs', 1491, 1491)
            + 'mod payouts { use super::ScriptBuf;\n'
            + extract(src, 'payouts.rs', 11, 11)
            + extract(src, 'payouts.rs', 116, 147) + '}\n'
            + extract(src, 'stall_live.rs', 268, 271)
            + extract(src, 'stall_live.rs', 278, 301)
            + 'use payouts::DUST;\n' + extract(src, 'layer0.rs', 320, 345) + RUST)


RUST = """
#[no_mangle]
pub fn schedule(e:usize,i:usize) -> usize {
    let s = ReviewSchedule::scaled(ReviewSchedule::PROD,e);
    [s.stage1_full,s.stage2,s.stage3,s.total_seats(),s.expel_min()][i]
}
#[no_mangle]
pub fn insurance(a:u32,w:u32,k:u32,change:u32) -> u32 {
    let (x,y) = compute_source_draw(a as u64,w as u64,k as usize).unwrap().unwrap_or((0,0));
    if change==0 { x as u32 } else { y as u32 }
}
#[no_mangle] pub fn preferred(n: usize) -> usize { preferred_threshold(n) }
#[no_mangle] pub fn ordinary(n: usize) -> usize { ordinary_threshold(n) }
#[no_mangle]
pub fn amount(d:u32, f:u32, g:u32, k:u32, cap:u32, dest:u32, merge:u32) -> u32 {
    let slots: Vec<Slot> = (0..k).map(|i| Some((i+2,cap as u64))).collect();
    let (_, mut out) = deposit_outs(d as u64, &[(f as u64,0),(g as u64,0)], &slots, &1);
    if merge == 2 { out.push((600000,1)); }
    if merge != 0 { out = payouts::merge_outputs(out); }
    out.iter().filter(|x| x.1 == dest).map(|x| x.0).sum::<u64>() as u32
}
"""

JS = """
const fs = require('node:fs');
const eq = require('node:assert/strict').strictEqual;
const m = new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync('helpers.wasm'))).exports;
let q=0, p=0, c=0, schedules=0;
for(const line of fs.readFileSync('vectors.txt','utf8').trim().split(/\\r?\\n/)){
  const v=line.split(' ').map(Number);
  if(v.length===6){
    for(let i=0;i<5;i++) eq(m.schedule(v[0],i),v[i+1],line);
    schedules++;
  } else if(v.length===3){
    eq(m.preferred(v[0]),v[1]); eq(m.ordinary(v[0]),v[2]); q++;
  } else if(v.length===5){
    eq(m.insurance(...v.slice(0,3),0),v[3],line);
    eq(m.insurance(...v.slice(0,3),1),v[4],line);
    c++;
  } else {
    eq(v.length,27);
    for(let i=0;i<22;i++) eq(m.amount(...v.slice(0,5),i,0),v[5+i],line+' destination '+i);
    p++;
  }
}
eq(q,256); eq(p,2250); eq(c,720);
eq(schedules,1001); console.log(schedules,'review schedules matched');
console.log(c,'insurance source draws matched');
// No host can be funded from a balance below 330. Mode 2 adds an
// existing wallet payment. The fee payee is destination 0.
eq(m.amount(60020,60000,0,20,500000,1,0),20);
eq(m.amount(60020,60000,0,20,500000,1,1),0);
eq(m.amount(60020,60000,0,20,500000,0,1),60020);
eq(m.amount(60020,60000,0,20,500000,1,2),600020);
eq(m.amount(100000,60000,0,20,500000,1,1),0);
eq(m.amount(100000,60000,0,20,500000,2,1),2000);
console.log(q,'threshold pairs and',p,'deposit vectors matched before merging');
// Diagnostic only. Show what happens if no other wallet output absorbs the refund.
for (const cap of [3999,500000]){
  for (const merge of [0,1]){
    const get = i => m.amount(20*cap+20,0,0,20,cap,i,merge);
    console.log(merge?'after':'before','merge: wallet',get(1),'first host',get(2));
    eq(get(1), merge ? 0 : 20);
    eq(get(2), merge ? cap+20 : cap);
  }
}
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path,help='directory containing the five original Rust files')
    parser.add_argument('--rustc',default='rustc')
    parser.add_argument('--sysroot')
    parser.add_argument('--lean',default='lean')
    args=parser.parse_args()
    with TemporaryDirectory() as tmp:
        work=Path(tmp)
        (work/'helpers.rs').write_text(harness(args.source),encoding='utf8')
        cmd=[args.rustc,'--edition=2021','--crate-type=cdylib','--target=wasm32-unknown-unknown',
             '-C','opt-level=1','helpers.rs','-o','helpers.wasm']
        if args.sysroot:
            cmd.extend(['--sysroot',args.sysroot])
        sp.run(cmd,cwd=work,check=True)
        for name in ('Settlement','Quorums','Deposit','Collateral','Schedule','Vectors'):
            (work/(name+'.lean')).write_bytes((ROOT/(name+'.lean')).read_bytes())
            cmd=[args.lean,'-DwarningAsError=true']
            if name=='Vectors':
                cmd.extend(['--run','Vectors.lean'])
            else:
                cmd.extend(['-o',name+'.olean',name+'.lean'])
            result=sp.check_output(cmd,cwd=work,env=dict(os.environ,LEAN_PATH=str(work)))
        for line in result.splitlines():
            fields = list(map(int,line.split()))
            if len(fields)==6 and fields[0]>=12:
                e,first,second,third,_,_=fields
                if groups(e)!=(3,first-3,second,third):
                    raise ValueError(f'Python and Lean differ at E={e}')
        (work/'vectors.txt').write_bytes(result)
        sp.run(['node','-e',JS],cwd=work,check=True)


if __name__ == '__main__':
    main()
