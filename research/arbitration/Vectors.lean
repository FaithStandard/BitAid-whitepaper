import Deposit
import Quorums

open Bitaid.Deposit Bitaid.Doors

def emit (ns : List Nat) : IO Unit := IO.println (String.intercalate " " (ns.map toString))

def main : IO Unit := do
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
