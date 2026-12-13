#!/usr/bin/env python3
"""Steal Estate balance simulator (plan 7.11, task 2.18).

A rough, abstract model of a match: players hop between places on the real city map, with
rules and numbers taken from data/ and behaviour guessed (see ASSUMPTIONS in the report).
It writes docs/balance/latest.md and changes nothing else. It is not playtesting.

Usage: python tools/balance/simulate.py [--scale 1.0] [--jobs N] [--seed 1]
  --scale 0.1 gives a quick, noisier run.
"""
from __future__ import annotations

import argparse
import copy
import csv
import datetime
import heapq
import json
import math
import random
import re
import sys
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs" / "balance" / "latest.md"

# Guesses about people, not game rules. Every one of these is listed in the report.
GUESS = {
    "detour": 1.15,          # walking distance vs straight line (buildings in the way)
    "react_s": 0.8,          # pause before each new decision
    "cash_card_s": 0.6,      # time to cash one Cash Bundle
    "stop_hit": 0.75,        # chance to hit one dial stop at full zone width
    "respond": 0.75,         # chance an owner drops what they are doing to defend
    "catch_cracker": 0.9,    # tackle success on a player stuck at a safe
    "catch_mover": 0.45,     # tackle success on a moving player
    "ambush_per_s": 0.004,   # chance per second, per rival, of a tackle attempt on a loaded player
    "bystander": 0.10,       # chance a third player also goes after a carried Deed
    "scoop": 0.8,            # share of spilled cash the tackler gets (the rest is lost)
    "trap_hit": 0.35,        # chance a rival steps on a glue trap near a door
    "dart_hit": 0.5,
    "crate_go": 0.55,        # chance a player runs for a crate
    "bank_at": 1.0,          # multiplier on how many spare cards send a player home
    "cash_perk": True,       # False only in one what-if run: ignores the cash-card perk
}

POLICIES = ["claimer", "thief", "banker", "random"]
SOURCES = ["cash", "income", "tolls", "deeds", "streets"]
# How many spare (to-be-cashed) cards make each style head home.
BANK_AT = {"claimer": 2, "thief": 2, "banker": 1, "random": 2}


def load_data() -> dict:
    rules = json.loads((ROOT / "data/rules.json").read_text(encoding="utf-8"))
    cards = {p.stem: json.loads(p.read_text(encoding="utf-8")) for p in sorted((ROOT / "data/cards").glob("*.json"))}
    chars = {p.stem: json.loads(p.read_text(encoding="utf-8")) for p in sorted((ROOT / "data/characters").glob("*.json"))}
    city = json.loads((ROOT / "data/cities/cartoon_downtown.json").read_text(encoding="utf-8"))
    with open(ROOT / "data/strings/en.csv", encoding="utf-8-sig", newline="") as handle:
        strings = {row[0]: row[1] for row in csv.reader(handle) if len(row) > 1}
    # The crate contents live in code, not in data/.
    source = (ROOT / "scripts/systems/drops.gd").read_text(encoding="utf-8")
    block = re.search(r"const RARE[^{]*\{(.*?)\}", source, re.S)
    if not block:
        raise SystemExit("Could not find the RARE crate table in scripts/systems/drops.gd")
    rare = {k: float(v) for k, v in re.findall(r'"(\w+)"\s*:\s*([\d.]+)', block.group(1))}
    return {"rules": rules, "cards": cards, "chars": chars, "city": city, "strings": strings, "rare": rare}


# ---------------------------------------------------------------- city geometry

class City:
    """Places (vaults, doors, plaza) and walking routes between them, as city_layout.gd builds them."""

    def __init__(self, city: dict, players: int):
        self.c = city
        self.streets = {s["id"]: s for s in city["streets"] if players >= s["min_players"]}
        self.pos: list[tuple[float, float]] = []
        self.buildings: list[dict] = []
        for sid, street in self.streets.items():
            sx = -1.0 if street["block"].endswith("l") else 1.0
            sz = -1.0 if street["block"].startswith("t") else 1.0
            inner = street["side"] == "inner"
            offsets = [(13, 13), (13, -4), (-4, 13)] if inner else [(-13, -13), (-13, 2), (2, -13)]
            faces = [(1, 0), (1, 0), (0, 1)] if inner else [(-1, 0), (-1, 0), (0, -1)]
            for i in range(3):
                cx = sx * city["block_center"] + offsets[i][0] * -sx
                cz = sz * city["block_center"] + offsets[i][1] * -sz
                reach = city["building_size"] * 0.5 + 0.9
                door = (cx + faces[i][0] * -sx * reach, cz + faces[i][1] * -sz * reach)
                self.buildings.append({"street": sid, "tier": street["tier"], "center": (cx, cz), "place": len(self.pos)})
                self.pos.append(door)
        self.vaults = []
        for slot in city["vaults_by_players"][str(players)]:
            self.vaults.append(len(self.pos))
            self.pos.append(tuple(city["vault_slots"][slot]))
        self.members = {s: [i for i, b in enumerate(self.buildings) if b["street"] == s] for s in self.streets}
        self.plaza = len(self.pos)
        self.pos.append((0.0, 4.5))
        self.dist, self.paths = self._routes()

    def _wet(self, x: float, z: float) -> bool:
        island, outer = self.c["island_half"], self.c["island_half"] + self.c["moat_width"]
        half = self.c["bridge_width"] * 0.5
        reach = max(abs(x), abs(z))
        return island < reach < outer and abs(x) > half and abs(z) > half

    def _clear(self, a, b) -> bool:
        n = max(int(math.dist(a, b)), 1)
        return not any(self._wet(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n + 1))

    def _routes(self):
        island, outer = self.c["island_half"], self.c["island_half"] + self.c["moat_width"]
        nodes = list(self.pos)
        for r in (island - 1.0, outer + 1.0):
            nodes += [(r, 0), (-r, 0), (0, r), (0, -r), (r, r), (r, -r), (-r, r), (-r, -r)]
        n = len(nodes)
        d = np.full((n, n), np.inf)
        nxt = np.zeros((n, n), dtype=int)
        for i in range(n):
            for j in range(n):
                if i == j or self._clear(nodes[i], nodes[j]):
                    d[i, j] = math.dist(nodes[i], nodes[j])
                nxt[i, j] = j
        for k in range(n):
            via = d[:, k, None] + d[None, k, :]
            better = via < d - 1e-9
            nxt = np.where(better, nxt[:, k, None], nxt)
            d = np.where(better, via, d)
        places = len(self.pos)
        margin = self.c["boundary_margin_m"] + self.c["building_size"] * 0.5
        paths = {}
        for a in range(places):
            for b in range(places):
                points, at = [nodes[a]], a
                while at != b:
                    at = int(nxt[at, b])
                    points.append(nodes[at])
                samples = []
                for p, q in zip(points, points[1:]):
                    steps = max(int(math.dist(p, q) / 2.0), 1)
                    samples += [(p[0] + (q[0] - p[0]) * i / steps, p[1] + (q[1] - p[1]) * i / steps) for i in range(steps)]
                samples.append(points[-1])
                inside = Counter()
                for x, z in samples:
                    for sid in self.streets:
                        if any(abs(x - h["center"][0]) <= margin and abs(z - h["center"][1]) <= margin
                               for h in self.buildings if h["street"] == sid):
                            inside[sid] += 1
                paths[a, b] = {s: v / len(samples) for s, v in inside.items()}
        return d[:places, :places].tolist(), paths


# ---------------------------------------------------------------- the match

class Player:
    def __init__(self, i, char, pocket, policy, home):
        self.i, self.char, self.pocket, self.policy, self.home = i, char, pocket, policy, home
        self.place, self.src, self.t0, self.t1 = home, home, 0.0, 0.0
        self.hand: list[dict] = []
        self.carried = self.vault = 0.0
        self.epoch = 0
        self.task = "idle"
        self.down_until = self.immune_until = self.debt_until = 0.0
        self.rent_hike = False
        self.grapple = 0
        self.passive = False        # never tackles (the vault camper)
        self.deed = None            # building index being carried
        self.toll_ready: dict = {}
        self.stolen = 0
        self.got = Counter()        # money received, by source

    def find(self, cid, street=None):
        for card in self.hand:
            if card["id"] == cid and (street is None or card["street"] == street):
                return card
        return None


