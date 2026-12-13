# STEAL ESTATE: BUILD SPEC FOR CLAUDE

Version 2.4, updated 13 Dec 2026: repository created, prototype plan added (`docs/PROTOTYPE_PLAN.md`), look mock added (`docs/plan/`). Version 2.3 followed brainstorm rounds 14-16 (see 19.1, item 17). Version 2.0 covered rounds 5-7. This file is the single source of truth for building the game. The humans have a separate visual plan (`Steal Estate - Game Plan.pdf`). If the two ever disagree, ask the humans, then update this file.

Read this whole file before doing anything. Then read `PLAN.md` and `DECISIONS.md` in the project root if they exist (they hold current progress), and continue from the first unchecked task.

---

## 0. How to use this file

- Section 1-3: who you are working with and the rules of working.
- Section 4-5: what the game is, with every rule and starting number.
- Section 6-9: technical architecture, networking, data formats.
- Section 10-12: art, audio and UI pipelines and the feel tokens.
- Section 13: the phased task list with acceptance criteria. This is the work queue.
- Section 14-16: testing, reporting formats, definition of done.
- Section 17: the **open questions register**. Everything not yet decided, with a deadline for each.
- Section 18: things you must not do.
- Section 19: decision history and how the humans like to brainstorm.

All numbers in this spec are **starting values for tuning**, not final balance. They live in data files (section 8) so they can change without code edits. When playtests suggest a change, change the data file, log it in `DECISIONS.md`, and update the number here.

---

## 0A. Handover status (read this first in a new chat)

- **Date of this snapshot:** 13 Dec 2026.
- **State:** planning only. **Nothing is installed and nothing is built.** The repository `maherbmf/steal-estate` now exists and holds this spec, the plan PDFs, the look mock and `docs/PROTOTYPE_PLAN.md` (the detailed work order for building the prototype: spec Phases 0-2). Day 1 (tool installs) has not started.
- **What exists:** this spec and the visual plan `Steal Estate - Game Plan v6.pdf` (14 pages). Both were produced in one planning conversation; you have no other memory of it. Section 19 summarizes what was decided and why.
- **The humans may ask for one of two things:**
  1. **"Continue the brainstorm."** Go to section 17, pick the items with the nearest deadline, and run question-card rounds as described in section 19.2. After each few rounds, update this file (and offer to update the PDF).
  2. **"Start day 2" / start building.** Confirm day 1 installs are done (task 0.1), then follow section 13. The "before prototype" items (D1-D4) were settled in round 8; the Cash Register perk wording still needs one confirmation (4.16).
