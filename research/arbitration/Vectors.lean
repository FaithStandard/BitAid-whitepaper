import Deposit
import Collateral
import Quorums
import Schedule

open Bitaid.Deposit Bitaid.Doors

def emit (ns : List Nat) : IO Unit := IO.println (String.intercalate " " (ns.map toString))

def main : IO Unit := do
  for e in [0:1001] do
    let s := Bitaid.Schedule.schedule e
    emit [e, s.first, s.second, s.third, Bitaid.Schedule.size s, Bitaid.Schedule.expel s]
  let edges := [0,1,329,330,331,659,660,700,900,990,99800,100000]
  for available in edges do
    for wanted in edges do
      for k in [0,1,2,3,5] do
        let x := Bitaid.Collateral.draw available wanted k
        emit [available,wanted,k,x,if x = 0 then 0 else available-x]
  for n in [1:257] do
    emit [n, preferred n, ordinary n]
  for d in [0,1,329,330,331,659,660,991,6599,6600,6601,80000,80001,100000,100001] do
    for (f,g) in [(0,0),(1,329),(330,660),(20000,0),(60000,60000)] do
      for k in [0,1,9,10,19,20] do
        for cap in [329,330,3999,4000,500000] do
          let costs := fees d [f,g]
          let limitAt := fun i => if i < k then cap else 0
          let amounts := (List.range 20).map fun i => award (budget costs.2 i) (limitAt i)
          emit ([d,f,g,k,cap,costs.1,refund costs.2 limitAt] ++ amounts)
