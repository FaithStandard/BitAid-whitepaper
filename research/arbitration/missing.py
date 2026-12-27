"""Replay the first-round candidate fixture against the pinned Rust functions."""
import sys
from itertools import product
sys.dont_write_bytecode = True
from compare import extract, sp, TemporaryDirectory, Path, argparse

# Stand-ins preserve independent fault and pay key equality and ordering.
PRE = """
mod wire {
    #[derive(Debug,Clone,PartialEq)] pub enum Severity { Misconduct }
    #[derive(Debug,Clone,PartialEq)] pub struct Fault {
        pub seat:u8,pub severity:Severity,pub harmed:Option<u8>
    }
}
#[derive(Debug,Clone,PartialEq)]
pub struct Ballot { faults:Vec<wire::Fault>, pay:u8, outcome_achieved:bool }
fn fault_key(b:&Ballot)->Vec<u8>{b.faults.iter().map(|x|x.seat).collect()}
fn pay_key(b:&Ballot)->Vec<u8>{vec![b.pay,b.outcome_achieved as u8]}
fn merge_review_ballot(b:&Ballot,f:Option<&Ballot>,p:Option<&Ballot>)->Ballot {
    let mut m=p.unwrap_or(b).clone();m.faults=f.unwrap_or(b).faults.clone();m
}
"""
TEST = """
fn ballot(p:u8)->Ballot {
    Ballot {faults:vec![wire::Fault{seat:1,severity:wire::Severity::Misconduct,harmed:None}],
            pay:p,outcome_achieved:false}
}
fn group(start:usize, end:usize)->Option<StageVotes>{
    Some(StageVotes{fee_paid:true,committed:true,
        reveals:(start..end).map(|i|(i.to_string(),ballot(match i {
            0..=13=>1,14..=27=>2,28=>0,_=>1
        }))).collect()})
}
#[no_mangle] pub fn fixture(fill:u8)->usize {
    let fv=Ballot{faults:vec![],pay:0,outcome_achieved:false};
    let sched=ReviewSchedule::PROD;
    let mut rs=[group(0,3),group(3,29),None,None];
    if fill==0 {return round_decided(&fv,sched,&rs,1,1,true,200) as usize}
    rs[1].as_mut().unwrap().reveals.push(("29".into(),ballot(fill)));
    rs[2]=group(30,60);rs[3]=group(60,90);
    let o=evaluate_staged_review(&fv,sched,rs[0].as_ref(),[&rs[1],&rs[2],&rs[3]],true,200);
    o.pay_result.unwrap().winner_key[0] as usize
}
"""
JS = """
const fs=require('node:fs');
const m=new WebAssembly.Instance(new WebAssembly.Module(fs.readFileSync('test.wasm'))).exports;
const actual=[0,1,2].map(x=>m.fixture(x));
console.log('Pinned round_decided, pay key after A, pay key after B',actual);
require('node:assert/strict').deepEqual(actual,[1,1,0]);
"""

def leader(counts):
    return min((i for i in range(1,len(counts)) if counts[i]),
               key=lambda i:(-counts[i],i),default=0)


def stable(counts,missing):
    a=leader(counts)
    if a==0:
        return missing==0
    return all((counts[a],-a) > (counts[b]+missing,-b)
               for b in range(1,len(counts)) if b!=a)


def check_candidates():
    # Key 0 is the original. Include previously unseen answers on both
    # sides of a tie. Independently enumerate heterogeneous completions.
    n=0
    for counts in product(range(5),repeat=4):
        for missing in range(5):
            answers={leader([c+votes.count(i) for i,c in enumerate(counts)])
                     for votes in product(range(4),repeat=missing)}
            if stable(counts,missing)!=(len(answers)==1):
                raise ValueError((counts,missing,answers))
            n+=1
    if stable([1,14,14,0],1) or not stable([0,29,0,0],1):
        raise ValueError('Wrong first-round candidate decision')
    print(n,'candidate checks matched exhaustive completions')


def check_joint():
    # A missing seat can always uphold. The other three combinations
    # are independently permitted or forbidden for each seat.
    checked=0
    for m in range(4):
        for masks in product(range(8),repeat=m):
            outcomes={(0,0)}
            for mask in masks:
                votes=[(0,0)]+[v for k,v in enumerate(((0,1),(1,0),(1,1))) if mask & (1<<k)]
                outcomes={(i+x,j+y) for i,j in outcomes for x,y in votes}
            u=max(i for i,j in outcomes)
            v=max(j for i,j in outcomes)
            for n in (9,30,90):
                for f in {0,n//2,2*n//3-1,4*n//5-1,n-m}:
                    for p in {0,n//2-1,2*n//3-1,n-m}:
                        if max(f,p)>n-m:
                            continue
                        def bits(i,j):
                            a,b=f+i,p+j
                            return (2*max(a,b)>=n, (3*a>=2*n,3*b>=2*n,a>=24 and 5*a>=4*n))
                        base=bits(0,0)
                        for k in (0,1):
                            predicted=bits(u,0)[k]==base[k]==bits(0,v)[k]
                            actual=all(bits(i,j)[k]==base[k] for i,j in outcomes)
                            if predicted!=actual:
                                raise ValueError((n,masks,f,p,k))
                            checked+=1
    print(checked,'joint checks matched exhaustive completions')


def main():
    check_candidates()
    check_joint()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source',type=Path)
    parser.add_argument('--rustc',default='rustc')
    parser.add_argument('--sysroot')
    args=parser.parse_args()
    with TemporaryDirectory() as tmp:
        work=Path(tmp)
        def lines(i,j):
            return extract(args.source,'arb.rs',i,j)
        code=PRE+lines(1417,1475)+'}\n'+lines(1491,1793)+lines(54,93)+TEST
        (work/'test.rs').write_text(code,encoding='utf8')
        cmd=[args.rustc,'--edition=2021','--crate-type=cdylib','--target=wasm32-unknown-unknown',
             '-C','opt-level=1','test.rs','-o','test.wasm']
        if args.sysroot:
            cmd.extend(['--sysroot',args.sysroot])
        sp.run(cmd,cwd=work,check=True)
        sp.run(['node','-e',JS],cwd=work,check=True)

if __name__ == '__main__':
    main()
