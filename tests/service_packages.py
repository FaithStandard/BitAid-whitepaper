"""SP1 arithmetic examples only. No signing, script, network or wallet code."""
import unittest


def split(total, weights):
    if type(total) is not int or total < 0 or not weights:
        raise ValueError
    if any(type(w) is not int or w < 0 for w in weights.values()):
        raise ValueError
    denom = sum(weights.values())
    if not denom:
        raise ValueError
    result = {k: total * w // denom for k, w in weights.items()}
    ranked = sorted(weights, key=lambda k: (-(total * weights[k] % denom), k))
    for k in ranked[:total - sum(result.values())]:
        result[k] += 1
    return result


def reserve(entries):
    seen = set()
    for outpoint, package, scope, role, allowed_role in entries:
        if outpoint in seen or package not in scope or role != allowed_role:
            raise ValueError
        seen.add(outpoint)


def settle(sources, earned):
    """Sources already in caller-first eligible order, one package and pot."""
    if earned < 0 or any(v < 0 for v in sources) or earned > sum(sources):
        raise ValueError
    left = []
    for value in sources:
        draw = min(value, earned)
        earned -= draw
        left.append(value - draw)
    return left


def check_codes(codes):
    """Known codes in increasing order. 09 never beside 01 or 02 for the same people."""
    if list(codes) != sorted(set(codes)) or any(c not in range(1, 10) for c in codes):
        raise ValueError
    if 9 in codes and {1, 2} & set(codes):
        raise ValueError


def check_share(codes, share_bps):
    """Only package 01 has an apprehension share."""
    if not 0 <= share_bps <= 5000 or (share_bps and 1 not in codes):
        raise ValueError


def layer_covers(share_bps, good_faith, max_share_bps, max_good_faith):
    return share_bps <= max_share_bps and good_faith <= max_good_faith


class Packages(unittest.TestCase):
    def test_farm(self):
        self.assertEqual(split(100000, {4: 5000, 7: 5000}), {4: 50000, 7: 50000})
        self.assertEqual(settle([50000, 450000], 500000), [0, 0])
        self.assertEqual(settle([50000, 150000], 100000), [0, 100000])

    def test_reserved_balance(self):
        self.assertEqual(split(300000, {3: 1, 4: 1}), {3: 150000, 4: 150000})
        with self.assertRaises(ValueError):
            reserve([("u", p, {3, 4}, "offer", "offer") for p in (3, 4)])

    def test_scope_and_role(self):
        for scope, role in [({1}, "offer"), ({4}, "liability"), (set(), "offer")]:
            with self.assertRaises(ValueError):
                reserve([("u", 4, scope, role, "offer")])

    def test_no_answer(self):
        self.assertEqual(settle([5, 11], 0), [5, 11])
        with self.assertRaises(ValueError):
            settle([5, 11], 17)

    def test_rounding_and_extra_seats(self):
        self.assertEqual(split(1, {7: 1, 4: 1}), {4: 1, 7: 0})
        self.assertEqual(split(2, {1: 70, 3: 20, 6: 10}), {1: 2, 3: 0, 6: 0})
        for total in range(1001):
            self.assertEqual(sum(split(total, {1: 3, 2: 2, 4: 7}).values()), total)

    def test_witness_package(self):
        check_codes([3, 9])
        check_codes([1, 2, 3])
        for bad in ([1, 9], [2, 9], [1, 3, 9], [10], [3, 3], [9, 3]):
            with self.assertRaises(ValueError):
                check_codes(bad)

    def test_share_needs_package_01(self):
        check_share([1, 3], 5000)
        check_share([3, 9], 0)
        for codes, share in (([9], 1), ([3], 5000), ([1], 5001)):
            with self.assertRaises(ValueError):
                check_share(codes, share)

    def test_insurer_limits(self):
        self.assertTrue(layer_covers(2500, 0, 2500, 0))
        self.assertFalse(layer_covers(5000, 0, 0, 100))
        self.assertFalse(layer_covers(0, 50, 5000, 25))


if __name__ == "__main__":
    unittest.main()
