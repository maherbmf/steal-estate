# Release checklist

## Timing rules (checked 13 Dec 2026)
- **21 days** between paying the app fee and releasing (first few titles). https://partner.steamgames.com/doc/gettingstarted/onboarding
- **Coming Soon page public at least 2 weeks** before release. https://partner.steamgames.com/doc/store/releasing
- **Reviews take business days.** Store page typically 3-5; submit at least 7 business days early. The build is reviewed too; no build turnaround was stated on the review page, and the onboarding page says 1-5 days. Submit the build **at least 2 weeks early**. https://partner.steamgames.com/doc/store/review_process
- **The release date can only be changed until 2 weeks before it.** After that, the page says it cannot be changed. The project spec says to contact Valve in that case; I did not find Valve's page confirming that route. https://partner.steamgames.com/doc/store/release_dates
- Release is **manual**: you press "Release App".

## 6 weeks or more before
- [ ] Network, fun and look gates passed
- [ ] Own app ID in the game (not 480)
- [ ] Real Steam invite tested between two accounts
- [ ] Name check done; price set; content survey done
- [ ] `LICENSES.md` complete, Steamworks SDK terms confirmed
- [ ] Store page reviewed and public as Coming Soon

## 3 weeks before: release candidate (the build you intend to ship)
- [ ] **Release** export, not debug (no F1 panel, no lag overlay)
- [ ] Fresh install from Steam on both PCs starts and runs at least 5 minutes
- [ ] Every card used at least once; win by streets, by time, and by sudden death
- [ ] 2, 4 and 6 players; a disconnect and rejoin; host leaving
- [ ] Bad connection test; a weaker PC
- [ ] Everything ticked on the store page works; controller only listed if tested
- [ ] Price and packages configured
- [ ] Submitted for review, then live on the default branch
- [ ] Write down its **BuildID** and keep a copy of the zip: this is the rollback build

## Final week
- [ ] No new features
- [ ] Announcement, FAQ and known issues ready (`11_announcements.md`)
- [ ] Both of you know how to upload a patch and roll back (practise once on a test branch)
- [ ] Phone confirmation set up on the upload account

## Release day
- [ ] Press Release App, then buy or download it as a player would and play one match
- [ ] Post the announcement and known issues
- [ ] Someone watches Steam discussions and Discord

## Two weeks after
- [ ] Sort reports daily (`06_feedback.md`), fix crashes first, post what was fixed
