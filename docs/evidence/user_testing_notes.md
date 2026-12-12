# User Testing Notes (Sruti Elangovan)

Notes I took while running playtests of Pandemoonium, and what each finding turned into. The raw notes are copied as I wrote them; the tables after them are added for the README claims.

*"Transcribed on 12/11 from my notes."*

---

## Session 1: Playtest changes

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
| Increase difficulty gradually: first 2 minutes only 2-ingredient drinks | Ramp up instead of starting with the hardest drinks | | | |
| First 4 orders dramatically slowed | Give players a warm-up before the rush | | | |
| Impostor hardcoded | For testing, we needed to pick who the impostor is instead of it being random |  | | |
| Saboteur having a different ability | The first sabotage (draining points, announced to everyone) gave players nothing to figure out | Sabotage now jams a station for 4 s with no announcement | Laurel | [a57c557](https://github.com/LJMurphyy/pandemoonium/commit/a57c557) ([#52](https://github.com/LJMurphyy/pandemoonium/pull/52)), 12/3 |
| Remote controller vertical scaling | The phone controller didn't fit the screen when held upright | **Not fixed** | | |

---

## Session 2: Play test edits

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
| Where is serve | Players couldn't find Serve, and standing near it picked Trash | Serve wins over Trash while you hold a drink; stations reordered so a drink moves around the island in one direction | Sruti | [bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783) , [0dc7577](https://github.com/LJMurphyy/pandemoonium/commit/0dc7577) (12/6) |
| Apron is not something you're holding | Players thought the apron was an item in their hands | **Not fixed** | | |
| You can discard drinks | Players didn't know a wrong drink could be thrown away | Trash drawn as an opening in the counter | Sruti | [b9091af](https://github.com/LJMurphyy/pandemoonium/commit/b9091af) (12/6) |
| Need the tutorial during the game | Reading the rules first didn't stick; players needed to learn while playing | Interactive tutorial at the start of a round | Eric | [79ff4b7](https://github.com/LJMurphyy/pandemoonium/commit/79ff4b7), [#64](https://github.com/LJMurphyy/pandemoonium/pull/64), [#66](https://github.com/LJMurphyy/pandemoonium/pull/66), [#69](https://github.com/LJMurphyy/pandemoonium/pull/69) |
| Fix the controller orientation | Same as "vertical scaling" in Session 1, still a problem | **Not fixed** | | |

---

## Tutorial feedback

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
| Explain modified ingredients: steamed milk = milk + steamer, which introduces the steamer | Steamed milk drawn as milk with an orange ring/glow, so it reads as "modified milk" | Sruti (art in game)  | [dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76), [e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198) |
| Explain hot and iced drinks | Hot/iced tutorial slide; tickets use a red strip for hot and blue for iced | Eric (slide), Sruti (tickets) | [c194df4](https://github.com/LJMurphyy/pandemoonium/commit/c194df4), [dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76) |
| State the goal: make as many drinks as possible and find the impostor | 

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
| Vanilla is not visible, outline it | fixed by me  | | |
| Change placement of prompts, hints and status bar | Reordered the layout entirely so don't need to | | |
| Add an expiry for ingredients on the counter so people can't batch-make | We chose not to do this to avoid adding complexity | | |

**Map layout sketch.** My sketch of the station layout: supplies along the top and right, two mixers and the meeting bell on the island, the whole island as counter space ("rest could be counter space and don't need to specify"), and Register / Serve along the bottom. The team then moved the ice to the cups side so it sits next to the mixer. Grace built the layout from it.

![map layout sketch](map_layout_sketch.png)

**Map redesign feedback.** The direction I gave for the final map:
- keep our existing sprites
- checkerboard floor tiles at a smaller size
- tighter overall layout
- all assets a bit bigger
- no drop shadows
- brighter tiles so the ingredients contrast with the floor
- background with a light plant, the menu and CoHo signs

Shipped: no shadows (Sathvik, [edde4d0](https://github.com/LJMurphyy/pandemoonium/commit/edde4d0)), bigger stations (Sathvik, [2ebfc69](https://github.com/LJMurphyy/pandemoonium/commit/2ebfc69)), CoHo back wall with plants and menu boards (Sruti, [5aea49c](https://github.com/LJMurphyy/pandemoonium/commit/5aea49c)), CoHo logo wall (Sathvik, [0206f1c](https://github.com/LJMurphyy/pandemoonium/commit/0206f1c)).

**Review of my own PR.** Laurel play-tested my stations and orders PR ([#34 review](https://github.com/LJMurphyy/pandemoonium/pull/34#issuecomment-7146335175)) and found Serve vs Trash picking the wrong one. I fixed it in [bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783).


---

## Summary

**Limits:** the limits were we played mostly with beginner people who either didn't know how overcooked worked or were first time players of the game. I think this helped to see where they were struggling understanding the game but it didn't help us with seeing how we can further advance it because they didn't have suggestions for that just yet. 