class Match:
    def __init__(self, data, city, setup, seed, guess):
        self.d, self.r, self.city, self.g = data, data["rules"], city, guess
        self.rng = random.Random(seed)
        self.now = 0.0
        self.queue, self.seq = [], 0
        self.players = [Player(i, *s, city.vaults[i]) for i, s in enumerate(setup)]
        n = len(city.buildings)
        self.owner = [-1] * n
        self.alarm = [False] * n
        self.transit: dict[int, int] = {}      # building -> carrier
        self.street_owner = {s: -1 for s in city.streets}
        self.penthouse = {s: False for s in city.streets}
        self.booth = {s: 0.0 for s in city.streets}
        self.traps: dict[int, tuple] = {}      # building -> (owner, expires)
        self.completed: set = set()
        self.first_street = None
        self.stats = Counter()
        self.job = None                        # (thief, street)
        self.crate = None
        self.winner, self.how, self.end = None, "", 0.0
        self.first_claimer = None
        self.leaders = {}
        m = self.r["match"]
        self.rush_at = m["warmup_s"] + m["main_s"]
        self.over_at = self.rush_at + m["rush_s"]

    # --- small helpers
    def perk(self, p, effect, default):
        perk = self.d["chars"][p.char]["perk"]
        return perk["value"] if perk["effect"] == effect else default

    def rush(self):
        return self.now >= self.rush_at

    def push(self, t, kind, *args):
        self.seq += 1
        heapq.heappush(self.queue, (t, self.seq, kind, args))

    def later(self, p, t, fn, *args):
        """A step of p's current plan; dropped if the plan is cancelled first."""
        self.push(t, "plan", p.i, p.epoch, fn, args)

    def travel(self, p, place):
        dist = self.city.dist[p.place][place] * self.g["detour"]
        if dist <= 0:
            return 0.0
        mv = self.r["move"]
        scale = 1.0 + (self.perk(p, "speed_bonus_when_empty", 0.0) if p.carried <= 0 else 0.0)
        slow = 1.0
        if p.carried >= self.r["economy"]["heavy_threshold_k"]:
            slow -= self.r["economy"]["heavy_sprint_penalty"]
        if p.deed is not None:
            slow -= self.r["deed_item"]["sprint_penalty"]
        sprint, run = mv["sprint_mps"] * scale * slow, mv["run_mps"] * scale
        burst = sprint * mv["stamina_s"]
        if dist <= burst:
            t = dist / sprint
        else:
            # After the first burst: sprint a full bar, then walk while it refills.
            rest = mv["regen_delay_s"] + mv["stamina_regen_s"]
            avg = (burst + run * rest) / (mv["stamina_s"] + rest)
            t = mv["stamina_s"] + (dist - burst) / avg
        g = p.find("grapple")
        if g and dist > 30 and (p.deed is not None or place == self.city.plaza):
            rng_m = self.r["grapple"]["range_m"]
            t -= max(rng_m / run - rng_m / self.r["grapple"]["speed_mps"], 0.0)
            p.grapple -= 1
            if p.grapple <= 0:
                self.spend(p, g)
                p.grapple = self.r["grapple"]["charges"] if p.find("grapple") else 0
        return t

    def spend(self, p, card):
        if card in p.hand:
            p.hand.remove(card)

    # --- cards
    def weighted(self, values, weights):
        return self.rng.choices(values, weights)[0]

    def roll_street(self, p=None, exclude=()):
        names, odds = [], []
        for s in self.city.streets:
            if s in exclude:
                continue
            idx = self.city.members[s]
            unowned = sum(self.owner[i] < 0 for i in idx)
            w = 0.25 + 2.0 * unowned                       # deck.gd
            if p is not None and self.r["comeback"]["deed_finish_weight"]:
                w *= 1 + sum(self.owner[i] == p.i for i in idx)
            names.append(s)
            odds.append(w)
        return self.weighted(names, odds)

    def give(self, p, cid, street=None):
        value = self.d["cards"][cid]["cash_value"]
        if cid == "cash_bundle":
            cb = self.r["cash_bundle"]
            value = self.weighted(cb["values"], cb["weights"])
        if cid == "deed" and street is None:
            street = self.roll_street(p)
        if cid == "grapple" and p.grapple <= 0:
            p.grapple = self.r["grapple"]["charges"]
        p.hand.append({"id": cid, "value": value, "street": street})

    def draw(self, p):
        table = dict(self.r["deck"]["weights"])
        bonus = self.r["comeback"]["last_place_crowbar"]
        if bonus > 0 and self.net(p) < min(self.net(q) for q in self.players if q is not p):
            table["crowbar"] *= 1 + bonus
        self.give(p, self.weighted(list(table), list(table.values())))

    def pick_score(self, p, card):
        """How much this player wants an offered card (a guess at sensible play)."""
        cid = card["id"]
        mine = [b for b in range(len(self.owner)) if self.held(b) == p.i]
        rivals_own = any(o >= 0 and o != p.i for o in self.owner)
        have = p.find(cid) is not None
        if cid == "cash_bundle":
            v = 2 + 1.5 * (card["value"] + self.perk(p, "cash_card_bonus_k", 0.0))
            v += 2 if p.policy == "banker" else 0
        elif cid == "deed":
            idx = self.members(card["street"])
            held = sum(c["id"] == "deed" and c["street"] == card["street"] for c in p.hand)
            if held >= sum(self.owner[b] < 0 for b in idx):
                return 0.0
            v = 9 + 5 * sum(self.owner[b] == p.i for b in idx) + self.r["tiers"][self.city.streets[card["street"]]["tier"]]["deed_k"]
            v += 3 if p.policy == "claimer" else 0
        elif cid in ("crowbar", "swap_meet"):
            v = 3 if have or not rivals_own else (9 if cid == "crowbar" else 7)
            v += 4 if p.policy == "thief" else 0
        elif cid == "big_job":
            v = 16 if any(o >= 0 and o != p.i for o in self.street_owner.values()) else 2
        elif cid in ("penthouse", "toll_booth", "rent_hike"):
            v = 7 if self.complete(p.i) and not have else 1.5
        elif cid == "alarm":
            v = 6 if mine and not have else 2
        else:
            v = {"payday": 8, "collector": 5, "tax_day": 4}.get(cid, 2.5 if have else 3.5)
        return v

    def roll_card(self, p):
        table = dict(self.r["deck"]["weights"])
        bonus = self.r["comeback"]["last_place_crowbar"]
        if bonus > 0 and self.net(p) < min(self.net(q) for q in self.players if q is not p):
            table["crowbar"] *= 1 + bonus
        return self.weighted(list(table), list(table.values()))

    def offer(self, p):
        """deck.gd make_offer + pick: choose 1 of 2; no offer with a full hand."""
        limit = self.r["hand"]["limit"]
        if len(p.hand) >= limit:          # throw away a useless non-money card first
            keep = {id(c) for c in self.wanted(p)}
            junk = [c for c in p.hand if c["id"] != "cash_bundle" and id(c) not in keep]
            if junk:
                self.spend(p, min(junk, key=lambda c: self.pick_score(p, c)))
        if len(p.hand) >= limit:
            self.stats["offers_missed"] += 1
            return
        cards, seen = [], set()
        for attempt in range(20):
            if len(cards) >= self.r["draw"]["choices"]:
                break
            cid = self.roll_card(p)
            street = self.roll_street(p) if cid == "deed" else None
            if (cid, street) in seen and attempt < 19:
                continue
            seen.add((cid, street))
            value = self.d["cards"][cid]["cash_value"]
            if cid == "cash_bundle":
                cb = self.r["cash_bundle"]
                value = self.weighted(cb["values"], cb["weights"])
            cards.append({"id": cid, "value": value, "street": street})
        card = self.choose(p, cards)
        if card["id"] == "grapple" and p.grapple <= 0:
            p.grapple = self.r["grapple"]["charges"]
        p.hand.append(card)

    def choose(self, p, cards):
        if p.policy == "random":
            return self.rng.choice(cards)
        return max(cards, key=lambda c: self.pick_score(p, c) + self.rng.random())

    def deal(self, p):
        used = []
        for _ in range(self.r["hand"]["start_deeds"]):
            used.append(self.roll_street(exclude=used))
            self.give(p, "deed", used[-1])
        for _ in range(self.r["hand"]["start_cash_bundles"]):
            self.give(p, "cash_bundle")
        self.give(p, p.pocket)
        while len(p.hand) < self.r["hand"]["start_size"]:
            self.draw(p)

    # --- money and ownership
    def take(self, p, amount):
        a = min(p.carried, amount)
        p.carried -= a
        b = min(p.vault, amount - a)
        p.vault -= b
        return a + b

    def charge(self, p, amount):
        paid = self.take(p, amount)
        if paid < amount:
            p.debt_until = self.now + self.r["economy"]["debt_s"]
        return paid

    def hiked(self, receiver, amount):
        if receiver.rent_hike:
            receiver.rent_hike = False
            return amount * self.r["toll"]["rent_hike_multiplier"]
        return amount

    def held(self, b):
        return -1 if b in self.transit else self.owner[b]

    def value(self, b):
        return self.r["tiers"][self.city.buildings[b]["tier"]]["deed_k"]

    def members(self, street):
        return self.city.members[street]

    def complete(self, pi):
        return [s for s, o in self.street_owner.items() if o == pi]

    def net(self, p):
        w = self.r["win"]
        return (p.vault + p.carried * w["carried_cash_factor"]
                + sum(self.value(b) for b in range(len(self.owner)) if self.held(b) == p.i)
                + len(self.complete(p.i)) * w["street_bonus_k"])

    def refresh(self):
        for s in self.city.streets:
            owners = {self.held(b) for b in self.members(s)}
            new = owners.pop() if len(owners) == 1 else -1
            if new == self.street_owner[s]:
                continue
            self.street_owner[s] = new
            if new < 0:
                self.booth[s] = 0.0
            else:
                self.completed.add(s)
                if self.first_street is None:
                    self.first_street = self.now - self.r["match"]["warmup_s"]
        for p in self.players:
            if len(self.complete(p.i)) >= self.r["win"]["streets_to_win"] and self.winner is None:
                self.winner, self.how, self.end = p.i, "streets", self.now

    def set_owner(self, b, pi):
        self.owner[b] = pi
        self.alarm[b] = False
        self.refresh()

    def toll(self, p, street, seconds):
        """p spends `seconds` inside a street."""
        o = self.street_owner[street]
        if o < 0 or o == p.i:
            return
        t = self.r["toll"]
        amount = self.r["tiers"][self.city.streets[street]["tier"]]["toll_k"]
        if self.penthouse[street]:
            amount *= 1 + t["penthouse_bonus"]
        if self.rush():
            amount *= t["rush_multiplier"]
        if self.now < self.booth[street]:
            times = 1 + int(min(seconds, self.booth[street] - self.now) / t["booth_interval_s"])
        elif self.now >= p.toll_ready.get(street, 0.0):
            p.toll_ready[street] = self.now + t["passive_cooldown_s"]
            times = 1
        else:
            return
        owner = self.players[o]
        for _ in range(times):
            paid = self.charge(p, self.hiked(owner, amount))
            owner.vault += paid
            owner.got["tolls"] += paid
            self.stats["toll_k"] += paid

    # --- knockdowns and carried deeds
    def knock(self, victim, by):
        t = self.r["tackle"]
        seconds = self.perk(victim, "knockdown_s", t["knockdown_s"])
        lost = min(math.ceil(victim.carried * self.perk(victim, "tackle_cash_drop_frac", t["cash_drop_frac"])), victim.carried)
        victim.carried -= lost
        if by is not None and self.rng.random() < self.g["scoop"]:
            by.carried += lost
        self.stats["knockdowns"] += 1
        carried = victim.deed
        victim.down_until = self.now + seconds
        victim.immune_until = victim.down_until + t["immunity_s"]
        self.stop(victim, seconds)
        if carried is not None:
            victim.deed = None
            if by is None or by.i == self.owner[carried]:
                self.return_deed(carried)
            elif by.deed is None:
                by.deed = carried
                by.place = victim.place
                by.t1 = self.now
                self.transit[carried] = by.i
                self.stop(by, 0.5)
                self.run_home(by)
            else:
                self.return_deed(carried)

    def stop(self, p, delay):
        """Cancel p's plan (cards stay in hand) and let them decide again after `delay`."""
        p.place = p.src if self.now < p.t1 and self.rng.random() < 0.5 else p.place
        p.epoch += 1
        p.task = "idle"
        p.t1 = self.now
        self.later(p, self.now + delay + self.g["react_s"], self.think)

    def return_deed(self, b):
        self.transit.pop(b, None)
        self.refresh()

    # --- movement
    def go(self, p, place, task, hold, fn, *args):
        """Walk to a place, hold for `hold` seconds, then run fn."""
        t = self.travel(p, place)
        p.src, p.t0, p.t1, p.task = p.place, self.now, self.now + t, task
        if t > 0:
            for street, share in self.city.paths[p.place, place].items():
                self.later(p, self.now + t * 0.5, self.pass_street, street, share * t)
            loaded = p.carried >= 1 or p.deed is not None
            for q in self.players:
                if q is p or (not loaded and task != "claim"):
                    continue
                rate = self.g["ambush_per_s"] * (1.8 if q.policy == "thief" else 1.0)
                if self.rng.random() < 1 - math.exp(-rate * t):
                    self.later(p, self.now + t * self.rng.uniform(0.15, 0.9), self.ambush, q.i)
        p.place = place
        self.later(p, self.now + t + hold, fn, *args)

    def pass_street(self, p, street, seconds):
        self.toll(p, street, seconds)

    def ambush(self, p, qi):
        q = self.players[qi]
        if q.passive or self.now < p.immune_until or self.now < q.down_until or q.deed is not None:
            return
        self.stats["tackle_tries"] += 1
        if self.rng.random() < self.g["catch_mover"]:
            self.knock(p, q)

    def eta(self, q, place):
        """Time for q to reach a place, starting from roughly where q is now."""
        dist = self.city.dist[q.place][place]
        if self.now < q.t1:
            frac = (self.now - q.t0) / max(q.t1 - q.t0, 0.01)
            dist = (1 - frac) * self.city.dist[q.src][place] + frac * dist
        return max(q.down_until - self.now, 0) + self.g["react_s"] + dist * self.g["detour"] / self.r["move"]["sprint_mps"]

    # --- heists
    def crack_time(self, b, job):
        c = self.r["crack"]
        debt = self.is_debt_target(b)
        stops = self.r["big_job"]["stops_per_stage"] if job else c["stops"]
        if self.penthouse[self.city.buildings[b]["street"]]:
            stops += 1
        if debt:
            stops = math.ceil(stops * 0.5)
        factor = c["rush_time_factor"] if self.rush() else 1.0
        total = 0.0
        for i in range(stops):
            width = max(c["zone_deg"] - i * c["zone_shrink_deg"], 10.0)
            hit = min(self.g["stop_hit"] * (width / c["zone_deg"]) ** 0.5, 0.98)
            speed = c["needle_dps"] / factor * (1 + i * c["speed_step"])
            total += self.rng.uniform(90, 320) / speed     # dial_lock.gd zone placement
            while self.rng.random() > hit:
                total += c["miss_penalty_s"] * factor + self.rng.uniform(90, 320) / speed
        return total

    def is_debt_target(self, b):
        o = self.held(b)
        if o < 0 or self.now >= self.players[o].debt_until:
            return False
        mine = [i for i in range(len(self.owner)) if self.held(i) == o]
        return min(mine, key=self.value) == b

    def open_safe(self, p, b, cid, job):
        o = self.held(b)
        if o < 0 or o == p.i or p.deed is not None:
            return self.think(p)
        card = p.find(cid) if not job else None
        if not job and card is None:
            return self.think(p)
        if card:
            self.spend(p, card)
        self.stats["steals_tried"] += 1
        self.toll(p, self.city.buildings[b]["street"], 6.0)
        if o != self.held(b):
            return self.think(p)
        smoke = p.find("smoke_bomb")
        if smoke:
            self.spend(p, smoke)
        if self.alarm[b] and not self.is_debt_target(b):
            self.alarm[b] = False
            self.stats["alarm_blocks"] += 1
            if not smoke:
                self.respond(p, b, 6.0)
            return self.stop(p, 0.0)
        duration = self.crack_time(b, job)
        p.task = "crack"
        alert = self.r["crack"]["owner_alert_delay_s"]
        if not smoke and duration > alert:
            self.respond(p, b, duration - alert, alert)
        self.later(p, self.now + duration, self.cracked, b)

    def respond(self, thief, b, window, delay=0.0):
        """The owner is alerted and may run over to tackle the thief at the safe."""
        q = self.players[self.owner[b]]
        if q.task == "crack" or q.deed is not None or self.rng.random() > self.g["respond"]:
            return
        place = self.city.buildings[b]["place"]
        arrive = self.eta(q, place)
        q.epoch += 1
        q.src, q.t0, q.t1, q.place, q.task = q.place, self.now + delay, self.now + delay + arrive, place, "defend"
        self.later(q, self.now + delay + min(arrive, window + 4.0), self.confront, thief.i)

    def confront(self, q, ti):
        thief = self.players[ti]
        if thief.task == "crack" and thief.place == q.place and self.now >= thief.immune_until:
            self.stats["tackle_tries"] += 1
            if self.rng.random() < self.g["catch_cracker"]:
                self.knock(thief, q)
        self.think(q)

    def cracked(self, p, b):
        if self.held(b) < 0 or self.held(b) == p.i:
            return self.think(p)
        p.deed = b
        self.transit[b] = p.i
        self.refresh()
        self.run_home(p)

    def run_home(self, p):
        b = p.deed
        p.epoch += 1
        trap = self.traps.get(b)
        delay = 0.0
        if trap and trap[0] != p.i and trap[1] > self.now and self.rng.random() < self.g["trap_hit"]:
            delay = self.r["glue_trap"]["root_s"]
            del self.traps[b]
        start_place = p.place
        self.go(p, p.home, "carry", delay, self.arrive_home)
        trip = max(p.t1 - self.now + delay, 0.01)
        owner = self.owner[b]
        for q in self.players:
            if q is p or q.passive or q.deed is not None or q.task == "crack":
                continue
            chance = self.g["respond"] if q.i == owner else self.g["bystander"]
            if self.rng.random() > chance:
                continue
            lag = self.eta(q, start_place) - delay
            # A chaser catches up only if the thief's trip is long compared with the head start.
            catch = self.g["catch_mover"] * min(max((trip - max(lag, 0)) / trip, 0.0) * 2.0, 1.0)
            dart = q.find("stun_dart")
            if dart and lag < trip:
                self.spend(q, dart)
                catch = 1 - (1 - catch) * (1 - self.g["dart_hit"])
            if self.rng.random() < catch:
                self.later(p, self.now + min(max(lag, 0.5), trip * 0.95), self.intercept, q.i)

    def intercept(self, p, qi):
        q = self.players[qi]
        if p.deed is None or self.now < p.immune_until or self.now < q.down_until or q.deed is not None:
            return
        self.stats["tackle_tries"] += 1
        self.knock(p, q)

    # --- at the vault
    def wanted(self, p):
        """Cards this style keeps in hand instead of cashing."""
        keep, deeds = [], Counter()
        for card in sorted(p.hand, key=lambda c: -c["value"]):
            cid = card["id"]
            if cid == "deed":
                open_slots = sum(self.owner[b] < 0 for b in self.members(card["street"]))
                ok = deeds[card["street"]] < open_slots and len(keep) < 4 and p.policy != "thief"
                ok = ok or (p.policy == "thief" and not deeds and open_slots > 0)
                deeds[card["street"]] += 1
            elif cid in ("crowbar", "swap_meet", "big_job"):
                ok = p.policy != "banker" or cid == "big_job"
                ok = ok and not any(c["id"] == cid for c in keep)
            elif cid in ("alarm", "penthouse", "toll_booth"):
                ok = not any(c["id"] == cid for c in keep) and any(o == p.i for o in self.owner)
            elif cid in ("smoke_bomb", "grapple", "stun_dart"):
                ok = p.policy in ("thief", "claimer") and not any(c["id"] == cid for c in keep)
            elif cid == "glue_trap":
                ok = p.policy == "banker" and not any(c["id"] == cid for c in keep)
            else:
                ok = False
            if p.policy == "random" and cid != "cash_bundle":
                ok = self.rng.random() < 0.6
            if ok:
                keep.append(card)
        return [c for c in keep if c["id"] != "cash_bundle"][: self.r["hand"]["limit"] - 1]

    def spare(self, p):
        """Cards that can be turned into money: only Cash Bundles."""
        return [c for c in p.hand if c["id"] == "cash_bundle"]

    def arrive_home(self, p):
        p.vault += p.carried
        p.carried = 0.0
        if p.deed is not None:
            b, p.deed = p.deed, None
            del self.transit[b]
            p.stolen += 1
            self.stats["steals_done"] += 1
            self.set_owner(b, p.i)
        spare = self.spare(p)
        if spare:
            p.task = "vault"
            self.later(p, self.now + self.g["cash_card_s"], self.cash, spare[0])
        else:
            self.later(p, self.now + self.g["react_s"], self.think)

    def cash(self, p, card):
        if card in p.hand:
            self.spend(p, card)
            amount = card["value"] + (self.perk(p, "cash_card_bonus_k", 0.0) if self.g["cash_perk"] else 0.0)
            p.vault += amount
            p.got["cash"] += amount
            self.stats["cashed_k"] += amount
        self.arrive_home(p)

    # --- decisions
    def instant_cards(self, p):
        rivals = [q for q in self.players if q is not p]
        for card in list(p.hand):
            cid = card["id"]
            if card not in p.hand or (p.policy == "banker" and cid != "rent_hike" and self.rng.random() < 0.5):
                continue
            if cid == "payday":
                self.spend(p, card)
                for _ in range(self.r["payday"]["draw"]):
                    if len(p.hand) < self.r["hand"]["limit"] + self.r["payday"]["overflow"]:
                        self.draw(p)
            elif cid == "tax_day":
                self.spend(p, card)
                for q in rivals:
                    # As coded, the money lands within the victim's own pickup reach,
                    # so they take it straight back as carried cash.
                    q.carried += self.charge(q, self.r["tax_day"]["drop_k"])
            elif cid == "rent_hike" and not p.rent_hike and self.complete(p.i):
                self.spend(p, card)
                p.rent_hike = True
            elif cid == "collector":
                target = max(rivals, key=lambda q: q.carried + q.vault)
                if target.carried + target.vault < 3:
                    continue
                self.spend(p, card)
                col = self.r["collector"]
                flight = self.city.dist[p.home][target.place] / (self.r["move"]["sprint_mps"] * col["speed_factor"])
                safe = target.place == target.home and target.t1 <= self.now + flight
                if flight <= col["timeout_s"] and not safe:
                    self.push(self.now + flight, "drone", p.i, target.i, flight)

    def drone(self, oi, ti, flight):
        owner, target = self.players[oi], self.players[ti]
        if target.place == target.home and self.now >= target.t1:
            return
        fee = self.charge(target, self.hiked(owner, self.r["collector"]["fee_k"]))
        self.push(self.now + flight, "fee", oi, fee)

    def options(self, p):
        """Legal plans as (kind, score, thunk)."""
        out = []
        city, rules = self.city, self.r
        dist = lambda b: city.dist[p.place][city.buildings[b]["place"]]
        for card in p.hand:
            cid = card["id"]
            if cid == "deed":
                free = [b for b in self.members(card["street"]) if self.owner[b] < 0]
                if free:
                    b = min(free, key=dist)
                    mine = sum(self.owner[x] == p.i for x in self.members(card["street"]))
                    score = 10 + 6 * mine + self.value(b) - dist(b) / 25
                    out.append(("claim", score, lambda b=b, c=card: self.go(
                        p, city.buildings[b]["place"], "claim", rules["claim"]["hold_s"], self.claimed, b, c)))
            elif cid in ("crowbar", "swap_meet") and p.deed is None:
                for b in range(len(self.owner)):
                    o = self.held(b)
                    if o < 0 or o == p.i:
                        continue
                    street = city.buildings[b]["street"]
                    mine = sum(self.held(x) == p.i for x in self.members(street))
                    breaks = self.street_owner[street] == o
                    score = 8 + self.value(b) + (14 if mine == 2 else 5 * mine) + (6 if breaks else 0) - dist(b) / 25
                    if cid == "crowbar":
                        hold = rules["crack"]["start_hold_s"] * (rules["crack"]["rush_time_factor"] if self.rush() else 1)
                        out.append(("steal", score, lambda b=b: self.go(
                            p, city.buildings[b]["place"], "raid", hold, self.open_safe, b, "crowbar", False)))
                    else:
                        own = [x for x in range(len(self.owner)) if self.held(x) == p.i
                               and city.buildings[x]["street"] != street]
                        if own:
                            give = min(own, key=lambda x: (sum(self.held(y) == p.i for y in
                                                               self.members(city.buildings[x]["street"])), self.value(x)))
                            out.append(("steal", score - 1, lambda b=b, g=give, c=card: self.go(
                                p, city.buildings[b]["place"], "raid", rules["swap_meet"]["hold_s"], self.swap, b, g, c)))
            elif cid == "big_job" and self.job is None and p.deed is None:
                for street, o in self.street_owner.items():
                    if o >= 0 and o != p.i:
                        b = min(self.members(street), key=dist)
                        out.append(("steal", 30 + self.value(b) * 3, lambda b=b, c=card, s=street: self.start_job(p, b, c, s)))
            elif cid == "alarm":
                mine = [b for b in range(len(self.owner)) if self.held(b) == p.i and not self.alarm[b]]
                if mine:
                    b = max(mine, key=lambda x: (self.street_owner[city.buildings[x]["street"]] == p.i, -dist(x)))
                    score = 7 + (4 if self.street_owner[city.buildings[b]["street"]] == p.i else 0) - dist(b) / 15
                    out.append(("defend", score, lambda b=b, c=card: self.go(
                        p, city.buildings[b]["place"], "install", rules["alarm"]["install_hold_s"], self.install, b, c)))
            elif cid == "glue_trap":
                mine = [b for b in range(len(self.owner)) if self.held(b) == p.i and b not in self.traps]
                if mine:
                    b = min(mine, key=dist)
                    out.append(("defend", 6 - dist(b) / 15, lambda b=b, c=card: self.go(
                        p, city.buildings[b]["place"], "install", 0.3, self.trap, b, c)))
            elif cid in ("toll_booth", "penthouse"):
                for street in self.complete(p.i):
                    if cid == "penthouse" and self.penthouse[street]:
                        continue
                    b = min(self.members(street), key=dist)
                    out.append(("street", 11 - dist(b) / 25, lambda b=b, s=street, c=card: self.go(
                        p, city.buildings[b]["place"], "install", 0.3, self.street_card, s, c)))
        if self.job and self.job[0] == p.i and p.deed is None:
            targets = [b for b in self.members(self.job[1]) if self.held(b) >= 0 and self.held(b) != p.i]
            if not targets:
                self.job = None
            else:
                b = min(targets, key=dist)
                out.append(("steal", 40.0, lambda b=b: self.go(
                    p, city.buildings[b]["place"], "raid", rules["crack"]["start_hold_s"], self.open_safe, b, "", True)))
        return out

    def think(self, p):
        if self.now < p.down_until:
            return self.later(p, p.down_until + self.g["react_s"], self.think)
        p.task = "idle"
        if p.deed is not None:
            return self.run_home(p)
        self.instant_cards(p)
        options = self.options(p)
        spare = self.spare(p)
        full = len(p.hand) >= self.r["hand"]["limit"]
        at_home = p.place == p.home
        bank_at = max(1, round(BANK_AT[p.policy] * self.g["bank_at"]))
        closing = self.over_at - self.now < 25 and (p.carried > 0 or bool(spare))
        home = lambda: self.go(p, p.home, "home", 0.0, self.arrive_home)
        if closing and not at_home:
            return home()
        if at_home and spare:
            return self.arrive_home(p)
        bias = {"claimer": {"claim": 14, "street": 6, "defend": 2, "steal": -4},
                "thief": {"claim": -2, "street": 0, "defend": -4, "steal": 14},
                "banker": {"claim": 2, "street": 2, "defend": 6, "steal": -8},
                "random": {}}[p.policy]
        ranked = [(score + bias.get(kind, 0) + self.rng.uniform(0, 4), fn) for kind, score, fn in options]
        if p.policy == "random":
            pool = [fn for _, fn in ranked] + ([home] if not at_home else [])
            if pool and self.rng.random() < 0.85:
                return self.rng.choice(pool)()
        heavy = len(spare) >= bank_at or (full and bool(spare)) or p.carried >= 8
        if not at_home and heavy:
            back = self.city.dist[p.place][p.home] / 25
            home_score = 8 + 3 * len(spare) + p.carried / 2 - back + (6 if p.policy == "banker" else 0)
            ranked.append((home_score, home))
        ranked = [r for r in ranked if r[0] > 4]
        if ranked:
            return max(ranked, key=lambda r: r[0])[1]()
        if not at_home:
            return home()
        p.task = "vault"
        self.later(p, self.now + 2.0, self.think)

    # --- plan results
    def claimed(self, p, b, card):
        self.toll(p, self.city.buildings[b]["street"], 2.0)
        if self.owner[b] < 0 and card in p.hand:
            self.spend(p, card)
            if self.first_claimer is None:
                self.first_claimer = p.i
            self.set_owner(b, p.i)
        self.think(p)

    def install(self, p, b, card):
        if self.held(b) == p.i and card in p.hand:
            self.spend(p, card)
            self.alarm[b] = True
        self.think(p)

    def trap(self, p, b, card):
        if card in p.hand:
            self.spend(p, card)
            mine = [k for k, v in self.traps.items() if v[0] == p.i]
            while len(mine) >= self.r["glue_trap"]["max_active"]:
                del self.traps[mine.pop(0)]
            self.traps[b] = (p.i, self.now + self.r["glue_trap"]["life_s"])
        self.think(p)

    def street_card(self, p, street, card):
        if self.street_owner[street] == p.i and card in p.hand:
            self.spend(p, card)
            if card["id"] == "toll_booth":
                self.booth[street] = self.now + self.r["toll"]["booth_duration_s"]
            else:
                self.penthouse[street] = True
        self.think(p)

    def swap(self, p, b, own, card):
        o = self.held(b)
        if o < 0 or o == p.i or self.held(own) != p.i or card not in p.hand:
            return self.think(p)
        self.spend(p, card)
        self.stats["steals_tried"] += 1
        if self.alarm[b] and not self.is_debt_target(b):
            self.alarm[b] = False
            self.stats["alarm_blocks"] += 1
        else:
            self.owner[own], self.alarm[own] = o, False
            p.stolen += 1
            self.stats["steals_done"] += 1
            self.set_owner(b, p.i)
        self.think(p)

    def start_job(self, p, b, card, street):
        self.spend(p, card)
        self.job = (p.i, street)
        self.stats["big_jobs"] += 1
        self.go(p, self.city.buildings[b]["place"], "raid", self.r["crack"]["start_hold_s"],
                self.open_safe, b, "", True)

    # --- crates
    def call_crate(self):
        rush = self.rush()
        self.push(self.now + self.r["drop"]["rush_interval_s" if rush else "interval_s"], "crate_call")
        if self.crate is None:
            self.crate = self.weighted(list(self.d["rare"]), list(self.d["rare"].values()))
            self.push(self.now + self.r["drop"]["warning_s"], "crate_land")
            for p in self.players:
                busy = p.deed is not None or p.task == "crack"
                if not busy and len(p.hand) < self.r["hand"]["limit"] and self.rng.random() < self.g["crate_go"]:
                    p.epoch += 1
                    wait = max(self.r["drop"]["warning_s"] - self.eta(p, self.city.plaza), 0)
                    self.go(p, self.city.plaza, "crate", wait + self.r["drop"]["pickup_hold_s"] + self.rng.uniform(0, 1),
                            self.grab)

    def grab(self, p):
        if self.crate is not None:
            rivals = [q for q in self.players if q is not p and q.task == "crate" and self.now >= q.down_until]
            if rivals and self.rng.random() < 0.5 * self.g["catch_cracker"] and self.now >= p.immune_until:
                self.stats["tackle_tries"] += 1
                return self.knock(p, self.rng.choice(rivals))
            if len(p.hand) < self.r["hand"]["limit"]:
                self.give(p, self.crate)
                self.crate = None
        self.think(p)

    # --- run
    def run(self):
        warm = self.r["match"]["warmup_s"]
        draw_s = self.r["draw"]["interval_s"]
        for p in self.players:
            self.deal(p)
            self.later(p, warm + self.g["react_s"] + self.rng.random() * 0.5, self.think)
            self.push(warm + draw_s, "draw", p.i)
        self.push(warm + self.r["drop"]["interval_s"], "crate_call")
        self.push(self.rush_at, "rush")
        self.push(warm + self.r["income"]["interval_s"], "income")
        for mark in (90, 240):
            self.push(warm + mark, "snap", mark)
        while self.queue and self.winner is None:
            t, _, kind, args = heapq.heappop(self.queue)
            if t >= self.over_at:
                break
            self.now = t
            if kind == "plan":
                pi, epoch, fn, rest = args
                if self.players[pi].epoch == epoch:
                    fn(self.players[pi], *rest)
            elif kind == "draw":
                p = self.players[args[0]]
                self.offer(p)
                factor = self.r["draw"]["rush_interval_factor"] if self.rush() else 1.0
                self.push(t + draw_s * factor, "draw", p.i)
            elif kind == "income":
                for b in range(len(self.owner)):
                    o = self.held(b)
                    if o >= 0:
                        amount = self.r["tiers"][self.city.buildings[b]["tier"]]["income_k"]
                        self.players[o].vault += amount
                        self.players[o].got["income"] += amount
                        self.stats["income_k"] += amount
                self.push(t + self.r["income"]["interval_s"], "income")
            elif kind == "snap":
                self.leaders[args[0]] = max(self.players, key=lambda q: (self.net(q), self.rng.random())).i
            elif kind == "rush":
                self.call_crate()
            elif kind == "crate_call":
                # The rush call replaces the main-phase timer.
                if not self.rush() or abs((t - self.rush_at) % self.r["drop"]["rush_interval_s"]) < 0.01:
                    self.call_crate()
            elif kind == "crate_land":
                pass
            elif kind == "drone":
                self.drone(*args)
            elif kind == "fee":
                self.players[args[0]].carried += args[1]
        if self.winner is None:
            self.now = self.end = self.over_at
            key = [(self.net(p), len(self.complete(p.i)), sum(self.held(b) == p.i for b in range(len(self.owner))),
                    self.rng.random()) for p in self.players]
            self.winner = max(range(len(key)), key=key.__getitem__)
            self.how = "time"
        return self


