# Steal Estate: rule set v3

14 Dec 2026. **Approved by the owner and built.** It replaces sections 4 and 5 of `CLAUDE_BUILD_SPEC.md`. Every number is a starting value for playtests and lives in `data/rules.json`.

> **Steal your friends' houses. Carry them home on your head. Be the richest street in town when the last rent is paid.**

---

## 0. The pillars

When two ideas conflict, the one that serves an earlier pillar wins.

1. **The house on your head.** Stealing, carrying and losing a whole living shop is the game. Anything that does not lead to that moment goes.
2. **Everyone sees it coming.** The alarm, the shop above the crowd and the line to the thief are visible to all. Every attack has an answer and no loss is a surprise.
3. **Never out of it.** Rent grows, the last one gets a gift, and one theft moves the score twice.
4. **Learned by doing it once.** One button, one picture. If it needs a paragraph, it is cut.

What it must look like:

1. **Dusk with the lamps on.** Warm light means home or loot; violet shade means street.
2. **Real stuff, goofy shapes.** Wool, brass, brick and wet stone on silly outlines. Never plastic, never flat.
3. **Shops and thieves read first.** They are the brightest and most colourful things in any picture.
4. **Property paperwork.** One sheet, one typeface pair, one red. No boxes inside boxes.

## 1. Why the current game is not working

| # | Problem | Evidence in the project | What it does to a player |
|---|---|---|---|
| 1 | **The fantasy is missing.** The game is called Steal Estate, but you steal a piece of paper. | A theft is: hold E, play a lock game on the screen, carry a "Deed item", walk into a circle. | Nothing to laugh at, nothing to clip, nothing a watcher understands. |
| 2 | **The score is invisible.** | In our balance model about 68% of a winner's gains is automatic income, and about 87% of the winning total is cash in a vault nobody can see or touch (4 players). | Players cannot tell who is winning or why they lost. Robbing a house barely matters. |
| 3 | **Too many systems, none of them deep.** | 39 cards, 4 guns with health and respawn, tackles, 3 locks, tolls, income, debt, deeds, 2 ways to win, 12 twists, pocket cards, perks. | "The mechanics are not obvious": each rule has to be learned and none explains another. |
| 4 | **The guns fight the heist.** | Ching's gun reaches 70 m and needs 4 hits, about 2 seconds. Death costs 5 s and everything you carry. | The best answer to every situation is to shoot. The player with the best aim wins a game about property. |
| 5 | **Long stretches with nothing to decide.** | One card choice every 20 s; claiming is "run to a door and hold E". | Waiting, then errands. |
| 6 | **The city is big and empty.** | About 160 m across for 2-6 people, mostly paving. | You rarely meet anybody, so the fun part (people) rarely happens. |
| 7 | **The look argues with itself.** | Photo textures on the city, shiny toys as characters, stickers as interface. | It reads as unfinished, whatever the detail level. |
| 8 | **Nobody has tested the fun.** | Every match log saved on this PC comes from an automated test. The Fun Gate was skipped. | We have been adding content to an unproven core. |

The root cause is one thing: the card game was converted rule by rule into a 3D world. v3 starts from the **feeling** of that card game (collect three of a kind, steal, "nooo!") and finds the simplest physical action that gives it.

## 2. What the research says, and the rule it produced

| Finding | Source | Rule |
|---|---|---|
| Games hold people by satisfying three needs: **choice, competence, connection**. | Ryan, Rigby & Przybylski 2006 | Every second offers a choice of house (2.1). First success in about 10-20 seconds. Everything valuable comes from another person. |
| **Suspense beats dominance.** Players felt most competent in one-sided wins but enjoyed close ones more, and 69% chose to replay the close one. | Abuhamdeh, Csikszentmihalyi & Jalal 2015 | Three paydays, each worth double the last. So the last one can change the winner. |
| **Loss hurts most when it breaks an expectation.** Interviews with 12 players: frustration comes from events worse than expected, and repeated surprises make people quit. | Ballou & Deterding 2023 | One honest promise from second one: *"Anything on your street can be stolen. Paid rent is yours for ever."* |
| **Holding a thing makes it feel yours**, more than legal ownership does. | Reb & Connolly 2007 | You carry every house home with your own hands; houses have faces. |
| **In a steal-and-deposit game, stealing must not be the best plan.** In *The Finals*, 46.6% of cashouts were stolen and kept. The makers aimed for 30-40%, paid about 30% of the value on deposit, and shortened the defenders' respawn. They also found that punishing wiped teams mostly hurt teams already losing. | Embark Studios, 2024 | 1 coin the moment you bring a house home. Thieves are slow and loud. Being knocked over never costs saved money. |
| **Crowded first fights are chaos for newcomers.** Spreading the first objectives raised clean two-team fights to 85-90%. | Same | The first delivery puts one house on each player's side of the Square. |
| **Free-for-all has a built-in problem:** skill decides, or the group gangs up and decides. It can be reduced, not solved. | Jaffe, GDC 2019 | Sets of three make different houses valuable to different people, so robberies spread instead of always hitting the leader. |
| **When friends differ in skill, weak players get frustrated and strong ones bored.** Balancing helped both enjoy it. | Vicencio-Moreira et al. 2015 | Last place gets a free tower each morning and better cards. Tackle rewards position more than aim. |
| **Feedback has a sweet spot.** 3,018 players: none and extreme were both worse than medium or high. | Kao 2020 | Big effects only for the five big moments (section 8). |
| **Friend games spread by being watched**, with near-voice chat, simple goals and failure that is funny. | Coverage of Lethal Company, R.E.P.O., PEAK | Every important event is visible from 50 m and funny without explanation. |

