# Steal Estate balance report

Made 2026-12-13 by `tools/balance/simulate.py` from the current files in `data/` (205,680 pretend matches, seed 1).

**This is a rough computer model, not playtesting.** No person played anything and nothing here was measured in the game. The rules and numbers are real; how players behave, how long they take and how often a tackle lands are **guesses** (listed at the end). Treat every figure as a hint about where to look, then check it with real matches.

## Headlines

1. **Cashing cards looks far more valuable than owning buildings.** This part is plain arithmetic: a player is dealt up to about 105 cards in a match, worth 1.9K each on average, so up to roughly 195K if every one is cashed. Three complete streets plus their bonuses are worth about 48K. Cashing takes no hold time and nobody can tackle you inside your own vault. In the model, cash makes up 77% at 2, 87% at 4, 90% at 6 players of the winner's final worth.
2. **Staying in your vault all match beats fair share with 4 and 6 players** (extra check). One player who never leaves and cashes everything won 4% of 2-player matches (fair share 50%); 36% of 4-player matches (fair share 25%); 45% of 6-player matches (fair share 17%). Rivals cannot enter your vault zone, so their only defence is to finish 3 streets first (which in this model happens often with 2 players).
3. **Ching looks much too strong.** Ching is +25% at 2, +86% at 4, +123% at 6 players compared with fair share. +1K on a card worth 1.9K on average is about half as much money again, every time. With that bonus ignored (a test inside the model only), 4-player results were: Ching -2%, Oinkers +6%, Sackett -3%, Vaultie -1%.
4. **Characters outside fair share by more than 10%:** Ching at 2 players (+25%); Sackett at 2 players (-10%); Ching at 4 players (+86%); Oinkers at 4 players (-24%); Sackett at 4 players (-31%); Vaultie at 4 players (-32%); Ching at 6 players (+123%); Oinkers at 6 players (-36%); Sackett at 6 players (-41%); Vaultie at 6 players (-44%). When one character wins a lot more, the others must win less, so read this together with point 3.
5. **No pocket card stands out.** Averaged over the characters, every one is within 5% of fair share. One chosen card among up to about 105 dealt makes little difference in this model.
6. **Ending early by 3 streets** happened in 48% at 2, 22% at 4, 12% at 6 players. The first complete street took about 2:04 at 2, 2:08 at 4, 2:06 at 6 players.
7. **Tax Day probably does nothing to its victims** (found while reading the code, not tested in the game). The dropped cash lands 0.8 m from the victim and pickup reach is 1.2 m, so they scoop it straight back up. Please have this checked before judging that card.

## How matches go

| What | 2 players | 4 players | 6 players |
|---|---|---|---|
| Matches where someone completed a street | 99% | 99% | 100% |
| Average time to the first complete street (when there is one) | 2:04 | 2:08 | 2:06 |
| Ended early by 3 complete streets | 48% | 22% | 12% |
| Match length: shortest tenth ends by | 3:35 | 6:14 | 8:14 |
| Match length: typical (middle) | 9:00 | 9:00 | 9:00 |
| Theft attempts per match (Crowbar, Swap Meet, Big Job stage) | 9.8 | 23.9 | 37.7 |
| Successful thefts per match | 6.6 | 15.4 | 23.8 |
| Attempts stopped by an Alarm per match | 1.5 | 4.6 | 7.8 |
| Knockdowns per match (depends heavily on guesses) | 2.0 | 6.9 | 15.1 |
| Toll money paid per match | 24K | 59K | 104K |
| Card-cashing money per match, all players | 198K | 491K | 780K |
| Winner's final worth | 141K | 183K | 204K |
| Part of the winner's worth that is cash | 77% | 87% | 90% |

Match length is measured after the warm-up; the full length is 9:00.

### Streets that nobody ever completes

Share of matches where that street was never completed by anyone.

| Street | Tier | 2 players | 4 players | 6 players |
|---|---|---|---|---|
| Gold Bar Blvd | high | 12% | 25% | 30% |
| Red Ink Rd | low | 14% | 33% | 42% |
| Royalty Row | mid | 13% | 29% | 37% |
| Mint St | low | 14% | 34% | 44% |
| Blue Chip Blvd | high | not on map | 26% | 31% |
| Greenback Ave | mid | not on map | 32% | 40% |
| Rose Gold Way | mid | not on map | not on map | 36% |
| Copper Ct | low | not on map | not on map | 44% |

## Who wins

"Fair share" means every seat is equally likely to win (50% with 2 players, 25% with 4, 17% with 6). The numbers show how far above or below that a choice lands: +20% means it wins a fifth more often than fair. Anything beyond 10% either way is flagged; "?" means it is so close to the line that luck in the model could explain it.

### Characters

