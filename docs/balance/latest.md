# Steal Estate balance report

Made 2026-12-13 by `tools/balance/simulate.py` from the current files in `data/` (45,120 pretend matches, seed 1).

**This is a rough computer model, not playtesting.** No person played anything and nothing here was measured in the game. The rules and numbers are real; how players behave, how long they take and how often a tackle lands are **guesses** (listed at the end). Treat every figure as a hint about where to look, then check it with real matches.

## Snowball: does getting ahead decide it?

1.0x is fair share. All players in a match share one style here, so style cannot explain who leads. A leader winning more than fair is normal in any game; near fair-share-times-players means it is already decided.

| What | 2 players | 4 players | 6 players |
|---|---|---|---|
| First player to claim wins | 1.05x (52% of matches) | 1.15x (29% of matches) | 1.12x (19% of matches) |
| Leader after 1:30 wins | 1.19x (60% of matches) | 1.56x (39% of matches) | 1.71x (28% of matches) |
| Leader after 4:00 wins | 1.48x (74% of matches) | 2.12x (53% of matches) | 2.51x (42% of matches) |

## Where the winner's worth comes from

Share of everything the winner gained (bundles cashed, income, tolls received, deeds and street bonuses held at the end). Money paid out and scooped or crate money are not counted.

| Source | 2 players | 4 players | 6 players |
|---|---|---|---|
| cash | 7% | 8% | 8% |
| income | 66% | 68% | 63% |
| tolls | 9% | 12% | 18% |
| deeds | 12% | 10% | 9% |
| streets | 6% | 3% | 2% |

## Sitting in the vault

One player never leaves, takes Cash Bundles whenever offered and cashes them. Win rate against fair share: 0.00x at 2 players, 0.00x at 4 players, 0.00x at 6 players.

## One number changed at a time (data/ itself is unchanged)

**2 players**

| Change | First claimer | Leader 1:30 | Leader 4:00 | 3-street finish | Income share | Bundle share | claimer / thief / banker |
|---|---|---|---|---|---|---|---|
| (nothing changed) | 1.04x | 1.19x | 1.47x | 38% | 66% | 7% | +12% / +24% / +15% |
| income.interval_s 40 | 1.04x | 1.20x | 1.48x | 38% | 50% | 11% | +9% / +24% / +19% |
| income off | 1.00x | 1.08x | 1.39x | 36% | 0% | 25% | +14% / +23% / +20% |
| income.interval_s 10 | 1.06x | 1.23x | 1.49x | 39% | 80% | 4% | +12% / +27% / +13% |
| win.street_bonus_k 10 | 1.04x | 1.19x | 1.48x | 38% | 63% | 7% | +12% / +25% / +15% |
| win.streets_to_win 2 | 1.02x | 1.17x | 1.27x | 92% | 60% | 7% | +14% / +23% / +15% |
| deck.weights.crowbar 18 | 1.07x | 1.22x | 1.47x | 43% | 65% | 7% | +16% / +31% / +14% |
| draw.interval_s 15 | 1.01x | 1.21x | 1.51x | 46% | 63% | 9% | +19% / +24% / +16% |

**4 players**

| Change | First claimer | Leader 1:30 | Leader 4:00 | 3-street finish | Income share | Bundle share | claimer / thief / banker |
|---|---|---|---|---|---|---|---|
| (nothing changed) | 1.24x | 1.50x | 2.11x | 11% | 67% | 8% | +33% / +23% / +19% |
| income.interval_s 40 | 1.20x | 1.45x | 1.91x | 11% | 50% | 12% | +29% / +23% / +23% |
| income off | 1.21x | 1.24x | 1.70x | 12% | 0% | 28% | +30% / +23% / +25% |
| income.interval_s 10 | 1.29x | 1.53x | 2.30x | 11% | 81% | 4% | +31% / +27% / +17% |
| win.street_bonus_k 10 | 1.24x | 1.45x | 2.11x | 11% | 65% | 8% | +33% / +25% / +19% |
| win.streets_to_win 2 | 1.15x | 1.25x | 1.68x | 77% | 64% | 8% | +37% / +25% / +16% |
| deck.weights.crowbar 18 | 1.20x | 1.38x | 2.00x | 15% | 66% | 7% | +23% / +31% / +30% |
| draw.interval_s 15 | 1.26x | 1.53x | 2.14x | 16% | 63% | 9% | +31% / +20% / +33% |

## How matches go