class Camper(Match):
    """Extra check, not one of the four styles: seat 0 never leaves the vault and cashes everything."""

    def deal(self, p):
        p.passive = p.i == 0
        super().deal(p)

    def think(self, p):
        if p.i != 0:
            return super().think(p)
        p.task = "vault"
        p.hand = [c for c in p.hand if c["id"] == "cash_bundle"]
        if p.hand:
            self.later(p, self.now + self.g["cash_card_s"], self.cash, p.hand[0])
        else:
            self.later(p, self.now + 1.0, self.think)

    def arrive_home(self, p):
        if p.i != 0:
            return super().arrive_home(p)
        p.vault += p.carried
        p.carried = 0.0
        self.think(p)

    def choose(self, p, cards):
        if p.i != 0:
            return super().choose(p, cards)
        return max(cards, key=lambda c: (c["id"] == "cash_bundle", c["value"]))

    def respond(self, thief, b, window, delay=0.0):
        if self.owner[b] != 0:
            super().respond(thief, b, window, delay)

    def call_crate(self):
        keep, self.players[0].deed = self.players[0].deed, -1   # marks seat 0 as busy
        super().call_crate()
        self.players[0].deed = keep


# ---------------------------------------------------------------- batches

_DATA = None
_CITIES: dict = {}


