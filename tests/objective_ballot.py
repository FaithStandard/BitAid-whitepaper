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


def package01(pot, share_bps, aggressor="proven"):
    """(protection, apprehension) parts of the reward, never of the bounty.

    aggressor: "proven", "none" (shown by evidence) or "uncertain". Only "none" gives
    the whole reward to protection."""
    if not 0 <= share_bps <= 5000 or aggressor not in ("proven", "none", "uncertain"):
        raise ValueError
    if aggressor == "none":
        return Fraction(pot), Fraction(0)
    a = Fraction(pot * share_bps, 10000)
    return pot - a, a


TIERS = {None: Fraction(0), "id": Fraction(1, 10),
         "restraint": Fraction(1, 2), "transfer": Fraction(1)}


def apprehension(a, tier=None, paid_wait=0, attempt=False, good_faith=0,
                 killed=False, released=False, aggressor="proven", signed=True):
    """One aggressor. (identifiers, apprehenders, monitors, returned to sources)."""
    if tier not in TIERS or not 0 <= paid_wait <= 1 or not 0 <= good_faith <= 100:
        raise ValueError
    # responders releasing him or his death exclude any tier above identification
    if (killed or released) and tier not in (None, "id"):
        raise ValueError
    if aggressor != "proven" and (tier or attempt):
        raise ValueError
    ident = a * TIERS["id"] if tier == "id" else Fraction(0)
    caught = monitors = Fraction(0)
    if tier == "transfer":
        caught, monitors = a * Fraction(67, 100), a * Fraction(33, 100) * paid_wait
    elif tier == "restraint":
        caught = a * TIERS["restraint"]
    elif attempt and signed and not killed and not released:
        caught = a * (TIERS["restraint"] - TIERS[tier]) * Fraction(good_faith, 100)
    return ident, caught, monitors, a - ident - caught - monitors


MAX_WAIT = 6 * 3600  # seconds of recorded wait, not blocks between uploads


def monitoring(intervals):
    """Shares of the whole wait. Each interval: (seconds, views, declared, undeclared), where
    views maps a paid bond to (restrained him, when its unbroken view began).

    One paid view per moment: the restrainers' own, else the oldest unbroken one. Refuses a
    moment nobody recorded and a wait over the limit. Unpaid time is never handed to others.
    A wait of no length counts as whole."""
    if not intervals or any(x[0] < 0 or not (x[1] or x[2] or x[3]) for x in intervals):
        raise ValueError("not continuous")
    total = sum(x[0] for x in intervals)
    if total > MAX_WAIT:
        raise ValueError("too long")
    out = {}
    for length, views, declared, _undeclared in intervals:
        if declared or not views:
            continue
        paid = [b for b, (restrained, _) in views.items() if restrained]
        if not paid:
            oldest = min(began for _, began in views.values())
            paid = [b for b, (_, began) in views.items() if began == oldest]
        part = Fraction(length, total) if total else Fraction(1, len(intervals))
        for bond in paid:
            out[bond] = out.get(bond, 0) + part / len(paid)
    return out


def transfer(a, intervals):
    """The 100% tier, only through a wait recorded without a gap."""
    return apprehension(a, "transfer", sum(monitoring(intervals).values()))