2.1 Seven recurring choices replace the hand of cards: big and slow or small and fast; the house that completes *my* set or the one that breaks *theirs*; far and unguarded or near and guarded; chase the thief or rob them while they are out; carry on or throw; use the card now or keep it; go for the tower or let the others fight over it.

---

## 3. The rules a player needs (all of them)

1. **Grab a house. Carry it to your street. It's yours.**
2. **At each payday, every house on your street pays 1 coin per floor.** Three of the same shop pay **double**.
3. **Anything on a street can be stolen. Paid rent is safe for ever.**
4. **Three days. Rent doubles every day. Most coins wins.**

If a feature cannot be explained by one of these four lines, it does not go in.

### Controls
| Action | Key | When carrying |
|---|---|---|
| Move, jump | WASD, Space | same, slower |
| **Grab / put down** | E (hold to uproot) | E puts it down |
| **Blaster** | left mouse | becomes **Throw** |
| **Tackle** | F | not available |
| **Card** | Q | Q |

No sprint and no stamina bar: one good running speed.

---

## 4. The match

**2-6 players, best with 4-6. 7 minutes 30: three days of 2:20, each ending in a 10-second payday show.**

| Moment | What happens | Feeling |
|---|---|---|
| **0:00 Morning** | Houses are delivered to the Square: one on each player's side plus one extra (two extra with 2 players). From day 2, last place finds a free **tower** by their own gate. With 5 or 6 players the last two do. | Race, choice |
| **about 1:05 The tower** | The clock tower strikes. After a 5-second warning a 3-floor house drops in the middle of the Square. | Brawl |
| **2:00 Last call** | 20 seconds left. Sky turns red, music speeds up. | Panic |
| **2:20 Payday** | Everyone freezes. Street by street the houses hop and coins fly to their owner; the ranking shuffles in view. | Relief, rage, plans |

| | Day 1 | Day 2 | Day 3 |
|---|---|---|---|
| Light | Morning | Golden afternoon | Sunset into red dusk |
| Rent | ×1 | ×2 | ×4 |
| Delivered houses | 1 floor | 1 or 2 floors | 1 or 2 floors |

- Each player starts with one 1-floor house, so there is something to lose at once.
- Houses stay where they stand overnight. Players start the morning at their own gate.
- **Winner:** most coins. Tie: more floors standing on your street; still tied, shared win.
- There is no instant win. The end is always the last payday.

## 5. Houses

**Read a house from 50 m: the giant thing on the roof is its kind, its height is its value.**

| Floors | Pays | Uproot time | Speed while carrying | Throw |
|---|---|---|---|---|
| 1 | 1 | 2 s | 90% | 5 m |
| 2 | 2 | 3 s | 75% | 4 m |
| 3 | 3 | 4 s | 60% | 3 m |

- **Four kinds at launch:** Donut, Pizza, Fish, Cactus. Two-player matches use three.
- **Set:** three of the same kind on your street pay double and their lots turn gold. Six of a kind is two sets.
  Example: donuts of 1, 2 and 1 floors (4, doubled to 8) plus a 3-floor fish = 11. On day 2 that pays 22.
- **A street has 6 lots.** This is the cap on being rich: a full street has the most to lose and nothing left to gain but upgrades.
- Bringing a house into your street snaps it onto the nearest free lot. If the street is full, stand at the house you want to replace and press E; the old one hops off to the Square.
- **Move-in coin:** +1 coin the first time *you* bring home a particular house. Once per house per player per match, so friends cannot trade back and forth for coins.

### Houses are alive
Their faces are the alarm system and half of the comedy.

