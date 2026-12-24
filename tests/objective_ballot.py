"""SP1 ballot reference examples. Evidence flags are adjudicated inputs."""
import unittest
from fractions import Fraction


def grade(useful, duplicate=False, decisive=False, linked=False,
          distinguishing=False, reliable=False):
    if duplicate or not useful:
        return 0
    return 2 if decisive or (linked and distinguishing and reliable) else 1


def shares(pot, grades):
    total = sum(grades)
    return [Fraction(pot * g, total) if total else 0 for g in grades]


def reward(pot, units):
    # None denotes an inapplicable objective. Unproven completion is zero.
    applicable = [v for v in units if v is not None]
    return Fraction(pot * sum(applicable), len(applicable)) if applicable else 0


def valuation(values, quorum):
    if len(values) < quorum or not values:
        return None
    v = sorted(values)
    return (v[(len(v)-1)//2] + v[len(v)//2]) // 2


def package01(pot, share_bps, aggressor=True):
    """Protection and apprehension parts of the reward, never of the bounty."""
    if not 0 <= share_bps <= 5000:
        raise ValueError
    if not aggressor:
        return pot, Fraction(0)
    a = Fraction(pot * share_bps, 10000)
    return pot - a, a


TIERS = {None: Fraction(0), "id": Fraction(1, 10),
         "restraint": Fraction(1, 2), "transfer": Fraction(1)}


def apprehension(a, tier=None, paid_wait=0, attempt=False, good_faith=0,
                 killed=False, released=False):
    """Returns (identifiers, apprehenders, monitors, returned to sources)."""
    if killed and tier not in (None, "id"):
        raise ValueError
    ident = a * TIERS["id"] if tier == "id" else Fraction(0)
    monitors = Fraction(0)
    if tier == "transfer":
        caught, monitors = a * Fraction(67, 100), a * Fraction(33, 100) * paid_wait
    elif tier == "restraint":
        caught = a * TIERS["restraint"]
    elif attempt and not killed and not released:
        caught = a * (TIERS["restraint"] - TIERS[tier]) * Fraction(good_faith, 100)
    else:
        caught = Fraction(0)
    return ident, caught, monitors, a - ident - caught - monitors


class Ballot(unittest.TestCase):
    def test_unnamed_person(self):
        excellent = grade(True, linked=True, distinguishing=True, reliable=True)
        ordinary = grade(True, linked=True, distinguishing=False, reliable=True)
        self.assertEqual(shares(9000, [excellent, ordinary]), [6000, 3000])

    def test_missing_link_and_duplicate(self):
        self.assertEqual(grade(True, distinguishing=True, reliable=True), 1)
        self.assertEqual(grade(True, linked=True, distinguishing=True), 1)
        self.assertEqual(grade(True, duplicate=True, decisive=True), 0)
        self.assertEqual(grade(False), 0)

    def test_best_per_bond(self):
        self.assertEqual(shares(300, [max([2, 1, 2]), 1]), [200, 100])

    def test_assessment_only(self):
        self.assertEqual(shares(1200, [grade(True)]), [1200])
        self.assertEqual(reward(4000, [None]), 0)

    def test_minor_attempt(self):
        self.assertEqual(shares(70000, [2, 2, 2, 1]), [20000]*3+[10000])

    def test_ambulance(self):
        self.assertEqual(60000 + reward(200000, [1]), 260000)
        self.assertEqual(60000 + reward(200000, [0]), 60000)

    def test_units_and_ignored_need(self):
        self.assertEqual(reward(200000, [Fraction(1, 2)]), 100000)
        self.assertEqual(reward(200000, [1, 0, None]), 100000)

    def test_values(self):
        self.assertEqual(valuation([3, 10, 4], 2), 4)
        self.assertEqual(valuation([8, 2, 5, 6], 3), 5)
        self.assertIsNone(valuation([2], 2))

    def test_apprehension_share(self):
        self.assertEqual(package01(600000, 5000), (300000, 300000))
        self.assertEqual(package01(600000, 0), (600000, 0))
        self.assertEqual(package01(600000, 5000, aggressor=False), (600000, 0))
        with self.assertRaises(ValueError):
            package01(600000, 5001)

    def test_apprehension_example_table(self):
        a = 300000
        self.assertEqual(apprehension(a, good_faith=50), (0, 0, 0, 300000))
        self.assertEqual(apprehension(a, attempt=True, good_faith=50), (0, 75000, 0, 225000))
        self.assertEqual(apprehension(a, "id"), (30000, 0, 0, 270000))
        self.assertEqual(apprehension(a, "restraint"), (0, 150000, 0, 150000))
        self.assertEqual(apprehension(a, "transfer", Fraction(1, 2)), (0, 201000, 49500, 49500))
        self.assertEqual(apprehension(a, "transfer", 1), (0, 201000, 99000, 0))

    def test_trying_never_beats_succeeding(self):
        for gf in range(101):
            for tier in (None, "id"):
                paid = 1000 - apprehension(1000, tier, attempt=True, good_faith=gf)[3]
                self.assertLessEqual(paid, 500)
        self.assertEqual(apprehension(1000, attempt=True, good_faith=100, released=True)[3], 1000)
        self.assertEqual(apprehension(1000, attempt=True, good_faith=100, killed=True)[3], 1000)


if __name__ == "__main__":
    unittest.main()
