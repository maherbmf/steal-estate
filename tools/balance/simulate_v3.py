"""Rough walking-around model of the proposed v3 rules (docs/RULES_V3.md). Not playtesting.

Simple pretend players run on a flat ring map, carry houses, rob, chase and get knocked over.
It can show runaway leaders, dead time and silly incentives. It cannot show fun.
Run: python tools/balance/simulate_v3.py [matches per row]
"""
import math, random, sys, copy, statistics as st

BASE = dict(
    days=3, day_s=140.0, pay=(1, 2, 4), ring=40.0, run=8.0, carry=(0.90, 0.75, 0.60),
    uproot=(2.0, 3.0, 4.0), gold_save=1.0, lots=6, key_money=1, set_mult=2, start=1,
    towers_mid=1, extra=1, tackle_p=0.60, tackle_cd=2.0, tackle_r=3.0, dps=26.0, gun_r=16.0,
    down=1.5, immune=2.0, kinds=4, skill_sd=0.18, react=0.75, defend=True, underdog=3, crown=1.0, bell=0.0, steal_back=True)
DT = 0.1


class House:
    n = 0
    def __init__(s, floors, kind, pos):
        House.n += 1; s.id = House.n; s.f = floors; s.k = kind; s.pos = pos
        s.street = None; s.by = None; s.paid = set(); s.src = None


class P:
    def __init__(s, i, home, skill):
        s.i = i; s.home = home; s.pos = home; s.skill = skill; s.money = 0; s.h = None
        s.task = None; s.prog = 0.0; s.down = 0.0; s.imm = 0.0; s.cd = 0.0; s.wob = 0.0
        s.think = 0.0; s.idle = 0.0; s.deliver = 0; s.seen = {}


def d(a, b): return math.hypot(a[0] - b[0], a[1] - b[1])


def worth(hs, c):
    tot = 0
    for k in range(c['kinds']):
        f = sorted((h.f for h in hs if h.k == k), reverse=True)
        sets = len(f) // 3 * 3
        tot += sum(f[:sets]) * c['set_mult'] + sum(f[sets:])
    return tot


