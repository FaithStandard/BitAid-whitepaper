"""Compare Package 01 pre-rounding shares against the prototype merged at acd2b45."""
import argparse
from hashlib import sha256
import os
from pathlib import Path
import subprocess as sp
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parent
DIGEST = 'bf8f698573df6f8d849cf868b0c48aa281a848e7af0218ce780849c7b37ff5a6'

LEAN = """
import Capture
def main : IO Unit := do
  for k in List.range 19 do
    for s in [0, 1, 2500, 4999, 5000] do
      for g in List.range 101 do
        let (x, y, z, back) := Bitaid.Capture.grid k s g
        IO.println s!"{k} {s} {g} {x} {y} {z} {back}"
"""

PRE = """
use std::collections::BTreeMap;
const BPS_TOTAL:u16 = 10000;
const MAX_MONITORING_WAIT_SECS:u64 = 21600;
#[derive(Clone,Copy,Debug,PartialEq,Eq)]
pub enum PackageCode {PersonalSecurity}
struct MultiSourcePackagePots {
    code: PackageCode, reward_total:u64, bounty_total:u64,
    intervention_bounty:u64, documentation_bounty:u64,
}
"""
MAIN = """
fn exact(f:Frac)->u128 { assert_eq!(f.num % f.den,0); f.num/f.den }
fn main(){
    use ApprehensionTier as T;
    let pkg=MultiSourcePackagePots{code:PackageCode::PersonalSecurity,reward_total:200000000,
        bounty_total:10000,intervention_bounty:6000,documentation_bounty:4000};
    for k in 0..19 {
        let view=|restrained,began_secs| MonitoringView{restrained,began_secs};
        let interval=|duration_secs,views,declared_system,undeclared_system|
            MonitoringInterval{duration_secs,views,declared_system,undeclared_system};
        let one=|| BTreeMap::from([(1,view(false,0))]);
        let both=|a,b| BTreeMap::from([(0,a),(1,b)]);
        let iv=match k {
            9=>vec![interval(4,one(),false,false)],
            10=>vec![interval(4,one(),true,false)],
            11=>vec![interval(1,one(),false,false),interval(3,BTreeMap::new(),false,true)],
            12=>vec![interval(4,both(view(true,1),view(false,0)),false,false)],
            13=>vec![interval(4,both(view(false,0),view(false,0)),false,false)],
            15=>vec![interval(4,both(view(false,1),view(false,0)),false,false)],
            16=>vec![interval(4,one(),false,true)],
            17=>vec![interval(0,one(),false,false)],
            18=>vec![interval(21600,both(view(true,0),view(true,1)),false,false)],
            _=>vec![],
        };
        let tier=match k {0..=3=>T::None,4..=7=>T::Identification,8|14=>T::Restraint,_=>T::Transfer};
        let outcome=|tier,monitoring_intervals| AggressorOutcome{
            tier,attempt:(3..=7).contains(&k),signed:k!=5,killed:k==6,released:k==7,
            identifiers:BTreeMap::from([(1,2)]),apprehenders:BTreeMap::from([(0,2)]),
            monitoring_intervals,monitoring_clips:vec![]};
        let mut ags=if k<2 {vec![]} else {vec![outcome(tier,iv)]};
        if k==14 {ags.push(outcome(T::Identification,vec![]));}
        let state=match k {0=>AggressorState::None,1=>AggressorState::Uncertain,_=>AggressorState::Proven};
        let b=PackageBallot{code:pkg.code,intervention_weights:BTreeMap::from([(0,2)]),
            documentation_grades:BTreeMap::from([(1,2)]),
            objectives:vec![ObjectiveOutcome::Equal{units:vec![UnitOutcome{
                applicable:true,achieved:true,good_faith_eligible:false,contributors:BTreeMap::from([(2,1)])}]}],
            apprehension:Some(ApprehensionBallot{aggressor:state,aggressors:ags})};
        for s in [0,1,2500,4999,5000] {
            for g in 0..=100 {
                let (bo,bu,r,u,eb,er)=compute_package_shares(&pkg,&b,3,g,s).unwrap();
                assert_eq!(bo.into_iter().map(exact).collect::<Vec<_>>(),[6000,4000,0]);
                assert_eq!((exact(bu),exact(eb)),(0,10000));
                let paid=r.iter().copied().map(exact).sum::<u128>();
                assert_eq!(paid,exact(er));
                assert_eq!(paid+exact(u),200000000);
                println!("{k} {s} {g} {} {} {} {}",exact(r[0]),exact(r[1]),exact(r[2]),exact(u));
            }
        }
    }
}
"""


def harness(data):
    if sha256(data).hexdigest() != DIGEST:
        raise ValueError("Unexpected packages.rs. Check revision and LF endings.")
    lines = data.decode().splitlines()
    # Keep production types without serde attributes and retain helper bodies verbatim.
    parts = [PRE]
    for lo, hi in [(1096,1135),(1139,1168),(1316,1337),(1441,1445),(1471,1481)]:
        for line in lines[lo-1:hi]:
            if line.strip().startswith('#['):
                continue
            if line.startswith(('pub enum ', 'pub struct ')):
                parts.append('#[derive(Clone,Copy,Debug,PartialEq,Eq)]' if line.startswith(('pub enum AggressorState', 'pub enum ApprehensionTier')) else '#[derive(Clone,Debug,PartialEq,Eq)]')
            parts.append(line)
    for lo, hi in [(1515,1602),(1633,1652),(1700,1754),(1849,2060)]:
        parts.extend(lines[lo-1:hi])
    return '\n'.join(parts + [MAIN])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('repo', type=Path)
    parser.add_argument('--lean', default='lean')
    args = parser.parse_args()
    rust = harness((args.repo/'crates/bitaid-core/src/packages.rs').read_bytes())
    with TemporaryDirectory() as tmp:
        work = Path(tmp)
        env = dict(os.environ, LEAN_PATH=tmp)
        (work/'Capture.lean').write_bytes((ROOT/'Capture.lean').read_bytes())
        (work/'Grid.lean').write_text(LEAN, encoding='utf8')
        (work/'test.rs').write_text(rust, encoding='utf8')
        exe = work / ('test.exe' if os.name == 'nt' else 'test')
        sp.run(['rustc','--edition=2021','-C','overflow-checks=yes','test.rs','-o',exe],cwd=tmp,check=True)
        sp.run([args.lean,'-DwarningAsError=true','-o','Capture.olean','Capture.lean'],cwd=tmp,env=env,check=True)
        want = sp.check_output([args.lean,'-DwarningAsError=true','--run','Grid.lean'],cwd=tmp,env=env,text=True).splitlines()
        got = sp.check_output([exe],cwd=tmp,text=True).splitlines()
        if len(got) != 19*5*101 or len(want) != len(got) or len({tuple(row.split()[:3]) for row in got}) != len(got):
            raise ValueError('incomplete grid')
        for x,y in zip(want,got):
            if x != y:
                raise ValueError(f'Lean {x} vs Rust {y}')
        print(len(got), 'capture vectors matched, including bounty and reward accounting')


if __name__ == '__main__':
    main()