| State | Face | Sound |
|---|---|---|
| Standing safely | asleep | soft snore up close |
| Part of a set | smug | hum |
| Being uprooted or carried by a thief | eyes wide, screaming | a scream everybody nearby hears |
| Carried by its owner | relieved | sigh |
| Dropped in the road | dizzy | whimper |

The house faces **backwards** on your head, so it screams at you and at whoever is chasing.

## 6. Stealing

1. Hold E at any house on somebody else's street. It starts to wobble, **screams at once**, and its owner gets an arrow and the words "YOUR PIZZA SHOP!".
2. A ring closes around it. **Let go in the gold part and it pops out 1 second early.** Let go at another time and nothing is lost: hold again. This one skill moment replaces all three locks.
3. Run. You are slower than everybody else.
4. Reach your own street and it is yours, with a move-in coin.
5. If you are knocked over, the house drops where you were. **Anyone** can pick it up at once, with no uprooting.

Details
- Letting go early, being knocked over or walking away resets the wobble.
- A dropped house stays where it is until somebody takes it. At the next morning any house left in the road goes back to the Square.
- **A house that is not on a street at payday pays nobody.** So at 3 seconds left, knocking a thief over is still worth it.
- There are no safe zones, no locked streets and no respawns.
- **Canal:** fall in and the house floats away slowly round the moat. Anybody can fish it out. You climb out at the nearest ladder.

### Stopping a thief
| | Effect | Why both exist |
|---|---|---|
| **Tackle** | 3 m dive. A hit knocks over instantly. A miss leaves you flat for 0.8 s. | Short, brave, funny. The main tool. |
| **Blaster** | Fills the target's **wobble**; at 100 they fall. Range 16-18 m, weaker past 8 m. Roughly 7 seconds of average aim from one person, so it mostly softens a target or rewards two chasers. | Keeps the four weapons without letting aim decide the match. |
| **Throw a house** | A carrier can throw the house at a chaser: it flattens them, but the house is on the ground. | The person being chased always has an answer. |

- **Knocked over:** 1.5 s on your back, then 2 s when you cannot be knocked over again. Wobble fades after 2 s without a hit.
- **No health, no death, no respawn, no kill count.** Hitting somebody with empty hands gains you nothing but time.
- The weapons stay different from each other: Oinkers' coin sprayer, Vaultie's shotgun blast with a push, Sackett's lobbed bags, Ching's slow accurate receipt gun (its range falls from 70 m to 18 m).

### Why a typical robbery is close
Streets are 40 m from the Square and you run 8 m/s. A two-floor robbery from the next street takes 3 s to uproot and about 9 s to carry. An owner in the Square needs 5 s to get home and then closes on the thief at 2 m/s. Both usually arrive within a few metres of each other.

## 7. Cards

Cards become **things you pick up and use with one button**: no hand, no menu, no target list.

- Four mailboxes stand between the streets. Open one to get a random card; it refills after 20 s.
- You hold **one** card. Last and second-last place draw two and get the stronger.
- A card is readable in one sentence, visible to others when used, and always has an answer.

| Card | What it does | Answer to it |
|---|---|---|
| **Hook** | Yank a house out of a rival's hands, or pull yourself to a wall. 14 m. | Keep something between you |
| **Skates** | 4 s at full speed, even with a tower. | Glue, hook |
| **Glue** | A puddle that sticks the next rival for 2 s. | It is visible; jump it |
| **Fake House** | Put a fake on an empty lot. The thief who grabs it gets a face full of glitter and falls over. | It never snores: listen |
| **Smoke** | 6 m cloud for 6 s. Silences a screaming house inside it. | The cloud itself is suspicious |
| **Shutters** | Nobody can uproot anything on your street for 12 s. | Wait, or rob somebody else |
| **Nope!** | For 5 s the next tackle, hook or hit bounces back. | Bait it out |
| **Deal Breaker** (rare) | Uproot any house instantly and silently. | Guard your set |

