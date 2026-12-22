"""Regression tests for the published study snapshot."""
import unittest
from dataclasses import replace

import reproduce as r


class Study(unittest.TestCase):
    def setUp(self):
        self.data = r.load()

    def test_sample(self):
        self.assertEqual(len(self.data), 69)
        rows = list(r.ballots(self.data))
        self.assertEqual(len(rows), 2208)
        winners = [set(x['id'] for x in rows if x['mode'] == m and x['scope'] == 'O'
                       and x['test'] == 'wide' and x['passes']) for m in r.MODES]
        self.assertEqual(list(map(len, winners)), [6, 4, 8, 6])
        self.assertEqual(len(winners[0] & winners[-1]), 3)
        self.assertEqual(r.agreement(self.data, rows)['group'], [49, 69, 0.61762])

    def test_boundary(self):
        d = replace(self.data[0], yes=10, veto=2)
        self.assertEqual(r.recount(d, 1), (10, 1, False))
        self.assertEqual(r.recount(d, 7), (9, 0, True))
        self.assertEqual(r.recount(d, 15), (8, 0, False))

    def test_panel(self):
        report = r.panels(self.data)
        self.assertEqual(report['free'], ['12356', '12456'])
        self.assertEqual(report['ordered'], ['1235', '1245'])
        self.assertEqual(len(report['settings']), 16)
        self.assertEqual(report['settings']['0000']['counts'], [6, 14])
        self.assertEqual(report['settings']['1111']['counts'], [5, 9])

    def test_independent_model(self):
        from check import profiles
        from itertools import product

        cases = sorted((d for d in self.data if d.panel), key=lambda d: d.panel)
        for world in product(range(2), repeat=4):
            switches = dict(zip((1, 2, 5, 6), world))
            modes = ['BB' if switches.get(d.panel) else 'AA' for d in cases]
            actual = [(v['duty'], v['passing']) for v in r.profiles(cases, modes)]
            self.assertEqual(actual, list(profiles(world)))

    def test_all_screens(self):
        screens = list(r.screens(list(r.ballots(self.data))))
        self.assertEqual([[row[m] for m in r.MODES] for row in screens],
                         [[0, 0, 0, 0], [0, 0, 0, 0], [1, 0, 1, 0], [1, 0, 1, 0],
                          [3, 1, 3, 1], [5, 3, 4, 2], [3, 1, 4, 2], [6, 4, 8, 6]])
