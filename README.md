# PandeMOOnium #

## Summary ##

A fast-paced 4-player co-op café game set in the UC Davis Coffee House (CoHo) during a campus rush. Three players are baristas racing to fill drink orders and keep customer satisfaction above zero until the shift ends. One player is secretly an impostor who sabotages equipment and orders without getting caught. Players can call an emergency meeting and vote to fire whoever they suspect.

The game runs in the browser on a shared screen (laptop, exported to itch.io). Players use their phones as controllers by opening a web page and entering a room code. A lightweight Node.js relay server passes messages between the phones and the game over WebSockets.

## Project Resources

[Web-playable version](https://moostudios.itch.io/pandemoonium)  
[Trailer](https://youtu.be/_9D7FisP-FU)  
[Press Kit](presskit/README.md)  
[Proposal](https://docs.google.com/document/d/1K0nNPX4tia3NqZBY9A58Kvju7lPT6Nx_-36DeBUGE44/edit?tab=t.0#heading=h.i3tv2mxf7h7zg)  

## Gameplay Explanation ##

<!-- Course instructions: In this section, explain hoFw the game should be played. Treat this as a manual within a game. Explaining the button mappings and the most optimal gameplay strategy is encouraged. -->

<!-- Course instructions: Add it here if you did work that should be factored into your grade but does not fit easily into the prescribed roles! Please include links to resources and descriptions of game-related material that does not fit into roles here. -->

PandeMOOnium is a party game for 2 to 4 players in one room. The game runs on a shared screen, and every player uses their own phone as the controller.

### Joining a game

1. Open the [game on itch.io](https://moostudios.itch.io/pandemoonium) on a laptop or TV. It shows a **room code**.
2. Each player opens [pandemoonium.onrender.com](https://pandemoonium.onrender.com) on their phone, types their name and the room code, and taps **Join**.
3. Everyone taps **Ready**. Player 1 goes through the tutorial and starts the shift.

The server can take up to a minute to wake up the first time. If your phone disconnects, open the page again and you'll rejoin as the same cow.

### Your role

When the shift starts, your phone tells you your role. Keep it secret.

- **Baristas** make drinks and serve customers.
- **The impostor** looks like a barista but secretly sabotages the café. Only the impostor's phone has a **SABOTAGE** button.

### Controls (on your phone)

| Control | What it does |
|---|---|
| Left half of the screen | A joystick appears under your thumb. Drag to move. |
| **INTERACT** | Pick up or put down an item, use the station in front of you, serve a drink, or ring the meeting bell. Hold it to run the mixer. |
| **SABOTAGE** (impostor only) | Jam the machine you're facing. |

Your phone buzzes while a machine is working and when it's done.

### Making drinks

Customers line up at the counter, and each one's order appears as a ticket at the top of the screen. There are four drinks: **Latte, Chai Latte, Matcha Latte and Vanilla Latte**. Each comes **hot or iced**:

- **Hot:** the base (coffee, chai or matcha, plus vanilla for a Vanilla Latte) and **steamed milk** from the steamer.
- **Iced:** the base, **milk** and **ice**.

1. Grab each ingredient from its supply station.
2. Put the ingredients in the **mixer**, then hold INTERACT to mix.
3. Carry the finished drink to the **serve tray**. The customer picks it up from the counter.

Drinks with more steps get more time. Use the trash to throw out a wrong drink.

### Scoring

The shift lasts 3 minutes and gets busier as it goes, with the occasional rush of customers.

- A served order is worth **+10 points**.
- A customer who gives up and leaves costs **-10 points**. Customers who have waited too long start to look upset.
- **50 / 150 / 250 points** earn 1, 2 or 3 stars.

### Sabotage and meetings

The impostor can **jam** a machine. It turns red and stops working for 4 seconds, which pauses anything inside it. Sabotage has a 10-second cooldown, and nobody is told when it happens, so watch for red machines and for who was standing nearby.

If you suspect someone, walk to the **meeting bell** and press INTERACT:

- Each player can call one meeting, and there are at most **2 meetings per shift**. The bell unlocks 20 seconds into the shift, and there are 30 seconds between meetings.
- Everyone votes on their phone within 30 seconds, or skips.
- A player needs **more than half the votes** to be voted out. Nobody is told whether that player was the impostor.

### Winning

The shift always runs until the clock ends.

- **Baristas win** if they voted out the impostor at some point during the shift.
- **The impostor wins** by staying hidden until the end.

The results screen reveals who the impostor was, along with the score and stars.

### Tips

- **Baristas:** split the work. One person grabs ingredients while another runs the mixer and serves. Don't waste your one meeting: watch who stands near machines that turn red.
- **Impostor:** look busy and actually serve some drinks. Jam machines while someone else is nearby so they look guilty, and save sabotage for rushes.

# External Code, Ideas, and Structure #

<!-- Course instructions: If your project contains code that 1) your team did not write, and 2) does not fit cleanly into a role, please document it in this section. Please include the author of the code, where to find the code, and note which scripts, folders, or other files comprise the external contribution. Additionally, include the license for the external code that permits you to use it. You do not need to include the license for code provided by the instruction team. -->

<!-- Course instructions: If you used tutorials or other intellectual guidance to create aspects of your project, include reference to that information as well. -->

### Fonts
All fonts are in [game/assets/fonts/](game/assets/fonts/) (the phone page uses copies in [server/public/fonts/](server/public/fonts/)), each with its license file next to it.

| Font | Author | License | Used for |
|---|---|---|---|
| Lilita One | Juan Montoreano | SIL Open Font License 1.1 | Titles and headings |
| Fredoka | The Fredoka Project Authors | SIL Open Font License 1.1 | Body text, game and phone |
| JetBrains Mono | The JetBrains Mono Project Authors | SIL Open Font License 1.1 | Room code letters and server address in the lobby, phone page |

### Code and libraries
- **[ws](https://github.com/websockets/ws)** (MIT License): the WebSocket library the relay server uses ([server/package.json](server/package.json)).
- **[Godot Engine 4.7](https://godotengine.org/)** (MIT License).

### Music and sound
- **Music** (lobby, round, emergency meeting and both win tracks): made by Sathvik Parasa for this game in Soundtrap, arranged from Soundtrap's loop library ([game/assets/audio/](game/assets/audio/)). Screenshots of the Soundtrap projects are in [docs/evidence/](docs/evidence/).
- **Sound effects:** the mixer and steamer sounds were made by Sathvik Parasa. The bell ([bell.mp3](game/assets/audio/bell.mp3)) and the meeting gong, the Undertaker's bell toll ([undertaker_gong.mp3](game/assets/audio/undertaker_gong.mp3)), are from the free online soundboard [Myinstants](https://www.myinstants.com/en/categories/sound%20effects/us/).

### Ideas and references
- **Station targeting and input buffer:** based on Celeste's coyote time and jump buffering, from Mark Brown's *Why Does Celeste Feel So Good to Play?* (Game Maker's Toolkit) and Matt Thorson's *Designing Celeste* (GDC 2017). Details are in the Design Context claim and [targeting.gd](game/scripts/targeting.gd).
- **Game feel:** Martin Jonasson and Petri Purho, *Juice It or Lose It* (GDC Europe 2012).

# Team Member Contributions

This section be repeated once for each team member. Each team member should provide their name and GitHub user information.

The general structure is 
```
## Team Member 1
### Main Role
    Brief explanation of the role and the scope of work.
### Sub-Role
    Brief explanation of the sub-role and the scope of work.
### Contributions outside of roles.
    Documentation for contributions to the project outside of the main and sub-roles.
### Joint contributions.
    What did you do that was genuinely developed in a group fashion.

###Claim 1 [Area] [Level]
    See the template below.
###Claim 2 [Area] [Level]
    See the template below.
... 

Team Member 2
  ...
...
```

## Laurel Murphy (GitHub: LJMurphyy)

### Main Role
AI and Behavior Designer

**Note:** I did work on the AI but did not feel it deserved a competency claim.

I built the customers: they walk in from the bottom of the screen, line up at the register, order, wait by the serve tray and pick up their drink. If nobody serves them in time, they leave.
- **Walking in and ordering** ([#33](https://github.com/LJMurphyy/pandemoonium/pull/33)): customers arrive on their own, line up and place an order.
- **Pickup flow** ([#51](https://github.com/LJMurphyy/pandemoonium/pull/51)): register -> waiting area -> pick up at Serve. Drinks don't come out in order, so instead of a single-file line, the customer whose drink is ready walks up. I also tuned arrival timing so the café is never empty and never flooded: the longest gap went from 22 s to 10.5 s, and rushes from 7 cows down to 2-3.
- **Showing they're upset** ([#36](https://github.com/LJMurphyy/pandemoonium/pull/36), [#65](https://github.com/LJMurphyy/pandemoonium/pull/65)): I tried speech bubbles, then mood faces, then a red tint, and finally drew my own crying and angry sprites. Each cow gets a random temperament, so players see both moods every shift.
- **Order time** ([#67](https://github.com/LJMurphyy/pandemoonium/pull/67)): each order gets 25 s + 8 s per step, so harder drinks get more time, with at most 3 orders open.

Files: [customer.gd](game/scripts/customer.gd), [customer_manager.gd](game/scripts/customer_manager.gd). Tests: [test_customers.gd](game/tests/test_customers.gd).

### Sub-Role
Press Kit and Trailer

- [Trailer](https://youtu.be/_9D7FisP-FU)
- [Press kit](presskit/README.md)

I wanted to mantain our aesthtic choices and try to mirror the tension of finding the imposter but in a fun fashion to make sure people know it is all fun and games, i had multiple iterations which led me to really introduce popular memes of the present and inject them into our trailer.

### Contributions outside of roles

#### Network: testing, fixing, deploying and documenting the relay server
Eric built the first relay server and phone controller ([#1](https://github.com/LJMurphyy/pandemoonium/pull/1)). Before we built on it, I wrote tests for it and found 3 gaps, then fixed each one in its own PR with tests:
- [#14](https://github.com/LJMurphyy/pandemoonium/pull/14): private messages from the game to one phone (needed for secret roles)
- [#15](https://github.com/LJMurphyy/pandemoonium/pull/15): button presses are never rate-limited, only joystick movement
- [#16](https://github.com/LJMurphyy/pandemoonium/pull/16): the room survives the host dropping for a few seconds
- [#17](https://github.com/LJMurphyy/pandemoonium/pull/17), [#18](https://github.com/LJMurphyy/pandemoonium/pull/18): a phone that disconnects rejoins as the same player

I also deployed the server to Render and the web build to itch.io ([#19](https://github.com/LJMurphyy/pandemoonium/pull/19)), added the meeting and voting messages ([#25](https://github.com/LJMurphyy/pandemoonium/pull/25)), and wrote [NETWORK.md](docs/NETWORK.md) ([#35](https://github.com/LJMurphyy/pandemoonium/pull/35)), which teammates used to build meetings and names ([#41](https://github.com/LJMurphyy/pandemoonium/pull/41), [#42](https://github.com/LJMurphyy/pandemoonium/pull/42)).

#### Testing, load tests and CI
I wrote the server test suites and load tests, and checked the live Render server: no button press was lost in any test. I started 4 of the 6 Godot test suites (customers, sabotage, targeting, input buffer) and added CI, so every PR runs all the tests automatically ([#70](https://github.com/LJMurphyy/pandemoonium/pull/70)). Everything is in [TESTING.md](docs/TESTING.md).

#### Station targeting and input feel
Players kept pressing INTERACT and getting the wrong station. Using ideas from Celeste (coyote time and jump buffering), I made the game pick the station you mean: it favors the one you're facing, keeps your current station if you drift a little away, and remembers a press made slightly early ([#47](https://github.com/LJMurphyy/pandemoonium/pull/47), [#49](https://github.com/LJMurphyy/pandemoonium/pull/49)). I also added a solo test mode so one person can playtest with a keyboard ([#50](https://github.com/LJMurphyy/pandemoonium/pull/50)).

#### Sabotage
The first sabotage took points away and announced it to everyone, which left nothing to figure out. I changed it to jam a station: it turns red and stops working for 4 s, with no announcement, so the clue is who was standing near it. I tuned it in the game to a 4 s jam with a 10 s cooldown ([#52](https://github.com/LJMurphyy/pandemoonium/pull/52)).

#### Team workflow, reviews and merges
- I set up the team's [workflow](#team-workflow) and an [.editorconfig](.editorconfig) so everyone's code is formatted the same way ([#20](https://github.com/LJMurphyy/pandemoonium/pull/20)).
- I wrote the repo's issues, so tasks were split into small PRs.
- I reviewed and test-merged teammates' PRs before they went in.
- I resolved the merge conflict between Sathvik's [#56](https://github.com/LJMurphyy/pandemoonium/pull/56) and [#57](https://github.com/LJMurphyy/pandemoonium/pull/57).

### Joint contributions
There is definitely things that everyone worked on together, like the core loop of the game, but for the most part someone would lay down the foundation then another person would iterate on top of it.

### Competency Claim: Debugging and Testing - Mastered

**GitHub Username:** LJMurphyy <br>
**Relevant Game System(s):** networked multiplayer (relay server + phone controller), station targeting, customer AI, sabotage

#### Claim

I am claiming Mastered in Debugging and Testing for how I tested our networked multiplayer and the gameplay systems on top of it. I picked the kind of test that fit each problem, checked that my tests actually catch bugs, and tested on real devices and the live server where simulations couldn't show the problem.

#### Technical Approach

Phones talk to the game through a relay server on Render. If a button press gets lost, players can't tell if the controls failed, the server dropped it, or someone sabotaged them, which breaks a social deduction game. So the network had to be something I could prove works.

I chose a different test for each layer:
- **Server: real sockets, not mocks.** [server.test.js](server/test/server.test.js) starts the real server and connects real WebSocket clients (63 tests). A mock would do whatever I told it to, but the bugs I cared about were timing and connection bugs.
- **Phone page: the real code in a fake browser.** [controller.test.js](server/test/controller.test.js) runs the real [controller.js](server/public/controller.js) against the real server (6 tests), so I could test token storage and Safari reloads without a phone.
- **Load: the live server, not just my laptop.** [server/loadtest/](server/loadtest/) checks lost presses, lag, abusive phones and 10 rooms at once, run locally and against Render.
- **Gameplay: headless Godot suites** in [game/tests/](game/tests/), and I kept targeting a pure function (`pick_target()` in [targeting.gd](game/scripts/targeting.gd)) so it could be tested without the game.
- **CI:** [tests.yml](.github/workflows/tests.yml) runs every suite on each PR.

How to run everything and all results: [docs/TESTING.md](docs/TESTING.md).

#### Development and Iteration

**v00: testing the prototype before building on it.** Eric's prototype ([#1](https://github.com/LJMurphyy/pandemoonium/pull/1)) worked when we tried it, but a 37-test suite found 3 gaps: no private messages to one player, the room died if the host dropped for a second, and the rate limit could throw away button presses. Each became an issue ([#2](https://github.com/LJMurphyy/pandemoonium/issues/2), [#3](https://github.com/LJMurphyy/pandemoonium/issues/3), [#4](https://github.com/LJMurphyy/pandemoonium/issues/4)) and a fix with tests that fail on the old code ([#14](https://github.com/LJMurphyy/pandemoonium/pull/14)-[#17](https://github.com/LJMurphyy/pandemoonium/pull/17)). 37 tests with 3 gaps -> 55 with none.

**v01: the bug only a real phone could show.** Testing on my iPhone through Render, swiping Safari away and reopening made me join as a new player instead of getting my slot back. iPhones kill the page without closing the connection, so the server thought I was still there and refused my token. The fake clients always closed properly, so no test had caught it. I added a test that reproduces it and fixed it in [#18](https://github.com/LJMurphyy/pandemoonium/pull/18).

**v02: measuring the live server.** Locally, the worst case dropped ~42% of messages. That looked bad until I checked what was dropped: only joystick updates under 12 ms apart, the throttle working as designed. Button changes were 32 -> 32 on every phone. On Render, no press was lost in any scenario. "The server is slow sometimes" turned out to be Render's free tier waking from sleep (30-60 s), not load, so we added a message while it connects instead of changing the server.

**v03: checking the tests.** For targeting ([#47](https://github.com/LJMurphyy/pandemoonium/pull/47)), the tests were committed ([d60a846](https://github.com/LJMurphyy/pandemoonium/commit/d60a846)) before the code was wired in ([1c345f0](https://github.com/LJMurphyy/pandemoonium/commit/1c345f0)). Then I broke the code on purpose: with the keep-range turned off, 5 tests failed, including the real-map case where the target flickered between two coffee pots. Removing the sabotage pause makes the mixer test fail. A test that passes on broken code isn't testing anything.

**v04: the test tool had a bug.** Moving the suites into the repo ([#70](https://github.com/LJMurphyy/pandemoonium/pull/70)), the live latency probe reported 9, then 14 missing presses. Before blaming the server, I checked the probe: it assumed exactly 10 presses a second and skipped any reply slower than 100 ms. Counting real sends and every reply: 148 of 148.

#### Testing and Evaluation

Results on the latest `dev` (12-09):
- **Server:** 73/73. **Godot:** 208/208 (I started 4 of the 6 suites: customers, sabotage, targeting, input buffer; teammates updated some checks when they changed the game)
- **Live, 10 rooms at once:** 1920 of 1920 presses arrived at the right game, 0 leaks between rooms
- **Live latency:** phone -> game typical 55 ms, 95% under 72 ms
- **Mutation checks:** keep-range off -> 5 fail; sabotage pause removed -> fails; phone page on pre-#17 code -> 3 of 6 fail; rejoin test on pre-#18 code -> fails

**Limits:** load tests are manual (they hit the live server), I only tested on iPhone, and most gameplay testing was solo with F9 mode ([#50](https://github.com/LJMurphyy/pandemoonium/pull/50)), which has no network delay.

#### Your Contribution

I chose what to test and how for the network, ran the load tests, found the iPhone bug on my phone, and did the mutation checks. Eric and Sathvik wrote the 4 tests in [relay.test.js](server/test/relay.test.js). Logan's and Sathvik's Godot suites are theirs.

#### Supporting Evidence

- [docs/TESTING.md](docs/TESTING.md) - every suite, how the server tests grew from 37 to 73, all load-test results
- [#18](https://github.com/LJMurphyy/pandemoonium/pull/18) - the iPhone stale-connection bug
- [d60a846](https://github.com/LJMurphyy/pandemoonium/commit/d60a846) -> [1c345f0](https://github.com/LJMurphyy/pandemoonium/commit/1c345f0) - tests before the code
- [CI run on main](https://github.com/LJMurphyy/pandemoonium/actions/runs/48437087250) - all server tests and all 6 Godot suites passing, with the number of checks per suite

---

### Competency Claim: Versioning and Team Development - Mastered

**GitHub Username:** LJMurphyy <br>
**Relevant Game System(s):** repository setup and workflow, merges across six people's work, CI

#### Claim

I am claiming Mastered in Versioning and Team Development for setting up and running how six people shared one Godot repository: the structure and rules, issues and small PRs, planning risky merges, recovering when merges went wrong, resolving conflicts without losing anyone's work, and changing the workflow when it stopped fitting.

#### Technical Approach

Godot scene files merge badly, and opening the project in a different Godot version rewrites files nobody meant to change. With six people and one shared `main.gd`, most of our risk was in merging.

- **Rules from day one** ([b1b9bbd](https://github.com/LJMurphyy/pandemoonium/commit/b1b9bbd), [Team Workflow](README.md#team-workflow)): everyone on Godot 4.7, no commits to `main`, one branch per change, tell the team before editing a shared scene. Plus one whitespace standard ([#20](https://github.com/LJMurphyy/pandemoonium/pull/20)) so editors stop turning whole files into diffs.
- **Issues -> small PRs.** I wrote all 20 of the repo's issues, from prototype problems ([#2](https://github.com/LJMurphyy/pandemoonium/issues/2)-[#7](https://github.com/LJMurphyy/pandemoonium/issues/7)) to teammates' tasks ([#22](https://github.com/LJMurphyy/pandemoonium/issues/22)-[#30](https://github.com/LJMurphyy/pandemoonium/issues/30)). Each server fix was its own PR ([#14](https://github.com/LJMurphyy/pandemoonium/pull/14)-[#18](https://github.com/LJMurphyy/pandemoonium/pull/18)), so each could be tested and reverted alone.
- **Ownership and interfaces.** I owned `server/` and the customer scripts, Sruti owned `OrderManager`, and we agreed on the interface between them (`add_order()` in, `order_completed` / `order_expired` out) so we could work in parallel.
- **Handoffs.** I split the station work: Logan did the bug fixes from my written handoff ([#46](https://github.com/LJMurphyy/pandemoonium/pull/46)), with the press logic where my input buffer ([#49](https://github.com/LJMurphyy/pandemoonium/pull/49)) could build on it.

#### Development and Iteration

**v00: planning merge order.** With three big PRs open ([#32](https://github.com/LJMurphyy/pandemoonium/pull/32), [#33](https://github.com/LJMurphyy/pandemoonium/pull/33), [#21](https://github.com/LJMurphyy/pandemoonium/pull/21)), I merged all three into a scratch copy first: no conflicts, all tests passing, a full round working. Then I set the order (#32 -> #33 -> #21) and noted that Render redeploys from `main` by itself but itch.io needs a new export.

**v01: a PR merged into the wrong branch.** My input buffer ([#48](https://github.com/LJMurphyy/pandemoonium/pull/48)) was stacked on targeting ([#47](https://github.com/LJMurphyy/pandemoonium/pull/47)). I merged both 5 seconds apart without changing #48's base to `main`, so it never reached `main`. Logan's #46 had also changed the same code, so instead of forcing #48 through, I merged #46 first and rebuilt the buffer on his functions as #49. Lesson: check a stacked PR's base before merging.

**v02: a conflict between two teammates.** Sathvik's [#56](https://github.com/LJMurphyy/pandemoonium/pull/56) (haptics) and [#57](https://github.com/LJMurphyy/pandemoonium/pull/57) (music) changed the same four functions in `main.gd`. After #56 merged, I resolved #57 in a separate worktree, keeping both sides (both need to pause during meetings), ran all tests, and pushed the merge to his branch ([59cb96d](https://github.com/LJMurphyy/pandemoonium/commit/59cb96d)) so the PR stayed his.

**v03: a `dev` branch for the last week.** `main` was also our demo build, so I created `dev` for new work. Some PRs still went to `main` ([#64](https://github.com/LJMurphyy/pandemoonium/pull/64), [#66](https://github.com/LJMurphyy/pandemoonium/pull/66), [#69](https://github.com/LJMurphyy/pandemoonium/pull/69)), so I merged `main` into `dev` ([2b6b5f4](https://github.com/LJMurphyy/pandemoonium/commit/2b6b5f4)). No file conflicts, but a test broke: Eric's tutorial made solo mode open the tutorial first. I fixed the test ([c68eeaf](https://github.com/LJMurphyy/pandemoonium/commit/c68eeaf)) instead of his feature. A clean merge can still break things.

**v04: CI** ([#70](https://github.com/LJMurphyy/pandemoonium/pull/70)). Running every suite by hand after each merge only worked because I did it, so I added [tests.yml](.github/workflows/tests.yml) to run them on every PR.

#### Testing and Evaluation

48 PRs from 6 people were merged, and every conflict (#56/#57, #48/#46, the tutorial) kept both sides.

**What didn't work:**
- `dev` came late (12-06), and teammates kept targeting `main` because GitHub's default branch was still `main`. Changing the default would have fixed it.
- No branch protection, and I didn't follow the review rule myself: I merged most of my own PRs right away and relied on the tests instead. Only a few PRs got formal reviews (I approved [#32](https://github.com/LJMurphyy/pandemoonium/pull/32) and [#55](https://github.com/LJMurphyy/pandemoonium/pull/55)).
- Next time: `dev`, CI and required reviews in week 1.

#### Your Contribution

I set up the repo and rules, wrote all 20 issues, made 19 of the 48 merged PRs, planned the merge order, recovered #48, resolved #57, created `dev`, merged `main` into it, and added CI. Teammates' PRs are their work. I only merged, resolved or tested them.

#### Supporting Evidence

- [Team Workflow](README.md#team-workflow) - the rules
- [#48](https://github.com/LJMurphyy/pandemoonium/pull/48) -> [#49](https://github.com/LJMurphyy/pandemoonium/pull/49) - recovering a wrong-base merge
- [59cb96d](https://github.com/LJMurphyy/pandemoonium/commit/59cb96d) - resolving #56/#57
- [2b6b5f4](https://github.com/LJMurphyy/pandemoonium/commit/2b6b5f4) + [c68eeaf](https://github.com/LJMurphyy/pandemoonium/commit/c68eeaf) - `main` into `dev`, then the test fix
- [Network graph](https://github.com/LJMurphyy/pandemoonium/network) - the branch history

---

### Competency Claim: Evaluation and Iteration - Mastered

**GitHub Username:** LJMurphyy
**Relevant Game System(s):** customer AI, sabotage, order timing

#### Claim

I am claiming Mastered in Evaluation and Iteration for how I designed the customers and the sabotage: build a version, evaluate it by playtesting and measuring what players actually experience, and change it, including dropping my own ideas when they didn't work in the game.

#### Technical Approach

Our game runs on pressure players have to read: customers arriving, waiting, getting upset, and stations breaking. That's hard to get right on paper, so I set up ways to evaluate quickly:
- **Solo playtests** with F9 mode ([#50](https://github.com/LJMurphyy/pandemoonium/pull/50)): one keyboard player through the same input path as a phone.
- **Live tuning keys** to change the sabotage times while playing.
- **Simulated shifts** to see a whole shift's arrivals in seconds.
- **Checking in the game** whenever the question was "can a player see this?"

All tuning values are named constants (in [customer_manager.gd](game/scripts/customer_manager.gd), [main.gd](game/scripts/main.gd), [order_manager.gd](game/scripts/order_manager.gd)), so each iteration was a small, visible change.

#### Development and Iteration

**1. Customer flow ([#51](https://github.com/LJMurphyy/pandemoonium/pull/51)).** I redesigned the flow: in from the bottom -> register -> wait by Serve -> pick the drink up. My first plan was a single-file line at Serve, but drinks don't come out in order, so a strict line would block. I changed it to a waiting area where the cow who ordered walks up when its drink is out.
- **Arrival timing:** customers felt either absent or stacked up. Before changing anything I simulated 3 shifts: gaps up to 22 s, rushes of 7 cows in 7 s. After the change: longest gap 10.5 s, biggest rush 3.
- **Order cap:** 4 open orders (the tickets that fit), lowered to 3 when Sruti's bigger tickets ([#63](https://github.com/LJMurphyy/pandemoonium/pull/63)) left room for only 3 and a 4th showed as "+1" ([538dd06](https://github.com/LJMurphyy/pandemoonium/commit/538dd06)).

**2. Showing a customer is upset.** Each version worked in code but failed in the game:
- **Speech bubbles** ([#36](https://github.com/LJMurphyy/pandemoonium/pull/36)) only repeated the order ticket, so I removed them.
- **Mood faces** were tiny and hidden behind the sprite in game. I dropped them and kept a red tint.
- **My own emotion sprites** ([#65](https://github.com/LJMurphyy/pandemoonium/pull/65)): I drew a crying face (6 frames, so tears keep moving while walking), an angry face, and emote bubbles. Rule: crying = warning, angry = leaving. They replaced the red tint.
- **Angry was never seen:** a cow that gives up is off-screen half a second later. Instead of slowing it down, each cow now gets a random temperament: criers cry when patience is low, hotheads fume while waiting. Both faces now show up every shift.

**3. Sabotage ([#52](https://github.com/LJMurphyy/pandemoonium/pull/52)).** The first version took -20 satisfaction and announced it to everyone, which gave nobody anything to deduce. I changed it to jam the station: it turns red and refuses presses, with no announcement, so the clue is who was standing near it. In testing, sabotage looked broken in solo mode. The station was fine, but solo had no phone to show the cooldown, so I added solo-only messages. With the tuning keys I found the sweet spot: a 4 s jam and an 8-12 s cooldown (set to 10 s, down from 18 s).

**4. Order time ([#67](https://github.com/LJMurphyy/pandemoonium/pull/67)).** Every order got 30-45 s, so a 4-step vanilla latte was much harder than a 3-step chai. Now it's 25 s + 8 s per step (steamed milk counts as 2). Checked in the game: iced chai 45.6 s, hot vanilla 53-60 s.

#### Testing and Evaluation

- **Measured before and after:** longest gap 22 s -> 10.5 s, biggest rush 7 -> 3.
- **Reversed because of evaluation:** the single-file line, speech bubbles, mood faces, the red tint, crying/angry as stages, and direct sabotage damage.
- **Tests kept each version honest:** customer tests grew from 33 to 99 as the behaviour changed.
- **Festival playtest (12-07):** we took feedback from people outside the team at the in-person game festival. Three things came up:
  - players couldn't tell who the impostor was
  - orders went too fast, even after I had already lengthened them the weekend before (#67). 25 s + 8 s per step felt right to me playing solo, but not to new players, who don't know the recipes yet
  - players couldn't tell which station they were on
  What I'd change next, based on that feedback:
  - **Orders:** raise the order-time constants again (`ORDER_BASE` and `STEP_SECONDS` in [order_manager.gd](game/scripts/order_manager.gd)), for example from 25 s + 8 s per step to 35 s + 10 s, so a Latte goes from about 49 s to 65 s.
  - **Which station you're on:** an outline in your player color on the station you're targeting. I had prototyped this during the station work and left it out to avoid overlapping with the station highlight, so the festival showed the highlight alone wasn't enough.
  - **Finding the impostor:** sabotage should leave more clues, for example the meeting screen listing which stations were jammed since the last meeting.

**Limits:** before the festival, most of this was solo playtesting, and I know the game too well to be a typical player. The festival proved that: my order times were too short for people playing for the first time.

#### Your Contribution

The designs, the decisions to change or drop each version, the playtesting and the emotion sprites are mine. The OrderManager is Sruti's; I added the step-based timing to it. The order rail is Grace's (#45); Sruti's bigger tickets in [#63](https://github.com/LJMurphyy/pandemoonium/pull/63) are why only 3 fit.

#### Supporting Evidence

- [#51](https://github.com/LJMurphyy/pandemoonium/pull/51), [#52](https://github.com/LJMurphyy/pandemoonium/pull/52), [#65](https://github.com/LJMurphyy/pandemoonium/pull/65), [#67](https://github.com/LJMurphyy/pandemoonium/pull/67) - each PR description has the rules and numbers
- [sad/](game/assets/sprites/customer/sad/) and [angry/](game/assets/sprites/customer/angry/) - my emotion art
- `[screenshot of a crier and a hothead in game]`

---

### Competency Claim: Code Standards and Review - Developed

**GitHub Username:** LJMurphyy
**Relevant Game System(s):** team code standards, documentation, code review

#### Claim

I am claiming Developed in Code Standards and Review for setting shared standards for a six-person Godot project, documenting the networking so teammates could build on it without asking me, and reviewing teammates' PRs by testing them and writing up specific problems with suggested fixes.

#### Technical Approach

**Standards I set:**
- **Formatting:** one `.editorconfig` with tabs for GDScript, Godot's default ([#20](https://github.com/LJMurphyy/pandemoonium/pull/20), [1cf5efd](https://github.com/LJMurphyy/pandemoonium/commit/1cf5efd)). Before it, editors mixed spaces and tabs, and `main.gd` alone changed 456 lines just from whitespace, which hides real changes in diffs.
- **Workflow:** the [Team Workflow](README.md#team-workflow) rules (Godot 4.7 only, feature branches, PRs, warn before editing a shared scene).
- **Tunable numbers as named constants with a comment**, for example `JAM_SECONDS`, `SABOTAGE_COOLDOWN` ([main.gd](game/scripts/main.gd)) and `START_GAP`, `RUSH_CHANCE` ([customer_manager.gd](game/scripts/customer_manager.gd)), so anyone tuning the game finds the value and knows what it does. This paid off when Sruti retuned my targeting ranges: she changed two constants and their tests in one commit ([5868f99](https://github.com/LJMurphyy/pandemoonium/commit/5868f99)).
- **PR descriptions** that say what changed, the numbers, and how it was tested (for example [#18](https://github.com/LJMurphyy/pandemoonium/pull/18), [#51](https://github.com/LJMurphyy/pandemoonium/pull/51), [#52](https://github.com/LJMurphyy/pandemoonium/pull/52)).

**Documentation:** [docs/NETWORK.md](docs/NETWORK.md) ([#35](https://github.com/LJMurphyy/pandemoonium/pull/35)) documents the networking: architecture diagrams, every message type with a JSON example, the exact error strings, limits, reconnecting and deployment. Eric built meetings and voting ([#41](https://github.com/LJMurphyy/pandemoonium/pull/41)) and player names ([#42](https://github.com/LJMurphyy/pandemoonium/pull/42)) on top of the server from it. [docs/TESTING.md](docs/TESTING.md) does the same for the tests.

#### Development and Iteration

**Reviewing by testing, not just reading.** For Sruti's stations and orders ([#34](https://github.com/LJMurphyy/pandemoonium/pull/34#issuecomment-7146335175)), I merged it with `main` locally, ran the tests and played a round. I wrote up what worked (right drink, wrong drink, expired order, both endings) and found a bug: `_reset_round()` didn't stop the OrderManager, so a new room mid-round kept draining the old round's satisfaction. In a [second comment](https://github.com/LJMurphyy/pandemoonium/pull/34#issuecomment-7146945483) I listed usability problems, each with a suggested fix: standing near SERVE picked TRASH (80 px apart), nothing showed which station you were about to use, and failed presses were silent.

**The review turned into work.** Those findings became the station bug fixes I handed to Logan ([#46](https://github.com/LJMurphyy/pandemoonium/pull/46), which I tested and merged) and the SERVE fix I'd suggested: SERVE beats TRASH while you hold a drink was added in #34, and I turned it into a general rule ("preferred stations") in my targeting PR ([#47](https://github.com/LJMurphyy/pandemoonium/pull/47)).

**Later reviews:** I approved Sathvik's lobby ([#32](https://github.com/LJMurphyy/pandemoonium/pull/32#pullrequestreview-5965325589)) with a note that it conflicted with Eric's work and how to order them. On Logan's painted map ([#55](https://github.com/LJMurphyy/pandemoonium/pull/55#issuecomment-7462712667)) I approved it and flagged two non-blocking problems: the game ignores the art sprite's position, so editor nudges don't show in game, and collision now lives in two places, which could cause invisible walls if the map is repainted.

**Enforcing it:** I added CI ([tests.yml](.github/workflows/tests.yml), [#70](https://github.com/LJMurphyy/pandemoonium/pull/70)) so every PR is tested automatically, not only the ones I checked.

#### Testing and Evaluation

The standards made a visible difference: after #20, diffs show only real changes; teammates built on the server from NETWORK.md; constants plus tests let Sruti retune my code safely.

**Limits (why Developed, not Mastered):** most of my own PRs were merged without a teammate's review, there's no linter or CONTRIBUTING.md, and only a few PRs got formal reviews. Required reviews from the start would have made it consistent.

#### Your Contribution

The standards, NETWORK.md, TESTING.md and the reviews linked above are mine. The PRs I reviewed are my teammates' work.

#### Supporting Evidence

- [#34 review](https://github.com/LJMurphyy/pandemoonium/pull/34#issuecomment-7146335175) and [follow-up](https://github.com/LJMurphyy/pandemoonium/pull/34#issuecomment-7146945483) - testing a PR and reporting bugs with fixes
- [#55 review](https://github.com/LJMurphyy/pandemoonium/pull/55#issuecomment-7462712667) - non-blocking problems flagged
- [docs/NETWORK.md](docs/NETWORK.md) - protocol documentation teammates built on
- [#20](https://github.com/LJMurphyy/pandemoonium/pull/20) - the shared formatting standard

---

### Competency Claim: Design Context - Mastered

**GitHub Username:** LJMurphyy
**Relevant Game System(s):** station interaction (targeting, coyote time, input buffer)

#### Claim

I am claiming Mastered in Design Context for adapting Celeste's movement assists (coyote time and jump buffering) from a single-player platformer to station interactions in a four-player café game controlled from phones over the internet. I kept the purpose of the ideas but changed how they work, because our context has problems Celeste doesn't: network delay, stations packed close together, and a social deduction game where the controls have to be trusted.

#### Technical Approach

**The problem.** In the first version (#34), a press went to the closest station within 100 px, and a press with nothing in range was thrown away. Playing it, standing near SERVE picked TRASH (80 px apart), and early presses did nothing. In our game that's worse than annoying: sabotage only works as a clue if players trust the controls. If stations misfire on their own, a jammed station just looks like another glitch.

**The reference.** For the course's game feel lesson I studied Mark Brown's *Why Does Celeste Feel So Good to Play?*, Matt Thorson's *Designing Celeste* (GDC 2017) and *Juice It or Lose It*. Celeste quietly helps the player: **coyote time** lets you jump a moment after running off a ledge, and **jump buffering** keeps a jump pressed just before landing. Players never notice, the game just does what they meant. Our problems had the same shape: players press a little early, drift a little out of range, or stand between two stations.

**What I adapted, and how the context changed it:**

1. **Coyote time -> a keep range** ([targeting.gd](game/scripts/targeting.gd), [#47](https://github.com/LJMurphyy/pandemoonium/pull/47)). Celeste's coyote time is a timer after you leave a ledge. Our players don't fall, they drift, so I used distance instead: a station becomes your target within one range, but stays your target until a larger one. Stepping slightly away doesn't drop it.
2. **Jump buffering -> an input buffer** ([#49](https://github.com/LJMurphyy/pandemoonium/pull/49)). A press with no station in range is remembered for 0.15 s and fires when you arrive. In Celeste it covers human timing. In our game it also covers network delay: a player who presses just before reaching a station is on time from their point of view, even if the press arrives early.
3. **Something Celeste doesn't need: choosing between targets.** Celeste has one action, jump. Our kitchen has stations 48 px apart, so I replaced "closest wins" with a score: distance, minus a bonus for the station you're facing, minus a bonus for your current target so it doesn't flicker. Some stations win outright when it's obvious (SERVE while holding a drink), which turned the one-off fix from #34 into a general rule.

#### Development and Iteration

- **Starting values** came from the placeholder map: enter 100 px, keep 125 px, facing 30, sticky 25.
- **The real map broke them.** After the real map came in, I asked whether 125 px was too far, and we measured every spot a player can stand. The pots are 48 px apart and you can't get closer than 60 px to them, so facing 30 picked Matcha while standing under Coffee, and keep 125 held Coffee across the corridor. I retuned to enter 80, keep 100, facing 15, sticky 20 and shipped those in #47. Sruti later tightened the ranges to 65 / 80 when she changed the appliances ([5868f99](https://github.com/LJMurphyy/pandemoonium/commit/5868f99)), which was easy because they were named constants with tests.
- **Order of work:** the bug fixes went to Logan first ([#46](https://github.com/LJMurphyy/pandemoonium/pull/46): lost quick taps, messages for refused presses), with the press logic placed where my buffer could build on it.
- **Considered and left out:** an outline on your current target, which the Juice talk suggests. It overlapped with Sruti's station highlighting ([#53](https://github.com/LJMurphyy/pandemoonium/pull/53)), so I kept my work to the three Celeste ideas.

#### Testing and Evaluation

- After the retune (12-02), I played the targeting and keep range on the real map with the solo test mode (later merged as [#50](https://github.com/LJMurphyy/pandemoonium/pull/50)). Presses went to the station I meant, even standing between two stations or drifting a little away. My reaction at the time: "that feels great tbh." The input buffer, for presses made slightly early, came the next day ([#49](https://github.com/LJMurphyy/pandemoonium/pull/49)).
- The rules are covered by tests, including the real-map pot case ([test_targeting.gd](game/tests/test_targeting.gd), [test_input_buffer.gd](game/tests/test_input_buffer.gd)).

**Tradeoffs:** the assists are invisible by design, so players can't tell why a press went where it did. With a keep range, you can occasionally use a station you've just walked away from. And this was tuned by me playing solo with no network delay, so the 0.15 s buffer hasn't been tested on slow phone connections.

#### Your Contribution

The adaptation, the targeting rules and the tuning decisions are mine. Logan's #46 fixed the press bugs from my handoff, the SERVE-over-TRASH rule first came in #34, and Sruti retuned the ranges later.

#### Supporting Evidence

- [targeting.gd](game/scripts/targeting.gd) - the header comment explains each idea and where it comes from
- [#47](https://github.com/LJMurphyy/pandemoonium/pull/47) - targeting and coyote time, [#49](https://github.com/LJMurphyy/pandemoonium/pull/49) - input buffer
- [5868f99](https://github.com/LJMurphyy/pandemoonium/commit/5868f99) - a teammate retuning the constants safely

### AI Usage Statement
I was primary system/architect designer and I utilized AI to write test suites and ensure quality of the network, then had it help me as an assitant. It would help me through difficult parts of code that I didn't know the syntax for, if I couldn't nail the logic down in code it would guide me through it (An example of this is the coyote time feature, I also utilized an online article to implememnt this), i also had it write certain segments (repeat in logic, test suites, etc...), then it would guide me through processes that I couldn't find online resources for. I also had it prettify the markdown of my competency claims after writing them.

---

Eric Do (GitHub: ericdo989)

Main Role

User Interface and Input

My main responsibility was developing the interface between the players and the game. Since PandeMOOnium uses phones as controllers, I needed to make sure players could connect, move, interact with objects, and access different abilities without needing to download a separate application.

* Multiplayer controller and lobby (#1): Built the initial WebSocket server, browser-based phone controllers, room code system, ready-up system, and player input integration in Godot.
* Controller improvements (#21): Worked on the redesigned landscape controller, floating joystick, button layout, and private sabotage cooldown.
* Emergency meetings (#41, #44): Implemented the voting interface and later moved meeting activation to an interactable bell inside the kitchen.
* Custom player names (#42): Added customizable names and preserved player identities during reconnection.
* Gameplay interface (#59): Improved order tickets and added visual feedback for ingredients inside the mixer.
* Interactive tutorial (#64, #66, #69): Developed and refined a seven-slide tutorial that introduces players to the controls, recipes, and gameplay mechanics.

Sub-Role

Gameplay Testing

I tested different aspects of the game throughout development, particularly the multiplayer controller, player interactions, emergency meetings, and tutorial. I used both local multiplayer testing and solo testing to identify problems and make improvements before integrating changes into the main project.

I also contributed to the original networking tests in relay.test.js.

Contributions outside of roles

Although my primary role was UI and input, I contributed to several other areas of the game.

Multiplayer networking

I developed the initial networking foundation that allowed the Godot game and multiple browser-based controllers to communicate through a Node.js WebSocket server. This gave the team a working multiplayer prototype that could be expanded as other gameplay systems were developed.

Relevant files:

* network_manager.gd
* server/index.js
* controller.js

Gameplay mechanics

I implemented emergency meetings, voting, player elimination, and meeting restrictions. I also worked on integrating the meeting bell into the kitchen so that calling a meeting became an intentional gameplay action rather than something players could do from anywhere.

Visual assets and presentation

* Added distinct drink sprites, colored mugs, steamed milk, and trash bin assets (#58).
* Improved recipe tickets, mixer ingredient feedback, and serving station presentation (#59).
* Replaced the register artwork and adjusted its scale and placement to better fit the kitchen (#61, #62).

Joint contributions

The multiplayer system was one of our largest shared contributions. I created the original networking and controller implementation, which Laurel later expanded with improved reconnection handling, private messaging, additional testing, and deployment. Sathvik also contributed controller improvements, haptic feedback, and additional lobby functionality.

My work on the gameplay interface and tutorial depended on Sruti’s recipe and workstation systems, Logan’s artwork, and Grace’s kitchen layout. I integrated these systems into the interface so players could understand and interact with the mechanics the rest of the team developed.

⸻

Competency Claim: Engine Usage - Mastered

GitHub Username: ericdo989

Relevant Game System(s): Multiplayer networking, player input, emergency meetings, interactive tutorial

Claim

I am claiming Mastered in Engine Usage for my implementation and integration of multiplayer input, game-state management, and interactive interfaces in Godot. Rather than relying entirely on conventional keyboard or controller input, I developed a system that allowed multiple players to control characters in a shared Godot game using their phones.

I also demonstrated my ability to integrate new gameplay systems into an existing project while maintaining compatibility with systems developed by other team members.

Technical Approach

One of the main technical challenges was connecting multiple external input devices to a single instance of the game. I wanted players to be able to join from their phones without installing additional software.

I used a Node.js WebSocket relay to communicate between the browser-based controllers and Godot. The phone sends movement and interaction information, while Godot handles the actual gameplay.

The implementation separates several responsibilities:

* network_manager.gd handles communication between Godot and the networking server.
* controller.js handles browser-based touch input and controller communication.
* server/index.js relays messages between the game and connected phones.
* player.gd integrates player input with movement and interactions.
* main.gd coordinates the larger gameplay systems.

This approach allowed us to maintain a shared game state without requiring every phone to run its own Godot instance.

Another challenge was implementing emergency meetings. Meetings needed to temporarily interrupt normal gameplay, pause relevant timers, collect votes from different players, handle ties and skips, and then return the game to its normal state.

The tutorial introduced another input-management problem. Since several players could press INTERACT simultaneously, allowing everyone to advance the tutorial could cause slides to be skipped unintentionally. I restricted tutorial progression to Player 1 and delayed the start of the shift timer until the tutorial was completed.

Development and Iteration

v00: Initial multiplayer prototype. My first implementation established the networking server, room codes, player movement, interactions, and ready-up system. This gave the rest of the team a multiplayer foundation to develop their systems on top of.

* Initial multiplayer implementation (#1)

v01: Emergency meetings. I implemented a voting system that temporarily interrupted gameplay and communicated meeting information between the game and phone controllers. I included majority voting, skip handling, ties, elimination, and meeting results.

* Emergency meeting implementation (#41)

v02: World-based meeting interaction. The original meeting button allowed players to initiate meetings directly from their phones. I moved this functionality to a physical bell in the kitchen and introduced distance checks, cooldowns, and per-player restrictions. This made the mechanic more consistent with the rest of the game’s interaction system.

* Meeting bell implementation (#44)
* meeting_bell.gd

v03: Tutorial integration. I developed an interactive tutorial that reused existing game assets and accepted input from the controller. I also revised meeting interactions and removed floating player names that interfered with the visual presentation.

* Tutorial and gameplay integration (#64)
* tutorial.gd

Testing and Evaluation

I tested the original multiplayer implementation using a PC and phone connected to the same network. This verified the basic ability to join a room and control a character using an external device.

During emergency meeting development, I locally playtested the voting interface and checked the existing server tests. I also tested the tutorial in solo mode to inspect its appearance and progression.

One limitation is that solo testing does not fully reproduce the behavior of several phones communicating with the game simultaneously. Additional multiplayer verification of tutorial navigation and meeting interactions was still needed when the tutorial PR was submitted.

Despite this limitation, the progression from the original networking prototype to integrated multiplayer gameplay demonstrates my ability to use Godot beyond its default input mechanisms and connect multiple systems within a larger project.

Your Contribution

I developed the original multiplayer networking foundation, browser controller, and lobby integration. I also implemented the original emergency meeting system, meeting bell interaction, and interactive tutorial.

Laurel expanded and improved the networking infrastructure, while other teammates contributed gameplay mechanics, artwork, and additional controller functionality.

I used Godot’s existing functionality, the WebSocket library, documentation, and generative AI assistance during implementation and debugging.

Supporting Evidence

* Multiplayer networking and controller (#1)
* Emergency meetings and voting (#41)
* Meeting bell and interaction restrictions (#44)
* Interactive tutorial integration (#64)
* Networking documentation

⸻

Competency Claim: Evaluation and Iteration - Mastered

GitHub Username: ericdo989

Relevant Game System(s): Phone controller, order tickets, workstation feedback, tutorial, visual presentation

Claim

I am claiming Mastered in Evaluation and Iteration because I continuously revised the game’s interfaces based on problems encountered during development rather than treating the first functional implementation as the finished product.

My work involved evaluating how players receive information, how they interact with the game, and how interface decisions affect the overall gameplay experience.

Technical Approach

Our game presents an unusual interface challenge because players divide their attention between a shared screen and their phones. If the controller requires too much attention, players spend less time looking at the actual game.

The revised controller addressed this through a landscape layout, floating joystick, larger interaction areas, and restrictions on accidental browser zooming.

Another important consideration was information visibility. Since one player is secretly sabotaging the kitchen, displaying certain information publicly can unintentionally reveal their identity. The sabotage cooldown was therefore communicated privately to the impostor’s controller.

I applied similar reasoning to the gameplay interface. Players should not need to memorize every recipe before they can participate. Showing ingredient icons on order tickets and displaying the contents of the mixer provides information at the point where it is needed.

For the tutorial, I prioritized visual demonstrations, existing game sprites, and shorter explanations over large blocks of text.

Development and Iteration

v00: Functional controller. The original phone controller established movement, interactions, and connection functionality. It was functional but still needed improvements to feel more like a dedicated game controller.

* Original controller (#1)

v01: Controller redesign. I explored an isolated controller trial before integrating the redesigned controller into the main implementation. The updated layout improved the placement of controls and addressed accidental zooming and private sabotage information.

* Isolated controller trial
* Controller redesign (#21)

v02: Gameplay readability. As more recipes and ingredients were introduced, it became increasingly important for players to distinguish items visually. I contributed distinct drink sprites, colored mugs, ingredient icons, and Overcooked-inspired recipe tickets. I also added visual feedback for ingredients currently inside the mixer.

* Drink and ingredient assets (#58)
* Order tickets and mixer feedback (#59)

v03: Environmental presentation. I replaced the register artwork and then adjusted its scale and placement after seeing how it appeared in the actual kitchen. The initial replacement did not fit the environment as intended, so I made a separate revision rather than leaving the asset unchanged.

* Register replacement (#61)
* Register scale and placement (#62)

v04: Tutorial iteration. The initial tutorial introduced the basic mechanics, but some slides still contained crowded information and unclear visual relationships. I revised the order ticket slide and separated hot and iced recipes into distinct visual layouts so players could understand the differences more easily.

I also matched the tutorial’s fonts and color scheme to the rest of the game to make it feel like part of the experience rather than a separate instruction screen.

* Initial interactive tutorial (#64)
* Order ticket slide improvements (#66)
* Hot and iced recipe tutorial redesign (#69)

Testing and Evaluation

I reviewed and tested the controller changes documented in #21 and used local solo testing to evaluate the tutorial’s visual layout.

The tutorial revisions addressed issues such as overlapping information, inconsistent spacing, and unclear recipe organization. I evaluated the changes by viewing them within the game rather than relying only on their appearance in the code.

I did not conduct a formal usability study or collect quantitative data on how quickly new players learned the recipes. However, the multiple documented revisions show how I identified problems, considered alternative presentations, and improved the implementation throughout development.

If I continued developing the project, I would observe first-time players completing the tutorial without assistance and measure how often they incorrectly prepare drinks or need additional explanations.

Your Contribution

I contributed the original controller, participated in controller redesign and testing, implemented recipe-ticket and mixer-interface improvements, and developed multiple iterations of the tutorial.

The final presentation incorporates artwork, gameplay systems, and interface improvements from other team members. I used these existing contributions rather than unnecessarily replacing them.

I also used generative AI to explore implementation approaches, visual layouts, and asset-related improvements.

Supporting Evidence

* Controller redesign (#21)
* Drink sprites and visual differentiation (#58)
* Gameplay interface improvements (#59)
* hud.gd
* Tutorial slide iteration (#66)
* Final hot and iced tutorial revision (#69)

⸻

Competency Claim: Versioning and Team Development - Mastered

GitHub Username: ericdo989

Relevant Game System(s): Multiplayer infrastructure, controller, emergency meetings, player customization, gameplay interface, tutorial

Claim

I am claiming Mastered in Versioning and Team Development for developing interconnected gameplay systems within a shared repository, using separate feature branches, resolving integration problems, and maintaining compatibility with work completed by other team members.

My contributions required coordination across the Godot project, networking server, and browser controller rather than working exclusively on isolated files.

Technical Approach

Because multiple team members were modifying the game simultaneously, directly developing every feature on the main branch would have made integration more difficult.

I separated my work into feature branches based on the functionality being implemented. This allowed changes to be reviewed individually and helped prevent unfinished experiments from affecting the rest of the project.

This was particularly important for the multiplayer controller, where changes to the server, browser interface, and Godot scripts needed to remain compatible.

Some of my feature branches included:

* feature/multiplayer-controller
* feature/controller-v2-isolated-trial
* feature/emergency-meetings
* feature/custom-player-names
* feature/map-meeting-bell
* feature/tutorial-and-bug-fixes

Development and Iteration

v00: Establishing a shared foundation. My initial multiplayer implementation gave the team a functioning project that could be expanded through subsequent PRs. Laurel later improved this foundation with additional networking functionality, reconnection fixes, and testing.

* Initial multiplayer PR (#1)

v01: Isolating experimental changes. Rather than replacing the working controller immediately, I used an isolated controller trial branch. This allowed alternative controller behavior to be explored without disrupting the existing multiplayer implementation.

* Controller trial PR (#21)

v02: Integrating overlapping features. Emergency meetings and customizable names affected several of the same systems. I separated these features into different PRs to make their scope clearer.

During development, I needed to integrate newer changes from main into the custom player names branch. This involved overlapping changes in main.gd, controller.js, and style.css.

* Emergency meetings (#41)
* Custom player names (#42)
* Merge from main into the custom names branch
* Meeting bell integration (#44)

v03: Final integration and smaller revisions. During the final stages of development, I separated visual improvements, tutorial implementation, and subsequent tutorial corrections into different PRs.

This meant the team could integrate smaller changes without needing to review an entirely unrelated collection of modifications each time.

* Gameplay visual improvements (#59)
* Tutorial integration (#64)
* Tutorial ticket corrections (#66)
* Recipe tutorial redesign (#69)

Testing and Evaluation

The repository history provides evidence of the progression of my work from the initial multiplayer prototype to the final gameplay interfaces.

Separating features into branches made it possible to identify which changes introduced particular functionality and to revise individual features without unnecessarily modifying unrelated systems.

I documented testing status in my pull requests, including cases where additional gameplay verification was still needed. This helped distinguish completed implementation from completed testing.

One improvement I would make in future projects is to include more consistent automated regression tests with each feature PR, particularly when changes affect networking and shared gameplay state.

Your Contribution

I developed and submitted the feature PRs referenced above and worked on integrating them with the existing project.

Laurel established the team’s repository workflow, CI infrastructure, and much of the formal testing process. My contribution was following that shared development process while implementing features that affected several interconnected parts of the game.

I used generative AI assistance for implementation, debugging, and Git troubleshooting.

Supporting Evidence

* Original multiplayer foundation (#1)
* Isolated controller development (#21)
* Custom player name integration (#42)
* Branch integration and merge history
* Final tutorial development (#64)
* Team workflow

⸻

Competency Claim: Debugging and Testing - Developed

GitHub Username: ericdo989

Relevant Game System(s): Multiplayer controller, networking, emergency meetings, tutorial

Claim

I am claiming Developed in Debugging and Testing for identifying and addressing problems involving multiplayer communication, player interactions, and interface behavior using local playtesting, existing automated tests, and targeted debugging.

Technical Approach

Different systems required different testing methods.

For networking and controller functionality, I used a PC and phone connected to the same network. This allowed me to test real browser input and communication with the game rather than relying exclusively on keyboard input.

For gameplay and tutorial presentation, I used local testing and solo mode to reproduce interaction and layout issues more efficiently.

I also used JavaScript syntax checks and existing server tests when modifying controller and networking functionality.

Development and Iteration

The initial multiplayer implementation included networking tests and setup documentation.

When implementing emergency meetings, I considered voting edge cases such as ties, skipped votes, elimination, and reconnect synchronization. Later, I introduced distance checks, cooldowns, and limits to prevent players from repeatedly activating meetings.

During final testing, I revised meeting interaction logic and removed floating player name labels that interfered with the presentation. I also corrected tutorial layout problems through separate revisions.

Testing and Evaluation

* #1: Tested the initial multiplayer prototype using a PC and phone.
* #41: Locally playtested the meeting interface and passed existing server tests.
* #42: Passed JavaScript syntax checks for customizable player names.
* #44: Passed JavaScript syntax checks for meeting bell changes.
* #64: Tested the tutorial in solo mode, with additional multiplayer verification still needed at submission.

I learned that passing a syntax check does not necessarily mean a gameplay mechanic works correctly. Likewise, solo testing is useful for reproducing interface problems but does not replace testing with multiple connected players.

Further testing would include several phones connecting simultaneously, reconnecting during meetings, and attempting to interact with the tutorial at the same time.

Your Contribution

I performed the local testing documented in my PRs and contributed to the original relay test implementation alongside Sathvik.

Laurel developed the expanded networking tests, load tests, and CI infrastructure, while Logan developed the player input test suite.

I used generative AI assistance to investigate potential causes of bugs, develop possible fixes, and assist with testing.

Supporting Evidence

* Original relay tests
* Multiplayer prototype (#1)
* Emergency meeting implementation (#41)
* Tutorial and interaction fixes (#64)
* Project testing documentation

⸻

AI Usage Statement

Throughout the development of PandeMOOnium, I used ChatGPT to assist with code generation, debugging, exploring implementation approaches, interface design, asset-related work, Git troubleshooting, and documentation.

AI assistance was particularly useful when working with networking integration, controller behavior, emergency meetings, and tutorial layout. I used generated suggestions and code as part of an iterative development process involving integration, local testing, and subsequent revisions.

I also used AI to help organize and articulate my competency claims based on the project’s repository history and my documented contributions.

The testing results included in my claims are based on documented development work rather than assumed or AI-generated testing results.

⸻

---

## Logan Tomasetti (GitHub: TomasettiL)

### Main Role
Technical Artist

I drew the game's art and built the systems that put it on screen.
- **Cow players** ([#37](https://github.com/LJMurphyy/pandemoonium/pull/37)): animated idle, walk and sprint frames, recolored per player with a mask shader so one set of frames serves every player color. Lobby and in-game cows both use it.
- **Stations, carried items and customers** ([#54](https://github.com/LJMurphyy/pandemoonium/pull/54)): sprites for every supply station, the steamer, mixer and meeting bell, ingredients shown in the cow's hands, on counters, at Serve and in customers' hands, recolorable customer cows that turn red as they lose patience.
- **Painted kitchen map** ([#55](https://github.com/LJMurphyy/pandemoonium/pull/55)): floor, counter-front and counter-top tiles, painted in the editor instead of generated by code, with each station's art visible in the editor where it appears in game.
- **Pipeline:** a [style guide](docs/STYLE_GUIDE.md) (artboard sizes, scale, palette) and two export tools ([remove_white_bg.py](tools/remove_white_bg.py), [make_masks.py](tools/make_masks.py)) so new art drops in without code changes.

### Sub-Role
Narrative Design

PandeMOOnium's story is mostly told through its setting rather than text: it's rush hour at the UC Davis Coffee House (the CoHo), the baristas are cows, and one of them is secretly sabotaging the shift. My narrative work focused on making that premise come through in what players see.
- **Setting and tone:** I used the UC Davis CoHo as reference for the tilesets I drew, following a similar color palette. As a team we decided to design the map to be reminiscent of the layout of the CoHo, and added more light browns in the background (generally associated with coffee houses) to establish a warmer atmosphere.
- **Telling the story through the art:** the cows wear aprons and the kitchen is drawn as a real coffee house counter with espresso, matcha and chai stations, so the setting is clear without any explanation ([#37](https://github.com/LJMurphyy/pandemoonium/pull/37), [#54](https://github.com/LJMurphyy/pandemoonium/pull/54)). Customers are cows too, and they show their mood visually as their patience runs out.

Narrative was a smaller part of the project than technical art, since the game's story lives mostly in its premise and visuals.

### Contributions outside of roles

#### Station and input bug fixes ([#46](https://github.com/LJMurphyy/pandemoonium/pull/46))
Laurel reviewed Sruti's stations ([#34](https://github.com/LJMurphyy/pandemoonium/pull/34)) and wrote up the station and input problems they found as a handoff. I took it on: I traced each problem to its cause in the code and fixed quick phone taps that never registered, a reset round that kept running in the background, station presses refused with no explanation, and an ingredient trapped in the mixer. I added the [player input test suite](game/tests/test_player_input.gd) (21 checks) for the quick-tap fix. After merging `main`, I found and fixed a new bug myself: Play Again froze every player. Laurel tested and merged the PR, and later built the input buffer ([#49](https://github.com/LJMurphyy/pandemoonium/pull/49)) on my press functions.

### Joint contributions
- **The kitchen map** Grace built the map layout and collision and I replaced the code-generated tiles with painted ones on top of it, reusing the tileset from my [Kitchen.tscn](game/scenes/Kitchen.tscn) prototype. Laurel and Grace reviewed the change and Grace merged it ([#55](https://github.com/LJMurphyy/pandemoonium/pull/55)).
- **Customers** Laurel built the customer AI and I drew the customer cows and made them recolorable and able to show the drink they're holding.

---

### Competency Claim: Engine Usage - Mastered

**GitHub Username:** TomasettiL <br>
**Relevant Game System(s):** player and customer visuals, carried items, station art, painted kitchen map

#### Claim

I am claiming Mastered in Engine Usage for how I used Godot's nodes, resources and editor tools to get hand-drawn art into a networked game: animated recolorable characters, items that follow the cow, and a map the team can edit by painting. I chose engine features that fit each problem, and moved work from code into the editor where that made the game easier to change.

#### Technical Approach

All art is drawn at 4× on fixed artboards (cow 320×320, stations 192×288) and shown at 0.25 scale with mipmaps and Linear Mipmap filtering, so small sprites stay smooth while they move.

- **Recolorable cows:** [PlayerVisual.tscn](game/scenes/PlayerVisual.tscn) is an `AnimatedSprite2D` that only reads its parent body's velocity, picking idle, walk or sprint and [scaling `speed_scale` by speed](https://github.com/LJMurphyy/pandemoonium/blob/c3875a3/game/scripts/player_visual.gd#L51-L65) so a half-tilted joystick doesn't look like it's sliding. [player_recolor.gdshader](game/shaders/player_recolor.gdshader) recolors only the pixels in each frame's mask, and [`_update_mask()`](https://github.com/LJMurphyy/pandemoonium/blob/c3875a3/game/scripts/player_visual.gd#L69-L77) swaps the mask whenever the frame changes. One set of frames serves every player color instead of one PNG per color.
- **Customers** reuse it as [CustomerVisual.tscn](game/scenes/CustomerVisual.tscn), with a unique `SpriteFrames` and a local-to-scene material so each customer recolors independently and can tint red as patience runs out.
- **Carried items are a child `Sprite2D`, not `_draw()`.** A node's `_draw()` paints *under* its children, so an item drawn there would sit behind the cow. A child [added after the cow](https://github.com/LJMurphyy/pandemoonium/blob/0ead862/game/scripts/player.gd#L93-L99) draws on top, and [copies the cow's scale, offset and flip](https://github.com/LJMurphyy/pandemoonium/blob/0ead862/game/scripts/player.gd#L103-L114). Ingredients are drawn on the cow's own artboard so they line up with no per-item offsets; milk reuses its station art, so the code tells the two artboards apart by height instead of relying on a list of names.
- **One drawing function for items everywhere else:** [`Item.draw_at()`](https://github.com/LJMurphyy/pandemoonium/blob/0ead862/game/scripts/item.gd#L57-L70) crops any sprite to its visible pixels with `Image.get_used_rect()` (cached) and fits it to a box. Counters, Serve, machines and customers all share it, and items without art fall back to the old circle.
- **Painted map instead of code rules** ([#55](https://github.com/LJMurphyy/pandemoonium/pull/55)): a `TileMapLayer` painted in the editor replaced the `if`-rules in `_tile_for()`, so layout became data. It reused the tileset from my [Kitchen.tscn](game/scenes/Kitchen.tscn) prototype ([23c3fe6](https://github.com/LJMurphyy/pandemoonium/commit/23c3fe6)), so the counter-front tile's collision polygon carried over with no new code. Each station marker got an `Art` sprite that [`_build_stations()`](https://github.com/LJMurphyy/pandemoonium/blob/5f66146/game/scripts/main.gd#L170-L177) reads, so the editor showed what the game shows.
- **Station art in the scene, not in code:** in #55, each station marker in `World.tscn` had an `Art` sprite that [`_build_stations()`](https://github.com/LJMurphyy/pandemoonium/blob/5f66146/game/scripts/main.gd#L170-L177) read, so the editor showed what the game shows. Stations stayed as nodes on markers rather than tiles, because they have state and per-frame drawing that teammates' code depends on.

#### Development and Iteration

- **Recolor:** I first tried a hue-shift shader, but it also recolored the horns' highlights and left a cream fringe around the cow. I switched to per-frame masks, which cost a mask per frame but recolor only what should change ([cc4a7e1](https://github.com/LJMurphyy/pandemoonium/commit/cc4a7e1)).
- **Prototype first:** I built the stations and a painted tile map in a separate [Kitchen.tscn](game/scenes/Kitchen.tscn) test scene ([23c3fe6](https://github.com/LJMurphyy/pandemoonium/commit/23c3fe6), [9ae3919](https://github.com/LJMurphyy/pandemoonium/commit/9ae3919)) before touching the real game, then carried the tileset into the main map later.
- **Problems found while integrating** ([0ead862](https://github.com/LJMurphyy/pandemoonium/commit/0ead862)):
  - Carried items came out tiny, because the whole 320 px artboard was being squeezed into 24 px. That's what led to the child `Sprite2D` that copies the cow's transform.
  - Items turned back into circles when set on a counter, because only the player used the sprite. That led to the shared `draw_at()`.
  - Customers didn't recolor or turn red. I traced it to the masks sitting in a subfolder where `_update_mask()` never looked.
- **Map** ([8af0d9d](https://github.com/LJMurphyy/pandemoonium/commit/8af0d9d), [5f66146](https://github.com/LJMurphyy/pandemoonium/commit/5f66146)): my painted layer vanished in the editor because placeholder boxes drew after it, so I moved it last under `Visuals`. Station art didn't show in the editor because it was assigned in code, so I moved it onto the markers. Counter boxes covered my tiles, so counters now draw only their items.
- **Review and what came next:** Laurel approved #55 and flagged that the game used the `Art` sprite's picture but not its position, and that collision lived in both the tiles and the old `Walls` shapes ([review](https://github.com/LJMurphyy/pandemoonium/pull/55#issuecomment-7462712667)). Sathvik's rebuild addressed both, dropping the art offsets ([ba18eed](https://github.com/LJMurphyy/pandemoonium/commit/ba18eed)) and giving counters their collision from the tile, while keeping my tiles ([0206f1c](https://github.com/LJMurphyy/pandemoonium/commit/0206f1c)) and the editor-first approach (where to route the collision through was not a decision I wanted to make on my own since either was doable, art offsets is a minor tweak since moving the markers worked as intended).

#### Testing and Evaluation

- Every station, carried ingredient and customer uses the art in game; items without art yet fall back cleanly.
- I walked every counter edge in solo mode to check collision, and found and repainted a gap (column 18, row 5). Station positions in the editor match the game.
- All six Godot test suites pass on `main` (208/208), including [test_customers.gd](game/tests/test_customers.gd), which runs the customer scenes that use my visuals.
- **Limitations:** `get_used_rect()` reads pixels back, which can fail on VRAM-compressed textures in exported builds. My #55 version kept collision in two places, which Sathvik's rebuild fixed.

#### Your Contribution

All the art, the engine and design decisions above, the scene setup and map painting in the editor, and the integration debugging are mine, and I implemented and committed all the code. Grace built the map's layout and collision; Laurel built the customer AI.

#### Supporting Evidence

- [#37](https://github.com/LJMurphyy/pandemoonium/pull/37) - cow animation, recolor shader, Kitchen prototype, commits grouped by kind of work
- [#54](https://github.com/LJMurphyy/pandemoonium/pull/54) - station, item and customer art integrated into the live game
- [#55](https://github.com/LJMurphyy/pandemoonium/pull/55) - painted map, reviewed by Laurel and Grace, merged by Grace
- [STYLE_GUIDE.md](docs/STYLE_GUIDE.md) - artboard sizes and scale that the code relies on

---

### Competency Claim: Debugging and Testing - Mastered

**GitHub Username:** TomasettiL <br>
**Relevant Game System(s):** phone input, stations, round reset and Play Again, art integration

#### Claim

I am claiming Mastered in Debugging and Testing for tracing bugs to their causes, proving fixes with tests and in-game checks, and finding and diagnosing new bugs on my own: the Play Again freeze, and the problems I hit while integrating my art.

#### Technical Approach

- **From a handoff to causes.** Laurel's review of [#34](https://github.com/LJMurphyy/pandemoonium/pull/34) listed station and input problems. For each, I found the cause in the code before changing anything ([#46](https://github.com/LJMurphyy/pandemoonium/pull/46)).
  - **Quick taps were lost.** The game reads all waiting network packets at the start of a frame, so a quick tap's "down" and "up" can arrive together. Checking "is the button held right now" each frame never sees it. The fix records presses as each message arrives ([`apply_input()`, `take_action_press()`, `clear_presses()`](https://github.com/LJMurphyy/pandemoonium/blob/9a7cd91/game/scripts/player.gd#L24-L52)).
  - **A reset round kept running:** `_reset_round()` didn't stop the shift, customers or stations ([585cfac](https://github.com/LJMurphyy/pandemoonium/commit/585cfac)). Refused presses were silent ([64a7cfb](https://github.com/LJMurphyy/pandemoonium/commit/64a7cfb)). An idle mixer kept its last ingredient ([cb0223a](https://github.com/LJMurphyy/pandemoonium/commit/cb0223a)).
- **Making the fix testable.** I moved the input code into `player.gd` with no behavior change first ([27598a1](https://github.com/LJMurphyy/pandemoonium/commit/27598a1)), so the logic could be tested without the network, then made the fix in its own commit ([9a7cd91](https://github.com/LJMurphyy/pandemoonium/commit/9a7cd91)) with [test_player_input.gd](game/tests/test_player_input.gd). That way the test fails for the right reason before the fix.

#### Development and Iteration

- **Play Again freeze (found and diagnosed myself).** After merging `main`, no joystick worked after a round and the last winner kept walking in place. The looping walk told me player state was carrying into the next round. Then I noticed calling an emergency meeting made everyone move again, so I compared what a meeting does to players with what starting a round does. The cause: `_shift_ended()` turns player physics off and `_start_round()` never turned it back on, and the frozen velocity kept the walk animation playing. [`_start_round()` now resets movement and turns physics back on](https://github.com/LJMurphyy/pandemoonium/blob/ca3fa42/game/scripts/main.gd#L268-L276) ([ca3fa42](https://github.com/LJMurphyy/pandemoonium/commit/ca3fa42)), in its own commit so it could be reviewed apart from the merge.
- **Bugs I found while integrating my art** ([#54](https://github.com/LJMurphyy/pandemoonium/pull/54), [#55](https://github.com/LJMurphyy/pandemoonium/pull/55)): customers that never recolored (masks in a folder `_update_mask()` never looked in), carried items shrunk to 24 px, items reverting to circles on counters, my tile layer hidden in the editor by draw order, and a gap in the counter collision that I found by walking every counter edge.
- **A bug in our export tool.** After running [remove_white_bg.py](tools/remove_white_bg.py) on my cow frames, I spotted white specks where a hoof nearly touches the apron. I worked out why: the tool keeps white areas that are fully enclosed by outlines, and the gap between those two outlines was a 1 px light-grey sliver, too dark to count as background, so the tool treated the white beside it as enclosed. The fixed version also clears background through those grey slivers. I re-checked all six frames: the specks were gone, with no halo, and the body and apron were unchanged. The tool was committed in its fixed form ([fe46f0c](https://github.com/LJMurphyy/pandemoonium/commit/fe46f0c)).
- **Not every report was a bug:** a held drink serving instead of going in the trash turned out to be a deliberate choice in Sruti's [bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783), so I left it and noted it in the PR.

#### Testing and Evaluation

- **The test catches the bug:** with the code only moved (27598a1) the quick-tap test failed 4 of 18; after the fix it passed 18/18, and 21/21 with the `clear_presses()` checks.
- **Reset:** in the Remote inspector, the order manager stayed stopped past the old round's end time (running off, phase "lobby").
- **Play Again:** every joystick works afterwards, nobody is stuck walking, and meetings still work.
- **All six Godot suites pass on `main`** (208/208); my suite is 21/21.
- **Limitations:** Back with a joined phone player wasn't tested, and the mixer take-back and Play Again fixes have manual checks only.

#### Your Contribution

The original #46 bug list came from Laurel's review and handoff. Tracing the causes, implementing and committing every fix, and running every test and in-game check were mine. The Play Again bug and the integration bugs I found and diagnosed myself.

#### Supporting Evidence

- [#46](https://github.com/LJMurphyy/pandemoonium/pull/46) - all the fixes, tested and merged by Laurel
- [27598a1](https://github.com/LJMurphyy/pandemoonium/commit/27598a1) -> [9a7cd91](https://github.com/LJMurphyy/pandemoonium/commit/9a7cd91) - code moved first, then the fix with its test
- [ca3fa42](https://github.com/LJMurphyy/pandemoonium/commit/ca3fa42) - the Play Again fix I diagnosed
- [test_player_input.gd](game/tests/test_player_input.gd) - run with `Godot --headless --path game -s res://tests/test_player_input.gd`

---

### Competency Claim: Versioning and Team Development - Mastered

**GitHub Username:** TomasettiL <br>
**Relevant Game System(s):** art pipeline, station bug fixes, kitchen map

#### Claim

I am claiming Mastered in Versioning and Team Development for how I structured my branches, commits and PRs so teammates could review and build on them, merged a long-running branch with `main` safely, and coordinated changes to systems other people owned.

#### Technical Approach

- **Commits grouped by kind of work.** #37's seven commits go tools → assets and style guide → visuals → stations → test scenes, with edits to teammates' files last and each on its own ([d8d5d61](https://github.com/LJMurphyy/pandemoonium/commit/d8d5d61), [b90733c](https://github.com/LJMurphyy/pandemoonium/commit/b90733c)), so the owners could review just those.
- **Refactor separate from behavior change** ([27598a1](https://github.com/LJMurphyy/pandemoonium/commit/27598a1) → [9a7cd91](https://github.com/LJMurphyy/pandemoonium/commit/9a7cd91)), so a test could show the fix rather than the move.
- **Merge, not rebase, on shared branches.** I merged `main` into #46 ([7100b41](https://github.com/LJMurphyy/pandemoonium/commit/7100b41)) and #55 ([0fe4657](https://github.com/LJMurphyy/pandemoonium/commit/0fe4657)) instead of rebasing, because the branches were already pushed and rewriting them could break anyone who had pulled.
- **PRs split by scope:** the art (#54) and the map change (#55) were separate stacked branches. The map change touched Grace's system, and it shouldn't hold up the art.

#### Development and Iteration

- **#37, a lesson about rewriting pushed history:** after publishing the branch, I amended my last commit ([b90733c](https://github.com/LJMurphyy/pandemoonium/commit/b90733c)). That replaced it with a new commit, so my branch and GitHub's each had a version the other didn't (ahead 1, behind 1). Because nobody else had pulled the branch, I overwrote GitHub's copy with `git push --force-with-lease`, which refuses to overwrite if someone else has pushed in the meantime. Since then I add a new commit instead of amending once a branch is pushed, which is why I merged `main` into #46 and #55 instead of rebasing.
- **#46, a handoff between teammates:** Laurel wrote up the station problems and placed the press logic where their input buffer would build on it. I opened the PR as a draft so conflicts showed early. Merging `main` ([7100b41](https://github.com/LJMurphyy/pandemoonium/commit/7100b41)) brought in Grace's map integration, the meeting code and name tags, and conflicted in four places: station setup and `_reset_round()` / `_start_round()` in `main.gd`, where I kept both main's World-marker stations and my reset fixes, and the drawing code in `player.gd`, where I kept main's name tags and dropped the old circle-drawing code my branch had removed. Then I found a **conflict Git didn't flag** (a Claude trial merge warned there was one and I found it): new meeting code on `main` still used `last_action`/`last_sabotage`, which my branch had removed. I changed it to call `clear_presses()` ([main.gd](https://github.com/LJMurphyy/pandemoonium/blob/7100b41/game/scripts/main.gd#L323-L332)). The Play Again fix went in as its own commit ([ca3fa42](https://github.com/LJMurphyy/pandemoonium/commit/ca3fa42)). Laurel tested and merged it, then rebuilt the input buffer on my functions ([#49](https://github.com/LJMurphyy/pandemoonium/pull/49)).
- **#54 vs #55:** I merged #54 myself without a review. For #55 I proposed painted tiles to Grace first (spoke to her in-person after class), wrote down the limits in the PR (one person paints at a time because tile data can't be merged by hand; move stations by their marker), and Laurel tested and approved it ([review](https://github.com/LJMurphyy/pandemoonium/pull/55#issuecomment-7462712667)) before Grace merged it.
- **Not committing others' work:** I left teammates' untracked `.uid` files out of my PRs rather than sweeping them in.

#### Testing and Evaluation

- #37, #46, #54 and #55 all merged without breaking `main`; all six Godot suites pass on `main` (208/208).
- My work became a base for teammates: Laurel's input buffer builds on my press functions, and Sathvik's map uses my tiles.
- `git log --graph --oneline origin/main` shows the merge structure of each branch.

#### Your Contribution

I made every commit and branch, chose the merge-based workflow and the PR scopes, and resolved every conflict myself.

#### Supporting Evidence

- [#37](https://github.com/LJMurphyy/pandemoonium/pull/37) - commit structure
- [#46](https://github.com/LJMurphyy/pandemoonium/pull/46) - draft PR, merge with `main`, the unflagged conflict
- [#55](https://github.com/LJMurphyy/pandemoonium/pull/55) - coordinated change to Grace's map, approved by Laurel and merged by Grace

---

### Competency Claim: Code Standards and Review - Developed

**GitHub Username:** TomasettiL <br>
**Relevant Game System(s):** station and input fixes, kitchen map, art pipeline

#### Claim

I am claiming Developed in Code Standards and Review for turning teammates' technically specific review feedback into tested changes, and for writing code and documentation the team could follow and build on.

#### Technical Approach

- **Using review feedback.** Laurel's review of Sruti's [#34](https://github.com/LJMurphyy/pandemoonium/pull/34) named specific problems (a reset round still draining satisfaction, silent failed presses, lost taps). I turned each one into its own commit in [#46](https://github.com/LJMurphyy/pandemoonium/pull/46), with a test for the quick-tap fix, so each review point can be checked separately.
- **Responding to review on my own PR.** Laurel's [review of #55](https://github.com/LJMurphyy/pandemoonium/pull/55#issuecomment-7462712667) flagged two non-blocking problems. My PR description had already listed both as known limits (move stations by their marker; collision lives in the tiles and the `Walls` shapes), and they were fixed in the team's next map iteration.
- **A written standard for the team: the [style guide](docs/STYLE_GUIDE.md)** ([c1bc575](https://github.com/LJMurphyy/pandemoonium/commit/c1bc575)). It fixes the artboard sizes, scale, feet line and import settings that the code depends on, and the mask rules the recolor shader needs (for example, never using the mask color anywhere else on the cow). Following it is what lets new art drop in without code changes. Teammates kept it as the team's standard: Sathvik added the map-building and station sections ([7ea6a50](https://github.com/LJMurphyy/pandemoonium/commit/7ea6a50)).
- **My own code:** single-purpose commits with descriptive messages, a refactor kept apart from the behavior change ([27598a1](https://github.com/LJMurphyy/pandemoonium/commit/27598a1) → [9a7cd91](https://github.com/LJMurphyy/pandemoonium/commit/9a7cd91)), `##` doc comments on new functions, the repo's [.editorconfig](.editorconfig), and dead code removed before committing ([08cd6e6](https://github.com/LJMurphyy/pandemoonium/commit/08cd6e6)).

#### Development and Iteration

- Review feedback isn't always a bug: Laurel's list included Trash/Serve behaviour that turned out to be Sruti's deliberate design ([bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783)), so I left it and said so in the PR instead of "fixing" it.
- Laurel's #55 points were resolved in the team's next map iteration: Sathvik dropped the art offsets ([ba18eed](https://github.com/LJMurphyy/pandemoonium/commit/ba18eed)) and moved counter collision into the tiles.

#### Testing and Evaluation

- Each review point from #34 maps to a commit in #46; the quick-tap test goes from 14/18 to 21/21, and Laurel tested #46 before merging it.
- All six Godot suites pass on `main` (208/208).

#### Your Contribution

The #34 review and the #55 review are Laurel's. Fixing each point, the style guide, and my own code are mine.

#### Supporting Evidence

- [#46](https://github.com/LJMurphyy/pandemoonium/pull/46) - review points turned into separate commits
- [#55 review](https://github.com/LJMurphyy/pandemoonium/pull/55#issuecomment-7462712667) - feedback on my PR
- [STYLE_GUIDE.md](docs/STYLE_GUIDE.md) - the art and import standard I wrote, extended by Sathvik

---

### AI Usage Statement
I used Claude (AI) as a guide throughout the project. I diagnosed the bugs I found myself through playtesting and used Claude to check my reasoning and steer me when I was stuck. I implemented and committed all of my code, typing every change in by hand and integrating it with the rest of the game. For many changes I started from code skeletons or reference implementations Claude provided and adapted them, and some fixes (such as Play Again) and the quick-tap test closely follow its reference. Claude helped implement the two Python export tools to my requirements; I tested them on my frames and found, diagnosed and fixed a bug in one. It also helped with the recolor shader math, drafted the style guide's text from my rules, guided me through the merge editor the first time I resolved conflicts, drafted some commit and PR descriptions, and helped draft and format these claims. I resolved the conflicts myself, and all the final art and every design and engine decision is mine.

---

## Sathvik Parasa (GitHub: sathvikparasa)

### Main Role
Game Logic

I designed the rules of a shift, which included how the barista team scores, how each side wins, and the result screens (win/losses).
- **Scoring** ([#60](https://github.com/LJMurphyy/pandemoonium/pull/60)): the game used to track a satisfaction meter that drained when customers waited and ended the shift early if it hit zero. I removed it entirely and replaced it with points: +10 for every order served and -10 for every order that runs out of time. At the end of the shift, the points earn a star rating: 1 star at 50, 2 at 150 and 3 at 250. I wrote [test_points.gd](game/tests/test_points.gd) to check the scoring and the star thresholds.
- **Making the length of the shift to a fixed time:** before, a shift could end early when satisfaction hit zero or the moment the impostor was voted out. That led to really short rounds and  it was super easy for the imposter to win. Now every shift runs to the end of the timer, so both sides always get the full round to play.
- **Win conditions** ([bff6f3b](https://github.com/LJMurphyy/pandemoonium/commit/bff6f3b)): the baristas win only if they voted the impostor out at some point during the shift; otherwise the impostor wins. A vote doesn't reveal whether the right player was caught. That stays hidden until the results screen, so the baristas keep serving and the impostor keeps playing either way, which adds suspense to every meeting.
- **End of the shift's screens** ([#39](https://github.com/LJMurphyy/pandemoonium/pull/39), [#60](https://github.com/LJMurphyy/pandemoonium/pull/60)): victory and loss screens, then a results screen where the score counts up and the stars fill in. It first had both Play Again and Back to lobby buttons; I removed Back to lobby because Play Again already returns everyone to the ready-up lobby.
- **HUD** ([#60](https://github.com/LJMurphyy/pandemoonium/pull/60)): I took the text off the screen (station names, status lines, the help line and event messages) and replaced it with icons for the timer, points and drinks served, so the HUD can be read at a glance from across the room. I drew the clock and star icons.
- **Emergency meeting screen** ([ce905db](https://github.com/LJMurphyy/pandemoonium/commit/ce905db), [#43](https://github.com/LJMurphyy/pandemoonium/pull/43)): I rebuilt the screen on top of Eric's meetings: an alert, then a voting board with each player's name, then the result, with the gong. I drew the meeting room background.

Files: [order_manager.gd](game/scripts/order_manager.gd), [main.gd](game/scripts/main.gd), [hud.gd](game/scripts/hud.gd), [victory.gd](game/scripts/victory.gd), [meeting_screen.gd](game/scripts/meeting_screen.gd). Tests: [test_points.gd](game/tests/test_points.gd).

### Sub-Role
Audio

I produced all of the game's music in Soundtrap, choosing, arranging and mixing loops from its library, made the mixer and steamer sounds, and handled how every sound plays in the game.
- **Music** ([#32](https://github.com/LJMurphyy/pandemoonium/pull/32), [#57](https://github.com/LJMurphyy/pandemoonium/pull/57)): a lobby track, a round track that starts quiet and builds, an emergency meeting track, and separate win tracks for the baristas and the impostor, that are variations of each other (good, and evil).
- **Sound effects** ([b7cfed0](https://github.com/LJMurphyy/pandemoonium/commit/b7cfed0), [ce905db](https://github.com/LJMurphyy/pandemoonium/commit/ce905db)): the mixer and steamer running, a bell when a drink or the milk is ready, and a gong when someone calls a meeting. The bell and the gong (the Undertaker's bell toll) are from a free online soundboard.
- **Mixing:** each track's loudness was measured and its volume set so they sit evenly against each other. The bell is boosted to sit just above the music so it isn't lost, and two machines finishing at once both ring. When a meeting is called, the round music fades out and pauses, the meeting music plays, and the round music picks up where it left off.
- **Deliberately deciding on not adding sound effects, haptics instead** I considered adding sound effects for picking things up, putting them down and moving around, but with four players sharing one speaker it turned into noise, and a pickup sound doesn't tell anyone whose pickup it was. So sound is only for events everyone needs to know about (a drink is ready, a meeting was called), and personal actions are felt through the phone instead (see the controller below).

### Contributions outside of roles

#### Phone controller and iOS app ([#21](https://github.com/LJMurphyy/pandemoonium/pull/21), [#38](https://github.com/LJMurphyy/pandemoonium/pull/38), [#56](https://github.com/LJMurphyy/pandemoonium/pull/56))
Players control the game from their phones while watching the shared screen, so the controls have to work without looking down. I restyled the controller to match the lobby, turned it sideways for play (movement under the left thumb, actions under the right), and made the joystick appear wherever the left thumb lands. I tried a joystick that followed the thumb as it moved, but it felt wrong, so I took it out. I sized each button's tap area by how often it's used and left dead space between Interact and Sabotage, so a rushed tap can't accidentally sabotage and give the impostor away. I also fixed double-taps zooming the page on iPhones, which iOS Safari does even when zoom is turned off.

The sabotage cooldown used to be announced to everyone ("Sabotage recharging"), which told the room who the impostor was. Now it goes privately to the impostor's phone, where the Sabotage button shows it as a draining clock.

In [#56](https://github.com/LJMurphyy/pandemoonium/pull/56) I built an iOS app around the controller. The web controller still works for everyone, but iOS Safari can't vibrate, so iPhone players got no physical feedback at all. The app adds native haptics, with a firm tap when you pick something up, put it down or add an ingredient; a rumble for as long as your mixer or steamer runs (the mixer strong, the steamer softer); and a success tap when it finishes. Rumbles pause during meetings and pick up again after. It makes the controller feel like a real game controller rather than a web page.

#### Map rebuild ([1aef44a](https://github.com/LJMurphyy/pandemoonium/commit/1aef44a) to [0206f1c](https://github.com/LJMurphyy/pandemoonium/commit/0206f1c))
When I started, only the counters were painted tiles (Logan's [#55](https://github.com/LJMurphyy/pandemoonium/pull/55)); the floor and walls were plain colored blocks, and the decor was drawn from code. I rebuilt it so the whole map is laid out in the editor. Anything on the map (a station, a register, a cup stack) is a reusable scene: you place it, pick its art and set its height, and its shadow and draw order are handled automatically ([prop.gd](game/scripts/map/prop.gd)). Counter fronts place themselves in front of each counter ([counter_fronts.gd](game/scripts/map/counter_fronts.gd)), and I added a section to the [style guide](docs/STYLE_GUIDE.md) on how to build the map. Finally I went back to Logan's tile art (with its glare removed) and, to make it feel homier and more like the CoHo, gave it a warm back wall with big windows and the Coffee House logo.

#### Lobby ([#32](https://github.com/LJMurphyy/pandemoonium/pull/32), [#38](https://github.com/LJMurphyy/pandemoonium/pull/38))
I rebuilt the host lobby to match the team's design mockups in Figma: the title screen, the room code, a slot for each player and a lost-connection screen, with looping lobby music. The Back button closes the room, so phones are told right away instead of waiting to time out. Each player's phone shows their own color of cow.

### Joint contributions
- **Eric's meetings and names:** I reviewed Eric's emergency meetings ([#41](https://github.com/LJMurphyy/pandemoonium/pull/41)), custom player names ([#42](https://github.com/LJMurphyy/pandemoonium/pull/42)) and meeting anti-spam ([#44](https://github.com/LJMurphyy/pandemoonium/pull/44)), talked through fixes with him, and merged them. I then added player names to the meeting screen ([#43](https://github.com/LJMurphyy/pandemoonium/pull/43)).
- **The controller trial:** Eric built a second phone controller as a trial ([#21](https://github.com/LJMurphyy/pandemoonium/pull/21)). We tested it next to the main one, and I folded the parts we wanted into the main controller on his branch and merged it.
- **The map:** Logan drew the floor and counter tiles and painted them in the editor ([#55](https://github.com/LJMurphyy/pandemoonium/pull/55)). My rebuilt map uses his tiles.
- **Music and haptics:** Jasper (Laurel) resolved the merge conflict between my haptics ([#56](https://github.com/LJMurphyy/pandemoonium/pull/56)) and music ([#57](https://github.com/LJMurphyy/pandemoonium/pull/57)) PRs, which both had to pause during meetings.

### Competency Claim: Game Systems [Mastered]

**GitHub Username:** sathvikparasa
**Relevant Game System(s):** scoring, win conditions, result screens, meetings, timing

#### Claim

I am claiming Mastery for Game Systems because I made a lot of significant changes to the core game and its systems. I redesigned the shifts, namely how the score works, how long a shift round is, how the imposter wins, and how the baristas win. I also built the rules so that each one changes how others play out.

#### Technical Approach

In the first beta version of the game during development, we made some pretty basic rules. The old rules let just one event end the game. We had a satisfaction bar that was influenced by how many drinks the baristas served, and it slowly drained depending on how orders were being fulfilled ([old order_manager.gd](https://github.com/LJMurphyy/pandemoonium/blob/a03b97c/game/scripts/order_manager.gd#L77)). Early on, every sabotage also took 20 off satisfaction, until Laurel changed sabotage to jam a station instead ([a57c557](https://github.com/LJMurphyy/pandemoonium/commit/a57c557)). If the team voted out the imposter, the shift ended on the spot with a win for the baristas ([old main.gd](https://github.com/LJMurphyy/pandemoonium/blob/a03b97c/game/scripts/main.gd#L503-L505)). Even so, it was essentially impossible for the baristas to ever win, and although it was a system that mimicked Among Us with the task completion status, it made for a genuinely unforgiving and not-fun experience while playing the game. 

I overhauled that system by first getting rid of the satisfaction bar. In place of it, I made a simple points system. Serving a drink awards the team 10 points, and missing a drink subtracts 10 points. I added a star system on top of that which depended on how many points the baristas got, and subsequently how many drinks were served. In order to get 1 star, you need 50 points, in order to get 2, 150, and 250 for three stars. Then, I made the win conditions: the baristas would only win if they discovered who the imposter was, and the imposter would only win if they went completely undetected throughout the shift. The game remembers a correct vote ([main.gd](game/scripts/main.gd#L587)) but doesn't announce it. The winner is revealed on the results screen ([main.gd](game/scripts/main.gd#L130)).

Each rule builds off of each other:
- Hiding the vote result is what makes the fixed timer matter. After a meeting, baristas don't know whether they caught the imposter, and so they have to keep serving while also keeping an eye out for additional sabotages. The imposter, if they weren't voted out, can then go completely undercover for the rest of the game.
- Separating points from winning means that every shift reflects how well the baristas worked together, even with the imposter, so it's just something that everyone can aim for besides just catching the impostor or not.
- Sabotage costs points indirectly, since now the imposter doesn't have as much control over the game, but jamming a station at the right times makes an order run out, so by incorporating chaos the impostor can still rack up -10 points to push the score lower and lower.

Some alternatives I considered were to keep the satisfaction meter and just stopping it from ending the shift, but I realized that players didn't really even care about the satisfaction meter, since it literally only went down, and it didn't reward any good play. Stars and points gave a clear numeric goal to achieve instead.

#### Development and Iteration

Most of the development and iteration happened after our individual playtests. We rarely played together because honestly, there was no point. The game would usually end in about a minute with the satisfaction bar going down immensely fast. Eric playtested it and complained about how fast everything happened, and that's when I pulled my sleeves up and got to work on the game loops and core systems behind winning and losing.

- [bff6f3b](https://github.com/LJMurphyy/pandemoonium/commit/bff6f3b): points and stars replace satisfaction, and the impostor wins unless voted out.
- [2210282](https://github.com/LJMurphyy/pandemoonium/commit/2210282): the results screen counts the score up and fills in the stars, so the new scoring is the payoff at the end of every shift.
- [dfa35ac](https://github.com/LJMurphyy/pandemoonium/commit/dfa35ac): I removed the Back to lobby button from the results screen, because Play Again already returns everyone to the ready-up lobby.
- [7b01d97](https://github.com/LJMurphyy/pandemoonium/commit/7b01d97), [a09bbc0](https://github.com/LJMurphyy/pandemoonium/commit/a09bbc0), [0728668](https://github.com/LJMurphyy/pandemoonium/commit/0728668): I took the text off the HUD (station names, help line, event messages) and used icons for the timer, points and drinks served, so the new rules can be read at a glance on the shared screen. I drew the clock and star icons.


#### Testing and Evaluation

Claude wrote [test_points.gd](game/tests/test_points.gd) for the new rules. It runs the real game scene and checks the rules end to end, and all 23 checks pass. It covers all the normal cases, and edge cases like the points going below zero, making sure that voting the imposter out is remembered, that the round keeps going after the meeting, and that the voted-out impostor still gets a card on the results screen. 

One thing I did notice was that the star thresholds are fixed arbitrarily, so it was kind of hard to get even a 2 star, but really hard to get a 3 star unless all the baristas were extremely locked in. Hiding whether the impostor was caught got a little pushback from the team, and some playtesters found it frustrating. The voting system was also a little weird, since if one person didn't vote, and it was 2-1, the voting didn't fire someone (it required a 3-1 vote in order to be fired). This was a little surprising during playtesting, but we kept it in for now. Finally, the new score system was met with significant enthusiasm - we genuinely had a lot of fun while playtesting it after we implemented it, and ran a couple rounds ourselves just for fun at like 1 AM. 

#### Your Contribution

I made the scoring system, the timer, the win-condition rules, the HUD changes to reflect all of these, which included drawing the star icons, the clock icons, and showing them in the top right, as well as showing the points in the bottom left corner. I also designed and implemented the results screen, but that was with the help of Claude AI. Claude also wrote the tests. Eric built the emergency meetings and voting system, but my win rule is built on top of his work, and I also rehauled the UI for the voting screens.

#### Supporting Evidence

- [#60](https://github.com/LJMurphyy/pandemoonium/pull/60) - the full change: scoring, win rule, HUD, results screen and tests.
- [test_points.gd](game/tests/test_points.gd) - 23 checks of the scoring and win rules
- ![Star, clock and meeting room art in Freeform](docs/evidence/sathvik_hud_and_meeting_art_freeform.png)

### Competency Claim: Interaction Design [Mastery]

**GitHub Username:** sathvikparasa   
**Relevant Game System(s):**  web phone controller, iOS app phone controller, haptic system, audio feedback

#### Claim

I am claiming Mastery in Interaction Design for designing how four players control the game from their phones without looking down, and how the game tells each of them what happened. I decided what the players heard, what they felt, and what they saw, built and launched an iOS app with native haptics (on TestFlight; Apple's approval is pending), and revised the controls as we played them.

#### Technical Approach

When we were playtesting the game, it felt flat. It didn't feel like the actions I was doing mattered, and it just felt very 1 dimensional. There were no sound effects or cues, there were no subtle hints to understand how things were working, everything just relied on the player watching the screen intensely and making sure that they paid attention to the small icons or text that popped up. So, I split the game feedback by whoever needs it. 

- I decided that events that affected both sides, and things that happened that everyone needed to know about made a sound. A bell rang when a mixer or a steamer finishes ([main.gd](game/scripts/main.gd#L455-L461)), and was amplified to sit just above the music, and a gong sounds when a meeting is called. I pulled these familiar sound effects from a free online soundboard.
- I then decided that actions that were personal would be felt through your phone. A firm tap when you pick something up, put it down, or place it somewhere. The game only sends it when an action actually did something, so players get subtle hints on whether the actions they were doing actually mattered ([main.gd](game/scripts/main.gd#L833-L844)).

That follows Nielsen's heuristic of visibility of system status: each player learns what happened to them through a channel meant for them, not through a shared one that drowns everyone else out.

In order to implement the haptics, I had to build an iOS app. The web controller works on every phone, but iOS Safari can't vibrate, so iPhone players weren't able to get physical feedback. I built an iOS app on [#56](https://github.com/LJMurphyy/pandemoonium/pull/56) that loads the exact same controller page through a WebView but also plays native haptics through the Core Haptics library in [ContentView.swift](ios/PandeMOOnium/PandeMOOnium/ContentView.swift#L183-L273). This way the phone rumbles for as long as the player holds interact on a mixer or steamer. It triggers a strong rumble for the mixer and a softer one for the steamer, with a slight wobble like a motor ([rumble](ios/PandeMOOnium/PandeMOOnium/ContentView.swift#L206-L247)). Rumbles also pause during meetings and pick up again after ([main.gd](game/scripts/main.gd#L854-L868)).

The benefit was that now players could look away at other parts of the map while their drink was being made, so they were able to try to find the imposter easier as well. The tradeoff was that now in order to make changes to a controller, we had to maintain two platforms, and the web controller didn't get these types of haptics.

The round is played sideways: movement under the left thumb, actions under the right. The joystick appears wherever your left thumb lands, so you never have to find a fixed stick without looking ([controller.js](server/public/controller.js#L264-L288)). Each button's tap area is sized by how often it's used, with Interact's the largest, and there's dead space between Interact and Sabotage so a rushed tap can't trigger the wrong one.

#### Development and Iteration

I loved how interactive the Apple Pencil felt on use, despite it just being a stick of plastic. I realized while taking notes for class that it was primarily due to the haptics, so I wanted to bring that to our web app as well. But, Safari and Chrome don't have support for that. 

- **Analyzing two versions of our controllers** Eric built a second controller as a trial ([f14824a](https://github.com/LJMurphyy/pandemoonium/commit/f14824a)). We tested it next to the main one, and I folded the parts we wanted into the main controller and removed the trial ([76d6e09](https://github.com/LJMurphyy/pandemoonium/commit/76d6e09), [947663e](https://github.com/LJMurphyy/pandemoonium/commit/947663e)), so there was one controller to fix and one look for players to learn.
- **Making the location of the joystick dynamic** I tried a stick that moved with your thumb as you dragged. It felt wrong, so I went back to one that stays where you first touched.
- **Fixing zooming issues on iPhones or on a browser** During testing, double-tapping zoomed the page, even with zoom turned off, because iOS Safari ignores that setting. I fixed it by blocking the zoom gesture on every element ([style.css](server/public/style.css#L13-L15), [controller.js](server/public/controller.js#L296-L300)).
- **Adding haptics to the controller** I first added haptics through the browser's vibration ([bed4db6](https://github.com/LJMurphyy/pandemoonium/commit/bed4db6)), which only works on Android. That's what led to the iOS app.

#### Testing and Evaluation

The haptics were met with great enthusiasm as well, and people really liked it. Some people didn't think holding down on interact was intuitive, so we need to add tutorials in the live round that show that.

#### Your Contribution

The controller layout, joystick, zoom fix, haptic design and the iOS app are mine, and I made the bell and gong sounds. Eric built the trial controller I compared against. Laurel resolved the merge conflict between my haptics ([#56](https://github.com/LJMurphyy/pandemoonium/pull/56)) and music ([#57](https://github.com/LJMurphyy/pandemoonium/pull/57)) PRs. I also rehauled the look of the controller to mimic the Netflix Game Controller in a 3D way, and also made it so that the controller showed the color of the player as well, so players didn't have to try to figure out who was who at the start of the round. I used Claude Code to implement the haptics and quickly prototype the iOS app, and released it on TestFlight myself.

#### Supporting Evidence

- [docs/CONTROLLER_DECISIONS.md](docs/CONTROLLER_DECISIONS.md) - the reasoning behind each controller decision. 
- [#56](https://github.com/LJMurphyy/pandemoonium/pull/56) - the iOS app and haptics.

### Competency Claim: Design Context [Mastery]

**GitHub Username:** sathvikparasa   
**Relevant Game System(s):**  music and sound, emergency meetings, phone controller, sabotage, map

#### Claim

I am claiming Mastery in Design context for adapting PandeMOOnium to two kinds of games at once - couch party games like Jackbox and Overcooked! and hidden role games like Imposter and Among Us, all set during a rush at the CoHo. I produced all of the game's music by myself in Soundtrap to fit that context, redid the map and shading, and improved the overall vibe of the game.

#### Technical Approach

In Among Us, a round is quiet work under suspicion, but a meeting is a hard break. In Jackbox, everyone watches a shared screen but has a phone in their hand. PandeMOOnium takes this a step further by adding the pressure of a cafe rush, with orders running out. In order to actually capture the essence of that, I would study at the CoHo during the busiest hours to get a sense for the atmosphere during a busy day. I also used Atticus Ross and Trent Reznor's "Intriguing Possibilities" song from the Social Network soundtrack as inspiration for the music that I produced.

**Making round music intentionally stressful** ([#57](https://github.com/LJMurphyy/pandemoonium/pull/57), [d0712c8](https://github.com/LJMurphyy/pandemoonium/commit/d0712c8)). I produced every track in Soundtrap by choosing, cutting, layering and arranging loops from its library, and shaped each one for its job in the game. The round track matters most:
- **Revising it** My v1 round track was built on a bright Dm songstarter with a shaker and a steady kick ([screenshot](docs/evidence/soundtrap_round_music_v1_scrapped.png), [listen](docs/evidence/round_music_v1_scrapped.mp3)). It was catchy, but too happy and upbeat. It sounded like a relaxed café, while the game is a rush where orders are running out and someone in the room is secretly sabotaging you.
- **Final version** ([screenshot](docs/evidence/soundtrap_round_music_final.png)). It's a layered, high-tempo beat that builds as it goes: a driving drum beat from the start, toms added about a third of the way in, then a minor-key (Am) electric bass. Short synth stabs interrupt it at irregular points, so players can't settle into the rhythm. That unpredictability was set to mimic how a sabotage could happen at any moment.
- **Communicating through the music** The track finishes with a sustained tension synth and a fast hi-hat roll, like a drum roll, so players hear the shift coming to an end and push to finish orders, or to call a last meeting.

The other tracks support the same structure:
- **The lobby track** ([screenshot](docs/evidence/soundtrap_lobby_music.png)) is relaxed and loops while players join, so it's clearly different from the round. It fades out when the shift starts and the round track takes over ([lobby.gd](game/scripts/lobby.gd#L420-L445)).
- **Each win condition has its own music** ([victory.gd](game/scripts/victory.gd#L42)), so the room hears who won before anyone reads it. They're built on the same songstarter loop (Trunk – Drizzy), in a different key for each. Baristas Win layers a bright trumpet melody over it ([screenshot](docs/evidence/soundtrap_baristas_win.png)), while Impostor Wins adds a darker E-flat minor loop and a brass stack ([screenshot](docs/evidence/soundtrap_impostor_wins.png)), so the two sound like good and evil versions of each other.

**Keeping the situation tense during meetings** I made the meeting a clear break, like *Among Us*'s alarm. When someone rings the bell, the gong plays, then a 2.9 s alert, then the meeting room I drew appears and my meeting music starts ([main.gd](game/scripts/main.gd#L968-L983)). The alert is a red banner that flashes across the screen as soon as the bell is pressed, modeled on *Among Us*'s emergency meeting alarm so players recognize right away what's happening. I actually made a gong sound myself, but then I realized that it would be funnier if we used the Undertaker's bell toll sound effect, because it kind of signifies that "death" is coming and that someone is about to be kicked from the game. I also produced the creepy music that plays in the background of the emergency meeting to set the tone. Finally, the round music fades out and pauses where it was, and when the meeting ends it picks up from the same spot ([main.gd](game/scripts/main.gd#L952-L966)), so the tension of the round comes straight back, instead of resetting the soundtrack to the start as soon as the meeting ends.

**3. Using sound cues intead of cluttering HUD** The sound effects are the sounds of a real coffee house: the mixer and steamer running, but I made the decision to add a bell when a drink or the milk is ready ([b7cfed0](https://github.com/LJMurphyy/pandemoonium/commit/b7cfed0)). They set the scene and tell players a drink is ready without them having to watch every machine.

**4. Equalizing and normalizing the audio levels** The game is played on one laptop speaker in a room full of people talking. I measured each track's loudness and set its volume so all the music sits at the same level ([main.gd](game/scripts/main.gd#L38-L43)), with the gong slightly louder on purpose so a meeting always cuts through.

**5. Cutting down how much information a player can see** In a hidden-role game, information decides everything. The sabotage cooldown used to be announced to everyone ("Sabotage recharging"), which told the room who the impostor was. I made it private: the game sends it only to the impostor's phone ([main.gd](game/scripts/main.gd#L908-L931)), where the Sabotage button shows it as a draining clock ([controller.js](server/public/controller.js#L235)). I also left dead space between Interact and Sabotage on the impostor's controller, because in this kind of game an accidental sabotage is a confession. Following *Jackbox*, phones show no text during the round, not even hints of what just happened. Everything players need is on the big screen and in the sound, so the room keeps watching each other, which is how players notice who was standing near a jammed station.

**6. Redesigning the map to make it cuter** The game is set at the UC Davis Coffee House, but the map didn't feel like it. After Logan painted the counters with his tiles ([#55](https://github.com/LJMurphyy/pandemoonium/pull/55)), the floor and walls were still flat colored rectangles, and his tiles had a light diagonal glare painted on each one that repeated across the whole map, making it noisy and hard to connect with. My first rebuild ([e0100b1](https://github.com/LJMurphyy/pandemoonium/commit/e0100b1), [1aef44a](https://github.com/LJMurphyy/pandemoonium/commit/1aef44a)) swapped in generated tiles, a checkerboard floor and a teal wall, but it still felt dead and cold. So in [0206f1c](https://github.com/LJMurphyy/pandemoonium/commit/0206f1c) I went back to Logan's tile art with the glare taken out, and made the room warm and homey like the CoHo:
- **Warmth** I replaced the teal wall with warm wood boards and a wooden rail, and added windows looking out onto trees and the Coffee House logo, so the room reads as the CoHo ([0206f1c](https://github.com/LJMurphyy/pandemoonium/commit/0206f1c), [cafe_palette.gd](game/scripts/map/cafe_palette.gd)).
- **Modifying Logan's tiles without the glare** My tile builder ([build_cafe_tiles.gd](game/tools/build_cafe_tiles.gd)) takes Logan's stone floor, granite countertop and wood front, finds the glare by comparing each pixel's brightness to the area around it, and removes it. His original image files stay as he drew them.
- **Fixing a design issue to get full-sized square countertops** In the original tiles, the bottom of each counter tile was taken up by the counter's front face, so only part of the square was countertop. I moved the front face onto the floor tile in front of the counter, with a shadow, so the whole counter tile is usable countertop. A script places the fronts automatically from wherever counters are painted, so nobody has to paint them by hand ([fe2b35c](https://github.com/LJMurphyy/pandemoonium/commit/fe2b35c), [counter_fronts.gd](game/scripts/map/counter_fronts.gd)).
- **Placeable scenes** Every station and prop is a reusable scene you drop onto the map; its `@tool` script draws its shadow and sets its draw order in the editor, so the editor matches the game ([prop.gd](game/scripts/map/prop.gd)).


#### Development and Iteration
- [3904674](https://github.com/LJMurphyy/pandemoonium/commit/3904674): the looping lobby music.
- [d0712c8](https://github.com/LJMurphyy/pandemoonium/commit/d0712c8): the round, meeting and win music, the bell, and the measured, matched volume levels.
- [ce905db](https://github.com/LJMurphyy/pandemoonium/commit/ce905db): the gong and the meeting screen sequence.
- [b7cfed0](https://github.com/LJMurphyy/pandemoonium/commit/b7cfed0): the mixer and steamer sounds, and the steamer's ding.
- [76d6e09](https://github.com/LJMurphyy/pandemoonium/commit/76d6e09): the cooldown moved from a public message to the impostor's phone.
- **The map rebuild:** [e0100b1](https://github.com/LJMurphyy/pandemoonium/commit/e0100b1) first generated tiles (checkerboard floor, teal wall); [1aef44a](https://github.com/LJMurphyy/pandemoonium/commit/1aef44a) placeable scenes; [fe2b35c](https://github.com/LJMurphyy/pandemoonium/commit/fe2b35c) front faces moved onto the floor tile so the countertop is a full square; [9189874](https://github.com/LJMurphyy/pandemoonium/commit/9189874) counters run past the screen edges; [2ebfc69](https://github.com/LJMurphyy/pandemoonium/commit/2ebfc69) bigger stations and cows; [b1e7b1d](https://github.com/LJMurphyy/pandemoonium/commit/b1e7b1d); [0206f1c](https://github.com/LJMurphyy/pandemoonium/commit/0206f1c) glare removed from Logan's tiles, warm wall, windows and logo.
- **Round music v1 -> final:** I replaced the first round track, which was too upbeat, with the tense version described above ([v1 screenshot](docs/evidence/soundtrap_round_music_v1_scrapped.png), [v1 audio](docs/evidence/round_music_v1_scrapped.mp3), [final screenshot](docs/evidence/soundtrap_round_music_final.png)).

#### Testing and Evaluation

When we were playtesting the final version with our group, Sruti mentioned that the music in the round was stressing her out, to which I replied that it was intentional, which meant that the music was doing its job of setting the tension of the scene. The R&B vibe of the lobby screen matched the chill/chaotic energy of a CoHo rush, which I was proud of as well. During the game presentations during finals week, people commented on the gong and thought it was a funny addition, which additionally reinforced its addition to the game.

#### Your Contribution
I produced all of the music in Soundtrap, choosing, arranging and mixing loops from its library, and made the mixer and steamer sounds; the bell and gong are from a free online soundboard. I also drew the meeting room background, rebuilt the map, and made the controller decisions above. Logan drew the floor and counter tiles and made the counters paintable in the editor ([#55](https://github.com/LJMurphyy/pandemoonium/pull/55)); my rebuild keeps his tile art. Eric built meetings and voting ([#41](https://github.com/LJMurphyy/pandemoonium/pull/41)); Laurel built the private message type the cooldown uses ([#14](https://github.com/LJMurphyy/pandemoonium/pull/14)) and resolved the merge conflict between my haptics and music PRs. Jasper's (Laurel) Design Context claim covers station targeting adapted from *Celeste*; this claim covers the music, the CoHo setting, the hidden-role design and the phone as a private screen. I used AI to design the emergency meeting animations, but then drew the background myself and coded the animation with Claude Code. I built the updated map in Godot with Claude Code as well and built the utility to remove the glare off the tiles.

#### Supporting Evidence
- Soundtrap projects, showing how each track was arranged:
  - [Round music, final](docs/evidence/soundtrap_round_music_final.png)
  - [Round music, v1 (scrapped)](docs/evidence/soundtrap_round_music_v1_scrapped.png), with [the v1 audio](docs/evidence/round_music_v1_scrapped.mp3) to compare against the final [round_bgm.mp3](game/assets/audio/round_bgm.mp3)
  - [Lobby music](docs/evidence/soundtrap_lobby_music.png)
  - [Baristas Win](docs/evidence/soundtrap_baristas_win.png) and [Impostor Wins](docs/evidence/soundtrap_impostor_wins.png)
- [Meeting room art in Freeform](docs/evidence/sathvik_hud_and_meeting_art_freeform.png) - my working file for the meeting room background.
- [Claude Design mockups of the meeting screen](docs/evidence/claude_design_meeting_mockups.png) - the reference I built the meeting screen from.
- [game/assets/audio/](game/assets/audio/) - all the tracks and sound effects in the game.

### AI Usage Statement
I used Claude AI throughout the length of this project, to help me pull/push code to GitHub, resolve merge conflicts, review PRs, and to make wireframe designs for the result screens and HUD changes. I also used Claude Design to mock up the emergency meeting screen (the banner, the suspect board and each vote result), shown [here](docs/evidence/claude_design_meeting_mockups.png); I used the mockups as a reference and built the meeting screen in Godot. I also used Claude Code to help write code regarding the scoring, the win-conditions, and wiring everything in with Eric's emergency meetings code.

---

### Main Role
Game Systems Engineer
 
I built the drink pipeline the whole game runs on: the items, recipes and stations players use to make drinks, and the OrderManager that tracks orders and the score.
- **Items, recipes, stations and orders** ([#34](https://github.com/LJMurphyy/pandemoonium/pull/34)): six station kinds (supply, counter, mix, steam, serve, trash), recipes as resource files, and an OrderManager that scores served and expired drinks and ends the shift.
- **Hot and iced drinks** ([dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76)): every drink has a hot and an iced version, and a hot latte doesn't count for an iced order.
- **Counter space from the map** ([85eed5a](https://github.com/LJMurphyy/pandemoonium/commit/85eed5a)): every counter tile on the island holds one item, worked out from the painted map, so nothing is listed by hand.
- **Hold to mix and steam** ([e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198), [e603204](https://github.com/LJMurphyy/pandemoonium/commit/e603204)): machines only work while you hold the button, and a quick tap takes a wrong ingredient back out.
 
Files: [workstation.gd](game/scripts/workstation.gd), [item.gd](game/scripts/item.gd), [recipe.gd](game/scripts/recipe.gd), [order_manager.gd](game/scripts/order_manager.gd), [resources/recipes/](game/resources/recipes/). Tests I updated: [test_sabotage.gd](game/tests/test_sabotage.gd), [test_targeting.gd](game/tests/test_targeting.gd).
 
### Sub-Role
Game Feel
 
I worked on making the stations easy to read and hard to get wrong on a one-button phone controller. This was my favorite part as I enjoyed using user-testing and identifying ways we can make the flow better.
- **Station highlight** ([#53](https://github.com/LJMurphyy/pandemoonium/pull/53)): the station your press will hit glows.
- **Serve before Trash** ([bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783)): holding a drink next to both, you serve it instead of throwing it away.
- **Station flow** ([0dc7577](https://github.com/LJMurphyy/pandemoonium/commit/0dc7577)): I reordered the stations so a drink moves around the island in one direction, and drew Trash as an opening in the counter. I also built an island-split layout ([5aea49c](https://github.com/LJMurphyy/pandemoonium/commit/5aea49c)) on the `map-layout-with-island-split` branch; it was not merged into the final game.
- **Range retune** ([5868f99](https://github.com/LJMurphyy/pandemoonium/commit/5868f99)): I tightened the station ranges when the appliances changed so you stop grabbing the machine next to the one you meant.
 
### Contributions outside of roles
 
#### Issue tracking
I wrote the team's issue list in Google Docs: each bug, feature and asset task with a type, a screenshot, an owner and a status. It turned playtest findings and art feedback into tasks anyone could pick up. Snapshot: [docs/evidence/issues_full.png](docs/evidence/issues_full.png). Each row is traced to its commit in my [user testing notes](docs/evidence/user_testing_notes.md#other-testing-and-feedback-i-did).
  
#### User testing
I ran playtests with the team and wrote up what went wrong. Those notes, and what each one turned into, are in [docs/evidence/user_testing_notes.md](docs/evidence/user_testing_notes.md), and they back up my [Evaluation and Iteration](#competency-claim-evaluation-and-iteration---developed) claim.
 
#### Art direction for the map redesign
I gave the direction for the final map: keep our sprites, smaller checkerboard tiles, tighter overall sizing, bigger assets, no drop shadows, brighter tiles so ingredients stand out, and how to make it like the CoHo background. I started from my [layout sketch](docs/evidence/map_layout_sketch.png), which Grace built the layout from (details in my [notes](docs/evidence/user_testing_notes.md#other-testing-and-feedback-i-did)). Sathvik removed the shadows ([edde4d0](https://github.com/LJMurphyy/pandemoonium/commit/edde4d0)). I also drew a CoHo back wall in code (chalkboard menus, plants, pendant lights; [5aea49c](https://github.com/LJMurphyy/pandemoonium/commit/5aea49c)) on the island-split branch, but the final game uses Sathvik's warm wall with windows and the Coffee House logo ([0206f1c](https://github.com/LJMurphyy/pandemoonium/commit/0206f1c)) instead.
 
#### Smaller things
- Order tickets: red strip for hot, blue for iced, with the ingredient list ([dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76)).
- Running animation for the cows ([0ba696e](https://github.com/LJMurphyy/pandemoonium/commit/0ba696e)).
- A dev room code and a 1-player minimum so we could test alone ([10cb869](https://github.com/LJMurphyy/pandemoonium/commit/10cb869), on the `feat/testing-mode` branch; it was not merged into the final game).
 
### Joint contributions
- **OrderManager and customers:** Jasper ([LJMurphyy](https://github.com/LJMurphyy); "Laurel Murphy" in this README) and I agreed on the interface (`add_order()` in, `order_completed` / `order_expired` out) so we could work in parallel. Jasper later added step-based order times to my OrderManager.
- **Station targeting:** Jasper designed the targeting rules ([#47](https://github.com/LJMurphyy/pandemoonium/pull/47)), my highlight shows its result, and I retuned its ranges.
- **Map:** my island and counter-space changes, Grace's layout and assets, and Sathvik's tile rebuild all went into the final map.
 
---
 
### Competency Claim: Game Systems - Mastered
 
**GitHub Username:** SrutiElan (commits as `srutie`) <br>
**Relevant Game System(s):** items, recipes, workstations, OrderManager, counter space, hold-to-mix
 
#### Claim
 
I am claiming Mastered in Game Systems for designing and building the drink pipeline that every round of the game runs through, and for extending it three times as the design changed (temperature, counter space, hold-to-mix) without breaking the systems my teammates had built on top of it.
 
#### Technical Approach
 
**One station script with a kind, not six classes.** A [WorkStation](game/scripts/workstation.gd) has a `Kind` (`SUPPLY, COUNTER, MIX, SERVE, TRASH, STEAM`) and a `State` (`IDLE, WORKING, DONE`) ([L13-14](https://github.com/LJMurphyy/pandemoonium/blob/5a6a80d/game/scripts/workstation.gd#L13-L14)). Every station needs the same things: to be targeted, highlighted, jammed by sabotage and drawn. With one script, main.gd, targeting and sabotage handle every station the same way. I considered a subclass per station, but each one would have repeated that shared code.
 
**Recipes are data.** A [Recipe](game/scripts/recipe.gd) is a `.tres` resource listing its ingredients, so adding a drink means adding a file, not code.
 
**OrderManager talks through signals** ([5e8d6ff](https://github.com/LJMurphyy/pandemoonium/commit/5e8d6ff)). It owns open orders, the score and the shift timer, and the rest of the game only sees `order_added`, `order_completed`, `order_expired` and `shift_ended`. That is why Jasper's customers and Eric's meetings could plug in without editing it: meetings call `set_paused()`, and customers listen for `order_completed`.
 
**Hot and iced** ([dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76)). Each recipe got an optional `cold_ingredients` list ([recipe.gd L7](https://github.com/LJMurphyy/pandemoonium/blob/5a6a80d/game/scripts/recipe.gd#L7)): plain milk plus ice instead of steamed milk. `fits()` checks a pile against both lists, and `is_cold_mix()` tells which version the mixer made. I made temperature part of a recipe rather than separate recipes, so the menu stayed at 4 drinks × 2 temperatures instead of 8 unrelated files.
 
**Counter space from the map** ([85eed5a](https://github.com/LJMurphyy/pandemoonium/commit/85eed5a)). `_build_counter_tiles()` in [main.gd](game/scripts/main.gd) makes every painted counter-top tile a one-item spot, as long as a player can stand on a floor tile right next to it and nothing (a machine or the register) is on it. When the map was repainted, counter space followed automatically.
 
**Hold-to-mix** ([e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198)). The mixer only moves forward while INTERACT is held: `can_start()`, `can_hold()`, `begin_mixing()` and `mix_progress(delta)` ([workstation.gd L307](https://github.com/LJMurphyy/pandemoonium/blob/5a6a80d/game/scripts/workstation.gd#L307)), driven by `_begin_hold` / `_tick_hold` ([main.gd L777-802](https://github.com/LJMurphyy/pandemoonium/blob/5a6a80d/game/scripts/main.gd#L777-L802)). It works with the other systems: a jammed mixer won't move forward, walking away or picking something up cancels the hold, and phone rumble uses the existing haptic messages.
 
#### Development and Iteration
 
**v00: the pipeline before customers existed (11/24, [#34](https://github.com/LJMurphyy/pandemoonium/pull/34)).** Items ([2807e16](https://github.com/LJMurphyy/pandemoonium/commit/2807e16)), recipes and stations ([62770da](https://github.com/LJMurphyy/pandemoonium/commit/62770da)) and OrderManager ([5e8d6ff](https://github.com/LJMurphyy/pandemoonium/commit/5e8d6ff)), with test orders spawned by main.gd so we could play before Jasper's customers were ready.
 
**v01: connecting to customers (11/24).** Customers order a generic "drink" and OrderManager turns it into a menu item ([4cfef88](https://github.com/LJMurphyy/pandemoonium/commit/4cfef88)). I also added a visible satisfaction bar ([703b951](https://github.com/LJMurphyy/pandemoonium/commit/703b951)).
 
**v02: review fixes (11/30).** Jasper's review of #34 found that standing near Serve picked Trash. I made Serve win while you carry a drink ([bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783)), and Jasper later made that a general rule in targeting. The interaction range was also too far: a player could stand well away from a counter and still use it. I tightened it later, in [5868f99](https://github.com/LJMurphyy/pandemoonium/commit/5868f99) (12/3).
 
**v03: three extensions (12/6).** Hot/iced, counter tiles from the map, and hold-to-mix and hold-to-steam ([e603204](https://github.com/LJMurphyy/pandemoonium/commit/e603204)). Counter space started as two hand-placed boxes (`CounterA`, `CounterB`) holding 3 items each; players crowded around them, so I made the whole island counter space.
 
**Not done:** an expiry timer for ingredients left on the counter, to stop players batch-making drinks. However this idea was not implemented because it could be a further challenge for future levels. We wanted to keep it fairly straightforward for this first level.
 
 
#### Testing and Evaluation
 
- **Automated:** I updated [test_sabotage.gd](game/tests/test_sabotage.gd) for the new mixer in [e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198): a full recipe waits for a long press, a quick tap removes the last ingredient, holding moves it forward, letting go pauses, and a jammed mixer won't move forward. When I changed the targeting ranges, I updated every boundary test in [test_targeting.gd](game/tests/test_targeting.gd) in the same commit ([5868f99](https://github.com/LJMurphyy/pandemoonium/commit/5868f99)). These run in CI on every PR.
- **In the game:** after each change I played rounds in solo test mode covering a right drink, a wrong drink, hot vs iced, and an expired order.
- **Limits:** counter tiles and temperature matching have no tests of their own, only playtesting. I also made an item-size change that broke the counter layout, and reverted it ([79b4c52](https://github.com/LJMurphyy/pandemoonium/commit/79b4c52) → [32c3de2](https://github.com/LJMurphyy/pandemoonium/commit/32c3de2)).
 
#### Your Contribution
 
The items, recipes, workstations, OrderManager, temperature matching, counter tiles and hold-to-mix are mine. Jasper added step-based order times to OrderManager and wrote the targeting the stations use. Grace and Logan made the station art; Sathvik rebuilt the map tiles that my counter code reads and made the haptic messages I call.
  
#### Supporting Evidence
 
- [#34](https://github.com/LJMurphyy/pandemoonium/pull/34): the original pipeline, plus [Jasper's review](https://github.com/LJMurphyy/pandemoonium/pull/34#issuecomment-7146335175)
- [dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76): hot/iced
- [85eed5a](https://github.com/LJMurphyy/pandemoonium/commit/85eed5a): counter tiles
- [e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198), [e603204](https://github.com/LJMurphyy/pandemoonium/commit/e603204): hold-to-mix and steam, with tests
 
---
 
### Competency Claim: Interaction Design - Mastered
 
**GitHub Username:** SrutiElan <br>
**Relevant Game System(s):** station interaction, mixer, steamer, order tickets
 
#### Claim
 
I am claiming Mastered in Interaction Design for making station interactions readable and forgiving on a one-button phone controller: players can see what a press will hit, undo mistakes cheaply, and read a drink's state on the ticket and the machine.
 
#### Technical Approach
 
With one INTERACT button and a small screen, the biggest risk is pressing and having the wrong thing happen. Each choice below answers one question a player has:
 
- **"What will my press hit?"** The station highlight ([#53](https://github.com/LJMurphyy/pandemoonium/pull/53), [b891840](https://github.com/LJMurphyy/pandemoonium/commit/b891840)). `_refresh_highlights()` ([main.gd L662](https://github.com/LJMurphyy/pandemoonium/blob/5a6a80d/game/scripts/main.gd#L662)) glows exactly the station that targeting picked, not just the nearest one, so what glows is what the press will hit.
- **"I put in the wrong thing."** On a waiting mixer, a tap under `TAP_SECONDS` (0.2 s) takes the last ingredient back out, and a hold mixes. One button, two gestures that are easy to tell apart.
- **"Is it working?"** The mixer shows the ingredients inside as small sprites, the word HOLD when it is waiting, and a progress bar that only fills while you hold. Phones rumble during the hold and stop when it ends.
- **"Where does a finished drink go?"** Serve wins over a closer Trash while you carry a drink ([bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783)). Trash is drawn as a dark opening in the counter, so it reads as a place to drop things ([0dc7577](https://github.com/LJMurphyy/pandemoonium/commit/0dc7577)).
- **"Hot or iced?"** The ticket strip is red for hot and blue for iced, with the ingredients for that temperature ([dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76)). In the mixer, steamed milk is the milk sprite with an orange glow, so a "modified" ingredient looks different from the plain one.
 
#### Development and Iteration
 
**v00: highlight (12/3, [#53](https://github.com/LJMurphyy/pandemoonium/pull/53)).** I went from no indication at all to a soft glow on the targeted station. In playtests the glow looked wrong on some machines, so I logged "highlight is weird, should outline the machine" (12/6). Sathvik reworked it into an outline and extended it to counters and supplies ([4b30582](https://github.com/LJMurphyy/pandemoonium/commit/4b30582), [0d1a739](https://github.com/LJMurphyy/pandemoonium/commit/0d1a739)).
 
**v01: the mixer (12/6).** At first the mixer started on its own as soon as its contents matched a recipe. That made the wrong drink if you were still adding ingredients (a latte when you meant a vanilla latte). I logged it and proposed "hold interact to let the mixer run". The fix ([e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198)) also gave players an undo. Steaming got the same hold ([e603204](https://github.com/LJMurphyy/pandemoonium/commit/e603204)) so the two machines work the same way.
 
**v02: range (12/3).** After the appliances changed, Jasper's ranges (enter 80 px, keep 100 px) let you grab the machine next to the one you meant. I tightened them to 65 / 80 ([5868f99](https://github.com/LJMurphyy/pandemoonium/commit/5868f99)).
 
**v03: layout (12/6).** I reordered the stations so a drink moves around the island in one direction ([0dc7577](https://github.com/LJMurphyy/pandemoonium/commit/0dc7577)).
 
The reorder helped because players kept crossing paths to reach the mixers, and after it they no longer had to.
 
**Dropped:** the station name and status text, first drawn by my station code, overlapped the art (issue "label of the machine + status", 12/6). Sathvik removed it ([a09bbc0](https://github.com/LJMurphyy/pandemoonium/commit/a09bbc0)), and the highlight and sprites now do that job.
 
**Dropped:** the orange ring for steamed milk on the tickets ([dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76)) was replaced by drink art when the ticket work merged ([e603204](https://github.com/LJMurphyy/pandemoonium/commit/e603204)). The orange glow stayed in the mixer.
 
#### Testing and Evaluation
 
- The tap/hold split is covered in [test_sabotage.gd](game/tests/test_sabotage.gd).
- Playtests: before these changes players asked "where is serve?" and made the wrong drink.
 
- After: players found Serve without asking, and a first-time player fixed a wrong ingredient with a tap.
 
- **Still open:** phone controller orientation, and making the apron read as something you're not holding, both came up in playtests and were not fixed.
 
#### Your Contribution
 
The highlight logic, the tap/hold design, Serve priority, the hot/iced tickets, the Trash opening and the range retune are mine. Jasper built the targeting that my highlight shows. Sathvik reworked the highlight into an outline, removed the station text and made the haptic messages.
 
This was mostly me using my user testing background to help figure out ways I can intuitively make the game better. However AI did help me with the implementation of the code to rapidly test it out.
 
#### Supporting Evidence
 
- [#53](https://github.com/LJMurphyy/pandemoonium/pull/53): highlight
- [e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198): hold to mix, tap to undo
- [bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783): Serve over Trash
- [dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76): hot/iced tickets
- [5868f99](https://github.com/LJMurphyy/pandemoonium/commit/5868f99): range retune
- Issue tracker snapshot: [docs/evidence/issues_full.png](docs/evidence/issues_full.png)
 
---
 
### Competency Claim: Evaluation and Iteration - Mastered
  
**GitHub Username:** SrutiElan <br>
**Relevant Game System(s):** stations, mixer, tickets, counter, map
 
#### Claim
 
I am claiming Developed in Evaluation and Iteration for running playtests, turning what we saw into tracked issues the team could act on, and changing the game to fix them. I also show which findings were not fixed.
 
#### Technical Approach
 
My process was playtest note → row in the issue doc (type, screenshot, owner, status) → commit. Writing findings down as issues with owners let the team pick them up in parallel, and the status column showed what was still open on 12/6.
 
#### Development and Iteration
 
| What we saw | What changed | Who | Commit |
|---|---|---|---|
| The mixer started on its own and made the wrong drink | Hold to mix, tap to undo | me | [e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198) |
| "Where is serve?" | Serve beats Trash; stations reordered into one direction | me | [bb12783](https://github.com/LJMurphyy/pandemoonium/commit/bb12783), [0dc7577](https://github.com/LJMurphyy/pandemoonium/commit/0dc7577) |
| Players didn't know they could throw drinks away | Trash drawn as an opening in the counter | me | [0dc7577](https://github.com/LJMurphyy/pandemoonium/commit/0dc7577) |
| Counter space was a few boxes and got crowded | Whole island is counter space, one item per tile | me | [85eed5a](https://github.com/LJMurphyy/pandemoonium/commit/85eed5a) |
| Hot vs iced was unclear | Red/blue ticket strip; iced recipes | me | [dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76) |
| Steamed milk vs milk was confusing | Steamed milk drawn with an orange ring/glow | me | [dbbdc76](https://github.com/LJMurphyy/pandemoonium/commit/dbbdc76), [e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198) |
| My first highlight looked wrong on some machines | Logged it; reworked into an outline | me → Sathvik | [b891840](https://github.com/LJMurphyy/pandemoonium/commit/b891840) → [0d1a739](https://github.com/LJMurphyy/pandemoonium/commit/0d1a739) |
| Station name/status text overlapped the art | Logged it; text removed | me → Sathvik | [a09bbc0](https://github.com/LJMurphyy/pandemoonium/commit/a09bbc0) |
| The tutorial needed to happen during the game | Tutorial feedback: steamer, hot/iced, the goal | me → Eric | [#64](https://github.com/LJMurphyy/pandemoonium/pull/64), [#69](https://github.com/LJMurphyy/pandemoonium/pull/69) |
| Phone controller orientation | **Not fixed** | | |
| Apron looks like something you're holding | **Not fixed** | | |
| Players could batch-make drinks on counters | Ingredient expiry considered, **left Blocked** | | |
 
#### Testing and Evaluation
 
**Limits:** most testing was within the team, and several fixes were not re-tested with new players.
 
#### Your Contribution
 
The playtest notes, the issue doc and the fixes linked to my commits are mine. Rows marked "me → Sathvik" or "me → Eric" were my findings that they built.
 
#### Supporting Evidence
 
- Issue tracker snapshot: [docs/evidence/issues_full.png](docs/evidence/issues_full.png)
- Playtest notes: [docs/evidence/user_testing_notes.md](docs/evidence/user_testing_notes.md)
- The commits in the table above
 
---
 
### Competency Claim: Design Context - Developed
 
**GitHub Username:** SrutiElan <br>
**Relevant Game System(s):** mixer, steamer, counters, trash, café setting
 
#### Claim
 
I am claiming Developed in Design Context for adapting Overcooked's kitchen interactions to a one-button phone controller and a real café setting.
 
#### Technical Approach
 
- **Overcooked's hold-to-chop → hold to mix and steam.** Prep should take your attention, so you can't do two things at once. That also creates moments where a player is visibly "busy" at a station, which matters for spotting the impostor.
- **Every counter is storage → counter tiles.** Overcooked lets you put things down anywhere on a counter. I made every island tile hold one item, so the island becomes shared space for handing things off.
- **A bin built into the counter → Trash as an opening** in the counter top.
- **What I changed:** Overcooked has separate buttons for picking up and using. We have one, so I used tap vs hold on the mixer instead of a second button.
- **The CoHo:** the back wall copies the UC Davis Coffee House (chalkboard menus, pendant lights, garden glass) so local players recognise the place. My version ([5aea49c](https://github.com/LJMurphyy/pandemoonium/commit/5aea49c)) stayed on a branch; the shipped game uses Sathvik's Coffee House wall ([0206f1c](https://github.com/LJMurphyy/pandemoonium/commit/0206f1c)), so this is my research, not the final art.
 
#### Development and Iteration
 
The mixer first started on its own, which is not how Overcooked works and led to wrong drinks; moving to Overcooked's hold model fixed that ([e6e5198](https://github.com/LJMurphyy/pandemoonium/commit/e6e5198)). Counter space went from two fixed boxes to Overcooked-style counters everywhere ([85eed5a](https://github.com/LJMurphyy/pandemoonium/commit/85eed5a)).
 
#### Testing and Evaluation
 
> The players who knew Overcooked pick up hold-to-mix faster. People also enjoyed the coho look because it made it feel more local.
 
> Overcooked case study: https://uxdesign.cc/the-ux-of-overcooked-from-umami-to-unexpected-design-principles-56e9ea146f7e?gi=e87ea558ae47 I used this as a resource to understand how overcooked feels chaotic yet intuitive at the same time. This helped influence my decision to place the stations where they are intuitively so that the users can find their best paths.
 
#### Your Contribution
 
The adaptation decisions above and their code (linked in the Game Systems claim) are mine.
 
---
 
### AI Usage Statement
I used Claude to implement the code for the visual design from my description, write code comments and commit messages, help draft and format these claims. The design decisions, playtesting and issue tracking are mine, and I tested every change in the game while playing it. 

---

## Grace Zhang (GitHub: gzzhang5)
 
### Main Role
Level and World Designer
 
I designed the café the game is played in: the layout, where every station goes, where customers enter and wait, and the markers the rest of the code reads.
- **Layout** ([#40](https://github.com/LJMurphyy/pandemoonium/pull/40)): the first map, a 20 x 13 grid of 48 px tiles based on photos of the CoHo. I laid it out to mimic the CoHo and scattered machines and ingredients around the room to add some organized chaos to the game.
- **Integration** ([#45](https://github.com/LJMurphyy/pandemoonium/pull/45)): I connected the map to Sruti's stations, Eric's HUD and Laurel's customers. Stations, the bell, the cows' paths and the order rail are read from markers in [World.tscn](game/scenes/World.tscn) through [world.gd](game/scripts/world.gd).
- **Later reshaping:** the layout changed many times as teammates added things (the painted tiles in [#55](https://github.com/LJMurphyy/pandemoonium/pull/55), the bigger tickets in [#63](https://github.com/LJMurphyy/pandemoonium/pull/63)). I moved stations to one tile each, moved the serve counter and bell, and removed the "COUNTER" and "TRASH" captions. Sathvik later rebuilt the map from tiles ([1aef44a](https://github.com/LJMurphyy/pandemoonium/commit/1aef44a)). The overall shape stayed: the center island with counter space around it. What moved was where machines and ingredients sit, and the map was condensed a lot for smoother gameplay.
 
### Sub-Role
Art Direction and Gameplay Communication
 
I kept new art matching Logan's style and made the game show what is happening instead of writing it.
- **Style:** new art uses Logan's 4x scale, outline and flat colors, and I checked his painted map for things that would not show in the game ([#55](https://github.com/LJMurphyy/pandemoonium/pull/55)).
- **Readable stations:** one tile each, on the grid, so what you see is where you interact. Captions are gone and the state shows under the sprite.
- **Serving counter and register:** I art-directed a still conveyor-belt serving counter and a smaller register to match the counters. Claude generated the SVGs from my direction ([8aa8637](https://github.com/LJMurphyy/pandemoonium/commit/8aa8637)). I started drawing assets in Linearity Curve and used AI to help develop them.
 
### Contributions outside of roles
- **Steam from sabotaged stations** ([#68](https://github.com/LJMurphyy/pandemoonium/pull/68), [786533e](https://github.com/LJMurphyy/pandemoonium/commit/786533e)): a jammed station only turned red, which is easy to miss, so it now gives off rising steam ([workstation.gd](game/scripts/workstation.gd), `_draw_jam_steam`).
- **Drinks stay on the counter** ([8aa8637](https://github.com/LJMurphyy/pandemoonium/commit/8aa8637), committed on `dev`): drinks vanished the moment they were served. They now stay 2.5 s before the customer takes them (`SERVE_LINGER` in [main.gd](game/scripts/main.gd)).
 
### Joint contributions
The map changed many times as teammates added to it: Logan's painted tiles, Sruti's bigger tickets and stations, Laurel's customer queue and Sathvik's rebuild. As a group we decided the map should be more condensed, warmer and better looking, and I discussed the painted-map change with Logan before it was merged ([#55](https://github.com/LJMurphyy/pandemoonium/pull/55)).
 
---
 
### Competency Claim: Evaluation and Iteration - Mastered
 
**GitHub Username:** gzzhang5 <br>
**Relevant Game System(s):** map layout, station readability, sabotage feedback, serving counter
 
#### Claim
I am claiming Mastered in Evaluation and Iteration for building the map and its feedback in versions: make a version, run it, see what is wrong, change it, and drop what did not work.
 
#### Technical Approach
I ran every version in the game (solo mode, F9) and judged it against what the map is for: room for cows to order, places for the imposter to sabotage, stations that are easy to read and reach, and a room that looks like the CoHo. Teammates' changes and feedback counted as evidence too.
 
#### Development and Iteration
**v00: first layout** ([#40](https://github.com/LJMurphyy/pandemoonium/pull/40), [e763476](https://github.com/LJMurphyy/pandemoonium/commit/e763476)). I wanted to improve the map and gameplay by condensing and simplifying where ingredients and stations sit.
 
**v01: real game integration** ([#45](https://github.com/LJMurphyy/pandemoonium/pull/45), [22edb48](https://github.com/LJMurphyy/pandemoonium/commit/22edb48)). With real stations and customers in the map, new problems showed up. The hard part was moving from my own map to Logan's assets and everyone else's mechanics, so the pieces had to be integrated carefully.
 
**v02: stations on tiles** (after [#55](https://github.com/LJMurphyy/pandemoonium/pull/55) and [#63](https://github.com/LJMurphyy/pandemoonium/pull/63)). Mixers, bell, trash, milk and cups sat across two tiles, so the highlight and where you stood did not match the picture. I moved each to one tile. After the new tickets, only 3 fit on the order rail (see Laurel's section).
 
**v03: sabotage you can see** ([#68](https://github.com/LJMurphyy/pandemoonium/pull/68)). The red tint was easy to miss, so I added steam. I watched it in solo mode with the jam-time keys.
 
**v04: a drink that disappears** ([8aa8637](https://github.com/LJMurphyy/pandemoonium/commit/8aa8637)). The customer started walking in the same frame the drink was placed. I considered holding the drink for a minimum time, which needs more code, and chose a short delay that checks the round, customer and counter spot are still valid, because the demo was close.
 
**v05: serving counter and register art.** A hatch design did not look like a hatch, a plain tray looked too much like the counters, and the first belt was too dark against the counter. I changed each until the belt was lighter than the counter. The register stayed too wide even after I shrank the image, because the game rescales a prop to its `Height` value, so I changed that value instead.
 
#### Testing and Evaluation
Each change was played in the game before committing, and I playtested with my group and watched others play at the game festival. **Limits:** most testing was solo, and Sathvik's rebuild replaced part of my work. The serve delay was checked by hand: one drink, two quick drinks, restarting right after serving.
 
#### Your Contribution
The layouts, the decisions to change or drop each version, the art direction and the playtesting are mine. Claude wrote the steam and delay code and the first scene file from my description (see AI Usage Statement).
 
#### Supporting Evidence
- [e763476](https://github.com/LJMurphyy/pandemoonium/commit/e763476) -> [22edb48](https://github.com/LJMurphyy/pandemoonium/commit/22edb48) - first map to integrated map
- [786533e](https://github.com/LJMurphyy/pandemoonium/commit/786533e), [8aa8637](https://github.com/LJMurphyy/pandemoonium/commit/8aa8637) - steam and serve delay
 
---
 
### Competency Claim: Interaction Design - Mastered
 
**GitHub Username:** gzzhang5 <br>
**Relevant Game System(s):** station layout and targeting, sabotage feedback, serving
 
#### Claim
I am claiming Mastered in Interaction Design for finding places where what players saw did not match what they could do or what had happened, changing the design to fix each one, and checking the change by playing it. The problems were stations whose picture and interaction point disagreed, a sabotage that was easy to miss, and a drink that disappeared before players saw it.
 
#### Technical Approach
Players on phones press one button near a station, in a room where several people are talking, so the screen has to say what is happening without text.
- **Where you stand is where you act.** Stations are one tile each, on tile centers, so the picture, the highlight and the interaction point are the same place. Before this, mixers, bell, trash, milk and cups sat across two tiles and the highlight did not match the art.
- **Sabotage you notice but cannot attribute.** Sabotage is silent on purpose: players must notice a broken station and work out who was near it. A red tint was easy to miss, so I added steam from the station ([`_draw_jam_steam`](game/scripts/workstation.gd), 6 puffs, 1.4 s each). Steam shows that something is wrong without naming anyone. I chose it over a text or sound alert, which would tell everyone who and when.
- **Time to read what happened.** A served drink stays on the counter 2.5 s (`SERVE_LINGER` in [main.gd](game/scripts/main.gd)) before the customer takes it, so the server sees the result of their press.
- **Less text.** The "COUNTER" and "TRASH" captions went because the art already says what they are, and they crowded one-tile stations.
 
#### Development and Iteration
**v00: stations across two tiles.** One tile per station was cleaner: the cow stood beside the art that was highlighted. I moved each to one tile ([World.tscn](game/scenes/World.tscn)).
 
**v01: red tint only.** Sabotage turned a station red and nothing else. The red tint was a bit jarring on its own, and steam made the animation livelier. I added steam ([786533e](https://github.com/LJMurphyy/pandemoonium/commit/786533e), [#68](https://github.com/LJMurphyy/pandemoonium/pull/68)). My first test did not show it, because I was playing a stale build instead of the updated `dev` code. After I fixed that, I could see the steam.
 
**v02: instant pickup.** The customer started walking the same frame the drink was placed, so the drink was never visible. I considered a minimum hold time in the counter, but it needed more code, so I chose a 2.5 s delay with checks that the round, the customer and the counter spot are still valid ([8aa8637](https://github.com/LJMurphyy/pandemoonium/commit/8aa8637)).
 
**v03: the serving counter and register.** Their look affects whether the counter reads as a place to put drinks. A hatch did not look like a hatch, a plain tray looked too much like the counters, and the first belt was too dark. I changed each until the belt was lighter than the counter.
 
#### Testing and Evaluation
I tested each change in solo mode (F9): trigger a sabotage and watch the steam (the jam-time keys make it last longer), serve one drink, serve two quickly, and restart right after serving.
 
I also playtested with my group and watched other people play at the game festival, which showed me how readable the stations, the steam and the served drinks were to people who had not seen the code.
 
**Limits:** the timings (2.5 s, 1.4 s per puff) were chosen by feel and not measured, and most testing was solo, with the group and festival playtests above as the rest.
 
#### Your Contribution
The problems I noticed, the design decisions and the playtesting are mine. Claude wrote the steam and delay code from my description and generated the first versions of the counter and register art (see AI Usage Statement).
 
#### Supporting Evidence
- [786533e](https://github.com/LJMurphyy/pandemoonium/commit/786533e) - steam on jammed stations
- [8aa8637](https://github.com/LJMurphyy/pandemoonium/commit/8aa8637) - drinks stay on the counter
 
---
 
### Competency Claim: System Interrelations - Developed
 
**GitHub Username:** gzzhang5 <br>
**Relevant Game System(s):** `World.tscn` markers, `world.gd`, stations, customers, HUD
 
#### Claim
I am claiming Developed in System Interrelations for making the map the place where stations, customers, the HUD and the meeting bell meet, and for tracing a change in one system to the others it touches.
 
#### Technical Approach
Positions live in `World.tscn` as markers, with getters in [world.gd](game/scripts/world.gd): station positions and sizes, the cows' entrance and exit, the order rail, and the bell. `main.gd` builds each station at its marker, and Laurel's waiting and pickup spots are worked out from the Serve marker. This let Sruti, Eric and Laurel keep working in their own files while the layout changed.
 
#### Development and Iteration
In [#45](https://github.com/LJMurphyy/pandemoonium/pull/45) ([1c81a45](https://github.com/LJMurphyy/pandemoonium/commit/1c81a45) -> [22edb48](https://github.com/LJMurphyy/pandemoonium/commit/22edb48)) I connected the map to the stations, HUD and customers and kept both my changes and teammates' in `main.gd`. Laurel's customer queue ([dacd3ac](https://github.com/LJMurphyy/pandemoonium/commit/dacd3ac)) built on the same markers. The drink delay touches four systems (`serve_drink`, the counter's drink spots, the customers' `collect()` and round resets), so it only runs if the round is still playing and the same customer and drink are still there.
 
#### Testing and Evaluation
Checked by playing a full round: orders, serving, pickups, a meeting and a restart. **Limits (why Developed):** Sathvik rebuilt much of `world.gd` ([1aef44a](https://github.com/LJMurphyy/pandemoonium/commit/1aef44a)), and I wrote no tests for the markers.
 
#### Your Contribution
The marker design and first integration are mine. Claude helped write the integration and delay code. Sathvik's rebuild is his.
 
#### Supporting Evidence
- [#45](https://github.com/LJMurphyy/pandemoonium/pull/45) - first integration
- [dacd3ac](https://github.com/LJMurphyy/pandemoonium/commit/dacd3ac) - Laurel's customers built on the markers
 
---
 
### Competency Claim: Versioning and Team Development - Developed
 
**GitHub Username:** gzzhang5 <br>
**Relevant Game System(s):** feature branches, merging `main` and `dev`, PRs
 
#### Claim
I am claiming Developed in Versioning and Team Development for working on shared files through branches and PRs, merging teammates' changes into mine without losing work, and keeping changes small.
 
#### Technical Approach and Iteration
- **Branch and merge:** I built the map on `feature/world-design`, merged `main` into it ([ac98390](https://github.com/LJMurphyy/pandemoonium/commit/ac98390)) before [#40](https://github.com/LJMurphyy/pandemoonium/pull/40), then integrated in [#45](https://github.com/LJMurphyy/pandemoonium/pull/45). In the `main.gd` conflicts I kept both sides.
- **Working on `dev`:** when the team moved new work to `dev`, I rebuilt the steam change on `dev`'s version of `workstation.gd` and opened [#68](https://github.com/LJMurphyy/pandemoonium/pull/68) against `dev`.
- **Clean commits:** Godot rewrites `.import` and `.uid` files, so I checked `git status` and restored or deleted stray files before committing, so only the files I meant to change went in.
- **Merging:** I merged [#55](https://github.com/LJMurphyy/pandemoonium/pull/55), [#63](https://github.com/LJMurphyy/pandemoonium/pull/63), [#64](https://github.com/LJMurphyy/pandemoonium/pull/64) and [#68](https://github.com/LJMurphyy/pandemoonium/pull/68).
 
#### Testing and Evaluation
I ran the game after each merge. **Limits (why Developed):** I did not set up the team's workflow (Laurel did), and my first branch was based on an older `main` than the team's later work.
 
#### Your Contribution
The branches, merges and PRs listed are mine. Claude explained git commands and checked my plans.
 
#### Supporting Evidence
- [ac98390](https://github.com/LJMurphyy/pandemoonium/commit/ac98390) - `main` merged into my branch
- [4108460](https://github.com/LJMurphyy/pandemoonium/commit/4108460) - the integration merge
- [#68](https://github.com/LJMurphyy/pandemoonium/pull/68) - a small PR against `dev`
 
---
 
### AI Usage Statement
I used Claude as an assistant while I made the design decisions. It helped me generate ideas for the map and for showing sabotage and served drinks, test changes in solo mode, go through versioning and safe commits, and refine the art. Claude helped write the code for additional functions like steam puffs and drink delay; I picked the numbers, tested them and committed them myself.

---

# Running and Developing the Game

## Engine

**Everyone must use Godot 4.7.** Opening the project in a different version can rewrite project and scene files and cause merge conflicts.

## Folder Structure

```
pandemoonium/
├── game/                  Godot project (open game/project.godot)
│   ├── scenes/            .tscn scenes (Main, Level, Player, Workstation, UI, ...)
│   ├── scripts/           GDScript files
│   ├── assets/
│   │   ├── sprites/       Character, tile, station, ingredient, and UI art
│   │   ├── audio/         Sound effects and music
│   │   └── fonts/
│   └── resources/
│       └── recipes/       Recipe data resources
├── server/                Node.js WebSocket relay server
│   └── public/            Phone controller web page
└── docs/
    └── NETWORK.md         Networking design notes
```

## Team Workflow

1. **Never commit directly to `main`.** Pull the latest `main`, then create a feature branch:
   ```
   git checkout main
   git pull
   git checkout -b feature/short-description
   ```
2. Commit small, focused changes to your branch and push it.
3. Open a **pull request** into `main` and get a teammate to review it before merging.
4. **Avoid two people editing the same `.tscn` file at once.** Godot scene files merge badly. Tell the team in chat before you start working on a shared scene (especially `Main.tscn`), and prefer splitting work into separate, reusable scenes.
5. Pull `main` often to stay up to date.

Do not commit `.DS_Store`, `.godot/`, `node_modules/`, `.env`, or build/export files. The `.gitignore` files handle this, but check `git status` before committing.


## Multiplayer prototype (milestone 2)

A runnable multiplayer networking and phone-controller prototype has been added. The system uses a Node.js WebSocket server to connect 2–4 players to the Godot game through browser-based phone controllers.

The prototype currently includes a multiplayer lobby, room codes, ready-up system, joystick movement, player interactions, basic drink preparation, and an impostor sabotage ability.

### Running the Prototype

1. Open `game/project.godot` using Godot 4.7 and press F5. (Or play the web build on itch.io.)
2. Click **Create Room**. The game connects to the online server automatically. If it was asleep, the first connection can take up to a minute.
3. On at least two phones, go to **pandemoonium.onrender.com** and enter the room code. Any Wi-Fi or cellular works.
4. Have everyone tap Ready, then start the game in Godot.

Changing the server? See [Local Testing](docs/NETWORK.md#local-testing) to run it on your laptop instead.

How the game, server and phones talk to each other (messages, rooms, reconnecting, deployment) is in [docs/NETWORK.md](docs/NETWORK.md).

---

<!-- Course template and example claims, kept so everyone can follow the same format. Delete this whole part before submitting. -->

# Template for Claims

The purpose of a competency claim is to demonstrate what you
know and what you are able to do as a gameplay programmer. 
The work you did, your reasoning about that work, and the
process by which you arrived at your implementation are all
of interest to the instruction team.

A good claim is grounded in the work you did over the course
of the project. Make liberal use of the history of your
repository. Links to earlier versions of your code, changes
between versions, discussions with your teammates, and the
resolution of issues are particularly useful. Don't make us
hunt through your repository to find evidence of your work.

You may use the same game system as the basis for multiple
competency claims as long as each claim demonstrates a
distinct competency.

The questions are meant to guide your writing; you do not need
to answer each one individually. Not all questions will be
relevant to all claims.

Be concise sand provide few well-explained technical decisions with
good supporting evidence.

```
### Competency Claim: [Name of Competency] [Level]

**GitHub Username:**   
**Relevant Game System(s):**  

#### Claim

What competency are you claiming? Briefly describe the work you
did on the game that demonstrates this competency. Be specific
about what you are claiming to know and be able to do.

#### Technical Approach

Describe the problem you were trying to solve and how you went
about solving it.

- What were the gameplay and technical considerations?
- What techniques, algorithms, data structures, or software
  design patterns did you make use of?
- Why did you choose this approach? What other approaches did
  you consider?
- How does your work fit into the other systems of the game?

Include links to the relevant portions of the codebase as part
of your explanation. Use links to specific lines of code,
functions, scenes, and resources where appropriate.

#### Development and Iteration

Describe the evolution of your work over the course of the
project. The final implementation is only part of what we are
interested in here. How did you arrive at it?

Some things worth discussing:

- Your initial approach to the problem.
- Problems you encountered and how you went about solving them.
- Changes to your implementation and the reasoning behind them.
- Approaches that did not work out.
- Changes made as a result of playtesting or feedback from
  your teammates.
- Refactoring and integration with other game systems.

Make liberal use of links to commits, comparisons between
commits, pull requests, issues, prototypes, and other artifacts
of your development process. Explain what is of interest in
each of the things you link to.

#### Testing and Evaluation

How do you know your implementation works? Does it accomplish
what you wanted it to from both a technical and a game design
perspective?

Include evidence of testing, debugging, and/or playtesting.
Discuss any interesting edge cases, shortcomings of your
implementation, or problems that remain unsolved.

### Your Contribution

Be clear about what work was yours, particularly when working
on a system with other members of your team.

Identify any significant use of existing code, engine
functionality, third-party libraries, tutorials, or generative
AI. What did you make use of and what did you have to figure
out or implement yourself?

#### Supporting Evidence

Include any additional evidence that would be useful in
assessing your claim that has not already been linked above.

- [Link] - Description of what this demonstrates.
- [Link] - Description of what this demonstrates.
- [Link] - Description of what this demonstrates.
```


# Example Claims

## Competency Claim: Design Patterns Developed

### Claim

I am claiming Developed in Design Patterns for my use of the
Command pattern in our player combat system. I adapted the
pattern from our first exercise to handle attacks that can
be initiated by either player input or enemy AI.

### Technical Approach

Initially, our player controller handled movement, input,
and attacks. As we started implementing different weapons,
the player controller became difficult to work with. Adding
a weapon meant adding more conditionals to the input handling
code.

I made use of the Command pattern from Exercise 1 to separate
the request for an attack from its execution. Each weapon
provides its own attack command, which is executed by the
character's combat controller.

- [AttackCommand](scripts/combat/attack_command.gd)
- [MeleeAttackCommand](scripts/combat/melee_attack_command.gd)
- [RangedAttackCommand](scripts/combat/ranged_attack_command.gd)
- [CombatController](scripts/combat/combat_controller.gd)

This allowed our AI programmer to use the same attack
commands for enemies without having to make separate
implementations of the attacks.

### Development and Iteration

My [original player controller](LINK_TO_COMMIT) handled
attacks directly. This worked fine when we only had a sword,
but became cumbersome when we added the bow.

In my [first implementation of the Command pattern](LINK_TO_COMMIT),
I created a separate command for each attack. I initially
put the cooldown logic in each command.

During integration with the enemy AI, we found that enemies
could get around the cooldown by creating new instances of
the commands. I discussed this with our AI programmer in
[this issue](LINK_TO_ISSUE).

I moved the cooldown logic into the combat controller.
This also meant that we no longer needed to implement
cooldown behavior separately for each weapon.

The changes can be seen in
[this comparison](LINK_TO_COMMIT_COMPARISON).

### Testing and Evaluation

I created a [combat testing scene](tests/combat_test.tscn)
with a player and an enemy using the same sword and bow
commands.

I tested the following:

- Attacking repeatedly during a cooldown.
- Switching weapons during a cooldown.
- Executing attacks from both player input and enemy AI.

Both characters now respect the attack cooldown regardless
of how the command is initiated.

One limitation is that the combat controller assumes that
a character can only execute one attack at a time. This
would need to change if we wanted to support combinations
of simultaneous attacks.

### Your Contribution

I wrote the command classes and combat controller. Our AI
programmer implemented the enemy's decision-making logic and
helped identify the cooldown problem.

My implementation was based on the Command pattern from
Exercise 1. I also used the Godot documentation to figure
out how to pass references to the characters executing
the commands.

I did not use generative AI for this implementation.

### Supporting Evidence

- [Initial combat implementation](LINK_TO_COMMIT)
- [Combat refactoring pull request](LINK_TO_PULL_REQUEST)
- [Cooldown bug and discussion](LINK_TO_ISSUE)
- [Combat testing scene demonstration](LINK_TO_VIDEO)

## Competency Claim: Design Patterns Mastered

### Claim

I am claiming Mastered in Design Patterns for the design
and implementation of our action execution system. I used
a variation of the Command pattern to support player actions,
enemy actions, interrupted attacks, and the recording and
playback of combat encounters.

One of the more interesting parts of this work was figuring
out what should and should not be represented as a command.

### Technical Approach

Our game is a tactical RPG in which characters can interrupt
one another's actions. We also wanted to give the player the
ability to replay the previous combat encounter.

I identified three requirements that affected the architecture:

- Player input and AI should use the same means of requesting
  an action.
- An action can be interrupted before its effects take place.
- Actions need to be recorded and replayed without depending
  on the original input or AI decisions.

I considered implementing actions using signals, having
each character manage its own action execution, and using
a centralized command execution system.

Signals were useful for communicating the results of
actions, but did not give me a particularly good means of
representing pending actions or maintaining their execution
order. Giving each character its own execution system made
it difficult to resolve interactions between characters.

I settled on a shared action scheduler that operates on
commands containing the data needed to request an action.

- [ActionCommand](scripts/actions/action_command.gd)
- [ActionScheduler](scripts/actions/action_scheduler.gd)
- [CombatState](scripts/combat/combat_state.gd)

Commands do not directly play animations, produce sound,
or manipulate the UI. These systems respond to events
produced by the action scheduler. This separation was
important for being able to test the combat logic without
running the entire game.

The [architecture diagram](docs/action_architecture.png)
shows the relationship between these systems.

### Development and Iteration

My [initial prototype](LINK_TO_COMMIT) represented each
action as a command with execute() and undo() functions.
I had originally planned to implement replay by maintaining
a history of these commands.

This turned out to be a poor fit for our combat system.
Undoing an attack also meant undoing its consequences,
which could include status effects, changes to initiative,
and actions triggered by other characters. Individual
commands ended up needing to know too much about the
other systems.

I documented the problem and proposed an alternative in
[this issue](LINK_TO_ISSUE).

In the [second iteration](LINK_TO_PULL_REQUEST), I removed
undo() and implemented replay by recording action requests
and reconstructing the encounter from its initial state.
I also separated the data describing an action from the
runtime object responsible for executing it.

This introduced another problem. Replaying an encounter
did not always produce the same outcome because combat,
AI, and particle effects were drawing from the same random
number generator.

I made a [small test case](LINK_TO_TEST_COMMIT) that
reproduced the problem and used it to verify my fix. Combat
now has its own seeded random number generator. The seed
and the initial combat state are stored with the action
history.

The final significant change was the introduction of
explicit action states (pending, executing, completed,
and cancelled). Before this change, interrupted actions
sometimes applied damage after they had been cancelled.

- [Interrupted action bug](LINK_TO_ISSUE)
- [Action lifecycle implementation](LINK_TO_PULL_REQUEST)
- [Comparison of initial and final architecture](LINK_TO_COMPARE)

### Testing and Evaluation

I wrote a set of [automated tests](tests/test_action_scheduler.gd)
that exercise the action scheduler independently of the
characters, animations, and UI.

Some of the more useful test cases were:

- Cancelling an attack before its damage is applied.
- Cancelling an action that has already completed.
- Resolving two actions scheduled for the same turn.
- Removing a character that has pending actions.
- Replaying an encounter involving randomized damage
  and status effects.

I also wrote a [replay verification tool](tools/verify_replay.gd)
that compares the combat state after each action in an
original encounter and its replay.

I ran the tool on 100 simulated encounters using different
random seeds. All 100 produced matching combat states after
each action. The [results and instructions for reproducing
them](docs/testing/replay_results.md) are in the repository.

One consequence of the architecture is that commands are
now fairly inexpensive to record, but replaying a long
encounter requires executing all of the preceding actions.
If we were to support jumping to arbitrary points in a
replay, I would investigate periodically storing snapshots
of the combat state.

The replay system also assumes that the game's combat rules
have not changed since the encounter was recorded.

### Your Contribution

I designed the architecture and implemented the command
representation, action scheduler, recording and playback,
and automated tests.

Our AI programmer integrated the enemy decision-making
system with the scheduler. Our technical artist implemented
animation responses to the events emitted by the scheduler.

I reviewed their integration work and made several changes
to the scheduler's interface as a result of
[our discussions](LINK_TO_PULL_REQUEST_DISCUSSION).

I drew from the Command pattern discussed in class and
the chapter in Game Programming Patterns. I used an LLM
to help identify potential edge cases in the action
scheduler. I reviewed these suggestions, selected the
ones applicable to our implementation, and wrote and ran
the corresponding tests myself.

### Supporting Evidence

- [Original architecture proposal](LINK_TO_ISSUE)
- [First implementation](LINK_TO_COMMIT)
- [Action scheduler refactoring](LINK_TO_PULL_REQUEST)
- [Discussion of action ordering and cancellation](LINK_TO_ISSUE)
- [Automated tests](tests/test_action_scheduler.gd)
- [Reproducible replay evaluation](docs/testing/replay_results.md)
- [Final combat system demonstration](LINK_TO_VIDEO)