| Character | 2 players | 4 players | 6 players |
|---|---|---|---|
| Ching | +25% **TOO STRONG** | +86% **TOO STRONG** | +123% **TOO STRONG** |
| Oinkers | -4% | -24% **TOO WEAK** | -36% **TOO WEAK** |
| Sackett | -10% **too weak? (close to the line)** | -31% **TOO WEAK** | -41% **TOO WEAK** |
| Vaultie | -10% | -32% **TOO WEAK** | -44% **TOO WEAK** |

### Pocket cards

| Pocket card | 2 players | 4 players | 6 players |
|---|---|---|---|
| Payday | +2% | +4% | +3% |
| Deed | +5% | +3% | +0% |
| Crowbar | +2% | +2% | +1% |
| Smoke Bomb | -1% | +2% | +3% |
| Penthouse | -1% | +3% | +0% |
| Collector | -1% | -0% | +2% |
| Swap Meet | -1% | -0% | +1% |
| Toll Booth | -1% | -2% | +2% |
| Stun Dart | +1% | +1% | -3% |
| Cash Bundle | -1% | -1% | +1% |
| Grapple | +0% | -1% | -1% |
| Alarm | -1% | -2% | -1% |
| Tax Day | -1% | -2% | -3% |
| Rent Hike | -1% | -3% | -2% |
| Glue Trap | -1% | -3% | -3% |

### Character and pocket card together

All 60 pairs were tried. Single pairs have fewer matches behind them, so they are noisier (the ± figure is the likely wobble).

**2 players** (15 pairs clearly beyond 10%; about 1,907+ tries each)

| Best five | vs fair | Worst five | vs fair |
|---|---|---|---|
| Ching + Grapple | +30% ±4% | Vaultie + Smoke Bomb | -14% ±4% |
| Ching + Deed | +28% ±4% | Vaultie + Rent Hike | -14% ±4% |
| Ching + Crowbar | +27% ±4% | Sackett + Swap Meet | -13% ±4% |
| Ching + Collector | +27% ±4% | Sackett + Toll Booth | -13% ±4% |
| Ching + Payday | +26% ±4% | Vaultie + Glue Trap | -13% ±4% |

**4 players** (60 pairs clearly beyond 10%; about 2,530+ tries each)

| Best five | vs fair | Worst five | vs fair |
|---|---|---|---|
| Ching + Penthouse | +92% ±8% | Sackett + Glue Trap | -38% ±6% |
| Ching + Payday | +91% ±8% | Vaultie + Toll Booth | -37% ±6% |
| Ching + Grapple | +90% ±8% | Sackett + Collector | -36% ±6% |
| Ching + Deed | +90% ±8% | Vaultie + Glue Trap | -35% ±6% |
| Ching + Collector | +89% ±8% | Sackett + Rent Hike | -35% ±6% |

**6 players** (60 pairs clearly beyond 10%; about 2,855+ tries each)

| Best five | vs fair | Worst five | vs fair |
|---|---|---|---|
| Ching + Cash Bundle | +136% ±11% | Vaultie + Grapple | -51% ±6% |
| Ching + Smoke Bomb | +131% ±11% | Vaultie + Penthouse | -51% ±6% |
| Ching + Payday | +129% ±11% | Sackett + Cash Bundle | -51% ±6% |
| Ching + Grapple | +127% ±11% | Vaultie + Rent Hike | -50% ±6% |
| Ching + Penthouse | +125% ±11% | Sackett + Tax Day | -48% ±6% |

### Play styles (these are invented, not observed)

Each pretend player followed one of four simple styles, picked at random. This shows which habits the rules reward *in this model*; real people mix styles and adapt.

| Style | 2 players | 4 players | 6 players |
|---|---|---|---|
| claimer | +43% | +18% | +11% |
| thief | +11% | +1% | +10% |
| banker | -14% | +8% | +12% |
| random | -41% | -27% | -32% |

## How much do the guesses matter? (4 players)

The same model, re-run with some guesses changed. A finding that survives every row is worth more than one that flips.

| Changed guess | Ching | Oinkers | Sackett | Vaultie | Best pocket | Worst pocket | Any street done | Thefts |
|---|---|---|---|---|---|---|---|---|
| (nothing changed) | +85% | -23% | -33% | -28% | Payday +11% | Glue Trap -9% | 99% | 15.4 |
| Locks are harder | +88% | -25% | -31% | -31% | Grapple +8% | Tax Day -7% | 99% | 14.3 |
| Locks are easier | +87% | -25% | -28% | -32% | Payday +5% | Stun Dart -6% | 99% | 16.1 |
| Much less fighting | +85% | -22% | -29% | -32% | Deed +6% | Toll Booth -6% | 100% | 17.3 |
| Much more fighting | +90% | -24% | -31% | -33% | Tax Day +7% | Smoke Bomb -7% | 99% | 12.9 |
| Walking routes longer | +85% | -23% | -30% | -31% | Swap Meet +10% | Penthouse -5% | 99% | 13.5 |
| Cashing is slow and put off | +96% | -28% | -32% | -33% | Penthouse +12% | Toll Booth -7% | 99% | 14.5 |
| Ching's bonus ignored (test only) | -2% | +6% | -3% | -1% | Payday +11% | Glue Trap -12% | 99% | 15.5 |