| What | 2 players | 4 players | 6 players |
|---|---|---|---|
| Matches where someone completed a street | 100% | 100% | 100% |
| Average time to the first complete street (when there is one) | 2:35 | 2:29 | 2:24 |
| Ended early by 3 complete streets | 37% | 11% | 5% |
| Match length: shortest tenth ends by | 5:15 | 8:48 | 9:00 |
| Match length: typical (middle) | 9:00 | 9:00 | 9:00 |
| Theft attempts per match (Crowbar, Swap Meet, Big Job stage) | 10.5 | 24.0 | 37.0 |
| Successful thefts per match | 7.5 | 16.5 | 25.1 |
| Attempts stopped by an Alarm per match | 1.0 | 3.1 | 5.0 |
| Knockdowns per match (depends heavily on guesses) | 2.4 | 8.3 | 17.0 |
| Toll money paid per match | 23K | 48K | 82K |
| Card-cashing money per match, all players | 26K | 61K | 94K |
| Winner's final worth | 173K | 194K | 190K |
| Part of the winner's worth that is cash | 82% | 87% | 88% |

Match length is measured after the warm-up; the full length is 9:00.

### Streets that nobody ever completes

Share of matches where that street was never completed by anyone.

| Street | Tier | 2 players | 4 players | 6 players |
|---|---|---|---|---|
| Gold Bar Blvd | high | 10% | 22% | 26% |
| Red Ink Rd | low | 11% | 30% | 36% |
| Royalty Row | mid | 12% | 27% | 29% |
| Mint St | low | 13% | 31% | 36% |
| Blue Chip Blvd | high | not on map | 23% | 25% |
| Greenback Ave | mid | not on map | 30% | 36% |
| Rose Gold Way | mid | not on map | not on map | 31% |
| Copper Ct | low | not on map | not on map | 39% |

## Who wins

"Fair share" means every seat is equally likely to win (50% with 2 players, 25% with 4, 17% with 6). The numbers show how far above or below that a choice lands: +20% means it wins a fifth more often than fair. Anything beyond 10% either way is flagged; "?" means it is so close to the line that luck in the model could explain it.

### Characters

| Character | 2 players | 4 players | 6 players |
|---|---|---|---|
| Oinkers | -1% | +3% | +13% **too strong? (close to the line)** |
| Ching | +3% | +2% | +4% |
| Vaultie | -3% | +1% | -10% **too weak? (close to the line)** |
| Sackett | -0% | -7% | -6% |

### Pocket cards

| Pocket card | 2 players | 4 players | 6 players |
|---|---|---|---|
| Deed | +8% | +20% **too strong? (close to the line)** | +6% |
| Crowbar | +12% **too strong? (close to the line)** | +10% | +10% **too strong? (close to the line)** |
| Payday | +3% | +11% **too strong? (close to the line)** | +13% **too strong? (close to the line)** |
| Alarm | +3% | +13% **too strong? (close to the line)** | +3% |
| Cash Bundle | +1% | +1% | +6% |
| Stun Dart | -7% | +7% | +1% |
| Tax Day | -1% | -11% **too weak? (close to the line)** | +10% **too strong? (close to the line)** |
| Smoke Bomb | -4% | +4% | -2% |
| Penthouse | -6% | -3% | +5% |
| Grapple | -4% | +0% | -5% |
| Toll Booth | -0% | -1% | -12% **too weak? (close to the line)** |
| Rent Hike | +0% | -12% **too weak? (close to the line)** | -6% |
| Swap Meet | -0% | -11% **too weak? (close to the line)** | -8% |
| Glue Trap | -3% | -15% **too weak? (close to the line)** | -10% **too weak? (close to the line)** |
| Collector | -4% | -15% **too weak? (close to the line)** | -11% **too weak? (close to the line)** |

### Character and pocket card together

All 60 pairs were tried. Single pairs have fewer matches behind them, so they are noisier (the ± figure is the likely wobble).

**2 players** (1 pairs clearly beyond 10%; about 104+ tries each)

| Best five | vs fair | Worst five | vs fair |
|---|---|---|---|
| Oinkers + Deed | +27% ±17% | Oinkers + Glue Trap | -22% ±17% |
| Oinkers + Crowbar | +18% ±16% | Vaultie + Stun Dart | -19% ±17% |
| Vaultie + Glue Trap | +18% ±17% | Vaultie + Cash Bundle | -13% ±16% |
| Ching + Crowbar | +17% ±16% | Oinkers + Stun Dart | -12% ±16% |
| Sackett + Crowbar | +17% ±16% | Oinkers + Rent Hike | -12% ±16% |

**4 players** (3 pairs clearly beyond 10%; about 161+ tries each)