These eight come from the 39 existing cards (Tow Line, Slip Away, Glue Trap, Alarm, Smoke Bomb, Double Lock, Loophole, The Big Job). The rest are parked. Possible later: Air Horn, Magnet, Cab, and Undercover (disguise yourself as a house on somebody's street).

## 8. The five moments that get the big effects

1. A house comes out of the ground. 2. Somebody is knocked over while carrying. 3. A set is completed (lots turn gold, short fanfare, everyone sees it). 4. The tower lands. 5. Payday.

Everything else stays quiet so these are loud.

**On the screen:** time and day at the top; your six lots as a row with kind and floors; your coins; your card. Each rival has only a name, coins and a small row of lots. Nothing else. Use **short words together with pictures**: pictures alone did not work ("the mechanics are not obvious").

**End screen:** final payday, winner on the biggest pile, then one true, kind or funny line for every player ("stole the same pizza shop four times"), then one button: **Again**.

**Waiting room:** the lobby is a small playable street with houses to throw at each other. It teaches grab, carry, throw and tackle while friends are joining. This replaces the help screen for most people.

## 9. The map

- **A ring.** The Square and its moat in the middle, one short street per player around it, all facing in. Street to Square 40 m (5 s). With 2-3 players the ring is smaller.
- Streets 8-10 m wide between tall town houses. The town is scenery; **only houses on lots can be carried**, and they look completely different.
- Three ways out of every street: the front gate, a narrow alley (too narrow for a 3-floor tower) and a canal jump (easy with empty hands, risky with a house).
- From your own gate you can see the Square and the rooftop signs of both neighbours. Shopping for what to steal is done by looking.
- When carrying, the camera moves up, back and to one side so the house never hides the way. Tested only as a still picture: `docs/plan/v3/play.jpg`.

## 10. What goes

| Out, or parked until the core is fun | Replaced by |
|---|---|
| Hand of cards, timed draws, card choice, discarding, cashing, pocket card | One card from a mailbox |
| Deed cards and claiming | Carrying a real house |
| Vault, carried cash, deposits, income every 20 s, tolls, debt | Payday |
| Dial, combo and listening locks | One gold-ring moment |
| Health, death, respawn, kill feed | Wobble and tumble |
| Three-streets instant win, net worth | Most coins |
| Character perks | Different blasters only |
| Stamina and sprint | One speed |
| Match twists, Tabletop Town, time trials | Parked, not deleted |

Kept: the four characters, their weapons, the town, clock tower, canal, networking, lobby, voice and pings, cosmetics, most effects and sounds.

---

## 11. Check by simulation

`tools/balance/simulate_v3.py` moves pretend players round a flat ring with these numbers. Its players never get tired, confused or angry, and it leaves out cards, throwing, the canal and revenge. **It can find broken incentives. It cannot find fun.**

300 matches per row. Full table with the variants: `docs/plan/v3/simulation.md`. With 300 matches a percentage can be off by about 5 points either way, so small differences mean nothing.

| Players | Day 2 leader wins | Last place after day 2 wins | Won by less than 20% | Robberies that get home | Saved by the owner | Idle time |
|---|---|---|---|---|---|---|
| 2 | 71% | 29% | 64% | 27% | 36% | 6% |
| 3 | 68% | 13% | 61% | 43% | 36% | 4% |
| **4** | **55%** | **9%** | **65%** | **50%** | **31%** | **3%** |
| 6 | 39% | 6% | 76% | 57% | 26% | 2% |

**What it changed:** the first draft had no morning gift and slower-growing rent. The leader after day 2 won too often, so both were adjusted. The gain is small: 55% now, against 59% without the gift and 60% with slower rent, which is within the error of the model.

**What it warns about**

- **Stealing is too easy with 4 or more players.** 50% get home with 4 and 57% with 6; the target is 30-45%. Try a longer uproot or slower carrying first. Stronger tackles brought it to 45%.
- **If nobody defends, 80% of robberies succeed.** The scream, the arrow and the short run back must be impossible to miss.
- **2 and 3 players snowball.** The day 2 leader wins 71% and 68%. These sizes need their own tuning, and may never be as good as 4 to 6.
- **The comeback is modest.** Last place after day 2 wins 9% with 4 players, where pure luck would give 25%.
- **A big map hurts.** With distances like today's city, robberies fall from 45 to 27 a match and the first house takes 17 s to get home instead of 9 s.
- **It does not prove this beats the current game.** The two models measure different things and cannot be compared.

## 12. Test it before building it

> The owner chose to build the whole game at once. No step below has been passed by real people yet; they are still the tests to run.

Nothing else is added until step 1 passes. This is the gate we skipped.

| Step | Build | Pass when |
|---|---|---|
| **1. Grey boxes** | One ring map, plain box houses with a colour and 1-3 floors, grab, carry, throw, tackle, 3 days, payday. No cards, no blasters. | With 4 real people: somebody laughs out loud in the first 3 minutes, everyone can say who is winning and why, and they start another match without being asked. Two separate evenings. |
| **2. Blasters** | The four weapons with wobble. | Robbers still get home 30-45% of the time, and nobody stops stealing to hunt people. |
| **3. Cards** | Hook, Skates, Glue, Fake House; then the other four. | Every card gets used and nobody asks what one does. |
| **4. One finished street** | The look in section 13. | Strangers who see 15 seconds of video can say what the game is about. |

**If step 1 fails:** first change numbers (uproot time, carry speed, map size), then rules, then test a shared street for pairs. If two rounds of changes do not produce an unprompted rematch, the idea is wrong and we should say so.

**Write down at each test:** robberies tried and succeeded, seconds without meeting anybody, who led after each day, laughs, every "what do I do now?", every "that's unfair".

## 13. The look: a stylish heist at dusk

Changed by the owner on 14 Dec 2026: the first toy-town version felt childish. The owner picked from pictures.

**World: "stylish heist at dusk".** Narrow old town, wet paving, neon, lit windows. Day 1 is early evening, day 2 dusk, day 3 night, and the last 20 seconds of a day turn red.
1. **Shops you can steal are the brightest things.** Their faces are made from the building: lit windows are eyes, the awning or door is a mouth.
2. **The four characters, sharper:** long coats in the player's colour, gloves, trousers, worn metal, half-closed eyes.
3. Goofy comes from what happens, not from round shapes and shiny toys.

**Interface: "property paperwork".** Cream sheets, navy ink, one red, serif headings, typewriter figures, rubber stamps, slight tilts. One sheet per screen, few words, no decoration without a job.

## 14. Decisions this overturns

These were the humans' own choices, so they need a clear yes:

1. The hand of cards goes (this was the starting idea of the game).
2. Guns stop killing.
3. Semi-realistic look goes back to the toy town of look B.
4. Perks and the pocket card go.
5. Words come back next to the pictures.
6. Twists, second city and time trials are parked.
7. Two players stays possible but is no longer what the game is designed for.

Unchanged: free-for-all, 2-6 players, no bots, no pay-to-win, the name, the characters, about US$8.

## 15. Risks, stated once

- **The whole plan rests on carrying houses being funny.** Step 1 exists to find out cheaply.
- **Two players is the weakest size.** There is no third person to spread or interrupt the fight.
- **Ganging up on the leader** is softened, not solved.
- **Similar ideas exist.** *Thieving Together* (Steam, announced for 2026, not out when checked) has rivals dragging furniture into vans. *Steal a Brainrot* made stealing from each other's bases a huge hit on Roblox. Carrying whole living houses did not turn up in our search, but the search was short.
- **Network play** with thrown and dropped houses is harder than what exists today.

## 16. Sources

- [Ryan, Rigby & Przybylski 2006, The motivational pull of video games](https://link.springer.com/content/pdf/10.1007%2Fs11031-006-9051-8.pdf)
- [Abuhamdeh et al., Enjoying the possibility of defeat (summary)](https://www.sciencedaily.com/releases/2014/09/140903105443.htm)
- [Ballou & Deterding 2023, need frustration in games](https://selfdeterminationtheory.org/wp-content/uploads/2024/01/2023_BallouDeterding_IJustWanted.pdf)
- [Reb & Connolly 2007, possession and the endowment effect](https://www.sas.upenn.edu/~baron/journal/06131/jdm06131.htm)
- [Embark Studios 2024, Improving Cashout in Season 3](https://reachthefinals.com/patchnotes/cashoutblog)
- [Jaffe, Cursed Problems in Game Design, GDC 2019](https://gdcvault.com/play/1025756/Cursed-Problems-in-Game); read through [notes](https://stevelilleyschool.blogspot.com/2020/02/gdc-2020-talk-cursed-problems-in-game.html) and [an analysis](https://www.skeletoncodemachine.com/p/is-kingmaking-cursed)
- [Vicencio-Moreira, Player Balancing for First-Person Shooter Games](https://harvest.usask.ca/items/949fd3f0-0a4b-475d-822c-823e9d11e5bc/full)
- [Kao 2020, juiciness study (index entry)](https://dblp.uni-trier.de/rec/journals/entcom/Kao20.html), read as an abstract
- [Valve, Illustrative Rendering in Team Fortress 2](https://www.cs.princeton.edu/courses/archive/fall07/cos597B/papers/mitchell-team-fortress.pdf)
- Friend games: [PEAK](https://80.lv/articles/climbing-sim-peak-was-meant-to-be-friendslop-game-from-the-start), [R.E.P.O.](https://kotaku.com/games/repo), [Steal a Brainrot](https://en.wikipedia.org/wiki/Steal_a_Brainrot), [Thieving Together](https://store.steampowered.com/app/4456670/Thieving_Together/)
- [KayKit City Builder Bits, CC0](https://kaylousberg.itch.io/city-builder-bits)
- Current game: `data/rules.json`, `docs/balance/latest.md`, match logs on this PC
