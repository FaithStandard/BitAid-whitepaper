"""Boundary checks for PR #19. Pass a prototype Git checkout for Rust comparisons."""
import argparse
from pathlib import Path
import subprocess as sp
from tempfile import TemporaryDirectory

REV = "702d0298a66368b325a42ade0dcf9d44064eb0db"
DUST = 330


def congestion(fee, ticks):
    for i in range(ticks):
        rate = 25000 >> min(i // 56, 30)
        if rate:
            fee += max(1, fee * rate // 1000000)
    return fee


def payments(value, weights):
    weights = weights if any(weights) else [1] * len(weights)
    paid = [value * w // sum(weights) for w in weights]
    winner = max((i for i, w in enumerate(weights) if w), key=paid.__getitem__)
    for i, x in enumerate(paid):
        if i != winner and x < DUST:
            paid[i] = 0
    paid[winner] += value - sum(paid)
    return [(x, i) for i, x in enumerate(paid) if x or i == winner]


def cases():
    for fee in (1, 40, 330, 1000, 100000):
        for ticks in (1, 55, 56, 57, 112, 840, 841):
            yield f"market {fee} {ticks} {congestion(fee, ticks)}"
    for value in (1, 329, 330, 659, 660, 661, 999, 1001, 100003):
        for weights in ([0, 0, 0], [1, 1, 0], [0, 1, 2], [3, 1, 1]):
            rows = payments(value, weights)
            assert sum(x for x, _ in rows) == value
            yield f"weights {value} {weights} {rows}"
    # One keeper. The deposit funds 20 nominal slots, only one has a bond.
    first = 100000 // 20
    cap = 500000 - first
    for rest in (0, 1, 20, 329, 330, 331):
        final = first + cap + (rest if rest < DUST else 0)
        yield f"keeper {first} {cap} {rest} {final}"
    yield "grace 18 54"
    yield "reset 0"


def body(source, name):
    start = source.index("fn " + name + "(")
    return source[start:source.index("\n}", start) + 2]


def harness(read):
    market = read("node", "market")
    payouts = read("core", "payouts")
    live = read("node", "stall_live")
    arb = read("node", "arb")
    assert "pub const SLOTS: usize = 20;" in live
    assert "pub const DUST: u64 = 330;" in payouts
    dist = body(arb, "dist_tx_from")
    merge = dist[dist.index("    let mut merged"):dist.index("    let mut output:")]
    return market + """
type ScriptBuf = usize;
const DUST: u64 = 330;
const SLOTS: usize = 20;
mod bitaid_core { pub mod payouts { pub const DUST: u64 = 330; } }
use bitaid_core::payouts;
""" + body(payouts, "by_weights") + "\n" + body(live, "slot_budgets") + "\n" + body(live, "keepers_shares") + """
fn dist(ins: &[(usize,u64)], outs: Vec<(u64,ScriptBuf)>) -> Vec<(u64,ScriptBuf)> {
""" + merge + """
    merged
}
fn load(fee:u64, bid:u64) -> Market {
    let mut m = Market::new(fee, 0);
    m.post(Bid { case:"x".into(), fee:bid, weight:2, posted_at:0, last_hearing:100000 });
    m
}
fn main() {
    for f in [1,40,330,1000,100000] {
        for t in [1,55,56,57,112,840,841] {
            let mut m = load(f, 100000000);
            m.advance(t*18,1);
            println!("market {f} {t} {}",m.fee);
        }
    }
    for v in [1,329,330,659,660,661,999,1001,100003] {
        for w in [[0,0,0],[1,1,0],[0,1,2],[3,1,1]] {
            println!("weights {v} {w:?} {:?}",by_weights(v,&w,&[0,1,2]));
        }
    }
    let first = slot_budgets(100000,&[500000])[0];
    for extra in [0,1,20,329,330,331] {
        let left = 500000-first+extra;
        let (x,r) = keepers_shares(left,&[500000-first]);
        assert_eq!(x[0]+r,left);
        assert!(first+x[0]<=500000);
        let mut outs = vec![(x[0],0)];
        if r>0 { outs.push((r,1)); }
        let rows = dist(&[(0,left)],outs);
        assert_eq!(rows.iter().map(|x| x.0).sum::<u64>(),left);
        println!("keeper {first} {} {r} {}",x[0],first+rows[0].0);
    }
    let mut m = load(1000,1000);
    assert!(matches!(m.advance(18,1).first(),Some(Event::Graced{until:54,..})));
    m.advance(53,1);
    assert!(m.is_active("x"));
    m.advance(54,1);
    assert!(m.is_standby("x"));
    println!("grace 18 54");
    let mut m = load(1000,100000000);
    m.advance(1008,1);
    assert_eq!(m.over_steps,56);
    m.advance(1026,2);
    println!("reset {}",m.over_steps);
}
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("repo", nargs="?")
    args = parser.parse_args()
    expected = list(cases())
    assert payments(661, [1, 1, 0]) == [(331, 0), (330, 1)]
    assert "keeper 5000 495000 20 500020" in expected
    assert congestion(1, 56) > 16
    for fee in (1, 40, 330, 1000, 100000):
        print(f"Start {fee}, week one {congestion(fee,56)}, week 15 {congestion(fee,840)}")
    if not args.repo:
        print("Python only. Rust comparisons skipped.")
        return

    def read(crate, name):
        path = f"crates/bitaid-{crate}/src/{name}.rs"
        return sp.check_output(["git", "-C", args.repo, "show", f"{REV}:{path}"]).decode()

    with TemporaryDirectory() as tmp:
        src = Path(tmp) / "probe.rs"
        src.write_text(harness(read), encoding="utf8")
        exe = src.with_suffix(".exe")
        sp.run(["rustc", "--edition=2021", "-C", "overflow-checks=yes", src, "-o", exe], check=True)
        actual = sp.check_output([exe], text=True).splitlines()
        if actual != expected:
            raise SystemExit(f"Rust mismatch\n{actual}\nexpected\n{expected}")
        print(f"Matched {len(actual)} rows including known discrepancies at {REV}")


if __name__ == "__main__":
    main()