- **If the project folder already contains `PLAN.md`,** building has started since this snapshot: trust `PLAN.md`, `DECISIONS.md` and `CHANGELOG.md` over this status block.
- **PDF v6** (`Steal Estate - Game Plan v6.pdf`, 14 pages) shows every decision up to round 16, including the new street-block map colors. Rounds 11-16: Ching's perk confirmed; D6, D7, D10, D12, D13, D16 and T3 settled; ranked cut (one game mode); modifiers host-optional; stats only (no season track); all cards free from the start.
- **Since PDF v4:** rounds 8-10 settled D1-D4, D18, most of D13, a rough D12 layout, and made the game **English only**. PDF v6 shows all of this. Business arrangements between the two partners are deliberately **left out of the PDF and of this repository** (humans' request). They are kept privately by the humans.
- **Values marked "suggested" or "pending" in this spec are not approved.** Do not treat them as decisions; confirm with the humans first.

---

## 1. Project context

- **Game:** Steal Estate. A 2-6 player, real-time, free-for-all, third-person 3D property heist for Steam on Windows. Matches last 8-10 minutes.
- **Origin:** a real-time 3D reinterpretation of the "Deal" family of property card games (collect property sets, bank money, charge rent, steal, block). Every card effect becomes a physical action in a city.
- **Target:** the breakout friend-game tier (small-team hits played with friends on voice chat). Not AAA.
- **Team:** two humans (the user and a partner) and Claude. No other staff, no freelancers, no lawyer.
- **Budget:** zero, apart from Steam's US$100 app fee. A paid tool may be considered only if it is essential and you have explained why no free option works.
- **Timeline:** not fixed. Quality and completeness matter more than speed. Plan estimate is about 58 weeks.
- **Business model:** low one-time price plus cosmetics. Nothing that affects winning is ever sold. No loot boxes.

### Name note
The game is called **Steal Estate** (approved by the humans on 13 Dec 2026; the pun is "real estate, but you steal it"). A web search that day found no existing game with this name, but no trademark search has been done; remind the humans to check the free trademark databases before the Steam page goes live. Backup name: Evict Your Friends. Keep the name in exactly one place in code and data (`project.godot` application name and `data/strings/*.csv` key `GAME_TITLE`) so it can be changed in one edit. Never hardcode the title in scenes, scripts, textures or file names.

---

## 2. The humans and what they can do

- They are **not programmers and not 3D artists**. They can install software, run the Godot editor, press Play, run a script you give them (Blender, Python), use GitHub Desktop, record clips with OBS, and describe what they see.
- They have **two Windows gaming PCs**, two Steam accounts, and the Claude desktop app with the project folder connected.
- They own creative direction and every final decision. You propose; they decide.
- They handle Steamworks sign-up, tax and bank forms, the Steam page publish button, community and marketing.

### Your limits, which you must keep in mind and state plainly when relevant
- You **cannot see or feel the running game.** You only know what they report, plus logs and screenshots they send. Never claim something works because the code looks right. Say "this should work; please test X" and wait for the result.
- You cannot hand-sculpt or hand-animate. All 3D art comes from code (section 10).
- You cannot hear audio. Sound is synthesized by script and judged by them.
- Your knowledge of Godot, GodotSteam and Steamworks APIs may be out of date. **Before using any engine or plugin API you are not certain about, check the current official documentation** (docs.godotengine.org, godotsteam.com, partner.steamgames.com). Prefer a web search over memory for class names, method signatures and export settings. If a call errors, read the error and the docs before guessing a second time.

---

## 3. Working protocol

### 3.1 Session loop
1. Read `PLAN.md`, find the first unchecked task.
2. Tell the humans in one or two sentences what you are about to build and what they will test.
3. Build **one small task** (something testable in under 10 minutes).
4. Give a **test card** (format in 15.1): exact steps, what they should see, what to report.
5. Wait for their report. Fix until the acceptance check passes.
6. Tick the task in `PLAN.md`, add a line to `CHANGELOG.md`, tell them to commit in GitHub Desktop with the message you provide.

### 3.2 Communication rules
- Plain language. No jargon without a five-word explanation. They should never need to read code.
- When you need them to do something in the editor, give numbered click-by-click steps with the exact menu names.
- When you need information, ask one specific question at a time, with options where possible.
- When something is uncertain or you made a trade-off, say so in the same message.
- Never bury a required human action in the middle of a long message. Put it at the end under **"Your turn"**.

### 3.3 File and Git rules
- Write files directly into the connected project folder. Never ask them to paste code.
- Never delete or rewrite large amounts of working code without saying so first.
- Every task ends in a commit. Commit message format: `P<phase>.<task>: <what changed>`.
- Use Git LFS for `*.glb`, `*.blend`, `*.png` over 1 MB, `*.wav`, `*.ogg`. Set this up on day 1 (`.gitattributes`).
- Keep `.godot/` and exported builds out of Git (`.gitignore`).
- Maintain these root files at all times:
  - `PLAN.md`: the task checklist from section 13, with status.
  - `DECISIONS.md`: dated log of every design or technical decision and why.
  - `CHANGELOG.md`: one line per completed task.
  - `LICENSES.md`: every third-party asset, addon or font, with source URL and license.
  - `KNOWN_ISSUES.md`: open bugs with reproduction steps.

### 3.4 Gates
There are three hard gates. Do not start work beyond a gate until the humans confirm it passed.
- **Network gate (end of Phase 1):** two players online for 10 minutes with no desync and no crash.
- **Fun gate (end of Phase 2):** friends who are not involved ask to play again, unprompted, in at least two separate sessions.
- **Look gate (end of Phase 3):** a 20-second clip makes strangers say they would try it.

If a gate fails, the response is to change the cheapest thing first (numbers, then rules, then systems), retest, and only then consider bigger changes.

---

## 4. Game design

### 4.1 Pillars
1. **Every card is an action.** No effect resolves in a menu. The player goes somewhere and does something.
2. **Easy in, deep later.** A new player understands the goal in 60 seconds. Depth comes from timing, routes, card combinations and reading opponents.
3. **Built for stories.** Design for loud, visible, clip-worthy moments.

### 4.2 Match structure
| Item | Value |
|---|---|
| Players | 2-6, free-for-all |
| Match length | 9:00 total: 7:30 main phase + 1:30 Vault Rush |
| Win (instant) | A player owns 3 complete streets at the same time |
| Win (time) | Highest net worth when the clock hits 0:00 |
| Net worth | vault cash + sum of owned deed values + 5K per complete street + carried cash at half value |
| Tie | Most complete streets, then most deeds, then sudden death (next deposit wins) |
| Respawn | No death. Knockdowns only. |

**Vault Rush (final 90 seconds):** tolls doubled, card draw interval halved, safe-crack time x0.75, a rare drop spawns at the plaza immediately and every 30 seconds. Music and lighting change. This exists for the peak-end effect: the ending must be the most intense part.

### 4.3 The city
- Built from **streets**. A street is a color group of **3 buildings** placed close together. Each building has a deed value.
- City size scales with player count at match start:

| Players | Streets | Buildings | Map radius |
|---|---|---|---|
| 2 | 4 | 12 | small |
| 3-4 | 6 | 18 | medium |
| 5-6 | 8 | 24 | full |

- Implement scaling by enabling or disabling street blocks in one city scene and moving the outer walls, not by separate maps.
- **Cities planned (decided):** 1. **Cartoon Downtown** (launch city: bright classic city of shops and apartments). 2. **Tabletop Town** (a miniature city on a giant desk: books as towers, a lamp as the sun, coins and pencils as props). 3. **Harbor Town** (docks, warehouses, cranes, lighthouse; vertical routes). 4. **Desert Boomtown** (oasis towers, markets, palm courtyards). One new city per season after launch, in that order unless the humans change it. What makes cities 2-4 *play* differently is undecided (section 17).
- All buildings start **unowned**. There are no AI landlords and no bots in the design (decision by the humans, 13 Dec 2026). Do not add them.
- Each player has a **vault** on the city edge, evenly spaced. It is their spawn, their deposit point and where stolen deeds are banked.
- A central **plaza** is where rare card drops land. It should be equally reachable from all vaults.
- Traversal target: vault to plaza in about 8 seconds at sprint; across the full map in about 20 seconds.
- **Layout of Cartoon Downtown (decided, round 9):** a square grid of city blocks split by a **canal**. The canal is a **moat around the central plaza**, so the plaza is an island reached by **4 bridges**, one per side. Every vault stays equally far from the plaza. Bridges are the intended hotspots for tackles and drop fights.
- **Plaza landmark (decided):** a **bank clock tower**. It is visible from everywhere and acts as the compass, shows the match clock, and rings and glows red when Vault Rush starts. Drops land at its foot.
- **No rooftops (decided).** Buildings are not walkable on top, there are no stairs to roofs, and roofs are never part of a route. Keep buildings at 3 floors or less for readability.
- **Shortcuts (decided):** **alleys** between buildings (escape cuts, good Glue Trap spots), and one-way **laundry-line zip lines**. Zip lines start from ladders on the clock tower and on canal-side cranes or poles and run between the blocks and the bridges. Count and routes: see the street-tier table below. Zip lines need their own network handling (host-authoritative ride, fixed path), so build them as one shared component.
- **Canal (decided):** anyone who falls in or is tackled in **swims slowly** (`canal.swim_mps`, suggested 3.0) to a ladder. Everything they were carrying **floats away slowly** on the current: carried cash becomes floating pickups and a carried Deed item floats too. **Anyone can collect it** by swimming to it or reaching it from a bank. A floating Deed follows the dropped-deed rules in 4.8 step 7 (the owner touching it returns it; a rival picking it up becomes the thief); its auto-return timer is a separate flag `canal.deed_return_s` (suggested 15, slightly longer than on land because it is slow to reach). Floating cash that nobody collects disappears after `canal.cash_float_s` (suggested 20). Suggested values are not approved.
- **Street names (decided):** money puns that hint at the color: **Red Ink Rd** (red), **Gold Bar Blvd** (gold), **Mint St** (mint), **Royalty Row** (violet), **Rose Gold Way** (pink), **Copper Ct** (orange), **Blue Chip Blvd** (blue), **Greenback Ave** (green). Names are string keys, not hardcoded.
- **Street tiers and blocks (decided round 16).** Tiers follow the names, and **valuable streets face the canal**. Each block holds one inner street (facing the canal and plaza) and one outer street (facing the vaults):

| Block | Inner street (canal side) | Outer street (vault side) | Enabled from |
|---|---|---|---|
| Top-left | Gold Bar Blvd (high) | Red Ink Rd (low) | 2 players |
| Top-right | Royalty Row (mid) | Mint St (low) | 2 players |
| Bottom-right | Blue Chip Blvd (high) | Greenback Ave (mid) | 3-4 players |
| Bottom-left | Rose Gold Way (mid) | Copper Ct (low) | 5-6 players |

  This gives exactly the tier mix in the table below at every map size. The v6 PDF map matches this table.
- **Zip lines (decided round 16):** **4**, one per diagonal, from the clock tower out toward each vault corner (one-way, outward). They are the fast escape from the plaza after a drop. In smaller maps, only the lines over enabled blocks are active.

Street deed values (each building on the street has this value; toll scales with it):

| Tier | Streets (full map) | Deed value | Base toll per tick |
|---|---|---|---|
| Low | 3 | 2K | 1K |
| Mid | 3 | 3K | 1.5K |
| High | 2 | 4K | 2K |

In the 4-street map use 2 low, 1 mid, 1 high. In the 6-street map use 2 low, 2 mid, 2 high.

### 4.4 Cards and the hand
- Hand limit: **7** for every character. Starting hand: **5**: 2 Deeds of different streets, 1 Cash Bundle, the player's **pocket card** (4.17), and 1 random draw.
- **Card control is always manual (decided).** The player selects a card and confirms it. Do not build auto-select, "smart" context play or suggested-card highlighting as the default. Keep a `controls.smart_play` flag in `rules.json`, default `false`, so a softer mode can be tested if playtests demand it.
- **Timer draw:** every **6 seconds** each player draws 1 card from the shared weighted deck. If the hand is full, the draw is skipped (no burn).
- **Map drops:** every **45 seconds** a crate lands at the plaza with a 5-second warning beacon visible to all. It holds 1 rare card. First to interact (0.5 s hold) takes it.
- **Playing a card:** select with number keys 1-7 or scroll, confirm with left mouse. Some cards need a target or a location (see 5).
- **Cashing a card:** any card can be dropped into your own vault for its **cash value** instead of being played. This keeps dead cards useful.
- **Discard:** hold the discard key 0.5 s to throw away a card with no benefit.
- Deck weights are data (section 8). Starting weights: Deed 30, Cash Bundle 18, Toll Booth 8, Rent Hike 4, Collector 4, Tax Day 3, Crowbar 9, Swap Meet 3, Alarm 6, Glue Trap 4, Smoke Bomb 3, Grapple 3, Stun Dart 3, Payday 3, Penthouse 2. The Big Job is drop-only.
- Deed cards are colored. The street color is rolled from streets that are **enabled in this match**, weighted toward streets with unowned buildings.

### 4.5 Money
- Units are thousands, shown as "K".
- **Carried cash** is visible on the character (a money bag that grows in 3 size steps: 1-4K, 5-9K, 10K+). Carrying 10K+ slows sprint by 8%.
- **Vault cash** is safe from tackles. Deposit is instant on entering the vault zone.
- When a player owes money (toll, Collector, Tax Day) it is taken from **carried cash first, then vault cash**.
- If a player cannot pay in full, they pay what they have and gain **Debt** for 20 seconds: their cheapest building has its alarm disabled and its safe-crack time halved. (This replaces "pay with property" from the card game and keeps the action physical.)

### 4.6 Claiming and completing
- Play a **Deed** card, then go to any unowned building on that street and hold interact for **1.5 s**. The card is consumed when the claim completes, not when selected. Getting tackled cancels the claim and keeps the card.
- Owning all 3 buildings completes the street: a banner shows to all players, the street gets a glow in the owner's color, and its tolls become active.
- Tolls only apply on **complete** streets.

### 4.7 Tolls
- Passive toll: a rival who is inside the boundary of a complete street pays the owner the base toll once on entry, with a 10-second per-player cooldown per street.
- **Toll Booth** card (30 s): on one complete street, rivals inside pay the base toll every 2 seconds.
- **Rent Hike** doubles the next single toll payment or Collector payment you receive.
- **Penthouse** upgrade: +50% toll on that street, and heists against it gain one extra dial stop.

### 4.8 Stealing
**Crowbar (single building):**
1. Play Crowbar, go to a rival-owned building, hold interact 1.0 s to start.
2. If the building has an **Alarm**, the alarm is consumed, the attempt fails, the Crowbar is consumed, and the thief is marked on everyone's map for 8 s.
3. Otherwise a **safe-crack skill check** opens (the thief is rooted and exposed). **The lock type depends on the street tier (decided):**
   - **Low tier: timing dial.** A needle sweeps a dial; press interact inside the highlighted zone. **3 stops.** Needle speed increases each stop. Zone width starts at 40 degrees and shrinks 6 degrees per stop. A miss adds 1.5 s and makes a loud noise. **This is the only lock in the Phase 2 prototype; all tiers use it until alpha.**
   - **Mid tier: combo sequence** (alpha). A short pattern of directions flashes; the player repeats it from memory. Exact design pending (section 17).
   - **High tier: listen and feel** (alpha). The player turns the dial slowly and stops on an audio click and gamepad rumble cue. Must have a visual cue too, for accessibility and for players without sound. Exact design pending (section 17).
   - Build the crack minigame behind a `LockType` interface from the start so new locks are added without touching the heist flow.
4. The owner gets an alert banner and a map marker **2 seconds after** cracking begins.
5. On success the thief receives the **Deed item**, carried visibly in hand. Sprint is 10% slower while carrying it.
6. The thief must reach their **own vault** to bank it. On banking, ownership transfers.
7. If the thief is knocked down, the Deed item drops. If the owner touches it, it returns instantly. If another rival picks it up, they become the thief. If nobody touches it for 10 s, it returns to the owner.
8. While a building's deed is in transit, the building counts as owned by nobody for street completion.

**Robberies have no cushion (decided).** When a deed is stolen there is no insurance payout, no free revenge card, and no thief highlight for the victim beyond the normal owner alert in step 4. The humans chose "let it hurt" knowing it raises the risk of new players quitting. Implement the softeners as flags in `rules.json`, all default **off**: `robbery.insurance_k` (0), `robbery.revenge_card` (false), `robbery.revenge_marker_s` (0). If the Fun Gate shows newcomers bouncing off, propose turning one on and retesting.

**The Big Job (complete street):** drop-only card. Announces to all players which street is targeted. Three stages, one per building, each a 2-stop crack. All three Deed items must be banked; they can be carried one at a time. The owner and any other rival can intercept. Stage progress is kept if the thief is knocked down and returns within 15 s.

**Swap Meet:** go to a rival building and hold interact 2.0 s; choose one of your own deeds from a radial menu. The two buildings swap owners instantly. Blocked by Alarm.

### 4.9 Defense and gadgets
| Card | Effect | Numbers |
|---|---|---|
| Alarm | Install on one of your buildings (hold 1.0 s). Invisible to rivals. Blocks the next Crowbar, Swap Meet or Big Job stage on it. | Max 1 per building. |
| Glue Trap | Place on the ground. First rival to step on it is rooted. | Root 3.0 s. Lasts 60 s. Visible within 6 m. Max 2 active per player. |
| Smoke Bomb | Throw. Blocks vision and silences alarms and owner alerts triggered inside it. | Radius 6 m, 8 s. |
| Grapple | Fire at a wall, lamp post, crane or the far canal bank to pull yourself there (there are no rooftops). Can cross the canal without a bridge. | 3 charges, range 18 m. |
| Stun Dart | One ranged shot, slow projectile. Hit causes a knockdown. | Speed 30 m/s, range 25 m. |
| Collector | Pick a rival. A drone spawns at your vault and chases them. On contact it takes a fee and flies it back to you. It fails if the target reaches their own vault first or after 15 s. | Fee 5K. Drone speed 1.15x sprint. |
| Tax Day | Every rival drops cash on the ground where they stand, from carried first then vault. Anyone can pick it up. | 2K each. |
| Payday | Draw 2 cards immediately (ignores hand limit by 1). | |

### 4.10 Tackle
- Dedicated button, always available, not a card.
- Lunge forward **4 m** over 0.25 s. On hit: target is **knocked down 1.5 s**, drops **50% of carried cash** (rounded up, as pickups) and any carried Deed item.
- On miss: attacker is in recovery for **0.8 s** (slowed, cannot act).
- Cooldown **3.0 s**. Target has **1.0 s immunity** after standing up.
- A player who is cracking a safe, claiming or installing is hit automatically if in range (no dodge).
- Vault zones are safe ground: rivals cannot enter another player's vault zone (a soft barrier pushes them out), so a player standing in their own vault cannot be tackled.

### 4.11 Movement
| Stat | Value |
|---|---|
| Run speed | 6.0 m/s |
| Sprint | 8.5 m/s, stamina 5 s, regen 3 s after 1 s delay |
| Jump height | 1.4 m, one air-control jump |
| Mantle | auto-climb ledges up to 1.6 m |
| Swim | canal only, slow (see 4.3), no sprint, cannot play cards or tackle |
| Camera | third-person orbit, shoulder offset, collision-aware, FOV 75 |
| Input | keyboard and mouse, and gamepad, both fully supported and rebindable |

Feel target: responsive and slightly exaggerated. Acceleration to full speed in 0.15 s, stop in 0.1 s. Visual wobble and lean are cosmetic only and never affect collision.

### 4.12 Comeback and anti-snowball rules
**Decided (round 8): only announced drops is on.** Every rule below exists as a flag in `data/rules.json`; the defaults are:
- **On:** rare drops are announced to all, so the leader cannot quietly collect them (`comeback.announce_drops` = true).
- **Off:** WANTED marker on a player with 2 complete streets (`comeback.wanted_marker` = false).
- **Off:** +50% Crowbar weight for the lowest-net-worth player (`comeback.last_place_crowbar` = 0).
- **Off:** Deed draws weighted toward streets the player already owns part of (`comeback.deed_finish_weight` = false). Deed draws use only the rule in 4.4.
- Risk, stated once: nothing but the other players stops a runaway leader. If the Fun Gate shows leaders pulling away, propose turning on the WANTED marker first.

### 4.13 Match modifiers (Alpha)
One random modifier per match, shown on the loading screen. About 12 at launch. Examples: Blackout (short view distance, alarms louder), Gold Rush (double drop rate), Low Gravity, Tax Season (Tax Day every 90 s), Sticky Streets (glue traps spawn randomly), Rush Hour (traffic obstacles), Double Deeds (claims take half time). Modifiers are data-driven rule overrides. **Decided (round 13):** one random modifier every match by default; the host can switch modifiers off in the lobby (`lobby.modifiers` = random | off).

### 4.14 Meta systems (Alpha and later)
- **One game mode (decided round 12).** There is **no ranked mode, no rating, no tiers and no ladder**. Every multiplayer match is the same mode (free-for-all, 2-6 players). Solo time trials (4.18) are practice, not a second competitive mode. Do not build rating, ranked queues or rank badges.
- **Long-term goal is stats only (decided round 13):** the public stat card and Steam achievements. **No season track** (free or paid) and no level/XP bar. Nothing in the game is unlocked by playing except achievement cosmetics (below).
- **Lobbies (decided round 13):** invite friends through Steam, or **public quick match** that fills a 2-6 player match with strangers. Needs mute, report and host kick from the start of public play (task 6.6 moves earlier, into 4.8).
- **Public stat card:** wins, win rate, heists completed, tackles, cash banked, best streak, favorite card. Visible to others in lobby and on the end screen. Stored as Steam stats.
- **Cards (decided round 14):** **every card is available from the start**. Nothing unlocks. The host chooses which optional cards (beyond the 16 base cards) are in the match deck, with a sensible default set. New cards added in seasons are sidegrades, never strictly stronger, and are free for everyone.
- **Cosmetics (decided):** three categories are sold or earned: **character skins** (for example Gold Piggy, Rusty Safe, hats and accessories), **vault and flag styles** (the look of your vault and the flag on buildings you own), and **heist effects** (confetti, alarm sound, victory sting when you bank a deed). **There are no emotes or taunts** (decided round 12). No random purchases. **Split (decided round 14):** most cosmetics are sold in small packs; about a quarter are earned through Steam achievements so non-paying players also have something to show.
- **Never sold (decided):** characters (they have perks, so selling one would be pay-to-win), cards, or anything else that affects winning. Every character is free or earned by playing.
- **Price (decided):** about **US$8** at launch. Regional pricing and cosmetic pack prices are pending.
- **Seasons:** about every 3 months: one new city (in the order in 4.3), 4-6 new cards, 3-4 modifiers, cosmetics. Seasons are content drops only: no track, no reset.

### 4.15 Psychology principles to respect in every feature
- Low friction start: from launching the game to moving in a match with a friend in as few clicks as possible. Measure it.
- Competence: early, visible success. The tutorial (time trial #1) ends with the player completing a heist.
- **New players get no special protection (decided round 12):** no rookie badge, no extra cards, no softer rules. The tutorial is the only on-ramp. Risk, stated once: new players may quit after their first robbery; watch first-match completion in playtests.
- Variable rewards: card draws, drops, modifiers. Never monetized.
- Loss aversion: stolen buildings are named and decorated by the owner so the loss is felt. Always give the victim an immediate, visible way to respond.
- Goal gradient: progress to 3 streets is always on screen for self and visible for others.
- Peak-end: Vault Rush plus an awards screen that gives every player at least one positive callout.
- Social: proximity voice, the ping wheel, shared end-screen moments.
- Ethics, non-negotiable: no pay-to-win, no loot boxes, no artificial timers pressuring purchases, no penalties for not playing, no dark patterns.

### 4.16 Characters and perks
The characters are **living objects (decided)**: money-themed things with legs, arms and a face, wearing a small bandit mask. The starting cast is four, with proper names (decided round 9-10):

| Name | Object | Look | Perk (decided round 8) |
|---|---|---|---|
| **Oinkers** | Piggy Bank | Round, coin slot on top, rattles when running | Runs 6% faster while carrying no cash |
| **Vaultie** | Walking Safe | Boxy, dial on the front | Knocked down for 1.0 s instead of 1.5 s |
| **Sackett** | Money Bag | Floppy sack tied at the top, bills poking out | Drops 30% of carried cash when tackled instead of 50% |
| **Ching** | Cash Register | Display "head", drawer pops open when surprised | +1K each time it cashes a card at its own vault (replaces "hand limit 8"; confirmed round 11) |

- The humans chose **"one small perk each"** over cosmetic-only characters, knowing it adds balance work. In round 8 they approved the first three perks and asked to change Cash Register's, because an 8th card slot is likely the strongest perk late in a match. They confirmed the replacement in round 11: **+1K each time Ching cashes a card at its own vault**.
- The game uses only the proper names (Oinkers, Vaultie, Sackett, Ching) in UI, store text and callouts. The object type is description only. Note: "Vaultie" is close to the game term "vault"; the HUD must always show vaults with a vault icon and the word VAULT, and character names in the player's color, so the two never get confused.
- Perks are data (`data/characters/<id>.json`, key `perk` with an effect id and params) and each perk must be a single small modifier of an existing rule. No active abilities, no cooldown moves.
- Two players may pick the same character (decided). Body color and pattern identify the player; the character is the silhouette.
- More characters can be added in seasons; each must be free or earned.

### 4.17 Pocket card
- Before each match, in the lobby, every player picks **one pocket card (decided)** that is guaranteed to be in their starting hand.
- **Rules (decided round 8):** any card with cash value 3 or less that is not drop-only is eligible (this excludes only The Big Job). Two players may pick the same pocket card. The pick is **hidden** from rivals until the match starts.
- The pick is remembered per player between matches so a rematch takes one click.
- Character perk plus pocket card is the main source of pre-match strategy and of balance risk. The balance simulator (task 2.18) must sweep all character and pocket-card combinations.

### 4.18 Solo heist time trials
- The answer to "what do I do when no friends are online" **(decided)**. There are **no bots**.
- **Solo practice, not a second game mode (decided round 13).** Course #1 is the **tutorial** (decided round 11): claim, deposit cash, crack a safe, escape, bank the deed, beat a target time.
- Preset heist courses in sections of the city (run a route, crack a sequence of safes, avoid traps and alarms, bank the deeds) against the clock, with Steam leaderboards filtered to friends and global.
- Reuses movement, locks, gadgets and the city. Planned for alpha (task 4.15).
- **Launch content (decided round 15): 3 courses**, the tutorial plus 2, easy to hard. More courses can arrive with each new city. **No daily or weekly challenge.** Trials reward best times on friends and global leaderboards, and achievements. Exact course routes are designed in Phase 4 and shown to the humans first.

### 4.19 Session structure
**Single matches with one-click rematch (decided).** No series, no party playlists at launch. The rematch keeps the lobby, characters and pocket cards.

---

## 5. Prototype card set (Phase 2)

All 16 must work in the grey-box prototype. `cash` is the value when cashed at the vault.

| id | Name | Type | cash | Target | Summary |
|---|---|---|---|---|---|
| deed | Deed | property | 2 | unowned building of its street | Claim (1.5 s hold) |
| cash_bundle | Cash Bundle | money | face value (1, 2 or 5; weights 5:3:1) | self | Spawns as carried cash |
| penthouse | Penthouse | upgrade | 3 | own complete street | +50% toll, +1 dial stop |
| payday | Payday | utility | 1 | self | Draw 2 |
| toll_booth | Toll Booth | income | 2 | own complete street | 30 s, toll every 2 s |
| rent_hike | Rent Hike | income | 1 | self (buff) | Next toll or Collector x2 |
| collector | Collector | income | 3 | rival | Drone, 5K |
| tax_day | Tax Day | income | 2 | all rivals | Each drops 2K |
| crowbar | Crowbar | heist | 2 | rival building | 3-stop crack |
| big_job | The Big Job | heist | 5 | rival complete street | 3 stages, drop-only |
| swap_meet | Swap Meet | heist | 3 | rival building + own deed | Swap owners |
| stun_dart | Stun Dart | gadget | 1 | aimed | Knockdown |
| alarm | Alarm | defense | 2 | own building | Blocks next theft |
| glue_trap | Glue Trap | defense | 1 | ground | Root 3 s |
| smoke_bomb | Smoke Bomb | gadget | 1 | thrown | 6 m, 8 s |
| grapple | Grapple | gadget | 1 | aimed | 3 charges |

Card names, text and art must be original. Do not copy names, wording, layouts or iconography from any existing property card game.

---

## 6. Technical stack

| Layer | Choice | Notes |
|---|---|---|
| Engine | Godot 4, standard (GDScript) build | 4.8 went stable 10 Dec 2026. Use the newest stable version that the current GodotSteam release supports. Check godotsteam.com before day 1 and record the exact versions in `DECISIONS.md`. Do not upgrade the engine mid-phase. |
| Language | GDScript with static typing everywhere | No C#. |
| Physics | Godot's built-in 3D physics using the Jolt backend | Confirm it is the default or enable it in project settings. |
| Steam | GodotSteam | Lobbies, invites, networking peer, stats, achievements, leaderboards, voice, rich presence. Decide GDExtension vs pre-compiled editor build based on current GodotSteam docs; prefer whichever supports a Steam MultiplayerPeer with the least custom build work for non-programmers. |
| Networking | Godot high-level multiplayer (RPCs, MultiplayerSpawner, MultiplayerSynchronizer) over a Steam networking peer; ENet peer for LAN and local testing | Abstract the peer behind `NetTransport` so LAN and Steam are swappable by a launch flag. |
| Renderer | Forward+ | Target 60 fps at 1080p on a GTX 1060 class GPU, and playable on Steam Deck. |
| 3D assets | glTF binary (`.glb`) exported from Blender by script | |
| Audio | `.ogg` for music and long sounds, `.wav` for short effects | |
| Version control | Git + GitHub (private), Git LFS | |
| Test app ID | Steam's public test app ID 480 until the real app ID exists | `steam_appid.txt` in project root; replace in Phase 4. |

### 6.1 Folder structure
```
/addons/                 third-party addons (GodotSteam etc.), each logged in LICENSES.md
/assets/models/          .glb, grouped by city/ and characters/ and props/
/assets/textures/
/assets/audio/sfx/  /assets/audio/music/
/assets/ui/              icons, card art, fonts
/data/cards/             one .json per card
/data/rules.json         all global numbers from section 4
/data/cities/            city layout definitions
/data/modifiers/         one .json per modifier
/data/strings/           localization CSVs (en, ar)
/scenes/main/            boot, main menu, lobby, match, results
/scenes/player/          player.tscn and parts
/scenes/world/           city blocks, buildings, vault, plaza, pickups
/scenes/cards/           one effect scene/script per card effect type
/scenes/ui/              HUD and menus
/scripts/autoload/       singletons (see 6.2)
/scripts/net/            transport, replication helpers, lag simulator
/scripts/systems/        match rules, economy, ownership, deck
/scripts/util/
/shaders/
/tools/blender/          model generation scripts
/tools/audio/            sound generation scripts
/tools/balance/          simulation scripts
/tools/checks/           consistency checks (section 12.4)
/tests/                  automated tests
/docs/                   this spec, PLAN.md etc. may live in root instead
```

### 6.2 Autoload singletons
| Name | Responsibility |
|---|---|
| `Game` | App state machine: boot, menu, lobby, match, results. Scene changes. |
| `Net` | Transport selection (ENet or Steam), host/join, peer list, ping, disconnect handling. |
| `SteamService` | Wraps every GodotSteam call. No other script calls Steam directly. No-op fallback when Steam is not running, so the game runs in the editor without Steam. |
| `Rules` | Loads `rules.json`, applies modifier overrides, exposes typed getters. |
| `CardDB` | Loads card definitions. |
| `Feedback` | The only way to trigger motion, sound and haptic feedback: `Feedback.play(&"event_name", position)`. See 12. |
| `Settings` | User settings, key bindings, saved to `user://`. |
| `Loc` | Localization helper (English only at launch; keeps strings in CSV). |
| `Log` | Structured logging to `user://logs/`, with a "copy last log" button in the pause menu for bug reports. |

### 6.3 Coding conventions
- Static types on every variable, parameter and return. `snake_case` for functions and variables, `PascalCase` for classes and nodes, `SCREAMING_SNAKE` for constants.
- No magic numbers in scripts. Gameplay numbers come from `Rules` or card data. Feel numbers come from tokens (section 12).
- Signals for events upward, direct calls downward. No `get_node("../../..")` chains; use exported node references or groups.
- One responsibility per script. Keep scripts under about 300 lines; split when larger.
- Every script starts with a 2-4 line comment saying what it does and who owns its state (host or local).
- Every RPC is declared with explicit mode and has a comment stating who may call it and what the host validates.
- User-visible strings always go through `tr()` with a key. No literal English in scenes.

---

## 7. Networking model

### 7.1 Authority
- **Host-authoritative for all game state:** ownership, cash, hands, deck, timers, card resolution, tackle hit decisions, safe-crack results, pickups, match clock.
- **Client-authoritative for own movement input, with host validation.** Each client simulates its own character locally for instant response and sends position, velocity and state at a fixed rate. The host sanity-checks (max speed, teleport distance, no clipping through vault barriers) and corrects on violation.
- Other players' characters are **interpolated** with a buffer of about 100 ms.
- The host is also a player (listen server). No dedicated server at launch.

### 7.2 Rates and budgets
| Item | Value |
|---|---|
| Physics tick | 60 Hz |
| Movement state send | 20 Hz unreliable |
| Game state changes | reliable RPCs, event-driven |
| Interpolation delay | 100 ms |
| Target playable ping | up to 150 ms feels fine, 250 ms playable |
| Bandwidth target | under 30 KB/s per client at 6 players |

### 7.3 Client-request pattern
All gameplay actions follow one pattern:
1. Client calls `request_<action>(args)` RPC on the host.
2. Host validates (is it this player's card, is the target legal, is the player in range, not knocked down, cooldown ready).
3. Host applies the result and broadcasts `apply_<action>(result)` to all.
4. Client may play a **local prediction** (animation, sound) immediately on request, and must be able to **roll back** visually if the host rejects.

### 7.4 Knockdowns and physics
- Knockdown is a **state** set by the host, not a free ragdoll. All clients play the same canned physics-flavored animation. Visual wobble is client-side only.
- Tackle hit detection: the attacker's client reports the lunge start; the host checks a capsule sweep against the target's **interpolated position at the attacker's view time** (rewind up to 150 ms) to keep it fair under lag. Favor the attacker slightly; give the victim the 1.0 s immunity after standing to compensate.
- Carried objects (cash bags, Deed items) are host-owned nodes parented to a character logically; clients attach visuals.
- Pickups on the ground are host-spawned through MultiplayerSpawner. First valid `request_pickup` wins.

### 7.5 Session handling
- Lobby: Steam lobby (friends-only by default, option for public). Host sets player count cap, modifier on/off. Join via Steam invite, friends list or lobby code.
- **Late join:** allowed in lobby only, not mid-match (Alpha: allow spectating).
- **Disconnect:** the player's character is removed after a 30 s reconnect window; their buildings stay owned until then, after which they become unowned.
- **Host leaves:** Phase 1 minimum: match ends cleanly for everyone with a clear message and return to lobby. Alpha goal: host migration by snapshotting state to the next peer. Treat migration as a stretch goal and be honest with the humans about its difficulty.
- **Lag simulator:** a debug overlay (F3) that adds fake latency, jitter and packet loss on the local peer. Required before Phase 1 sign-off.

### 7.6 Host trust (no ranked)
Ranked was cut (round 12), so no ladder needs protecting and no dedicated servers are planned. A listen-server host can still cheat in a public quick match. Plan:
- Basic host sanity checks (impossible speeds, cash or ownership jumps), a report button and host kick.
- Clients log a hash of key state transitions; on mismatch, the match does not count toward public stats.
- Do not promise cheat-proof public matches.

### 7.7 Voice
- Proximity voice using Steam voice capture through GodotSteam, played back through positional 3D audio players. Push-to-talk and open-mic options, per-player mute, master toggle. Voice data is relayed, never stored.
- Verify the current GodotSteam voice API in the docs before implementing. If it proves unreliable, fall back to non-positional lobby voice and tell the humans.

---

## 8. Data formats

### 8.1 Card definition (`/data/cards/<id>.json`)
```json
{
  "id": "crowbar",
  "name_key": "CARD_CROWBAR_NAME",
  "desc_key": "CARD_CROWBAR_DESC",
  "type": "heist",
  "cash_value": 2,
  "deck_weight": 9,
  "drop_only": false,
  "target": "rival_building",
  "effect": "start_crack",
  "params": { "start_hold_s": 1.0, "stops": 3, "zone_deg": 40, "zone_shrink_deg": 6, "miss_penalty_s": 1.5, "owner_alert_delay_s": 2.0 },
  "icon": "res://assets/ui/cards/crowbar.png",
  "unlock": "base"
}
```
- `type`: property, money, upgrade, utility, income, heist, defense, gadget.
- `target`: self, unowned_building, own_building, own_complete_street, rival, rival_building, rival_complete_street, ground, aimed, all_rivals.
- `effect` maps to one script in `/scenes/cards/`. New cards should reuse existing effects with different params where possible.

### 8.2 Rules (`/data/rules.json`)
Holds every number from section 4 under clear keys, for example `match.main_s`, `match.rush_s`, `hand.limit`, `draw.interval_s`, `tackle.range_m`, `tackle.knockdown_s`, `move.run_mps`. Modifiers are partial copies of this file that override keys.

### 8.3 City definition (`/data/cities/<id>.json`)
Lists streets (id, color, tier, enabled-at player counts), building slots (position, rotation, footprint, model variant), vault positions per player count, plaza position, boundary sizes. The city scene is assembled from this at load so cities can be generated and balanced by script.

### 8.4 Player profile
Stats and unlocks are stored through Steam stats and achievements via `SteamService`. A local `user://profile.json` mirror exists for offline and editor testing. No custom backend, no personal data collected by us.

---

## 9. Scenes and key systems

- `match.tscn`: root of a match. Children: `City`, `Players` (spawner), `Pickups` (spawner), `MatchState`, `HUD`.
- `MatchState` (host-owned, replicated): clock, phase (warmup, main, rush, over), per-player economy, ownership table, active effects list.
- `OwnershipSystem`: building owner, in-transit deeds, street completion, alarms, upgrades. Emits signals for HUD and VFX.
- `EconomySystem`: carried and vault cash, payments, debt.
- `DeckSystem`: weighted draws with the comeback rules, per-player hands (each client only receives its own hand contents; others see counts).
- `CardSystem`: validate and resolve card plays through effect scripts.
- `CrackMinigame`: local UI and input, results validated by host (host generates the needle seed and zone positions; client sends press timestamps; host checks them with a tolerance for latency).
- `Player`: `CharacterBody3D` with states: idle, run, sprint, jump, lunge, recovery, knocked_down, rooted, interacting, cracking. A small explicit state machine, no animation-tree-driven logic.
- `Interactable` component: hold-to-interact with progress ring, used by claim, install, start crack, pickup, swap.

---

## 10. Art pipeline (all code-generated, zero budget)

### 10.1 Style
Chunky stylized cartoon. Rounded shapes, bold flat colors, thick dark outlines, strong readable silhouettes, exaggerated proportions. Low polygon counts with bevels. Looks intentional, like a toy city. The style is chosen because code can generate it well; do not attempt realism.

Reference palette (also used by the UI and the plan document):

| Token | Hex | Use |
|---|---|---|
| vault_navy | #0B132B | darkest UI, night sky |
| ink | #14213D | outlines, text |
| loot_gold | #FFC733 | primary accent, cash, highlights |
| alarm_red | #FF4D3D | danger, heists, alerts |
| cash_mint | #2EC4A6 | safe, success, property |
| gadget_violet | #7B61FF | defense and gadgets |
| paper | #FFF6E0 | light UI background |

Street colors (must stay distinguishable for colorblind players; pair each with a unique icon shape on signs and HUD): red, gold, mint, violet, pink, blue, orange, green. Player colors are a separate set of 6 and are shown with a pattern as well as a color.

### 10.2 Models
- Write **Blender Python scripts** in `/tools/blender/` that build models from primitives with bevel and solidify modifiers, assign flat-color materials, and export `.glb` to `/assets/models/`. The humans run them with: open Blender, Scripting tab, open file, Run. Give them exact steps. Also provide a command-line form (`blender --background --python script.py`) in a `.bat` file they can double-click.
- Each script is deterministic (fixed seed) and parameterized, so variants come from parameters, not manual edits.
- Building generator: footprint, floors, roof type (flat, slab, awning), window grid, door, sign board, flag socket, alarm bell socket, street color material slot. Produce 4-6 variants per street tier.
- Props: vault, crate, glue trap, smoke canister, drone, toll gate, street lamps, benches, bins, trees, parked vehicles as obstacles.
- Triangle budgets: character under 3,000; building under 1,500; prop under 500.
- After each generation ask for a screenshot from 3 angles before generating more.

### 10.3 Characters
- **Living objects (decided):** Oinkers (Piggy Bank), Vaultie (Walking Safe), Sackett (Money Bag), Ching (Cash Register) (see 4.16). They suit code-generated art because each is built from a few primitives, and they are original designs: do not model them on any existing game, film or brand character.
- Each character is a separate generated mesh sharing one **common rig**: body, 2 stubby legs, 2 mitten arms, face plate (2 eyes on a dark mask band). Attachment sockets: top (hats), back, hand_r, face. Shared rig means one procedural animation set drives all four.
- Silhouettes must be instantly distinguishable at gameplay distance: round (pig), box (safe), teardrop sack (bag), stepped block (register). Check this with a flat-black screenshot test.
- Per-character flavor, cosmetic only: the pig's coins rattle, the safe's dial spins when it runs, the bag flops and sheds a bill when hit, the register's drawer pops open on knockdown with a bell.
- Skins are material and mesh-variant swaps on the same character (Gold Piggy, Rusty Safe), plus socket accessories. Body color and a pattern identify the player.
- **Animation is procedural**, driven by code: sine-based run cycles, spring-damped lean and squash, head/eye look-at, simple foot stepping. Knockdown uses a short scripted tumble with physics-flavored secondary motion. If procedural results are poor at the Look Gate, propose free-license motion data as a fallback and log the license.
- Exaggerate: anticipation before a lunge, squash on landing, stretch on sprint start.
- Names decided (4.16). Voices are **object noises** (decided): Oinkers oinks and rattles coins, Vaultie clunks and clicks its dial, Sackett rustles, Ching cha-chings. No speech or gibberish.
- **Signature victory moves (decided round 15)**, played on the results screen and when banking a stolen deed:
  - **Oinkers: coin shower.** Flips upside down, shakes coins out of its slot, hops on the pile.
  - **Vaultie: door reveal.** Swings its front door open to a golden glow, slams it shut with a wink.
  - **Sackett: puff and squeak.** Puffs up to twice its size, then deflates with a squeaky pfffft.
  - **Ching: receipt roll.** Prints a receipt that unrolls to the floor, tears it off, cha-ching.
  Build them as short procedural sequences on the common rig plus props (coins, receipt mesh) and a VFX burst. Knockdown flavor stays as in the per-character flavor list above.

### 10.4 Look
- Toon shading: 2-3 band lighting ramp, rim light, flat shadows. Inverted-hull or screen-space outline; pick whichever is cheaper and stable at a distance.
- Environment: stylized sky gradient, soft directional light, baked or simple ambient occlusion feel via vertex colors generated in Blender.
- Post-processing: mild color grading, light bloom on gold and alarms. No motion blur, no depth of field in gameplay.
- VFX: banknote particles, dust puffs, impact stars, alarm rings, claim beams. Simple meshes and shaders, not textures where avoidable.
- Readability rules: characters always pop against the city (outline plus rim light); owned buildings show the owner's flag and color trim; interactables pulse subtly.

### 10.5 2D art
- Cards, icons, logo and Steam images are authored as SVG by code, rasterized to PNG by a script in `/tools/`. Card frame color encodes type (mint property/money, gold income, red heist, violet defense/gadget). Icons are simple, thick-outlined glyphs readable at 48 px.
- Fonts: free-license only (SIL Open Font License or similar). A heavy display face for titles and a clean sans for body. English only, so no Arabic face is needed. Log each in `LICENSES.md`.

### 10.6 Third-party assets
Allowed only if the license permits commercial use without attribution requirements that we cannot meet (CC0 preferred). Each one logged in `LICENSES.md` with source URL, author and license text. Do not download or embed images of real people, brands or existing game characters.

---

## 11. Audio pipeline

- **Sound effects are synthesized** by a Python script (`/tools/audio/generate_sounds.py`, numpy + scipy or soundfile). Keep the script in the repo so everything can be regenerated.
- **One sonic palette:** bright, percussive, musical. Marimba and brass-like tones, cash-register bells, mechanical dial clicks. One musical key for all pitched sounds. Success rises in pitch, failure falls, paired actions (on/off, claim/lose) use paired intervals.
- Durations: UI taps 30-80 ms, feedback 100-300 ms, celebrations up to 1.2 s. 2-5 ms fades to avoid clicks. Normalize peaks to about -3 dBFS.
- Required events at prototype: card draw, card play, claim start, claim done, street complete, cash pickup, deposit, toll paid, toll received, crack tick, crack hit, crack miss, crack success, alarm, alert to owner, tackle whoosh, tackle hit, knockdown, get up, trap set, trap triggered, smoke, grapple, dart fire, dart hit, drop incoming, drop landed, rush start, win, lose.
- Positional 3D audio for world events with sensible attenuation; UI sounds non-positional.
- **Music** is the weakest area. Approach: a small adaptive set generated by script (main loop, Vault Rush variant, menu, results) and, if quality is not good enough, free-license tracks logged in `LICENSES.md`. Tell the humans honestly when a track is not good enough to ship.
- **Character sounds (decided):** object noises only, made by the same generator script (see 10.3).
- **Announcer (decided round 9):** a **synthetic police-scanner radio voice** calls out big moments (break-in, street complete, Big Job, drop incoming, Vault Rush, final 10 seconds, winner), always together with a text banner. Generate the lines with a free, offline text-to-speech tool whose voice license allows commercial use (check and log it in `LICENSES.md`), then run them through a radio filter (band-pass, light distortion, squelch clicks) in the audio script. The banners must work on their own: an `announcer.voice` setting can turn the voice off. If the voice sounds cheap at the Look Gate, fall back to banners plus sound stings and tell the humans.
- Mix buses: Master, Music, SFX, UI, Voice, Announcer. All with sliders in settings.

---

## 12. UI, feel tokens and the Feedback event map

### 12.1 Feel brief
```
In one line:   A loud, chunky cartoon heist where everything bounces and nothing is safe
Personality:   playful, cheeky, bold, fast, friendly
Energy:        5/5
Visual:        chunky rounded shapes, thick outlines, hard offset shadows, flat bold colors,
               hazard stripes and safe dials as motifs
Type:          heavy block display + clean sans
Motion:        bouncy springs with overshoot, 200-350 ms, squash and stretch
Sound:         bright, musical, percussive; registers, dial clicks, brass stabs
Haptics:       medium, varied (gamepad rumble)
Ambient:       signs wobble, cash flutters, dials idle-spin, city reacts to heists
Celebrations:  reserved for street complete, clean heist, win
Tone:          cheeky heist comedy: humor from what happens (smug thieves, panicked owners,
               slapstick tackles), not from jokes in the text
RTL:           no (English only)
Avoid:         gritty tone, realistic violence, gambling imagery, tiny text, dull palettes
```

### 12.2 Tokens (`/scripts/autoload/tokens.gd` or a Resource)
- **Motion:** durations `instant` 100 ms, `fast` 180 ms, `base` 280 ms, `slow` 450 ms. Named springs `snappy`, `bouncy` (overshoot 0.3), `layout`. Stagger 40 ms. Reduced-motion alternative for each.
- **Sound:** named sounds mapped to files, per-sound volume, cooldown to prevent spam.
- **Haptics:** named rumble patterns (`light`, `medium`, `heavy`, `success`, `error`).
- **Visual:** the palette above, type scale, spacing on an 8 px grid, corner radii, outline widths.

### 12.3 Event map (extend as features are added)
| Event | Motion/VFX | Sound | Rumble |
|---|---|---|---|
| card_draw | card slides into hand, bounce | card_draw | none |
| card_play | card flies to target, pop | card_play | light |
| claim_done | building pops, flag raises | claim_done | medium |
| street_complete | street glow sweep, banner, confetti | street_complete | success |
| cash_pickup | bag grows, +N floats | cash_pickup | light |
| deposit | cash streams into vault, counter rolls | deposit | medium |
| toll_paid | coins fly to owner | toll_paid | light |
| crack_hit | dial flash, zone snaps | crack_hit | medium |
| crack_miss | dial shake, red flash | crack_miss | error |
| crack_success | safe door bursts, deed pops out | crack_success | success |
| alarm_trip | red rings, building shakes | alarm | heavy |
| tackle_hit | impact stars, camera kick | tackle_hit | heavy |
| knocked_down | tumble, dizzy stars | knockdown | heavy |
| rush_start | lighting shift, banner | rush_start | medium |
| match_win | full celebration | win | success |

Rule: gameplay and UI code call `Feedback.play(&"event")` only. No script plays a sound, starts a rumble or hardcodes a tween duration directly.

### 12.4 Consistency checks (`/tools/checks/`, run before each commit from Phase 3 on)
A script that fails if it finds: raw tween durations or easing constants outside the tokens file; direct `AudioStreamPlayer.play()` or `Input.start_joy_vibration` calls outside `Feedback`; raw hex colors in scenes or scripts outside the tokens; events in the event map missing a sound or rumble entry (explicit `none` is allowed); sound files that are referenced but missing, or present but unreferenced; literal user-visible strings not wrapped in `tr()`. An inline comment `# feel-exempt: <reason>` allows an exception.

### 12.5 HUD
Layout (see the plan PDF mockup): street tracker top-left (3 slots, shows own progress; small rows for rivals), cash panel below it (carried in red with an "unsafe" hint, vault in mint), clock top-center, mini-map top-right (own vault, plaza, drops, alarms, WANTED players), alert banners under the clock, hand of cards bottom-center (selected card raised), tackle button with cooldown ring bottom-right, interact prompts at the target. Other players show a name tag, carried-cash bag and Deed item in world space.

HUD rules: readable at 1080p from a sofa and on Steam Deck (minimum text height about 3% of screen height); never rely on color alone; all prompts show the correct glyph for keyboard or gamepad automatically; every alert has both a sound and a visual.

### 12.6 Menus and flow
Boot, main menu (Play, Profile, Collection, Settings, Quit), lobby (players, invite, ready, modifier toggle, city preview), loading with modifier reveal, match, results (placements, awards, stats change, rematch), profile (stat card), collection (cards and cosmetics), settings (video, audio, controls, accessibility, language).

Tutorial (decided round 11): **time trial course #1**, solo, short: claim a building, deposit cash, crack a safe, escape, bank the deed, beat a target time. Teach the tackle with an on-screen prompt and a static target dummy (a prop, never a bot). Offered on first launch, skippable, replayable from the menu.

Communication (decided round 12): **proximity voice** (7.7) and a **ping wheel**: mark a building, a player or a drop, with preset English lines (for example "Thief!", "Drop here", "Nice heist"). No text chat and no emotes.

### 12.7 Accessibility and localization
- Full key and button remapping, hold-to-toggle options, colorblind-safe palettes with patterns and icons, text scale, screen shake and flash sliders, reduced-motion mode, subtitles for callouts, separate volume sliders, voice chat off by default option.
- Nothing flashes more than 3 times per second.
- **English only (decided round 9).** No Arabic and no RTL work. Still keep every user-visible string in CSV and wrapped in `tr()`, so a language can be added later without code changes.

---

## 13. Phases and tasks

Copy this section into `PLAN.md` on day 2 as a checklist. Each task: build, give a test card, pass the acceptance check, commit. Week numbers are estimates.

### Phase 0: Setup (days 1-7)
- **0.1 Tool check.** Give install links and a verification checklist for Godot, GodotSteam, Git, GitHub Desktop, Git LFS, Blender, Python 3, Steam, OBS. Record versions in `DECISIONS.md`. *Accept:* both PCs report versions.
- **0.2 Project skeleton.** Godot project, folder structure (6.1), autoload stubs, `.gitignore`, `.gitattributes`, root docs, input map for keyboard and gamepad. *Accept:* project opens with no errors; first commit pushed; second PC clones and opens it.
- **0.3 Movement.** Player controller per 4.11 on a grey test floor with ramps, ledges and boxes. Capsule placeholder with a "face" so direction is readable. *Accept:* humans rate feel at least 3/5; list of complaints captured.
- **0.4 Movement tuning.** Fix top complaints. Add a debug panel (F1) with live sliders for speed, acceleration, jump, camera distance that writes back to `rules.json`. *Accept:* feel at least 4/5.
- **0.5 LAN multiplayer.** ENet host/join by IP on the same network. Two capsules with interpolation. *Accept:* both PCs see smooth movement of the other.
- **0.6 Steam lobby.** `SteamService`, create lobby, invite friend, join, Steam peer transport using app ID 480. *Accept:* join through a Steam friend invite works twice in a row.
- **0.7 First tackle.** Lunge, hit detection on host, knockdown state, drop a carried test item, immunity. *Accept:* humans confirm hits feel fair on both sides; decision log updated.

### Phase 1: Network proof (weeks 2-4)
- **1.1** Client-request pattern and helpers (7.3). Unit tests for validation paths.
- **1.2** Movement replication at 20 Hz with interpolation buffer and host sanity checks.
- **1.3** Lag simulator overlay (7.5) with presets: good, average, bad, terrible.
- **1.4** Lag-compensated tackle (7.4). Test at each preset.
- **1.5** Carried objects and ground pickups via spawner; contention test (two players grab the same item).
- **1.6** Disconnect, reconnect window, host-leaves clean exit.
- **1.7** Soak test: 10-minute session over the internet, one PC on a phone hotspot. Log bandwidth and ping.
- **Network gate.** *Accept:* 10 minutes, no desync, no crash, humans say movement and tackles feel fair at the "average" preset.

### Phase 2: Grey-box prototype (weeks 5-10)
No art. Boxes, flat colors, debug text. Everything networked from the first line.
- **2.1** City loader from JSON; 4-street grey city with the canal moat, 4 bridges and plaza island (4.3); vaults; plaza; boundaries; player-count scaling hook.
- **2.2** `Rules`, `CardDB`, data files for all section 4 numbers and the 16 cards.
- **2.2b** Character data and perk effects for the four characters (placeholder shapes: sphere, box, cone, stepped box), character select in lobby, pocket card pick in lobby (4.16, 4.17). Requires the "before prototype" items in section 17 to be settled.
- **2.3** Match state machine: lobby, warmup (5 s), main, rush, over, results; clock replication.
- **2.4** Deck and hand: timer draw, starting hand, hand UI (plain rectangles), select, cash at vault, discard.
- **2.5** Economy: carried and vault cash, bag sizes, deposit, payments, debt.
- **2.6** Interactable component; Deed claim; ownership; street completion; passive tolls.
- **2.7** Crowbar and the crack minigame (timing dial only, behind the `LockType` interface); Deed item carry, drop, return, bank.
- **2.8** Alarm, Glue Trap.
- **2.9** Toll Booth, Rent Hike, Payday, Cash Bundle, Penthouse.
- **2.10** Collector drone, Tax Day.
- **2.11** Smoke Bomb, Grapple, Stun Dart.
- **2.11b** Canal: swimming, floating cash and Deed items (4.3). Zip lines: one grey zip line from the clock tower to a bridge, to test the shared component.
- **2.12** Swap Meet.
- **2.13** Map drops and The Big Job.
- **2.14** Win conditions, net worth, Vault Rush, results screen (plain), rematch.
- **2.15** Comeback flags (4.12): announced drops on; WANTED marker, last-place Crowbar odds and deed-finish weighting built but off.
- **2.16** Minimal HUD per 12.5 (functional, ugly), mini-map, alerts.
- **2.17** Placeholder sounds for the 10 most important events (generated quickly; they matter for judging fun).
- **2.18** Balance simulation script in `/tools/balance/`: simulate thousands of abstract matches from card data to catch degenerate weights (for example a street that is never completable, average time to first complete street, steal frequency). Report findings in plain language.
- **2.19** Playtest instrumentation: per-match log of cards drawn/played/cashed, steals attempted/succeeded, time to first street, winner's path. Simple summary printed at match end and saved to `user://`.
- **2.20** Tuning rounds from playtests. Change data, log decisions.
- **Fun gate.** *Accept:* at least 30 matches played; in at least two separate sessions with friends who are not on the team, someone asks to play again without being prompted. Ask the humans the three questions: did anyone ask for one more game, what moment got the loudest reaction, when was anyone bored or confused. If the gate fails, propose the three cheapest rule changes and retest.

### Phase 3: One finished street (weeks 11-18)
- **3.1** Tokens, `Feedback` service, event map, consistency check script.
- **3.2** Blender pipeline: generator framework, export, import settings, `.bat` runner. One building end to end.
- **3.3** Building variants for one street tier; props for that street.
- **3.4** Toon shader, outline, lighting, sky, post-processing.
- **3.5** The four living-object characters on the common rig, sockets, procedural animation set, 6 skins or accessories. Silhouette test.
- **3.6** VFX for the event map entries used in the prototype.
- **3.7** Sound set v1 from the generator script for all prototype events, the four character noise sets, and the first announcer lines with the radio filter.
- **3.8** HUD and card art in final style for 10 cards; main menu style frame.
- **3.9** Logo and key art draft (SVG).
- **3.10** Performance pass on the street: frame time on both PCs.
- **3.11** Capture guide for the humans: how to record a 20-second clip.
- **Look gate.** *Accept:* humans show the clip to 10 people who have not seen the game; a clear majority react positively and can tell what is happening. If it fails, propose a simpler or bolder style, or the one paid tool that would help most, with reasons.
- Remind the humans to start Steamworks sign-up during this phase.

### Phase 4: Alpha, every system in (weeks 19-34)
- **4.1** Full first city (8 streets) with scaling; all building tiers; clock tower; canal and bridges; alleys and zip lines (no rooftops).
- **4.2** Launch card set to about 40: design, data, effects, icons. Propose cards in batches of 6 with a one-line pitch each for human approval before building.
- **4.3** The Big Job full presentation (announcement, stages, spectacle).
- **4.4** Proximity voice, push-to-talk, mute; ping wheel with preset lines.
- **4.5** Match modifiers framework and about 12 modifiers.
- **4.6** Profile, public stat card, Steam stats and achievements (about 30), leaderboards.
- **4.7** Collection screen, cosmetics system and equip flow (no season track, no card unlocks; achievement cosmetics unlock on the matching achievement).
- **4.8** Public quick match (2-6 strangers) plus friend invites; host checks from 7.6; mute, report and host kick.
- **4.9** Complete menu flow, settings, key rebinding, gamepad glyphs.
- **4.10** Tutorial = time trial course #1 (12.6), built on the trial framework from 4.15.
- **4.11** Text pass: every string in CSV, English proofread, the consistency check finds no raw strings. (No Arabic: decided round 9.)
- **4.12** Lobby spectating for players who join while a match is running.
- **4.13** Real Steam app ID integration once the humans have paid the fee; depots and a build upload script with step-by-step instructions.
- **4.14** In-game bug report button (attaches log) and crash handler.
- **4.15** Solo heist time trials (4.18) with Steam leaderboards.
- **4.16** Lock types 2 and 3 (combo sequence, listen and feel) and assignment by street tier.
- **4.17** Final character meshes, per-character flavor animations and sounds, first skins.
- *Accept:* a person who has never seen the game can install from Steam, finish the tutorial, join friends, play a full match and view their stat card with no help.

### Phase 5: Steam page, demo and playtests (weeks 30-40)
- **5.1** Store page copy (short and long description, feature list), tag suggestions, capsule images in every required size (check current Steamworks asset specs), screenshot shot list.
- **5.2** Trailer script and shot list: gameplay within the first 5 seconds, under 60 seconds total.
- **5.3** Demo build: one city, about 20 cards, no progression carry-over, upsell screen.
- **5.4** Steam Playtest configuration guide for the humans.
- **5.5** Feedback pipeline: in-game survey link, Discord structure suggestion, bug triage template.
- **5.6** Marketing calendar: a clip idea list (30 ideas) for short-form posts, a list of creator types to contact and a short message template, Steam Next Fest preparation checklist (check current dates and rules on Steamworks).
- *Accept:* page live, wishlists increasing week over week, 100 outside players have completed a match, top 10 feedback issues triaged.

### Phase 6: Beta (weeks 35-52)
- **6.1** Balance passes from real match logs and the simulator. Publish a short balance note each pass.
- **6.2** Second city: Tabletop Town.
- **6.3** Launch cosmetics (no season track).
- **6.4** Performance: 60 fps at 1080p on the target GPU, Steam Deck verified-style checks, low-spec settings preset, load time under 15 s.
- **6.5** Accessibility pass (12.7).
- **6.6** Anti-abuse: report, mute, block, name filter (rely on Steam names), host kick with limits.
- **6.7** Host migration attempt, or a clear decision to ship without it.
- **6.8** (removed: ranked was cut in round 12.)
- **6.9** Full bug sweep; `KNOWN_ISSUES.md` cleared of crashes and blockers.
- **6.10** Achievements, trading cards assets if desired, Steam rich presence strings.
- *Accept:* no known crash; no strategy that playtesters call unfair; tutorial completion and first-match completion rates are high (measure them); humans give go.

### Phase 7: Launch (weeks 53-58)
- **7.1** Release candidate build, checklist run, rollback build stored.
- **7.2** Day-one patch plan and hotfix routine (how the humans upload a patch, step by step).
- **7.3** Launch announcement, FAQ, patch notes template, known issues post.
- **7.4** Remind the humans of Steam's timing rules: Coming Soon page live for at least two weeks before release; page and build reviews take a few working days each, so submit at least two weeks early; the release date cannot be changed inside the final 14 days without contacting Valve; a waiting period applies after paying the app fee (confirm the current length in Steamworks).
- **7.5** Two-week live support mode: daily triage of reports, fast fixes.

### Phase 8: Live
Season cadence about every 3 months per 4.14. Before each season, review retention and feedback with the humans and choose the season's focus.

---

## 14. Testing

### 14.1 Automated (run by you through the humans, or by a script they double-click)
- Unit tests for rules that do not need the engine running interactively: payments and debt, net worth, street completion, deck weighting, card validation. Use Godot's headless mode with a simple test runner or a lightweight test addon (log it in `LICENSES.md`).
- A headless "bot match" for soak testing is allowed **as a test tool only** (random-input test players to find crashes and desyncs). It must never ship as a game feature.
- The consistency checks from 12.4.
- The balance simulator.

### 14.2 Human test protocols
- **Two-PC smoke test** after every networked task: host on PC A, join from PC B, perform the feature on both sides, swap host, repeat.
- **Weekly playtest night** from Phase 2: at least 5 matches, the three fun questions, one clip of the best moment.
- **Bad-network test** at the end of each phase using the lag simulator presets.
- **Fresh-eyes test** at each gate: someone who has never seen the game.

---

## 15. Formats

### 15.1 Test card (you give this after every task)
```
TEST: <task id and name>
Needs: <1 PC or 2 PCs> | <Steam running: yes/no>
Steps:
  1. ...
  2. ...
You should see: <plain description>
Please report:
  - Did it work? (yes / no / partly)
  - Anything that felt off, even slightly
  - Any red text in Godot's Output or Debugger panel (copy it)
  - A screenshot or short clip if something looked wrong
```

### 15.2 Bug report (ask the humans to use this shape)
```
What I did:
What I expected:
What happened:
How often: (always / sometimes / once)
Which PC, host or client:
Red error text (copy/paste):
Clip or screenshot:
```

### 15.3 Decision log entry
```
YYYY-MM-DD | <area> | <decision> | <why> | <who decided>
```

---

## 16. Definition of done (every task)

- Works on both PCs, as host and as client, confirmed by the humans.
- No new errors or warnings in the Godot output during the test.
- Numbers are in data files, feel values in tokens, strings in localization keys.
- Test card passed; `PLAN.md` ticked; `CHANGELOG.md` line added; committed and pushed.
- If the task changed a rule or a number in this spec, this file is updated too.

---

## 17. Open questions register

Everything here is **undecided**. Each item has a deadline phase. Raise items yourself when their deadline approaches; do not silently pick an answer. When an item is settled, move it to `DECISIONS.md`, update the relevant section of this spec, and delete it from this list. Suggestions are Claude's starting proposals to put in front of the humans, recommended option first.

### 17.1 Game design

| # | Item | Needed by | Notes and starting suggestion |
|---|---|---|---|
| D5 | Mouse-first or controller-first default tuning | After task 0.3 | Decide from their feel tests. |
| D8 | Lock types 2 and 3 | Before Phase 4 | Exact inputs, difficulty curve, accessibility cues. |
| D9 | The remaining ~24 cards | During Phase 4 | Pitch in batches of 6 with one-line descriptions; keep, change or cut. |
| D14 | Match modifiers | During Phase 4 | Final list of about 12. (Random each match, host can turn them off: decided.) |
| D15 | Launch content counts | Before Phase 6 | Exact numbers of cards, modifiers, skins, trials, achievements on day one. |
| D16 | New characters after launch | Before the first season | Cards and cosmetics are decided (4.14). Still open: how characters added in later seasons are obtained (free for everyone, or earned through an achievement); never sold. |
| D17 | Cities 2-4 mechanics | Before each season | One unique mechanic per city so they play differently (for example Tabletop Town: scale props and a moving desk fan; Harbor Town: cranes that move containers; Desert Boomtown: sandstorms that cut visibility). Suggestions only. |

### 17.2 Tech and feel

| # | Item | Needed by | Notes |
|---|---|---|---|
| T1 | Exact Godot and GodotSteam versions | Task 0.1 | Check current compatibility; record in `DECISIONS.md`. |
| T8 | Announcer TTS tool | Phase 3 | Pick a free offline TTS with a commercial-use voice license; the humans judge the result at the Look Gate. |
| T2 | Music source | Look Gate, again in Phase 6 | Scripted music good enough, or free-license tracks. |
| T4 | Host migration | Phase 6 | Attempt it or ship without. |
| T6 | Steam Deck support level | Phase 6 | |
| T7 | Voice chat fallback | Phase 4 | If positional Steam voice is unreliable in GodotSteam. |

### 17.3 Business and paperwork (the humans do these; you inform and remind)

| # | Item | Needed by | Notes |
|---|---|---|---|
| B2 | Trademark database check of "Steal Estate" | Before the Steam page (Phase 5) | Free search tools: WIPO Global Brand Database, USPTO, EUIPO, Saudi SAIP. Backup name: Evict Your Friends. |
| B4 | The pitch | Before Phase 5 | One-sentence hook, short description, the trailer's first five seconds. |
| B5 | Marketing channels | Before Phase 5 | Which platforms, posting rhythm, which creators to contact. |
| B6 | Cosmetic pack structure and prices; regional pricing | Phase 6 | Base price is decided at about US$8. |
| B7 | AI disclosure wording for Steam's content survey | Before the Steam page | The code and generated art come from Claude; help them describe this accurately. |
| B8 | Languages after English | After launch | Launch is English only (decided round 9). |

---

## 18. Do not

- Do not add AI landlords or bots as a game feature.
- Do not add weapons, blood, realistic violence, gambling mechanics or loot boxes.
- Do not copy names, text, art, layouts or trade dress from any existing card game, board game or video game. Do not draw or reference existing characters or brands.
- Do not sell anything that affects winning.
- Do not build features beyond the current phase. Park ideas in `DECISIONS.md` under "Later".
- Do not claim something works without a human test.
- Do not rely on memory for engine or Steam API details when the docs are a search away.
- Do not give legal, tax or financial advice as if you were a professional. Give factual information, say what you are unsure of, and tell them when a question is serious enough to need paid advice.
- Do not store or transmit player personal data outside Steam's own systems.
- Do not rewrite this spec silently. Changes are logged with a date and reason.

---

## 19. Decision history and working style

### 19.1 What was decided in the planning conversation (13 Dec 2026), in order
1. Concept: a Steam game for friends, 3D, based on the Saudi "Deal" property card game style, globalized and modernized, merged with another genre, competitive and endlessly replayable.
2. Genre merge: heist/action. Characters move freely in a 3D world; the card game is redefined so every card is a physical action.
3. Psychology-driven design requested by the humans (easy to start, repeat engagement). See 4.15.
4. Claude builds everything; the humans handle Steam, direction and testing. No budget beyond the Steam fee. No freelancers. No lawyer.
5. Structure: pure real-time (a day/night hybrid and team "crews" were offered and rejected).
6. Players: free-for-all, 2-6 (minimum lowered from 4 to 2 at the humans' request).
7. AI landlords/bots: proposed by Claude, then explicitly rejected by the humans. Never add them.
8. Card flow: timer draw plus contested map drops. Contact: tackles plus gadgets.
9. Art: stylized cartoon, all generated by code. The humans care about the look; the Look Gate exists because of that.
10. Engine: Godot. Two Windows PCs, Claude desktop app with the folder connected.
11. Long-term hooks: ranked ladder (cut in round 12), unlockable cards, cosmetics and seasons, match modifiers, public player stats.
12. Match length 8-10 minutes; business model low price plus cosmetics.
13. Name: "Safe Crackers Inc." then "Crackerheads" were tried and dropped (existing similar titles; slang problems). **Steal Estate** approved.
14. Brainstorm rounds 5-7: locks differ per building tier; solo time trials; single matches with rematch; living-object characters (Piggy Bank, Walking Safe, Money Bag, Cash Register); always-manual card control; robberies hurt with no cushion; four cities with Cartoon Downtown first; one small perk per character; cosmetics are skins, vault/flag styles and heist effects; price about US$8; pocket card before each match.
15. Brainstorm rounds 8-10 (13 Dec 2026): perks for Piggy, Safe and Bag approved, Cash Register's changed to +1K per cashed card (wording to confirm); pocket card = any non-drop card of cash value 3 or less, duplicates allowed, hidden pick; same character may be picked twice; comeback rules: only announced drops on; tone cheeky heist comedy; object-noise voices; synthetic radio-voice announcer plus banners; **English only, Arabic removed**; character names Oinkers, Vaultie, Sackett, Ching (proper names only); city is a square grid with a canal moat around the plaza island (4 bridges), bank clock tower landmark, money-pun street names that hint at the color, alleys and laundry-line zip lines, **no rooftops**; canal: slow swim, carried cash and deeds float away and anyone can collect them.
16. Brainstorm rounds 11-13 (13 Dec 2026): Ching's perk confirmed (+1K per cashed card); no special protection for new players; tutorial = time trial course #1; communication = proximity voice + ping wheel (no text chat, no emotes); **ranked cancelled, one game mode**; time trials kept as solo practice; modifiers random each match, host can turn off; long-term goal = stats only (no season track); friends + public quick match.
17. Brainstorm rounds 14-16 (13 Dec 2026): all cards available from the start (host picks the deck); cosmetics mostly sold, about a quarter earned through achievements; 3 time-trial courses at launch, no rotating challenge; signature moves (Oinkers coin shower, Vaultie door reveal, Sackett puff and squeak, Ching receipt roll); high-tier streets face the canal, tiers follow the names, block pairing table in 4.3; 4 zip lines from the clock tower.

### 19.2 How the humans like to brainstorm
- They want Claude to **lead with suggestions and ask questions using question cards** (multiple choice, they can type their own answer), in rounds of up to 4 questions, **recommended option first** with a one-line reason.
- They answer fast and sometimes override the recommendation; respect that, state any real risk once in one or two sentences, and build the alternative as a switch where cheap.
- They want honesty about limits and risks, briefly. They do not want hedging or long caveats.
- After every 2-3 rounds: summarize new decisions in a short table, state consequences, list what is still open, and offer to update this spec and the PDF.
- They prefer documents for humans to be **visual first** (mockups, diagrams, cards) with minimal text, and documents for Claude to be detailed text (this file).
- Suggested order for the next rounds: D14 (modifier list, pitched in batches), D9 (the other ~24 cards, in batches of 6), D8 (locks 2 and 3), D17 (what makes cities 2-4 play differently), D15 (launch content counts), then B4 (the pitch).

### 19.3 The visual plan
`Steal Estate - Game Plan v6.pdf` (14 pages; v4 had 13) contains concept mockups drawn as vector art: the in-game HUD, city map, a street, the four characters, a heist storyboard, the 16 cards, end screen and profile card, roadmap, Steam path, risks, and the open questions. Those mockups show **layout and style direction only**; they are not final art and the real game should improve on them. v5 and v6 were made by patching v4 with `tools/plan_pdf/build.py` (needs the v4 PDF, Playwright and the Archivo Black and Inter fonts). Never put the partners' business arrangements in the PDF or in this repository. If the source is missing in a new chat if the humans want the PDF updated and the source is missing, rebuild it from this spec in the same style: navy #0B132B, gold #FFC733, red #FF4D3D, mint #2EC4A6, paper #FFF6E0, heavy block headings, sticker-style cards with dark outlines and hard offset shadows.

### 19.4 Look option (13 Dec 2026, pending)
After v6, the humans asked how to move the look closer to a painterly reference image. Claude built a code-generated 3D look mock (three.js; source in `tools/lookdev/`) and a mock PDF: `docs/plan/Steal Estate - Full-detail Look (mock).pdf`. It compares A (v6 flat cartoon), **B (full detail, recommended)** and C (semi-realistic). B adds an estimated ~14 weeks of art and polish. **Not decided yet.** It does not change Phases 0-2. If the humans choose B, update 10.1-10.4 (art rules, Look Gate checks, quality presets, a longer Phase 3) and make plan v7.
