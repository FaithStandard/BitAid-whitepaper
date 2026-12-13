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
    """Shared liability buffer plus personal bond. No separate fee reserve.
    Seizure overlaps indemnity. Fine and fees are additional and distinct.
    Fees here are senior to the dedicated retention fine within the residual.
    """
    eligible = min(buffer, cap)
    available = eligible + bond
    paid = allocate(available, claims)
    awards = sum(paid.values())
    covered = min(available, max(awards, seizure))
    from_buffer = min(covered, eligible)
    from_bond = min(bond, covered - from_buffer + fine + fees)
    total = from_bond + from_buffer
    return (paid, total - awards, buffer - from_buffer, bond - from_bond,
            sum(claims.values()) - awards)


def authorized(units, exposure, minimum):
    return bool(units) and min(units) >= max(2 * exposure, minimum)


def seat_capital(seats, v, penalty, fraction=100, conflicts=(), held=()):
    """Rows are (personal sats, supplement sats, sponsor group, dedicated outpoint).
    Caller supplies verified affiliations and only live dedicated supplements.
    """
    required = max(2 * v, penalty)
    if not seats or not 1 <= fraction <= 100:
        return False
    floor = max(penalty, (fraction * required + 99) // 100)
    groups, used = set(conflicts), set(held)
    for personal, extra, sponsor, outpoint in seats:
        if personal < floor or extra < 0 or personal + extra < required:
            return False
        if extra:
            if not sponsor or not outpoint or sponsor in groups or outpoint in used:
                return False
            groups.add(sponsor)
            used.add(outpoint)
    return True


def scaled_floor(v, n, penalty):
    # Simulation comparator only.
    quorum = (2 * n + 2) // 3
    return max(penalty, (4 * v + quorum - 1) // quorum)


def released(final, appeal_open, unpaid, draw):
    return (final and not appeal_open and not unpaid
            and draw in ("passed_over", "automatic_review_complete"))


def effective(roster, signed_roster, complete):
    return bool(roster) and roster == signed_roster and complete


def resume(votes, height, deadline, funded):
    if height < deadline:
        return votes, "same_draw", False
    return votes, "fresh_draw" if funded else "await_funding", True


def recovery(fees, lapsed, confirmed):
    # Fully funded seizure. Lapse is per payment, not per successor.
    return (fees, 0 if lapsed else 3 * fees) if confirmed else (0, 0)


def eligible(layers, retired, punitive=False):
    """Layers in acceptance order. Freeze punitive eligibility at layer 0."""
    choices = layers[:1] if punitive else layers
    return next((u for u in choices if u not in retired), None)


def package_ok(inputs, parent_output, replicated, cold_delay):
    """Structural check only. No script interpreter or mempool simulation."""
    return inputs == [parent_output] and replicated and cold_delay == 65535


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

    def test_routine_debits_preserve_shared_input(self):
        self.assertEqual(settle(10*BTC, BTC, 8000, {}, fine=5000, fees=1000),
                         ({}, 6000, 10*BTC, 2000, 0))
        self.assertEqual(settle(10*BTC, BTC, 0, {}, fine=5000)[2], 10*BTC)
        self.assertEqual(settle(10*BTC, BTC, 8000, {1: 100}, fine=5000)[2],
                         10*BTC - 100)

    def test_successor_is_not_punitive(self):
        retired = {"u0"}
        for client in (["u0", "u1"], ["u0", "u2"]):
            self.assertEqual(eligible(client, retired), client[1])
            self.assertIsNone(eligible(client, retired, punitive=True))
        self.assertIsNone(eligible(["u0"], retired))
        self.assertEqual(eligible(["fresh"], retired), "fresh")

    def test_sponsors(self):
        panel = [(10, 10, "X", "a"), (10, 10, "Y", "b"), (20, 0, None, None)]
        self.assertTrue(seat_capital(panel, 10, 5, 50))
        self.assertFalse(seat_capital(panel, 10, 5))  # uncalibrated
        self.assertFalse(seat_capital(panel, 10, 11, 50))
        self.assertFalse(seat_capital(panel, 10, 5, 50, conflicts=["X"]))
        self.assertFalse(seat_capital(panel, 10, 5, 50, held=["a"]))
        for row in [(10, 10, "Y", "a"), (10, 10, "X", "b"), (9, 11, "Y", "b")]:
            self.assertFalse(seat_capital([panel[0], row, panel[2]], 10, 5, 50))

    def test_release(self):
        for draw in ("passed_over", "automatic_review_complete"):
            self.assertTrue(released(True, False, False, draw))
            for args in [(False, False, False), (True, True, False), (True, False, True)]:
                self.assertFalse(released(*args, draw))

    def test_unappealed_ruling(self):
        for draw in ("pending", "selected", "expanded", "unknown"):
            self.assertFalse(released(True, False, False, draw))

    def test_roster_gate(self):
        self.assertFalse(effective((), (), True))
        self.assertFalse(effective(("a", "b"), ("a", "c"), True))
        self.assertFalse(effective(("a", "b"), ("a", "b"), False))
        self.assertTrue(effective(("a", "b"), ("a", "b"), True))

    def test_flag_expiry(self):
        votes = (True, False, None)
        self.assertEqual(resume(votes, 99, 100, True), (votes, "same_draw", False))
        self.assertEqual(resume(votes, 100, 100, False), (votes, "await_funding", True))
        self.assertEqual(resume(votes, 120, 100, True), (votes, "fresh_draw", True))

    def test_payer_premium(self):
        self.assertEqual(recovery(3, True, True), (3, 0))
        self.assertEqual(recovery(27, False, True), (27, 81))
        self.assertEqual(recovery(3, False, False), (0, 0))

    def test_scaling_comparator(self):
        self.assertEqual(scaled_floor(100*BTC, 30, 0), 20*BTC)
        for n in (3, 7, 15, 30, 31, 63, 90):
            q = (2*n+2)//3
            k = scaled_floor(100*BTC+1, n, 0)
            self.assertLess((k-1)*q, 4*(100*BTC+1))
            self.assertGreaterEqual(k*q, 4*(100*BTC+1))

    def test_parent_policy(self):
        self.assertTrue(package_ok(["protected"], "protected", True, 65535))
        self.assertFalse(package_ok(["protected", "fee"], "protected", True, 65535))
        self.assertFalse(package_ok(["protected"], "protected", False, 65535))
        self.assertFalse(package_ok(["protected"], "protected", True, 0))

    def test_sliced_counts(self):
        def routes(n, t):
            return n + 3 + 1 + t*(n+1) + 1 + t*(2*n+1) + 5
        self.assertEqual([routes(n, 10) for n in (5, 8, 10)], [185, 278, 340])
        self.assertEqual(routes(5, 20), 355)

    def test_conservation(self):
        rng = Random(66)
        for _ in range(10000):
            buf, cap, bond, seizure, fine, fees = (rng.randrange(10**9) for _ in range(6))
            claims = {k: rng.randrange(10**9) for k in range(5)}
            paid, residual, b, p, short = settle(buf, cap, bond, claims, seizure, fine, fees)
            self.assertLessEqual(buf - b, max(sum(paid.values()), seizure))
            self.assertEqual(sum(paid.values()) + residual + b + p, buf + bond)
            self.assertEqual(sum(paid.values()), min(sum(claims.values()), min(buf, cap) + bond))
            self.assertEqual(sum(paid.values()) + short, sum(claims.values()))
            self.assertTrue(all(0 <= v <= claims[k] for k, v in paid.items()))
            self.assertTrue(0 <= buf - b <= cap and 0 <= p <= bond and residual >= 0)


if __name__ == "__main__":
    unittest.main()
