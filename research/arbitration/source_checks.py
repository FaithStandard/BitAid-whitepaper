"""Compare SP1 draws and script amounts with isolated helpers from a2df002."""
import argparse
from hashlib import sha256
import os
from pathlib import Path
import subprocess as sp
import sys
from tempfile import TemporaryDirectory

sys.dont_write_bytecode = True
from compare import extract

ROOT = Path(__file__).resolve().parent
PINS = {
    'packages.rs': 'bf8f698573df6f8d849cf868b0c48aa281a848e7af0218ce780849c7b37ff5a6',
    'settle.rs': '91ef709e34cc78088f844c5269d5f9a780b49f00bca318ab052b976d538a3c19',
}

LEAN = """
import Sources
open Bitaid.Sources Bitaid.Payout

def main : IO Unit := do
  for a in [0,1,329,1001] do
    for b in [0,1,330,1001] do
      for n in [0,1,2,657,658,659,660,2001,2002,2003,4004,4005] do
        let rows := ledger n [⟨0,9,2*a⟩,⟨1,8,2*b⟩]
        if n > 2*(a+b) then
          IO.println s!"D {a} {b} {n} reject"
        else
          IO.println s!"D {a} {b} {n} {rows.map Entry.refund}"
  for a in [0,1,329,330,670,671,1000] do
    for b in [0,1,329,330,670,671,1000] do
      for r in [0,1,329,330,670,671,1000] do
        for t in [7,8] do
          for s in [7,8,9] do
            let raw := route (fun i => if i == 0 then 7 else t) [(0,a),(1,b)] s r
            let paid := consolidate 330 (order (fun x y => decide (x.2 ≥ y.2)) raw)
            IO.println s!"R {a} {b} {r} {t} {s} {[7,8,9].map (amount paid)}"
  let each := splitPot 1001 [(0,1),(1,1),(2,0)]
  IO.println s!"I {amount each 0 * 2} {amount each 1 * 2}"
  let solo := splitPot 1001 [(0,0),(1,1001),(2,1001)]
  let both := splitPot 2002 [(0,1001),(1,1001),(2,2002)]
  IO.println s!"P {amount solo 1} {amount both 1}"
"""