def package_of(began, accepted):
    """Which alert pays an act. `accepted`: moments of the valid acceptances of a funded linked
    alert. The change is the first of them, not the block that later anchors it. `began` is None
    when all the views together do not settle the order."""
    if not accepted or began is None or began <= min(accepted):
        return 9
    return 1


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
        self.assertEqual(package01(600000, 5000, "none"), (600000, 0))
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

    def test_uncertain_aggressor_moves_nothing(self):
        self.assertEqual(package01(600000, 5000, "uncertain"), (300000, 300000))
        self.assertEqual(apprehension(300000, aggressor="uncertain")[3], 300000)
        with self.assertRaises(ValueError):
            apprehension(300000, "restraint", aggressor="uncertain")

    def test_contradictory_states_are_refused(self):
        for bad in (dict(tier="restraint", released=True),
                    dict(tier="transfer", paid_wait=1, released=True),
                    dict(tier="transfer", paid_wait=2), dict(tier="transfer", paid_wait=-1),
                    dict(tier="restraint", killed=True), dict(attempt=True, good_faith=101)):
            with self.assertRaises(ValueError):
                apprehension(300000, **bad)
        self.assertEqual(apprehension(300000, "id", released=True), (30000, 0, 0, 270000))

    def test_unsigned_case_pays_no_failed_attempt(self):
        self.assertEqual(apprehension(300000, attempt=True, good_faith=50, signed=False)[3], 300000)

    def test_monitoring(self):
        third = Fraction(1, 3)
        a, b = {"a": (False, 0)}, {"b": (False, 1)}
        self.assertEqual(monitoring([(1, a, False, False), (2, b, False, False)]), {"a": third, "b": 2 * third})
        # an undeclared camera never lowers pay, and alone it pays nobody
        self.assertEqual(monitoring([(5, a, False, True)]), {"a": 1})
        self.assertEqual(monitoring([(5, {}, False, True)]), {})
        # a declared one covers its time unpaid
        self.assertEqual(monitoring([(1, a, True, False), (1, a, False, False)]), {"a": Fraction(1, 2)})
        # those who began together share; instant custody counts as the whole wait
        self.assertEqual(monitoring([(0, {"a": (False, 0), "b": (False, 0)}, False, False)]),
                         {"a": Fraction(1, 2), "b": Fraction(1, 2)})

    def test_a_late_camera_takes_nothing(self):
        # the restrainer films; a bystander who comes later earns no part of it
        r, late = ("r", (True, 0)), ("late", (False, 600))
        self.assertEqual(monitoring([(600, dict([r]), False, False), (600, dict([r, late]), False, False)]), {"r": 1})
        # and takes over from the moment the restrainer's camera dies
        self.assertEqual(monitoring([(600, dict([r, late]), False, False), (600, dict([late]), False, False)]),
                         {"r": Fraction(1, 2), "late": Fraction(1, 2)})
        # without a restrainer's view, the oldest unbroken one is paid
        self.assertEqual(monitoring([(9, {"x": (False, 5), "y": (False, 3)}, False, False)]), {"y": 1})

    def test_the_wait_is_measured_by_the_recording(self):
        v = {"a": (True, 0)}
        self.assertEqual(monitoring([(MAX_WAIT, v, False, False)]), {"a": 1})
        with self.assertRaises(ValueError):
            monitoring([(MAX_WAIT + 1, v, False, False)])

    def test_a_gap_is_no_transfer(self):
        a = 300000
        with self.assertRaises(ValueError):
            transfer(a, [(1, {"a": (True, 0)}, False, False), (1, {}, False, False)])
        self.assertEqual(transfer(a, [(1, {"a": (True, 0)}, False, False), (1, {}, False, True)]), (0, 201000, 49500, 49500))

    def test_change_of_alert(self):
        self.assertEqual(package_of(5, []), 9)    # nobody accepted the linked alert
        self.assertEqual(package_of(5, [7, 9]), 9)       # begun before, even if it ended after
        self.assertEqual(package_of(8, [9, 7]), 1)
        self.assertEqual(package_of(None, [7]), 9)    # the views do not settle it

    def test_trying_never_beats_succeeding(self):
        for gf in range(101):
            for tier in (None, "id"):
                paid = 1000 - apprehension(1000, tier, attempt=True, good_faith=gf)[3]
                self.assertLessEqual(paid, 500)
        self.assertEqual(apprehension(1000, attempt=True, good_faith=100, released=True)[3], 1000)
        self.assertEqual(apprehension(1000, attempt=True, good_faith=100, killed=True)[3], 1000)


if __name__ == "__main__":
    unittest.main()
