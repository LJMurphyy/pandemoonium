# User Testing Notes (Sruti Elangovan)

> ⚠️ **TODO (delete this box before submitting):** fill every ⚠️ below. The most important one is the **date** of each session: a fix only counts as a result of a playtest if its commit comes *after* the playtest. Then search for "⚠️" and make sure none are left.

Notes I took while running playtests of Pandemoonium, and what each finding turned into. The raw notes are copied as I wrote them; the tables after them are added for the README claims.

> ⚠️ **TODO:** if you have the original (Notes app, paper, Google Doc), add a screenshot here: `![original notes](user_testing_notes_original.png)` and upload the image next to this file. If you don't, keep this line: *"Transcribed on 12/11 from my notes."*

---

## Session 1: Playtest changes

**Date:** ⚠️ TODO &nbsp;|&nbsp; **Players:** ⚠️ TODO (who / how many) &nbsp;|&nbsp; **Build:** ⚠️ TODO (e.g. main on 12/x)

### Raw notes
```
Playtest Changes
Too fast
Increase difficulty - first 2 minutes 2 ingredient
First 4 orders are dramatically slowed
Imposter hardcoded
Saboteur having a different ability
Remote controller vertical scaling
```

### What happened to each

| Finding | What it meant | Outcome | Who | Evidence |
|---|---|---|---|---|
| Too fast | Rounds ended in about a minute; orders expired before new players could finish them | Order time now depends on how many steps the drink takes | Laurel | [3ccdd15](https://github.com/LJMurphyy/pandemoonium/commit/3ccdd15) |
| Increase difficulty gradually: first 2 minutes only 2-ingredient drinks | Ramp up instead of starting with the hardest drinks | ⚠️ TODO: done? by whom? If not done, write **Not done** | | |
| First 4 orders dramatically slowed | Give players a warm-up before the rush | ⚠️ TODO: done? Laurel's arrival-timing work (#51) may cover this; check | | |
| Impostor hardcoded | For testing, we needed to pick who the impostor is instead of it being random | ⚠️ TODO: done? link the commit or write **Not done** | | |
| Saboteur having a different ability | The first sabotage (draining points, announced to everyone) gave players nothing to figure out | Sabotage now jams a station for 4 s with no announcement | Laurel | [a57c557](https://github.com/LJMurphyy/pandemoonium/commit/a57c557) ([#52](https://github.com/LJMurphyy/pandemoonium/pull/52)), 12/3 ⚠️ check: only counts if this playtest was before 12/3 |
| Remote controller vertical scaling | The phone controller didn't fit the screen when held upright | **Not fixed** | | |

---

## Session 2: Play test edits

**Date:** ⚠️ TODO &nbsp;|&nbsp; **Players:** three people ⚠️ TODO (teammates or outsiders?) &nbsp;|&nbsp; **Build:** ⚠️ TODO

### Raw notes
```
Play test edits
* hold to mix
* where is serve
* apron is not something ur holding so make it more obvious
* you can discard drinks
* need to make the tutorial during the game
* fix the controller orientation
three people
```

### What happened to each

| Finding | What it meant | Outcome | Who | Evidence |
|---|---|---|---|---|
| Hold to mix | The mixer started on its own and made the wrong drink (a latte when you meant a vanilla latte) | Mixer only moves while you hold INTERACT; a quick tap takes the last ingredient back out | Sruti | [e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198) (12/6); steamer too in [e603204](https://github.com/LJMurphyy/pandemoonium/commit/e603204) |
| Where is serve | Players couldn't find Serve, and standing near it picked Trash | Serve wins over Trash while you hold a drink; stations reordered so a drink moves around the island in one direction | Sruti | [bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783) (11/30 ⚠️ check: before or after this playtest?), [0dc7577](https://github.com/LJMurphyy/pandemoonium/commit/0dc7577) (12/6) |
| Apron is not something you're holding | Players thought the apron was an item in their hands | **Not fixed** | | |
| You can discard drinks | Players didn't know a wrong drink could be thrown away | Trash drawn as an opening in the counter | Sruti | [b9091af](https://github.com/LJMurphyy/pandemoonium/commit/b9091af) (12/6) |
| Need the tutorial during the game | Reading the rules first didn't stick; players needed to learn while playing | Interactive tutorial at the start of a round | Eric | [79ff4b7](https://github.com/LJMurphyy/pandemoonium/commit/79ff4b7), [#64](https://github.com/LJMurphyy/pandemoonium/pull/64), [#66](https://github.com/LJMurphyy/pandemoonium/pull/66), [#69](https://github.com/LJMurphyy/pandemoonium/pull/69) |
| Fix the controller orientation | Same as "vertical scaling" in Session 1, still a problem | **Not fixed** | | |

---

## Tutorial feedback

**Date:** ⚠️ TODO &nbsp;|&nbsp; **Given to:** Eric (tutorial owner) ⚠️ TODO: confirm

### Raw notes
```
Tutorial feedback:
"some ingredients are modified" -> steamed milk (icon) = milk + steamer
  introduces the steamer
Hot drinks and Iced
Goal: make as many drinks as possible and detect the imposter
```

### What happened to each

| Feedback | Outcome | Who | Evidence |
|---|---|---|---|
| Explain modified ingredients: steamed milk = milk + steamer, which introduces the steamer | Steamed milk drawn as milk with an orange ring/glow, so it reads as "modified milk" | Sruti (art in game) ⚠️ TODO: did the tutorial get a steamer slide too? link it | [dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76), [e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198) |
| Explain hot and iced drinks | Hot/iced tutorial slide; tickets use a red strip for hot and blue for iced | Eric (slide), Sruti (tickets) | [c194df4](https://github.com/LJMurphyy/pandemoonium/commit/c194df4), [dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76) |
| State the goal: make as many drinks as possible and find the impostor | ⚠️ TODO: is this in the tutorial? link the slide/commit | Eric | |

---

## Other testing and feedback I did

**Issue tracker (Google Doc).** I turned playtest findings and art feedback into a table of tasks with a type (bug / feature / asset), a screenshot, an owner and a status.

- Snapshot on 12/6, most rows not started yet: ![issue tracker 12/6](issues_12-6.png)
- Full tracker later, with statuses updated: ![full issue tracker](issues_full.png)

Findings from it:

| Issue (12/6) | Outcome | Who | Evidence |
|---|---|---|---|
| Mixer must only begin once you press start ("how about holding interact to let the mixer run?") | Hold to mix | Sruti | [e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198) |
| Whole island is a counter (no separate counter space) | Every reachable island tile holds one item | Sruti | [85eed5a](https://github.com/LJMurphyy/pandemoonium/commit/85eed5a), [5aea49c](https://github.com/LJMurphyy/pandemoonium/commit/5aea49c) |
| Highlight is weird for some of them, should outline the machine | My first highlight ([b891840](https://github.com/LJMurphyy/pandemoonium/commit/b891840), 12/3) reworked into an outline | Sruti → Sathvik | [0d1a739](https://github.com/LJMurphyy/pandemoonium/commit/0d1a739) |
| Label of the machine + status positioning | Station text removed; the highlight and sprites show state instead | Sruti → Sathvik | [a09bbc0](https://github.com/LJMurphyy/pandemoonium/commit/a09bbc0) |
| Order ticket asset | Tickets with hot/iced strip and ingredient row | Sruti | [dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76) |
| Vanilla is not visible, outline it | ⚠️ TODO: fixed? by whom? | | |
| Change placement of prompts, hints and status bar | ⚠️ TODO: fixed? by whom? | | |
| Add an expiry for ingredients on the counter so people can't batch-make | **Left Blocked** ⚠️ TODO: why | | |

**Map layout sketch.** My sketch of the station layout: supplies along the top and right, two mixers and the meeting bell on the island, the whole island as counter space ("rest could be counter space and don't need to specify"), and Register / Serve along the bottom. The team then moved the ice to the cups side so it sits next to the mixer. Grace built the layout from it.

![map layout sketch](map_layout_sketch.png)

**Map redesign feedback.** ⚠️ TODO: date and where you gave it (doc / Discord / chat). The direction I gave for the final map:
- keep our existing sprites
- checkerboard floor tiles at a smaller size
- tighter overall layout
- all assets a bit bigger
- no drop shadows
- brighter tiles so the ingredients contrast with the floor
- background with a light plant, the menu and CoHo signs

Shipped: no shadows (Sathvik, [edde4d0](https://github.com/LJMurphyy/pandemoonium/commit/edde4d0)), bigger stations (Sathvik, [2ebfc69](https://github.com/LJMurphyy/pandemoonium/commit/2ebfc69)), CoHo back wall with plants and menu boards (Sruti, [5aea49c](https://github.com/LJMurphyy/pandemoonium/commit/5aea49c)), CoHo logo wall (Sathvik, [0206f1c](https://github.com/LJMurphyy/pandemoonium/commit/0206f1c)).

**Review of my own PR.** Laurel play-tested my stations and orders PR ([#34 review](https://github.com/LJMurphyy/pandemoonium/pull/34#issuecomment-7146335175)) and found Serve vs Trash picking the wrong one. I fixed it in [bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783).

**Game festival (12/7).** ⚠️ TODO: were you there? If so, one or two things you saw new players do. If not, delete this line.

---

## Summary

| | Count |
|---|---|
| Findings recorded | ⚠️ TODO |
| Fixed by me | ⚠️ TODO |
| Fixed by a teammate from my finding | ⚠️ TODO |
| Not fixed / left blocked | controller orientation, apron, ingredient expiry ⚠️ + any from the TODO rows |

**Limits:** most sessions were with teammates who already knew the game, and I didn't re-test most fixes with new players.