def match(n, c, rng):
    R = c['ring']
    ps = [P(i, (R * math.cos(2 * math.pi * i / n), R * math.sin(2 * math.pi * i / n)), 
            max(0.45, min(1.6, rng.gauss(1, c['skill_sd'])))) for i in range(n)]
    houses = []
    stats = dict(tries=0, home=0, saved=0, third=0, tumbles=0, deliveries=0, firsts=[], lead=[], late=0)
    def at(i): return [h for h in houses if h.street == i]
    def spawn(f, pos):
        h = House(f, rng.randrange(c['kinds']), pos); houses.append(h)
    for p in ps:
        for _ in range(c['start']):
            spawn(1, p.home); houses[-1].street = p.i; houses[-1].paid.add(p.i)

    def near(a, r): return (a[0] + rng.uniform(-r, r), a[1] + rng.uniform(-r, r))

    def drop(p):
        if p.h: p.h.by = None; p.h.pos = p.pos; p.h = None

    def tumble(v):
        stats['tumbles'] += 1; drop(v); v.task = None; v.prog = 0; v.down = c['down']; v.wob = 0
        v.imm = c['down'] + c['immune']

    def place(p):
        h = p.h; p.h = None; h.by = None; mine = at(p.i)
        if len(mine) >= c['lots']:
            out = min(mine, key=lambda x: worth(mine, c) - worth([y for y in mine if y is not x], c))
            out.street = None; out.pos = near((0, 0), 6)
        h.street = p.i; h.pos = p.home; p.deliver += 1; stats['deliveries'] += 1
        if p.i not in h.paid:
            h.paid.add(p.i); p.money += c['key_money']
            if p.deliver == 1: stats['firsts'].append(T)
        if h.src is not None:
            if h.src == p.i: stats['saved'] += 1
            elif h.thief == p.i: stats['home'] += 1; stats['late'] += left < 20
            else: stats['third'] += 1
            h.src = None

    def choose(p, left, day):
        mine = at(p.i); base = worth(mine, c); best = (0.02, None)
        fut = sum(c['pay'][day:])
        if c['defend']:
            for q in ps:
                t = q.task
                if q is p: continue
                rob = (t and t[0] == 'rob' and t[1].street == p.i and q.prog > 0) or (q.h and q.h.src == p.i)
                if not rob: continue
                h = q.h or t[1]
                if not q.h and q.prog < c['bell']: continue
                key = (h.id, q.i, stats['tries'] // 4)
                if p.seen.setdefault(key, rng.random() < c['react']):
                    tt = d(p.pos, q.pos) / c['run'] + 2
                    to_home = d(q.pos, q.home) / c['run'] + 2
                    if tt < to_home * 1.5 + 2: return ('chase', q)
        for q in ps:  # somebody passing close with a house
            if q is not p and q.h and d(p.pos, q.pos) < 14 and rng.random() < 0.5: return ('chase', q)
        for h in houses:
            if h.by is not None or h.street == p.i: continue
            m2 = mine + [h]
            if len(m2) > c['lots']:
                m2 = max(([y for y in m2 if y is not x] for x in mine), key=lambda s: worth(s, c))
            gain = worth(m2, c) - base
            if gain <= 0: continue
            sp = c['run'] * c['carry'][h.f - 1]
            tt = d(p.pos, h.pos) / c['run'] + d(h.pos, p.home) / sp + 0.4
            pr = 0.9; g = gain * fut + c['key_money'] * (p.i not in h.paid)
            if h.street is not None:
                tt += c['uproot'][h.f - 1]; o = ps[h.street]
                pr = 0.75 if d(o.pos, o.home) > 25 else 0.3
                g += h.f * fut * 0.25 + 0.15 * ps[h.street].money / 10
            if tt > left: g = gain * sum(c['pay'][day + 1:]) if day + 1 < c['days'] else 0.0
            u = g * pr / tt * rng.lognormvariate(0, 0.45)
            if u > best[0]: best = (u, ('rob' if h.street is not None else 'get', h))
        return best[1] or ('guard', None)

    def step(p, to, sp):
        x = d(p.pos, to); m = sp * DT
        if x <= m: p.pos = to; return True
        p.pos = (p.pos[0] + (to[0] - p.pos[0]) / x * m, p.pos[1] + (to[1] - p.pos[1]) / x * m); return False

    T = 0.0
    for day in range(c['days']):
        for k in range(n):  # one house on each player's side of the square
            a = 2 * math.pi * k / n
            spawn(1 if day == 0 else rng.choice((1, 2, 2)), (10 * math.cos(a), 10 * math.sin(a)))
        for _ in range(c['extra']): spawn(2, near((0, 0), 3))
        left = c['day_s']; towers = False
        king = max(range(n), key=lambda i: ps[i].money) if day else None
        if day and c['underdog']:
            low = min(range(n), key=lambda i: (ps[i].money, rng.random()))
            h = House(c['underdog'], rng.randrange(c['kinds']), near(ps[low].home, 3)); houses.append(h)
        while left > 0:
            if not towers and left < c['day_s'] * 0.55:
                towers = True
                for _ in range(c['towers_mid']): spawn(3, (0.0, 0.0))
            rng.shuffle(ps_order := list(ps))
            for p in ps_order:
                p.imm = max(0, p.imm - DT); p.cd = max(0, p.cd - DT); p.wob = max(0, p.wob - 6 * DT)
                if p.down > 0: p.down -= DT; continue
                if p.h:
                    p.h.pos = p.pos
                    if step(p, p.home, c['run'] * c['carry'][p.h.f - 1]): place(p); p.task = None
                    continue
                p.think -= DT; t = p.task
                if t and t[0] in ('rob', 'get') and (t[1].by is not None or (t[0] == 'rob') != (t[1].street is not None) or t[1].street == p.i): t = p.task = None; p.prog = 0
                if t and t[0] == 'chase' and (t[1].down > 0 or not (t[1].h or (t[1].task and t[1].task[0] == 'rob'))): t = p.task = None
                if t is None or (p.think <= 0 and p.prog == 0):
                    t = p.task = choose(p, left, day); p.think = rng.uniform(0.6, 1.4) 
                if t[0] == 'guard': p.idle += DT; step(p, p.home, c['run']); continue
                if t[0] == 'chase':
                    v = t[1]; step(p, v.pos, c['run']); x = d(p.pos, v.pos)
                    if v.imm <= 0:
                        if x < c['gun_r']:
                            v.wob += c['dps'] * DT * min(1, 0.55 * p.skill) * (1.0 if x < 8 else 0.6)
                            if v.wob >= 100: tumble(v)
                        if v.down <= 0 and x < c['tackle_r'] and p.cd <= 0:
                            p.cd = c['tackle_cd']
                            if rng.random() < c['tackle_p'] * p.skill / v.skill: tumble(v)
                            else: p.down = 0.8
                    continue
                h = t[1]
                if d(p.pos, h.pos) > 0.5: step(p, h.pos, c['run']); continue
                if t[0] == 'rob':
                    if p.prog == 0: stats['tries'] += 1
                    p.prog += DT; need = c['uproot'][h.f - 1]
                    if h.street == king: need *= c['crown']
                    if p.prog < need - (c['gold_save'] if hash((p.i, h.id, day)) % 100 < 45 * p.skill else 0): continue
                    h.src = h.street; h.thief = p.i; h.street = None
                p.prog = 0; h.by = p.i; p.h = h; p.task = None
            left -= DT; T += DT
        for p in ps: p.money += worth(at(p.i), c) * c['pay'][day]
        for p in ps:  # new morning: everyone walks out of their own gate
            drop(p); p.pos = p.home; p.task = None; p.prog = 0; p.down = p.wob = 0
        for h in houses:
            if h.street is None: h.src = None
        stats['lead'].append([p.money for p in ps])
    stats['idle'] = st.mean(p.idle for p in ps) / T
    stats['skill'] = [p.skill for p in ps]; stats['min'] = T / 60; stats['dl'] = [p.deliver for p in ps]
    stats['sets'] = sum(worth(at(p.i), c) > sum(h.f for h in at(p.i)) for p in ps)
    return stats


def row(name, n, c, m):
    rng = random.Random(7); w1 = w2 = close = best = lastwin = 0; A = dict(tries=0, home=0, saved=0, third=0, tumbles=0, late=0)
    idle = []; first = []; margin = []; dl = []; sets = []
    for _ in range(m):
        s = match(n, c, rng); f = s['lead'][-1]; win = max(range(n), key=lambda i: (f[i], rng.random()))
        L = lambda x: max(range(n), key=lambda i: (x[i], rng.random()))
        w1 += L(s['lead'][0]) == win; w2 += L(s['lead'][1]) == win
        o = sorted(f, reverse=True); margin.append((o[0] - o[1]) / max(1, o[0])); close += margin[-1] < 0.2
        best += max(range(n), key=lambda i: s['skill'][i]) == win
        lastwin += min(range(n), key=lambda i: (s['lead'][1][i], rng.random())) == win
        for k in A: A[k] += s[k]
        idle.append(s['idle']); first += s['firsts']; dl.append(st.mean(s['dl'])); sets.append(s['sets'])
    t = max(1, A['tries'])
    print(f"| {name} | {w1/m:.0%} | {w2/m:.0%} | {best/m:.0%} | {lastwin/m:.0%} | {close/m:.0%} | {A['tries']/m:.0f} | {A['home']/t:.0%} / {A['saved']/t:.0%} / {A['third']/t:.0%} | {A['tumbles']/m:.0f} | {st.mean(dl):.1f} | {st.median(first):.0f}s | {st.mean(idle):.0%} | {A['late']/max(1,A['home']):.0%} |", flush=True)


if __name__ == '__main__':
    m = int(sys.argv[1]) if len(sys.argv) > 1 else 300
    print("| rules | day-1 leader wins | day-2 leader wins | most skilled wins | last after day 2 wins | winner within 20% | robberies started | got home / saved by owner / third player took it | tumbles | houses brought home each | first house home | idle | thefts banked in last 20 s of a day |\n|" + "---|" * 13)
    import json
    if len(sys.argv) > 2:
        for a in sys.argv[2:]:
            n, k = a.split(':', 1); row(a, int(n), {**BASE, **json.loads(k)}, m)
        sys.exit()
    for n in (2, 3, 4, 6): row(f"**{n} players**", n, BASE, m)
    def v(name, **k): row("4p: " + name, 4, {**BASE, **k}, m)
    v("rent x1 x2 x3 instead", pay=(1, 2, 3))
    v("no morning gift for last place", underdog=0)
    v("nobody defends", defend=False)
    v("map as big as today's", ring=62)
    v("weak tackles", tackle_p=0.35)
    v("strong tackles", tackle_p=0.85)
    v("mixed-skill friends", skill_sd=0.35)
