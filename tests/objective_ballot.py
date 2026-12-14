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


if __name__ == "__main__":
    unittest.main()