| Best five | vs fair | Worst five | vs fair |
|---|---|---|---|
| Oinkers + Smoke Bomb | +40% ±28% | Sackett + Glue Trap | -42% ±20% |
| Vaultie + Crowbar | +33% ±29% | Sackett + Tax Day | -36% ±21% |
| Vaultie + Deed | +29% ±27% | Ching + Collector | -29% ±23% |
| Oinkers + Payday | +29% ±27% | Oinkers + Toll Booth | -25% ±24% |
| Ching + Deed | +26% ±27% | Sackett + Smoke Bomb | -23% ±23% |

**6 players** (2 pairs clearly beyond 10%; about 167+ tries each)

| Best five | vs fair | Worst five | vs fair |
|---|---|---|---|
| Oinkers + Payday | +40% ±33% | Vaultie + Grapple | -44% ±24% |
| Oinkers + Grapple | +37% ±37% | Vaultie + Toll Booth | -36% ±25% |
| Oinkers + Tax Day | +28% ±34% | Vaultie + Collector | -27% ±27% |
| Oinkers + Cash Bundle | +28% ±35% | Sackett + Collector | -25% ±29% |
| Ching + Crowbar | +24% ±34% | Sackett + Stun Dart | -20% ±28% |

### Play styles (these are invented, not observed)

Each pretend player followed one of four simple styles, picked at random. This shows which habits the rules reward *in this model*; real people mix styles and adapt.

| Style | 2 players | 4 players | 6 players |
|---|---|---|---|
| claimer | +19% | +31% | +24% |
| thief | +21% | +29% | +35% |
| banker | +16% | +19% | +24% |
| random | -58% | -79% | -84% |

## How much do the guesses matter? (4 players)

The same model, re-run with some guesses changed. A finding that survives every row is worth more than one that flips.

| Changed guess | Ching | Oinkers | Sackett | Vaultie | Best pocket | Worst pocket | Any street done | Thefts |
|---|---|---|---|---|---|---|---|---|
| (nothing changed) | +2% | -3% | -5% | +6% | Crowbar +48% | Collector -47% | 100% | 16.5 |
| Locks are harder | -6% | +4% | +2% | -0% | Payday +21% | Tax Day -38% | 100% | 15.5 |
| Locks are easier | +4% | +3% | -2% | -5% | Crowbar +48% | Collector -29% | 100% | 17.5 |
| Much less fighting | -2% | +10% | -19% | +12% | Payday +30% | Penthouse -26% | 100% | 18.8 |
| Much more fighting | +15% | +4% | -8% | -11% | Crowbar +32% | Rent Hike -27% | 99% | 13.5 |
| Walking routes longer | +14% | -8% | +2% | -9% | Crowbar +32% | Rent Hike -30% | 100% | 14.9 |
| Cashing is slow and put off | -1% | +9% | -4% | -5% | Grapple +17% | Swap Meet -22% | 100% | 16.5 |
| Ching's bonus ignored (test only) | -2% | -2% | -4% | +8% | Crowbar +42% | Collector -35% | 100% | 16.4 |

## What to try in real matches

- Note who claims first and who leads at 4 minutes, then who wins.
- Have one person stay in their vault and cash every card for a whole match. Do they win? Is it fun for anyone?
- Time the first complete street and count thefts that worked.
- No rules or numbers were changed by this report. Any change is your decision.

## Every character and pocket card pair

Win chance compared with fair share. Bold means more than 10% away from fair.

**2 players** (each figure can easily be off by about ±17%)

| Pocket card | Ching | Oinkers | Sackett | Vaultie |
|---|---|---|---|---|
| Alarm | **+12%** | -6% | +8% | -4% |
| Cash Bundle | **+14%** | -1% | +5% | **-13%** |
| Collector | +6% | -4% | -10% | -7% |
| Crowbar | **+17%** | **+18%** | **+17%** | -3% |
| Deed | **+12%** | **+27%** | **-11%** | +6% |
| Glue Trap | -4% | **-22%** | -4% | **+18%** |
| Grapple | -2% | +5% | **-11%** | -6% |
| Payday | -6% | +6% | +7% | +6% |
| Penthouse | -3% | -9% | -3% | -8% |
| Rent Hike | **+11%** | **-12%** | +7% | -4% |
| Smoke Bomb | -3% | -2% | -3% | -6% |
| Stun Dart | -9% | **-12%** | **+12%** | **-19%** |
| Swap Meet | -1% | -4% | -8% | **+11%** |
| Tax Day | +1% | +1% | -6% | -2% |
| Toll Booth | +2% | +4% | -2% | -6% |

**4 players** (each figure can easily be off by about ±25%)

