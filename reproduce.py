"""Recompute the 69-draft screens and six-case experiments using Python 3.10+."""
import csv
import json
from collections import Counter
from dataclasses import dataclass
from itertools import product
from pathlib import Path

ROOT = Path(__file__).resolve().parent
MODES = ('AA', 'BA', 'AB', 'BB')
SCOPE = {'E': set(), 'F': set('FR'), 'M': set('FRM'), 'O': set('FRMOQ')}
GROUPS = SCOPE['O'] | {'VII', 'VII*', 'I'}


@dataclass(frozen=True)
class Draft:
    id: str
    yes: int
    veto: int
    group_A: str
    group_B: str
    core_A: int
    wide_A: int
    core_B: int
    wide_B: int
    panel: int
    named: int
    flag: int

    def eligible(self, scope, source):
        return getattr(self, 'group_' + source) in SCOPE[scope]

    def parties(self, test, source):
        return getattr(self, test + '_' + source)


def load(path=ROOT / 'data/drafts.csv'):
    data = []
    with path.open(encoding='utf8', newline='') as stream:
        reader = csv.DictReader(stream)
        if reader.fieldnames != list(Draft.__annotations__):
            raise ValueError('Unexpected schema')
        for row in reader:
            d = Draft(**{k: Draft.__annotations__[k](v) for k, v in row.items()})
            if not (1 <= d.veto <= 5 and 9 <= d.yes <= 15 - d.veto
                    and d.group_A in GROUPS and d.group_B in GROUPS
                    and d.named in (0, 1) and d.flag in (0, 1)
                    and 0 <= d.panel <= 6 and (not d.panel or d.veto == 1)):
                raise ValueError(d.id)
            for core, wide in [(d.core_A, d.wide_A), (d.core_B, d.wide_B)]:
                if not 0 <= core <= wide < 2**15 or core & ~wide:
                    raise ValueError('Invalid party mask ' + d.id)
            data.append(d)
    if sorted(d.id for d in data) != [f'D{i:02}' for i in range(1, 70)]:
        raise ValueError('Missing or duplicate drafts')
    if sorted(d.panel for d in data if d.panel) != list(range(1, 7)):
        raise ValueError('Invalid panel')
    return data


def recount(d, mask):
    # Low bits are permanent negatives, then affirmative voters.
    negatives = (1 << d.veto) - 1
    supporters = ((1 << d.yes) - 1) << d.veto
    yes = d.yes - (supporters & mask).bit_count()
    remaining = (negatives & ~mask).bit_count()
    return yes, remaining, yes >= 9 and remaining == 0


def ballots(data):
    for d, mode, scope, test in product(data, MODES, SCOPE, ('core', 'wide')):
        mask = d.parties(test, mode[1]) if d.eligible(scope, mode[0]) else 0
        yes, remaining, ok = recount(d, mask)
        yield dict(id=d.id, mode=mode, scope=scope, test=test, mask=mask,
                   yes=yes, remaining=remaining, passes=int(ok))


def kappa(pairs):
    a, b = zip(*pairs)
    n = len(a)
    hits = sum(x == y for x, y in pairs)
    right = Counter(b)
    expected = sum(v * right[k] for k, v in Counter(a).items())
    value = (hits*n - expected)/(n*n - expected) if expected < n*n else None
    return [hits, n, round(value, 5) if value is not None else None]


def agreement(data, rows):
    def tier(d, source):
        return next((s for s in SCOPE if d.eligible(s, source)), None)

    def signature(d, source):
        return tier(d, source), d.parties('core', source), d.parties('wide', source)

    results = {(r['id'], r['scope'], r['test'], r['mode']): r['passes'] for r in rows}
    changes = {k[:3]: (v, results[k[:3] + ('BB',)]) for k, v in results.items() if k[3] == 'AA'}
    return dict(group=kappa([(d.group_A, d.group_B) for d in data]),
                tier=kappa([(tier(d, 'A'), tier(d, 'B')) for d in data]),
                vote_pairs=kappa(list(changes.values())),
                drafts_changed=len({k[0] for k, (a, b) in changes.items() if a != b}),
                core=sum(d.core_A == d.core_B for d in data),
                wide=sum(d.wide_A == d.wide_B for d in data),
                joint=sum(signature(d, 'A') == signature(d, 'B') for d in data),
                transitions=dict(Counter(d.group_A + '->' + d.group_B for d in data)))


