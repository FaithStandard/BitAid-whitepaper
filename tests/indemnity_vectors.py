"""Reference checks for PR #66. Integer sats, no chain access or transaction fees.
Run with python3 tests/indemnity_vectors.py. These model the proposed spec,
not prototype behavior, signature checks, relay policy or consensus.
"""
import unittest
from itertools import permutations
from random import Random

BTC = 100_000_000


def allocate(available, claims):
    """One priority class, keyed by canonical seat, after specific cover."""
    total = sum(claims.values())
    if not total:
        return dict.fromkeys(claims, 0)
    budget = min(available, total)
    split = {k: divmod(budget * v, total) for k, v in claims.items()}
    ranked = sorted(split, key=lambda k: (-split[k][1], k))
    extra = set(ranked[:budget - sum(q for q, _ in split.values())])
    return {k: q + int(k in extra) for k, (q, _) in split.items()}


def settle(buffer, cap, bond, claims, seizure=0, fine=0, fees=0):
    """One common liability buffer and bond, same exposure for all debits.
    Seizure overlaps indemnity. Fine and fees are additional and distinct.
    Fees here are senior to the dedicated retention fine within the residual.
    """
    eligible = min(buffer, cap)
    available = eligible + bond
    paid = allocate(available, claims)
    awards = sum(paid.values())
    total = min(available, max(awards, seizure) + fine + fees)
    from_buffer = min(total, eligible)
    from_bond = total - from_buffer
    return (paid, total - awards, buffer - from_buffer, bond - from_bond,
            sum(claims.values()) - awards)


def authorized(units, exposure, minimum):
    return bool(units) and min(units) >= max(2 * exposure, minimum)


class Indemnity(unittest.TestCase):
    def test_sub_step_award(self):
        amount = BTC // 5
        self.assertEqual(amount // (10 * BTC // 40), 0)
        self.assertEqual(settle(0, 0, 10 * BTC, {1: amount}),
                         ({1: amount}, 0, 0, 10 * BTC - amount, 0))

    def test_shared_buffer(self):
        self.assertEqual(settle(100 * BTC, BTC, 0, {1: BTC}),
                         ({1: BTC}, 0, 99 * BTC, 0, 0))

    def test_large_forfeiture(self):
        award = BTC // 5
        self.assertEqual(settle(0, 0, 10 * BTC, {2: award}, 5 * BTC),
                         ({2: award}, 5 * BTC - award, 0, 5 * BTC, 0))

    def test_buffer_first(self):
        for buf, bond, expected in [(0, 10, (0, 0, 25)), (20, 10, (0, 0, 5)),
                                    (20, 20, (0, 5, 0)), (30, 10, (0, 5, 0)),
                                    (50, 10, (15, 10, 0))]:
            self.assertEqual(settle(buf, buf, bond, {1: 35})[2:], expected)

    def test_multiple_claimants(self):
        for order in permutations([(1, 4), (2, 4), (3, 2)]):
            self.assertEqual(allocate(6, dict(order)), {1: 3, 2: 2, 3: 1})

    def test_q4_once(self):
        q4 = 100_001 // (2 * 3)
        self.assertEqual(settle(0, 0, BTC, {}, fine=q4)[1], q4)
        self.assertEqual(settle(0, 0, BTC, {1: 5000}, fine=q4, fees=500),
                         ({1: 5000}, q4 + 500, 0, BTC - 5500 - q4, 0))

    def test_exposure(self):
        self.assertFalse(authorized([10, 10, 10], 30, 1))
        self.assertFalse(authorized([60, 59, 61], 30, 1))
        self.assertTrue(authorized([60, 60, 60], 30, 1))
        self.assertFalse(authorized([60]*3, 30, 61))

    def test_route_count(self):
        self.assertEqual((1 + 1 + 5 + 1) + (2 * 126 + 1) + (126 + 1), 388)

    def test_conservation(self):
        rng = Random(66)
        for _ in range(10000):
            buf, cap, bond, seizure, fine, fees = (rng.randrange(10**9) for _ in range(6))
            claims = {k: rng.randrange(10**9) for k in range(5)}
            paid, residual, b, p, short = settle(buf, cap, bond, claims, seizure, fine, fees)
            self.assertEqual(sum(paid.values()) + residual + b + p, buf + bond)
            self.assertEqual(sum(paid.values()), min(sum(claims.values()), min(buf, cap) + bond))
            self.assertEqual(sum(paid.values()) + short, sum(claims.values()))
            self.assertTrue(all(0 <= v <= claims[k] for k, v in paid.items()))
            self.assertTrue(0 <= buf - b <= cap and 0 <= p <= bond and residual >= 0)


if __name__ == "__main__":
    unittest.main()
