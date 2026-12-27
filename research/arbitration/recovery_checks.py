"""Replay pinned review scheduling and bond-cap helpers with synthetic histories."""
import argparse
import hashlib
from pathlib import Path
import subprocess
import tempfile

PRE = """
use std::collections::{HashSet,HashMap};
type OutPoint=u32;
type Envelope=u32;
struct Rpc(u32);
impl Rpc { fn height(&self)->u32 { self.0 } }
fn draw_depth()->u32 { 6 }
fn draw_blocks()->u32 { 2 }
fn eligibility_checkpoints(hist:&[Envelope],_:&Rpc,a:u32,b:u32)->Vec<u32>{
    hist.iter().copied().filter(|h|*h>a && *h<=b).collect()
}
struct Slot { case:String, op:u32, start:u32, face:u64, release:Option<u32> }
struct Book { slots: Vec<Slot> }
struct Replay { reviews:HashMap<u32,u32>, case_parties:HashSet<String>, book:Book }
"""
MIDDLE = """
fn eligible_left(&self,_:&[Envelope],_:&Rpc,h:u32)->usize{
    self.book.fits("B",h,1,100,3) as usize
}
fn review_excluded(&self)->HashSet<String>{ HashSet::new() }
fn eligible_reviewers(&self,hist:&[Envelope],rpc:&Rpc,h:u32,_:&HashSet<String>)->Vec<u32>{
    vec![0;self.eligible_left(hist,rpc,h)]
}
"""
POST = """
fn slot(end:u32)->Slot{
    Slot{case:"A".into(),op:1,start:10,face:9,release:if end==0 {None}else{Some(end)}}
}
#[no_mangle] pub fn retry(end:u32,tip:u32,recorded:u32)->u32{
    let mut rp=Replay{reviews:HashMap::new(),case_parties:HashSet::new(),
        book:Book{slots:vec![slot(end)]}};
    if recorded!=0 {rp.reviews.insert(1,1);}
    rp.redrawn(&[],&Rpc(tip),1,20,1).unwrap_or(0)
}
#[no_mangle] pub fn room(f:u32,b:u32,flag:u32)->u32{
    let empty=Book{slots:vec![]};
    empty.fits("B",20,1,b as u64,face(f as u64,flag!=0)) as u32
}
#[no_mangle] pub fn second(same:u32,release:u32)->u32{
    let book=Book{slots:vec![slot(release)]};
    book.fits(if same!=0 {"A"} else {"B"},20,1,100,9) as u32
}
"""
JS="""
const fs=require('node:fs');
const m=new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync('test.wasm'))).exports;
const eq=require('node:assert/strict').strictEqual;
let count=0;
for(let fee=1;fee<=100;fee++)for(let flag of [0,1])for(let delta of [-1,0,1]){
    eq(m.room(fee,fee*(flag?90:30)+delta,flag),Number(delta>=0));
    count++;
}
console.log(count,'empty-bond thresholds matched');
count=0;
for(let end of [0,19,20,21,22,23,30,50,100])for(let tip=26;tip<=120;tip++){
    const expected=end===0?0:end<=20?20:tip>=end+8?end+2:0;
    eq(m.retry(end,tip,0),expected);
    eq(m.retry(end,tip,1),20);
    count+=2;
}
console.log(count,'draw checks matched');
for(const end of [0,19,20,21]){
    eq(m.second(0,end),Number(end===19||end===20));
    eq(m.second(1,end),1);
}
console.log('8 same-case and distinct-case controls matched');
"""


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("arb",type=Path)
    parser.add_argument("noshow",type=Path)
    parser.add_argument("--rustc",default="rustc")
    parser.add_argument("--sysroot")
    args=parser.parse_args()
    a=args.arb.read_text(encoding="utf-8").encode()
    n=args.noshow.read_text(encoding="utf-8").encode()
    if hashlib.sha256(a).hexdigest()!="f499286436ccd3e633641375e9236aaea232c3c0f549a9939b6e58588475b2a9":
        raise ValueError("Check arb.rs against a2df002")
    if hashlib.sha1(b"blob "+str(len(n)).encode()+bytes([0])+n).hexdigest()!="1c416d64ecd77a664c5ed251492fbee574e83a07":
        raise ValueError("Check arb/noshow.rs against a2df002")

    def lines(src,start,end):
        return "\n".join(src.decode().splitlines()[start-1:end])+"\n"
    source=(PRE+lines(a,139,144)+lines(n,74,76)+"impl Slot {\n"+lines(n,31,33)
            +"}\nmod reservations { use super::*; impl Book {\n"+lines(n,111,124)
            +"}\nimpl Replay {\n"+MIDDLE+lines(a,2640,2650)+"}\n"+POST+"}\n")
    with tempfile.TemporaryDirectory() as tmp:
        (Path(tmp)/"test.rs").write_text(source,encoding="utf-8")
        cmd=[args.rustc,"--edition=2021","--crate-type=cdylib","--target=wasm32-unknown-unknown",
             "-C","opt-level=1","test.rs","-o","test.wasm"]
        if args.sysroot:
            cmd.extend(["--sysroot",args.sysroot])
        subprocess.run(cmd,cwd=tmp,check=True)
        subprocess.run(["node","-e",JS],cwd=tmp,check=True)


if __name__=="__main__":
    main()
