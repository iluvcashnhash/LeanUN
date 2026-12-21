"""Exhaust all panels by bit masks, independently of the Lean enumeration."""
from itertools import product


def profiles(world):
    # Each column is a mask. Bit zero denotes item 1.
    a, b, e, f = world
    optional = (0 if e else 16) | (0 if f else 32)
    levels = [0 if b else 2, 14 | optional, 15 | optional]
    tests = [0, 0, 48, 50 | a, 63]
    for scope, test, action in product(levels, tests, [0, 63, 48]):
        flag = scope & test
        yield flag, flag & action


def solve(ordered=False):
    common = set(range(64))
    for world in product(range(2), repeat=4):
        if ordered and world[2] > world[3]:
            continue
        pairs = set(profiles(world))
        rows = {out for _, out in pairs}
        feasible = {m for m in range(64) if len({m & r for r in rows}) == len(rows)}
        common &= feasible
        print(''.join(map(str, world)), len(rows), len(pairs), min(map(int.bit_count, feasible)))
    size = min(map(int.bit_count, common))
    return {m for m in common if m.bit_count() == size}


if __name__ == '__main__':
    for order, expected in [(False, {55, 59}), (True, {23, 27})]:
        print('ordered' if order else 'free', 'outputs pairs minimum')
        result = solve(order)
        if result != expected:
            raise ValueError(result)
        print('Common minima:', sorted(result))
