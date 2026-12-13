# Feedback pipeline

**Privacy:** keep the survey anonymous. Do not ask for names or emails. Do not post logs or reports containing someone's personal details in the public repository.

## In-game survey link
**Not built.** Planned: a button on the results screen and main menu that opens an online form. Today, share the link in Discord. You create the form; Claude adds the button.

## Survey (about 2 minutes)
1. How many matches did you play? (1 / 2-3 / 4+)
2. How many players? (2 / 3 / 4 / 5 / 6)
3. Did you want one more match? (yes / maybe / no)
4. What was the best or loudest moment?
5. When were you bored or confused?
6. Did you understand how to win after your first match? (yes / partly / no)
7. How did moving and tackling feel? (1-5)
8. Did anything feel unfair? What?
9. Did you have lag, stutter or a disconnect? (never / sometimes / often)
10. How did the game run? (smooth / some slowdown / bad). What graphics card, if you know?
11. Would you tell a friend about it? (0-10)
12. Anything else?

## Discord layout
| Channel | Purpose |
|---|---|
| #welcome-and-rules | Be kind, no personal info, how to report a bug |
| #announcements | Only you post |
| #find-a-match | Arranging games, with 2-3 voice rooms |
| #bug-reports | One thread per bug, pinned template |
| #ideas | Suggestions |
| #clips | Best moments; ask before reusing one |
| #general | Chat |

Roles: Team, Playtester. Agree who answers, and when.

## Bug report (pin this)
```
What I did:
What I expected:
What happened:
How often: (always / sometimes / once)
Host or joined player:
Game version (shown in the Steam build or announcement):
Red error text or log (Settings > Copy log):
Clip or screenshot:
```

## Sorting (daily during tests and launch)
| Level | Means | Act |
|---|---|---|
| P1 | Crash, cannot start or join, lost match | Same day, hotfix |
| P2 | A card or rule broken, unfair exploit | Next patch, within days |
| P3 | Confusing or ugly but playable | Batch it |
| P4 | Idea | Note it |

For each: **level, how many people, can we repeat it, status** (new / repeated / fixing / fixed, please test / done). Paste the P1 and P2 reports to Claude. Confirmed open bugs go in `KNOWN_ISSUES.md` with personal details removed.

Weekly: list the top 10 complaints, decide fix, later or no, and tell players.