def screens(rows):
    for scope, test in product(SCOPE, ('core', 'wide')):
        sets = {m: {r['id'] for r in rows if r['scope'] == scope and r['test'] == test
                    and r['mode'] == m and r['passes']} for m in MODES}
        yield dict(scope=scope, test=test, **{m: len(v) for m, v in sets.items()},
                   both=len(sets['AA'] & sets['BB']), either=len(sets['AA'] | sets['BB']),
                   **{m + '_ids': ' '.join(sorted(v)) for m, v in sets.items()})


def profiles(cases, modes):
    # Fixed panel: only the single permanent dissenter can change its ballot.
    for scope, test, action in product('FMO', ('suspended', 'council', 'named', 'core', 'wide'),
                                       ('recorded', 'compliance', 'flagged')):
        duty = passing = 0
        for d, mode in zip(cases, modes, strict=True):
            qualifies = d.named if test == 'named' else (
                d.parties(test, mode[1]) & 1 if test in ('core', 'wide') else False)
            required = bool(d.eligible(scope, mode[0]) and qualifies)
            change = required and (action == 'compliance' or (action == 'flagged' and d.flag))
            bit = 1 << (d.panel - 1)
            if required:
                duty |= bit
            if recount(d, int(change))[2]:
                passing |= bit
        yield dict(scope=scope, test=test, action=action, duty=duty, passing=passing)


def digits(mask):
    return ''.join(str(i+1) for i in range(6) if mask & (1 << i))


def minima(sets):
    n = min(map(int.bit_count, sets))
    return sorted(digits(s) for s in sets if s.bit_count() == n)


def panels(data):
    cases = sorted((d for d in data if d.panel), key=lambda d: d.panel)
    common = {'free': set(range(64)), 'ordered': set(range(64))}
    settings = {}
    for bits in product('01', repeat=4):
        switches = dict(zip((1, 2, 5, 6), bits))
        modes = ['BB' if switches.get(d.panel) == '1' else 'AA' for d in cases]
        pairs = {(r['duty'], r['passing']) for r in profiles(cases, modes)}
        outputs = {p for _, p in pairs}
        valid = {s for s in range(64) if len({s & p for p in outputs}) == len(outputs)}
        common['free'] &= valid
        if bits[2] <= bits[3]:
            common['ordered'] &= valid
        settings[''.join(bits)] = dict(counts=[len(outputs), len(pairs)], minima=minima(valid))
    return dict(settings=settings, **{k: minima(v) for k, v in common.items()})


def main():
    data = load()
    rows = list(ballots(data))
    summary = list(screens(rows))
    cases = sorted((d for d in data if d.panel), key=lambda d: d.panel)
    grid = [dict(mode=m, **r) for m in MODES for r in profiles(cases, [m]*6)]
    report = dict(agreement=agreement(data, rows), panels=panels(data))
    out = ROOT / 'results'
    out.mkdir(exist_ok=True)
    for name, table in [('ballots', rows), ('screens', summary), ('profiles', grid)]:
        with (out / (name + '.csv')).open('w', newline='', encoding='utf8') as stream:
            writer = csv.DictWriter(stream, fieldnames=list(table[0]))
            writer.writeheader()
            writer.writerows(table)
    (out / 'summary.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf8')
    print(len(data), 'drafts,', len(rows), 'ballot scenarios,', len(grid), 'profiles')
    print('Broadest screen:', summary[-1])
    print('Common minima:', report['panels']['free'], 'ordered:', report['panels']['ordered'])


if __name__ == '__main__':
    main()