RUST = """
struct Parties { responders: Vec<u32> }
struct Shares { seat_reward_sats: Vec<u64>, unearned_reward: u64 }
fn route(parties: Parties, s: Shares, refund_spk: u32) -> Vec<(u64,u32)> {
    // REWARD
    reward
}

fn main() {
    use SourceId::{Caller, InsurerLayer};
    let layer = InsurerLayer(0);
    for a in [0,1,329,1001] {
        for b in [0,1,330,1001] {
            for n in [0,1,2,657,658,659,660,2001,2002,2003,4004,4005] {
                let mut refunds = BTreeMap::new();
                let mut seats = BTreeMap::new();
                let result = allocate_pot_to_sources(&[(Caller,a),(layer,b)],
                    &[Frac::new(n,2).unwrap()], &mut seats, &mut refunds);
                if let Err(e) = result {
                    assert_eq!(e,"SP1 net earned amount exceeds committed sources");
                    println!("D {a} {b} {n} reject");
                } else {
                    let left = [Caller,layer].map(|id| {
                        let f = refunds.get(&id).copied().unwrap_or(Frac::ZERO);
                        let d = seats.get(&id).map_or(Frac::ZERO, |v| v[0]);
                        assert_eq!(f.add(d).unwrap(),Frac::int(if id==Caller {a} else {b}));
                        assert_eq!(2*f.num%f.den,0);
                        2*f.num/f.den
                    });
                    println!("D {a} {b} {n} {left:?}");
                }
            }
        }
    }
    let grid = [0,1,329,330,670,671,1000];
    for a in grid { for b in grid { for r in grid {
        for t in [7,8] { for s in [7,8,9] {
            let paid = route(Parties{responders:vec![7,t]},
                Shares{seat_reward_sats:vec![a,b],unearned_reward:r},s);
            let sums = [7,8,9].map(|k| paid.iter().filter(|x| x.1==k).map(|x| x.0).sum::<u64>());
            assert_eq!(sums.iter().sum::<u64>(),a+b+r);
            println!("R {a} {b} {r} {t} {s} {sums:?}");
        }}
    }}}
    let mut seats = BTreeMap::new();
    let mut refunds = BTreeMap::new();
    allocate_pot_to_sources(&[(Caller,1001),(layer,1001)], &[Frac::int(1001);2],
        &mut seats,&mut refunds).unwrap();
    let mut totals = [0,0];
    for id in [Caller,layer] {
        let mut row = seats[&id].clone();
        row.push(*refunds.get(&id).unwrap_or(&Frac::ZERO));
        let out = round_frac_slice(1001,&row).unwrap();
        for i in 0..2 { totals[i] += out[i]; }
    }
    println!("I {} {}",totals[0],totals[1]);
    seats.clear();
    refunds.clear();
    let mut amounts = vec![];
    for i in [1,0] {
        let mut shares = [Frac::ZERO;2];
        shares[i] = Frac::new(1001,2).unwrap();
        allocate_pot_to_sources(&[(Caller,1001)], &shares,&mut seats,&mut refunds).unwrap();
        let mut row = seats[&Caller].clone();
        row.push(refunds[&Caller]);
        amounts.push(round_frac_slice(1001*(2-i as u64),&row).unwrap()[1]);
    }
    println!("P {} {}",amounts[0],amounts[1]);
}
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='pinned prototype checkout root')
    parser.add_argument('--lean', default='lean')
    parser.add_argument('--rustc', default='rustc', help='native Rust compiler')
    args = parser.parse_args()
    core = args.source / 'crates/bitaid-core/src'
    node = args.source / 'crates/bitaid-node/src'

    def section(folder, name, first, last):
        data = (folder / name).read_bytes()
        if sha256(data).hexdigest() != PINS[name]:
            raise ValueError(f'Unexpected bytes in {name}')
        return '\n'.join(data.decode().splitlines()[first-1:last]) + '\n'

    rust = 'use std::collections::BTreeMap;\ntype ScriptBuf=u32;\n'
    rust += '#[derive(Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord)]\n'
    for start, end in [(137,140),(1515,1602),(1656,1698),(2062,2100)]:
        rust += section(core, 'packages.rs', start, end)
    rust += extract(core, 'payouts.rs', 11, 11) + extract(core, 'payouts.rs', 116, 147)
    rust += RUST.replace('// REWARD', section(node, 'settle.rs', 1025, 1034))
    with TemporaryDirectory() as tmp:
        work = Path(tmp)
        env = dict(os.environ, LEAN_PATH=tmp)
        for name in ('Payout', 'Dust', 'SeatOrder', 'Sources'):
            src = name + '.lean'
            (work/src).write_bytes((ROOT/src).read_bytes())
            sp.run([args.lean, '-DwarningAsError=true', '-o', name+'.olean', src],
                   cwd=tmp, env=env, check=True)
        (work/'Generate.lean').write_text(LEAN, encoding='utf8')
        (work/'test.rs').write_text(rust, encoding='utf8')
        exe = work / ('test.exe' if os.name == 'nt' else 'test')
        sp.run([args.rustc, '--edition=2021', 'test.rs', '-o', exe], cwd=tmp, check=True)
        want = sp.check_output([args.lean, '-DwarningAsError=true', '--run', 'Generate.lean'],
                               cwd=tmp, env=env, text=True).splitlines()
        got = sp.check_output([exe], cwd=tmp, text=True).splitlines()
        if len(got) != 2252 or len(set(got)) != 2252 or len(want) != len(got):
            raise ValueError('incomplete grid')
        for x, y in zip(want, got):
            if x != y:
                raise ValueError(f'Lean {x} vs Rust {y}')
        print('192 funding and 2058 script vectors matched, including', got[got.index(
            'R 671 0 329 8 9 [1000, 0, 0]')])
        print('Independent source rounding and shared package rounding:', *got[-2:])


if __name__ == '__main__':
    main()