| Pocket card | Ching | Oinkers | Sackett | Vaultie |
|---|---|---|---|---|
| Alarm | **+15%** | **+24%** | **+12%** | +2% |
| Cash Bundle | **+16%** | **-10%** | -9% | +8% |
| Collector | **-29%** | **-20%** | -10% | -5% |
| Crowbar | **-11%** | +6% | **+15%** | **+33%** |
| Deed | **+26%** | **+21%** | +5% | **+29%** |
| Glue Trap | +2% | -1% | **-42%** | **-16%** |
| Grapple | -7% | **+18%** | +1% | **-13%** |
| Payday | +4% | **+29%** | +2% | **+12%** |
| Penthouse | -5% | +4% | -2% | -8% |
| Rent Hike | **-12%** | **-12%** | **-16%** | -6% |
| Smoke Bomb | +3% | **+40%** | **-23%** | -4% |
| Stun Dart | **+19%** | +1% | +8% | -1% |
| Swap Meet | -2% | **-17%** | **-12%** | **-14%** |
| Tax Day | +4% | **-13%** | **-36%** | +4% |
| Toll Booth | +5% | **-25%** | **+13%** | +2% |

**6 players** (each figure can easily be off by about ±31%)

| Pocket card | Ching | Oinkers | Sackett | Vaultie |
|---|---|---|---|---|
| Alarm | +6% | +5% | **-17%** | **+20%** |
| Cash Bundle | +2% | **+28%** | +9% | **-14%** |
| Collector | +5% | +3% | **-25%** | **-27%** |
| Crowbar | **+24%** | +10% | +2% | +4% |
| Deed | +7% | **+18%** | -1% | +2% |
| Glue Trap | -8% | -7% | -9% | **-16%** |
| Grapple | +8% | **+37%** | **-12%** | **-44%** |
| Payday | -5% | **+40%** | -8% | **+18%** |
| Penthouse | +6% | **+17%** | **+14%** | **-19%** |
| Rent Hike | **-14%** | **+11%** | -8% | **-17%** |
| Smoke Bomb | +8% | **+11%** | **-10%** | **-19%** |
| Stun Dart | +3% | +7% | **-20%** | **+12%** |
| Swap Meet | -9% | **-13%** | -0% | -10% |
| Tax Day | +3% | **+28%** | **+18%** | -9% |
| Toll Booth | **+12%** | -9% | **-13%** | **-36%** |

## The guesses behind the model

**Moving**
- Routes go round the canal over the four bridges, then 15% is added for walking round buildings. Distances come from the city file; the timing was not measured in the game.
- Players sprint whenever they have stamina. Zip lines, canal swimming, falling in the water and jumping are ignored.
- Grapple only saves a second or two on long runs to the plaza or with a stolen Deed.

**Fighting and stealing**
- A dial stop is hit 75% of the time at full width, less as the zone shrinks.
- An alerted owner comes to defend 75% of the time; a tackle on someone at a safe works 90%, on a runner 45%.
- Each rival tries to tackle a player carrying cash, a Deed, or on the way to claim, about 0.4% of the time per second of travel (thief style more).
- A third player joins a chase 10% of the time. The tackler picks up 80% of spilled cash.
- Glue Trap catches a passing thief 35% of the time and only matters during an escape. Stun Dart only helps a chase and hits 50%. Smoke Bomb only stops the owner's alert.
- Lag, safe-ground pushing and dodging are not modelled.

**Choosing what to do**
- Offered 1 of 2, a player takes the card a simple score likes best (deeds that extend a street, money, a way to steal); the random style picks blindly. With a full hand they throw away a useless card first.
- Four fixed styles: claimer (claims first), thief (steals first), banker (goes home often, plays fewer attacks), random.
- Players go home when they hold one or two Cash Bundles or a lot of cash, and everyone heads home near the end. Cashing one card takes 0.6 s; a new decision takes 0.8 s.
- Each player runs for a crate 55% of the time.
- Pocket card, character and style are all picked at random, and nobody changes plan because of what a rival picked.
- There is no teaming up against the leader. Real friends will do that, so real leaders are probably weaker than here.

**What this model is bad at**
- Perks that act in the heat of a chase (Vaultie's shorter knockdown, Oinkers' speed, Sackett's smaller spill) depend on skill and position that the model barely captures. A small or zero effect here does not prove they are weak.
- Defence and gadget cards are undervalued or overvalued depending on how clever players are with them.
- A pocket card's result partly reflects how sensibly the pretend players use that card.
- Whether any of this is fun.

**Rules simplified:** disconnects, sudden death (a tie is settled by coin toss) and the Big Job's 15-second resume window are left out.

To run again: `python tools/balance/simulate.py` (the full run takes about 10 minutes; add `--scale 0.1` for a quick, noisier run).
