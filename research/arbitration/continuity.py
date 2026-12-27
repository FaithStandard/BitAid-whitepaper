"""Independent small-panel enumeration and pinned Rust re-lock helper checks."""
import argparse
import hashlib
from pathlib import Path
import subprocess
import sys
import tempfile
sys.dont_write_bytecode = True
from review_counts import groups


def panels():
    tested = 0
    for e in range(12, 17):
        _, extra, second, third = groups(e)
        first = 3 + extra
        b = first + second + third
        results = [set() for _ in range(e+1)]
        for order in range(1 << e):
            def votes(n):
                return bin(order & ((1 << n)-1)).count("1")
            win = (votes(3) > 0 and 2*votes(first) >= first
                   and 2*votes(first+second) >= first+second and 3*votes(b) >= 2*b)
            strong = win and votes(b) >= 24 and 5*votes(b) >= 4*b
            results[votes(e)].add((win,strong))
            tested += 1
        for k, cases in enumerate(results):
            win, strong = zip(*cases)
            actual = any(win), all(win), any(strong), all(strong)
            expected = (3*k >= 2*b, e-k <= 2, min(k,b) >= 24 and 5*k >= 4*b,
                        e-k <= 2 and b >= 24+e-k)
            if actual != expected:
                raise ValueError((e,k,actual,expected))
    print(tested, "binary orders matched (small schedules, below expulsion floor)")


PRE = """
use std::collections::{HashSet,HashMap};
type OutPoint = u32;
struct Hop {old_op:u32,new_op:u32}
struct History {
    hops_by_new: HashMap<u32,Hop>,
    hops_by_old: HashMap<u32,Hop>,
    frozen_at: HashMap<u32,u32>
}
impl History {
"""
TEST = """
}
#[no_mangle] pub fn history(n:u32)->u32 {
    let mut m = History{hops_by_new:HashMap::new(),hops_by_old:HashMap::new(),frozen_at:HashMap::new()};
    let id=|i:u32| 50000-17*i;
    for i in 0..n {
        let hop=||Hop{old_op:id(i),new_op:id(i+1)};
        m.hops_by_new.insert(id(i+1),hop());
        m.hops_by_old.insert(id(i),hop());
        m.frozen_at.insert(id(i),100+i);
    }
    for i in 0..=n {
        let key=id(i);
        if m.root_of(&key)!=id(0) {return 1}
        if m.ancestry(&key)!=(0..=i).rev().map(id).collect::<Vec<_>>() {return 2}
        if m.descendants(&key)!=(i..=n).map(id).collect::<Vec<_>>() {return 3}
        for h in [99+i,100+i,101+i] {
            if m.is_frozen_at(&key,h)!=(i<n && h>=100+i) {return 4}
        }
    }
    0
}
"""
JS = """
const fs=require('node:fs');
const m=new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync('test.wasm'))).exports;
let count=0;
for(let n=0;n<=64;n++){
  require('node:assert/strict').strictEqual(m.history(n),0,'hop count '+n);
  count+=n+1;
}
console.log(count,'outpoint positions matched for root, ancestry, descendants and freeze height');
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source",type=Path,help="path to pinned crates/bitaid-node/src/relock.rs")
    parser.add_argument("--rustc",default="rustc")
    parser.add_argument("--sysroot")
    args = parser.parse_args()
    panels()
    data = args.source.read_text(encoding="utf-8").encode()
    blob = b"blob "+str(len(data)).encode()+bytes([0])+data
    if hashlib.sha1(blob).hexdigest() != "b908948d26e225a40402c76fe4e6f0160bcfd1b2":
        raise ValueError("Check relock.rs against prototype a2df002")
    src = data.decode().splitlines()
    with tempfile.TemporaryDirectory() as tmp:
        code = PRE+"\n".join(src[1443:1482]+src[1501:1504])+TEST
        (Path(tmp)/"test.rs").write_text(code,encoding="utf-8")
        cmd=[args.rustc,"--edition=2021","--crate-type=cdylib","--target=wasm32-unknown-unknown",
             "-C","opt-level=1","test.rs","-o","test.wasm"]
        if args.sysroot:
            cmd.extend(["--sysroot",args.sysroot])
        subprocess.run(cmd,cwd=tmp,check=True)
        subprocess.run(["node","-e",JS],cwd=tmp,check=True)


if __name__ == "__main__":
    main()