## What to try in real matches

- Have one person stay in their vault and cash every card for a whole match. Do they win? Is it fun for anyone?
- Write down, per match: time of the first complete street, how many thefts worked, and how much of the winner's worth was cash.
- Play Tax Day on a friend and watch whether their cash actually ends up on the ground for others.
- If Ching keeps winning, look at the +1K per cashed card first.
- No rules or numbers were changed by this report. Any change is your decision.

## Every character and pocket card pair

Win chance compared with fair share. Bold means more than 10% away from fair.

**2 players** (each figure can easily be off by about ±4%)

| Pocket card | Ching | Oinkers | Sackett | Vaultie |
|---|---|---|---|---|
| Alarm | **+22%** | -8% | **-10%** | -8% |
| Cash Bundle | **+22%** | -1% | **-12%** | **-12%** |
| Collector | **+27%** | -6% | **-12%** | **-13%** |
| Crowbar | **+27%** | -2% | -9% | -9% |
| Deed | **+28%** | -2% | -5% | -2% |
| Glue Trap | **+25%** | -8% | -10% | **-13%** |
| Grapple | **+30%** | -8% | **-13%** | -7% |
| Payday | **+26%** | +1% | -8% | -9% |
| Penthouse | **+23%** | -7% | **-12%** | -9% |
| Rent Hike | **+22%** | -2% | -8% | **-14%** |
| Smoke Bomb | **+25%** | -5% | -10% | **-14%** |
| Stun Dart | **+25%** | -3% | -10% | -8% |
| Swap Meet | **+25%** | -7% | **-13%** | -9% |
| Tax Day | **+24%** | -5% | **-11%** | **-10%** |
| Toll Booth | **+23%** | -3% | **-13%** | **-12%** |

**4 players** (each figure can easily be off by about ±6%)

| Pocket card | Ching | Oinkers | Sackett | Vaultie |
|---|---|---|---|---|
| Alarm | **+83%** | **-29%** | **-30%** | **-29%** |
| Cash Bundle | **+82%** | **-25%** | **-29%** | **-34%** |
| Collector | **+89%** | **-23%** | **-36%** | **-31%** |
| Crowbar | **+84%** | **-19%** | **-27%** | **-30%** |
| Deed | **+90%** | **-22%** | **-28%** | **-29%** |
| Glue Trap | **+88%** | **-27%** | **-38%** | **-35%** |
| Grapple | **+90%** | **-25%** | **-35%** | **-32%** |
| Payday | **+91%** | **-24%** | **-24%** | **-31%** |
| Penthouse | **+92%** | **-24%** | **-27%** | **-30%** |
| Rent Hike | **+80%** | **-23%** | **-35%** | **-33%** |
| Smoke Bomb | **+84%** | **-21%** | **-28%** | **-30%** |
| Stun Dart | **+89%** | **-26%** | **-32%** | **-30%** |
| Swap Meet | **+81%** | **-22%** | **-26%** | **-33%** |
| Tax Day | **+85%** | **-28%** | **-33%** | **-34%** |
| Toll Booth | **+86%** | **-20%** | **-32%** | **-37%** |

**6 players** (each figure can easily be off by about ±8%)

| Pocket card | Ching | Oinkers | Sackett | Vaultie |
|---|---|---|---|---|
| Alarm | **+122%** | **-36%** | **-40%** | **-47%** |
| Cash Bundle | **+136%** | **-34%** | **-51%** | **-42%** |
| Collector | **+124%** | **-31%** | **-39%** | **-45%** |
| Crowbar | **+116%** | **-36%** | **-38%** | **-39%** |
| Deed | **+118%** | **-41%** | **-39%** | **-38%** |
| Glue Trap | **+124%** | **-43%** | **-43%** | **-46%** |
| Grapple | **+127%** | **-36%** | **-44%** | **-51%** |
| Payday | **+129%** | **-29%** | **-37%** | **-45%** |
| Penthouse | **+125%** | **-35%** | **-37%** | **-51%** |
| Rent Hike | **+121%** | **-37%** | **-43%** | **-50%** |
| Smoke Bomb | **+131%** | **-35%** | **-40%** | **-44%** |
| Stun Dart | **+115%** | **-38%** | **-44%** | **-43%** |
| Swap Meet | **+121%** | **-39%** | **-39%** | **-40%** |
| Tax Day | **+115%** | **-37%** | **-48%** | **-41%** |
| Toll Booth | **+123%** | **-32%** | **-40%** | **-43%** |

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
- Four fixed styles: claimer (claims first), thief (steals first), banker (goes home often, plays fewer attacks), random.
- Players go home when they hold a few spare cards or a lot of cash, and everyone heads home near the end. Cashing one card takes 0.6 s; a new decision takes 0.8 s.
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