def run_batch(job):
    """job = (players, matches, seed, guess overrides, mode). Returns raw tallies."""
    global _DATA
    players, matches, seed, overrides, mode = job
    if _DATA is None:
        _DATA = load_data()
    if players not in _CITIES:
        _CITIES[players] = City(_DATA["city"], players)
    city = _CITIES[players]
    data = _DATA
    if "rules" in overrides:
        data = {**_DATA, "rules": copy.deepcopy(_DATA["rules"])}
        for path, value in overrides["rules"].items():
            *keys, last = path.split(".")
            node = data["rules"]
            for key in keys:
                node = node[key]
            node[last] = value
    guess = {**GUESS, **overrides}
    chars = sorted(_DATA["chars"])
    pockets = sorted(c for c, v in _DATA["cards"].items() if not v["drop_only"] and v["cash_value"] <= 3)
    pick = random.Random(seed)
    t = Counter()
    lengths, firsts = [], []
    for m in range(matches):
        setup = [(pick.choice(chars), pick.choice(pockets), pick.choice(POLICIES)) for _ in range(players)]
        if mode == "same":      # one shared style per match, so style cannot explain who leads
            style = pick.choice(POLICIES[:3])
            setup = [(c, k, style) for c, k, _ in setup]
        cls = Camper if mode == "camper" else Match
        match = cls(data, city, setup, seed * 1_000_003 + m, guess).run()
        t["matches"] += 1
        for p in match.players:
            won = p.i == match.winner
            for key in (("char", p.char), ("pocket", p.pocket), ("policy", p.policy), ("combo", p.char, p.pocket),
                        ("seat", p.i)):
                t[("seen",) + key] += 1
                t[("won",) + key] += won
        for k, v in match.stats.items():
            t[("stat", k)] += v
        t[("how", match.how)] += 1
        for label, seat in [("first", match.first_claimer)] + list(match.leaders.items()):
            if seat is not None:
                t[("lead_seen", label)] += 1
                t[("lead_won", label)] += seat == match.winner
        w = match.players[match.winner]
        for key in ("cash", "income", "tolls"):
            t[("src", key)] += w.got[key]
        t[("src", "deeds")] += sum(match.value(b) for b in range(len(match.owner)) if match.held(b) == w.i)
        t[("src", "streets")] += len(match.complete(w.i)) * data["rules"]["win"]["street_bonus_k"]
        winner = match.players[match.winner]
        t["winner_cash"] += winner.vault + winner.carried * _DATA["rules"]["win"]["carried_cash_factor"]
        t["winner_net"] += match.net(winner)
        t["no_street"] += not match.completed
        for s in city.streets:
            t[("street_never", s)] += s not in match.completed
        lengths.append(match.end - _DATA["rules"]["match"]["warmup_s"])
        if match.first_street is not None:
            firsts.append(match.first_street)
    return t, lengths, firsts


