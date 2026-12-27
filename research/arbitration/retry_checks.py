"""Retry sensitivity and two isolated integration-branch decision fixtures."""
import sys
sys.dont_write_bytecode = True
from compare import extract, sp, TemporaryDirectory, Path, argparse
from review_counts import exact
from fractions import Fraction
from math import comb


def sensitivity(e,k):
    win,strong = exact(e,k)
    clear = Fraction(comb(e-k,3),comb(e,3))
    assert win+clear<=1 and strong<=win
    for n in (1,3,10):
        attempts=sum(clear**i for i in range(n))
        assert attempts*(1-clear)==1-clear**n
        assert win*attempts<=win/(1-clear)
        print(e,k,n,format(float(100*win*attempts),'.9g'),
              format(float(100*strong*attempts),'.9g'),format(float(attempts),'.6g'),
              format(float(100*(1-(1-win)**n)),'.9g'))


# Read two valid payments from a synthetic complete history. The caller
# varies the second height and the presence of the first payment.
STUB = """
#![allow(dead_code,private_interfaces)]
use std::collections::{HashSet,HashMap};
type ScriptBuf=u32;
type Envelope=();
struct Alerted { caller:String }
struct Rostered { seats:Vec<String> }
struct Bond { payout:ScriptBuf }
struct Draw { height:u32, drawn:bool }
struct ReviewBudget { flagger:String,op:u32,sats:u64,height:u32,eligible:usize }
mod ledger {
    #[derive(Clone)]
    pub struct FlagRec {pub case:u32,pub spk:u32,pub height:u32,pub flagger:String,
                        pub op:u32,pub value:u64,pub quoted:u32}
}
struct Rpc { flags:Vec<ledger::FlagRec> }
impl Rpc {
    fn sync(&self){}
    fn height(&self)->u32{10000}
    fn ledger<T>(&self,f:impl FnOnce(&Self)->T)->T{f(self)}
}
fn draw_depth()->u32{6}
fn chain_registered(_: &Rpc,_:&u32,_:&Bond,_:u32)->bool{true}
fn split_even(sum:u64, ids:&[(String,u32)])->Vec<(u64,u32)>{
    ids.iter().map(|x|(sum/ids.len() as u64,x.1)).collect()
}
#[derive(Default)]
struct Replay {
    case:u32,oracle:u32,flagger_spks:HashMap<String,u32>,base_fee:u64,
    flagger:Option<String>,budget:Option<ReviewBudget>,unused_flags:Vec<ReviewBudget>,
    targets:bool
}
impl Replay {
    fn review_draw(&self,_:&Alerted,_:&Rpc)->Option<Draw>{Some(Draw{height:10,drawn:false})}
    fn seizure_spk(&self)->Option<u32>{Some(1)}
    fn review_excluded(&self)->HashSet<String>{HashSet::new()}
    fn flag_eligible(&self,_:&[Envelope],_:&Rpc,_:u32,_:&HashSet<String>,_:&str)->usize{197}
    fn served_seats(&self)->Vec<(String,u32)>{vec![("r".into(),2);3]}
    fn seats_pay(&self)->u64{9*self.base_fee}
    fn cleared_targets(&self)->Vec<(String,u32)>{if self.targets {vec![("t".into(),3)]}else{vec![]}}
    fn flagger_payout(&self,_:&ReviewBudget)->u32{4}
"""
FIXTURE = """
}
#[no_mangle] pub fn test(first:bool,height:u32,targets:bool)->u32{
    let mut rp=Replay{base_fee:1000,targets,..Default::default()};
    let payment=|op:u32,h:u32|ledger::FlagRec{case:0,spk:1,height:h,flagger:op.to_string(),
        op,value:flag_budget(1000,197),quoted:h-1};
    let mut flags=vec![];
    if first {flags.push(payment(1,20))}
    flags.push(payment(2,height));
    let rpc=Rpc{flags};
    let reg=[1,2].into_iter().map(|i|(i.to_string(),Bond{payout:i})).collect();
    rp.read_flags(&Alerted{caller:"c".into()},&Rostered{seats:vec![]},&[],&rpc,&reg);
    let b=rp.budget.as_ref().unwrap();
    let outs=rp.budget_outs(true);
    assert_eq!(outs.iter().map(|x|x.0).sum::<u64>(),b.sats);
    assert_eq!(outs.iter().find(|x|x.1==4).map(|x|x.0).unwrap_or(0),
        if targets {0} else {b.sats-9000});
    b.op*10+rp.unused_flags.len() as u32
}
"""
JS="""
const fs=require('node:fs');
const m=new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync('test.wasm'))).exports;
const eq=require('node:assert/strict').strictEqual;
for(let h of [21,5000]) for(let targets of [0,1]){
    eq(m.test(0,h,targets),20);
    eq(m.test(1,h,targets),11);
}
console.log('8 pinned flag-selection and clearance-allocation fixtures matched');
"""


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path,help='directory containing pinned arb.rs')
    parser.add_argument('--rustc',default='rustc')
    parser.add_argument('--sysroot')
    args=parser.parse_args()
    print('eligible supporters maxAttempts reversal% strong% expectedFlags hypotheticalAnyLossRetry%')
    for e,k in [(28,16),(197,102),(997,510)]:
        sensitivity(e,k)
    def lines(i,j):
        return extract(args.source,'arb.rs',i,j)
    code=(STUB+lines(3927,3966)+lines(3774,3788)+FIXTURE+
          lines(144,158)+lines(1417,1475)+'}\n'+lines(1489,1491))
    with TemporaryDirectory() as tmp:
        (Path(tmp)/'test.rs').write_text(code,encoding='utf-8')
        cmd=[args.rustc,'--edition=2021','--crate-type=cdylib','--target=wasm32-unknown-unknown',
             '-C','opt-level=1','test.rs','-o','test.wasm']
        if args.sysroot:
            cmd.extend(['--sysroot',args.sysroot])
        sp.run(cmd,cwd=tmp,check=True)
        sp.run(['node','-e',JS],cwd=tmp,check=True)


if __name__=='__main__':
    main()
