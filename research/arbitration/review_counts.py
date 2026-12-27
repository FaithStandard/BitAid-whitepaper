"""Exact enumeration for the binary, fixed-electorate sensitivity examples.
Run with Python 3.9+ from this directory. No dependencies or network.
"""
from fractions import Fraction
from itertools import combinations
from math import comb
from collections import defaultdict


def groups(e, whole=False):
    if e < 12:
        raise ValueError("no expansion on this unchanged electorate")
    b = e if whole else min(90, 4*e//5)
    assert 12 <= e and b <= 90
    g = [(b-3)*w//87 for w in (27,30,30)]
    for i, limit in enumerate((27,30,30)):
        g[i] += min(limit-g[i], b-3-sum(g))
    assert sum(g) == b-3
    return (3, *g)


def exact(e, k, whole=False):
    # Count the C(e,k) placements of supporters in a random permutation.
    # At every checkpoint suffix positions include unselected members.
    sizes = groups(e, whole)
    b = sum(sizes)
    assert 0 <= k <= e
    states = {0: 1}
    n = 0
    stops = []
    for i, size in enumerate(sizes):
        nxt = defaultdict(int)
        stopped = 0
        n += size
        for yes, weight in states.items():
            for new in range(size+1):
                y = yes+new
                if not 0 <= k-y <= e-n:
                    continue
                count = weight*comb(size,new)
                if (i == 0 and not y) or (i in (1,2) and 2*y < n):
                    stopped += count*comb(e-n,k-y)
                else:
                    nxt[y] += count
        stops.append(stopped)
        states = nxt
    weights = {v:w*comb(e-b,k-v) for v,w in states.items()}
    total = comb(e,k)
    assert sum(stops)+sum(weights.values()) == total
    tail = lambda t: Fraction(sum(w for v,w in weights.items() if v>=t), total)
    return tail((2*b+2)//3), tail(max(24,(4*b+4)//5))


def brute(e, k):
    # Independent small-pool cross-check of all seat placements for E=12.
    assert e == 12 and groups(e) == (3,2,2,2)
    yes = 0
    for positions in combinations(range(e), k):
        a,b,c,d = [sum(p<n for p in positions) for n in (3,5,7,9)]
        yes += a>=1 and b>=3 and c>=4 and d>=6
    return Fraction(yes,comb(e,k)), Fraction(0)


def checks():
    for k in range(13):
        assert exact(12,k) == brute(12,k)
    assert groups(28) == (3,7,6,6)
    assert groups(40) == (3,9,10,10)
    assert groups(113) == (3,27,30,30)
    for e in range(12,251):
        b=sum(groups(e))
        assert (b>=24) == (e>=30)
        assert exact(e,0) == (0,0)
        assert exact(e,e) == (1,int(e>=30))
    for e in range(1,51):
        for k in range(e+1):
            for b in range(e+1):
                feasible=[v for v in range(b+1) if v<=k and b-v<=e-k]
                assert feasible==list(range(max(0,b-(e-k)),min(k,b)+1))
    # With one opening per 1008 blocks and one extra annually, no exits.
    n=50
    for _ in range(52560//1008+1):
        n+=max(1,n*6//10000)
    assert n==103


if __name__ == "__main__":
    checks()
    print("All checks passed. Percentages conditional on review starting.")
    print("E K groups overturn% expulsion-tally%")
    for e,k in [(28,16),(28,24),(28,28),(30,24),(47,25),(197,102),(197,95),(997,510),(997,797)]:
        for whole in ([False,True] if e==28 else [False]):
            print(e,k,groups(e,whole), *[f"{float(x*100):.9g}" for x in exact(e,k,whole)])