def simulate(pool, players, matches, seed, overrides=None, mode=""):
    chunks = 48
    jobs = [(players, max(matches // chunks, 1), seed * 101 + i, overrides or {}, mode) for i in range(chunks)]
    total, lengths, firsts = Counter(), [], []
    for t, l, f in pool.map(run_batch, jobs):
        total.update(t)
        lengths += l
        firsts += f
    return {"t": total, "lengths": np.array(lengths), "firsts": np.array(firsts), "players": players}


# ---------------------------------------------------------------- report

def share(res, *key):
    """(win rate / fair rate, 2 standard errors of that, samples)."""
    seen, won = res["t"][("seen",) + key], res["t"][("won",) + key]
    fair = 1.0 / res["players"]
    rate = won / max(seen, 1)
    err = 2 * math.sqrt(max(rate * (1 - rate), 1e-9) / max(seen, 1))
    return rate / fair, err / fair, seen


def verdict(index, err):
    dev = abs(index - 1)
    if dev <= 0.10:
        return "ok"
    word = "TOO STRONG" if index > 1 else "TOO WEAK"
    return word if dev - err > 0.10 else word.lower() + "? (close to the line)"


def pct(x):
    return f"{100 * x:.0f}%"


def clock(s):
    return f"{int(s) // 60}:{int(s) % 60:02d}"


def table(head, rows):
    out = ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)]
    out += ["| " + " | ".join(str(c) for c in r) + " |" for r in rows]
    return out


def card_maths(data):
    """Arithmetic only, straight from the data files: what a hand of cards is worth in cash."""
    r = data["rules"]
    weights = r["deck"]["weights"]
    cb = r["cash_bundle"]
    bundle = sum(v * w for v, w in zip(cb["values"], cb["weights"])) / sum(cb["weights"])
    mean = sum(w * (bundle if c == "cash_bundle" else data["cards"][c]["cash_value"])
               for c, w in weights.items()) / sum(weights.values())
    m = r["match"]
    draws = m["main_s"] / r["draw"]["interval_s"] + m["rush_s"] / (r["draw"]["interval_s"] * r["draw"]["rush_interval_factor"])
    best = sorted((t["deed_k"] for t in r["tiers"].values()), reverse=True)
    three = 3 * (best[0] + best[0] + best[1]) + r["win"]["streets_to_win"] * r["win"]["street_bonus_k"]
    return mean, draws, three


def report(data, results, extra, matches_total, seed):
    S = data["strings"]
    name = lambda c: S.get(f"CARD_{c.upper()}_NAME", c)
    who = lambda c: S.get(f"CHAR_{c.upper()}", c)
    street = lambda s: S.get(f"STREET_{s.upper()}", s)
    chars = sorted(data["chars"])
    pockets = sorted(c for c, v in data["cards"].items() if not v["drop_only"] and v["cash_value"] <= 3)
    sizes = list(results)
    stat = lambda r, k: r["t"][("stat", k)] / r["t"]["matches"]
    mean, draws, three = card_maths(data)

    L = ["# Steal Estate balance report", "",
         f"Made {datetime.date.today().isoformat()} by `tools/balance/simulate.py` from the current files in `data/` "
         f"({matches_total:,} pretend matches, seed {seed}).", "",
         "**This is a rough computer model, not playtesting.** No person played anything and nothing here was measured "
         "in the game. The rules and numbers are real; how players behave, how long they take and how often a tackle "
         "lands are **guesses** (listed at the end). Treat every figure as a hint about where to look, "
         "then check it with real matches.", ""]

    def lead(r, key):
        return r["t"][("lead_won", key)] / max(r["t"][("lead_seen", key)], 1) * r["players"]

    def src(r):
        total = sum(r["t"][("src", k)] for k in SOURCES)
        return {k: r["t"][("src", k)] / max(total, 1) for k in SOURCES}

    def camp(res):
        return res["t"][("won", "seat", 0)] / res["t"]["matches"] * res["players"]

    same = extra["same"]
    L += ["## Snowball: does getting ahead decide it?", "",
          "1.0x is fair share. All players in a match share one style here, so style cannot explain who leads. "
          "A leader winning more than fair is normal in any game; near fair-share-times-players means it is already decided.", ""]
    rows = [[label] + [f"{lead(same[n], key):.2f}x ({lead(same[n], key) / n:.0%} of matches)" for n in sizes]
            for label, key in (("First player to claim wins", "first"), ("Leader after 1:30 wins", 90), ("Leader after 4:00 wins", 240))]
    L += table(["What"] + [f"{n} players" for n in sizes], rows) + [""]
    L += ["## Where the winner's worth comes from", "",
          "Share of everything the winner gained (bundles cashed, income, tolls received, deeds and street bonuses held at the end). "
          "Money paid out and scooped or crate money are not counted.", ""]
    L += table(["Source"] + [f"{n} players" for n in sizes],
               [[k] + [pct(src(results[n])[k]) for n in sizes] for k in SOURCES]) + [""]
    L += ["## Sitting in the vault", "",
          "One player never leaves, takes Cash Bundles whenever offered and cashes them. Win rate against fair share: "
          + ", ".join(f"{camp(extra['camper'][n]):.2f}x at {n} players" for n in sizes) + ".", ""]
    L += ["## One number changed at a time (data/ itself is unchanged)", ""]
    for n in (2, 4):
        rows = []
        for label, mixed, alike in extra["rules"][n]:
            r = mixed["t"]
            rows.append([label, f"{lead(alike, 'first'):.2f}x", f"{lead(alike, 90):.2f}x", f"{lead(alike, 240):.2f}x",
                         pct(r[("how", "streets")] / r["matches"]), pct(src(mixed)["income"]), pct(src(mixed)["cash"]),
                         " / ".join(f"{share(mixed, 'policy', p)[0] - 1:+.0%}" for p in POLICIES[:3])])
        L += [f"**{n} players**", ""]
        L += table(["Change", "First claimer", "Leader 1:30", "Leader 4:00", "3-street finish", "Income share",
                    "Bundle share", "claimer / thief / banker"], rows) + [""]

    # match shape
    L += ["## How matches go", ""]
    rows = []
    add = lambda label, fn: rows.append([label] + [fn(results[n]) for n in sizes])
    add("Matches where someone completed a street", lambda r: pct(1 - r["t"]["no_street"] / r["t"]["matches"]))
    add("Average time to the first complete street (when there is one)",
        lambda r: clock(r["firsts"].mean()) if len(r["firsts"]) else "never")
    add("Ended early by 3 complete streets", lambda r: pct(r["t"][("how", "streets")] / r["t"]["matches"]))
    add("Match length: shortest tenth ends by", lambda r: clock(np.percentile(r["lengths"], 10)))
    add("Match length: typical (middle)", lambda r: clock(np.percentile(r["lengths"], 50)))
    add("Theft attempts per match (Crowbar, Swap Meet, Big Job stage)", lambda r: f"{stat(r, 'steals_tried'):.1f}")
    add("Successful thefts per match", lambda r: f"{stat(r, 'steals_done'):.1f}")
    add("Attempts stopped by an Alarm per match", lambda r: f"{stat(r, 'alarm_blocks'):.1f}")
    add("Knockdowns per match (depends heavily on guesses)", lambda r: f"{stat(r, 'knockdowns'):.1f}")
    add("Toll money paid per match", lambda r: f"{stat(r, 'toll_k'):.0f}K")
    add("Card-cashing money per match, all players", lambda r: f"{stat(r, 'cashed_k'):.0f}K")
    add("Winner's final worth", lambda r: f"{r['t']['winner_net'] / r['t']['matches']:.0f}K")
    add("Part of the winner's worth that is cash", lambda r: pct(r["t"]["winner_cash"] / max(r["t"]["winner_net"], 1)))
    L += table(["What"] + [f"{n} players" for n in sizes], rows)
    L += ["", f"Match length is measured after the warm-up; the full length is {clock(data['rules']['match']['main_s'] + data['rules']['match']['rush_s'])}.", ""]

    L += ["### Streets that nobody ever completes", "", "Share of matches where that street was never completed by anyone.", ""]
    all_streets = [s["id"] for s in data["city"]["streets"]]
    tiers = {s["id"]: (s["tier"], s["min_players"]) for s in data["city"]["streets"]}
    L += table(["Street", "Tier"] + [f"{n} players" for n in sizes],
               [[street(s), tiers[s][0]] + [pct(results[n]["t"][("street_never", s)] / results[n]["t"]["matches"])
                                            if n >= tiers[s][1] else "not on map" for n in sizes] for s in all_streets])
    L += [""]

    # balance
    L += ["## Who wins", "",
          "\"Fair share\" means every seat is equally likely to win (50% with 2 players, 25% with 4, 17% with 6). "
          "The numbers show how far above or below that a choice lands: +20% means it wins a fifth more often than fair. "
          "Anything beyond 10% either way is flagged; \"?\" means it is so close to the line that luck in the model could explain it.", ""]
    for title, kind, items, label in (("Characters", "char", chars, who), ("Pocket cards", "pocket", pockets, name)):
        L += [f"### {title}", ""]
        rows = []
        for c in sorted(items, key=lambda c: -sum(share(results[n], kind, c)[0] for n in sizes)):
            row = [label(c)]
            for n in sizes:
                i, e, _ = share(results[n], kind, c)
                v = verdict(i, e)
                row.append(f"{i - 1:+.0%}" + ("" if v == "ok" else f" **{v}**"))
            rows.append(row)
        L += table([title[:-1]] + [f"{n} players" for n in sizes], rows) + [""]

    L += ["### Character and pocket card together", "",
          f"All {len(chars) * len(pockets)} pairs were tried. Single pairs have fewer matches behind them, so they are noisier "
          "(the ± figure is the likely wobble).", ""]
    for n in sizes:
        r = results[n]
        ranked = sorted(((share(r, "combo", c, p), c, p) for c in chars for p in pockets), key=lambda x: -x[0][0])
        clear = sum(abs(s[0] - 1) - s[1] > 0.10 for s, _, _ in ranked)
        L += [f"**{n} players** ({clear} pairs clearly beyond 10%; about {min(x[0][2] for x in ranked):,}+ tries each)", ""]
        L += table(["Best five", "vs fair", "Worst five", "vs fair"],
                   [[f"{who(a[1])} + {name(a[2])}", f"{a[0][0] - 1:+.0%} ±{a[0][1]:.0%}",
                     f"{who(b[1])} + {name(b[2])}", f"{b[0][0] - 1:+.0%} ±{b[0][1]:.0%}"]
                    for a, b in zip(ranked[:5], ranked[::-1][:5])]) + [""]

    L += ["### Play styles (these are invented, not observed)", "",
          "Each pretend player followed one of four simple styles, picked at random. This shows which habits the rules reward "
          "*in this model*; real people mix styles and adapt.", ""]
    L += table(["Style"] + [f"{n} players" for n in sizes],
               [[p] + [f"{share(results[n], 'policy', p)[0] - 1:+.0%}" for n in sizes] for p in POLICIES]) + [""]

    # sensitivity
    L += ["## How much do the guesses matter? (4 players)", "",
          "The same model, re-run with some guesses changed. A finding that survives every row is worth more than one that flips.", ""]
    rows = []
    for label, res in extra["what_if"]:
        cells = [label]
        cells += [f"{share(res, 'char', c)[0] - 1:+.0%}" for c in chars]
        best = max(pockets, key=lambda c: share(res, "pocket", c)[0])
        worst = min(pockets, key=lambda c: share(res, "pocket", c)[0])
        cells += [f"{name(best)} {share(res, 'pocket', best)[0] - 1:+.0%}", f"{name(worst)} {share(res, 'pocket', worst)[0] - 1:+.0%}",
                  pct(1 - res["t"]["no_street"] / res["t"]["matches"]), f"{stat(res, 'steals_done'):.1f}"]
        rows.append(cells)
    L += table(["Changed guess"] + [who(c) for c in chars] + ["Best pocket", "Worst pocket", "Any street done", "Thefts"], rows) + [""]

    L += ["## What to try in real matches", "",
          "- Note who claims first and who leads at 4 minutes, then who wins.",
          "- Have one person stay in their vault and cash every card for a whole match. Do they win? Is it fun for anyone?",
          "- Time the first complete street and count thefts that worked.",
          "- No rules or numbers were changed by this report. Any change is your decision.", ""]

    L += ["## Every character and pocket card pair", "",
          "Win chance compared with fair share. Bold means more than 10% away from fair.", ""]
    for n in sizes:
        rows = []
        for p in pockets:
            row = [name(p)]
            for c in chars:
                i = share(results[n], "combo", c, p)[0]
                text = f"{i - 1:+.0%}"
                row.append(f"**{text}**" if abs(i - 1) > 0.10 else text)
            rows.append(row)
        wobble = np.mean([share(results[n], "combo", c, p)[1] for c in chars for p in pockets])
        L += [f"**{n} players** (each figure can easily be off by about ±{wobble:.0%})", ""]
        L += table(["Pocket card"] + [who(c) for c in chars], rows) + [""]

    # assumptions
    G = GUESS
    L += ["## The guesses behind the model", "",
          "**Moving**",
          f"- Routes go round the canal over the four bridges, then {pct(G['detour'] - 1)} is added for walking round buildings. Distances come from the city file; the timing was not measured in the game.",
          "- Players sprint whenever they have stamina. Zip lines, canal swimming, falling in the water and jumping are ignored.",
          "- Grapple only saves a second or two on long runs to the plaza or with a stolen Deed.",
          "",
          "**Fighting and stealing**",
          f"- A dial stop is hit {pct(G['stop_hit'])} of the time at full width, less as the zone shrinks.",
          f"- An alerted owner comes to defend {pct(G['respond'])} of the time; a tackle on someone at a safe works {pct(G['catch_cracker'])}, on a runner {pct(G['catch_mover'])}.",
          f"- Each rival tries to tackle a player carrying cash, a Deed, or on the way to claim, about {100 * G['ambush_per_s']:.1f}% of the time per second of travel (thief style more).",
          f"- A third player joins a chase {pct(G['bystander'])} of the time. The tackler picks up {pct(G['scoop'])} of spilled cash.",
          f"- Glue Trap catches a passing thief {pct(G['trap_hit'])} of the time and only matters during an escape. Stun Dart only helps a chase and hits {pct(G['dart_hit'])}. Smoke Bomb only stops the owner's alert.",
          "- Lag, safe-ground pushing and dodging are not modelled.",
          "",
          "**Choosing what to do**",
          "- Offered 1 of 2, a player takes the card a simple score likes best (deeds that extend a street, money, a way to steal); the random style picks blindly. With a full hand they throw away a useless card first.",
          "- Four fixed styles: claimer (claims first), thief (steals first), banker (goes home often, plays fewer attacks), random.",
          f"- Players go home when they hold one or two Cash Bundles or a lot of cash, and everyone heads home near the end. Cashing one card takes {G['cash_card_s']} s; a new decision takes {G['react_s']} s.",
          f"- Each player runs for a crate {pct(G['crate_go'])} of the time.",
          "- Pocket card, character and style are all picked at random, and nobody changes plan because of what a rival picked.",
          "- There is no teaming up against the leader. Real friends will do that, so real leaders are probably weaker than here.",
          "",
          "**What this model is bad at**",
          "- Perks that act in the heat of a chase (Vaultie's shorter knockdown, Oinkers' speed, Sackett's smaller spill) depend on skill and position that the model barely captures. A small or zero effect here does not prove they are weak.",
          "- Defence and gadget cards are undervalued or overvalued depending on how clever players are with them.",
          "- A pocket card's result partly reflects how sensibly the pretend players use that card.",
          "- Whether any of this is fun.",
          "",
          "**Rules simplified:** disconnects, sudden death (a tie is settled by coin toss) and the Big Job's 15-second resume window are left out.",
          "",
          "To run again: `python tools/balance/simulate.py` (the full run takes about 10 minutes; "
          "add `--scale 0.1` for a quick, noisier run).", ""]
    return "\n".join(L)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--scale", type=float, default=1.0)
    ap.add_argument("--jobs", type=int, default=None)
    ap.add_argument("--seed", type=int, default=1)
    args = ap.parse_args()
    data = load_data()
    n = lambda count: max(int(count * args.scale), 96)
    what_ifs = [
        ("(nothing changed)", {}),
        ("Locks are harder", {"stop_hit": 0.55}),
        ("Locks are easier", {"stop_hit": 0.92}),
        ("Much less fighting", {"ambush_per_s": 0.001, "respond": 0.4, "catch_mover": 0.25}),
        ("Much more fighting", {"ambush_per_s": 0.012, "respond": 0.95, "catch_mover": 0.65}),
        ("Walking routes longer", {"detour": 1.5}),
        ("Cashing is slow and put off", {"cash_card_s": 2.0, "bank_at": 1.5}),
        ("Ching's bonus ignored (test only)", {"cash_perk": False}),
    ]
    changes = [
        ("(nothing changed)", {}),
        ("income.interval_s 40", {"income.interval_s": 40}),
        ("income off", {"income.interval_s": 100000}),
        ("income.interval_s 10", {"income.interval_s": 10}),
        ("win.street_bonus_k 10", {"win.street_bonus_k": 10}),
        ("win.streets_to_win 2", {"win.streets_to_win": 2}),
        ("deck.weights.crowbar 18", {"deck.weights.crowbar": 18}),
        ("draw.interval_s 15", {"draw.interval_s": 15}),
    ]
    with ProcessPoolExecutor(max_workers=args.jobs) as pool:
        results = {p: simulate(pool, p, n(c), args.seed + p) for p, c in ((2, 60000), (4, 40000), (6, 30000))}
        extra = {"camper": {p: simulate(pool, p, n(4000), args.seed + 50 + p, mode="camper") for p in results},
                 "same": {p: simulate(pool, p, n(24000), args.seed + 70 + p, mode="same") for p in results},
                 "rules": {p: [(label, simulate(pool, p, n(12000), args.seed + 80 + p, {"rules": o}),
                                simulate(pool, p, n(12000), args.seed + 85 + p, {"rules": o}, "same"))
                               for label, o in changes] for p in (2, 4)},
                 "what_if": [(label, simulate(pool, 4, n(8000), args.seed + 90, o)) for label, o in what_ifs]}
    total = sum(r["t"]["matches"] for r in list(results.values()) + list(extra["camper"].values())
                + [r for _, r in extra["what_if"]] + list(extra["same"].values())
                + [r for rows in extra["rules"].values() for row in rows for r in row[1:]])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(report(data, results, extra, total, args.seed), encoding="utf-8")
    print("Wrote docs/balance/latest.md")


if __name__ == "__main__":
    sys.exit(main())
