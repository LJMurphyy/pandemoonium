# Testing

How PandeMOOnium is tested, how to run every suite, and the results. All automated suites run on every pull request through GitHub Actions ([tests.yml](../.github/workflows/tests.yml)).

## Summary

| Suite | Where | What it checks | Tests |
|---|---|---|---|
| Relay unit tests | [server/test/relay.test.js](../server/test/relay.test.js) | Server logic with fake sockets | 4 |
| Server end-to-end | [server/test/server.test.js](../server/test/server.test.js) | Real WebSocket connections to the real server: rooms, joining, roles, input, reconnecting, rate limits, meetings and voting | 63 |
| Phone page | [server/test/controller.test.js](../server/test/controller.test.js) | Runs the real phone page code ([controller.js](../server/public/controller.js)) in a fake browser against the real server: rejoin tokens, Safari reloads, leaving, private browsing | 6 |
| Customers | [game/tests/test_customers.gd](../game/tests/test_customers.gd) | Customer AI: arrivals, register line, order queue, waiting area, pickup, patience, emotions, order times | 99 |
| Targeting | [game/tests/test_targeting.gd](../game/tests/test_targeting.gd) | Which station a press goes to (distance, facing, keep range) | 22 |
| Input buffer | [game/tests/test_input_buffer.gd](../game/tests/test_input_buffer.gd) | Early presses fire when a station comes in range | 9 |
| Player input | [game/tests/test_player_input.gd](../game/tests/test_player_input.gd) | Quick taps, refusals, mixer undo | 21 |
| Points | [game/tests/test_points.gd](../game/tests/test_points.gd) | Scoring | 23 |
| Sabotage | [game/tests/test_sabotage.gd](../game/tests/test_sabotage.gd) | Jamming stations through the real `Main.tscn` | 34 |
| **Total automated** | | | **281** |
| Load tests (manual) | [server/loadtest/](../server/loadtest/) | Throughput, lost presses, lag, abuse, many rooms at once, live latency | 3 scripts |

## Running the tests

**Server** (Node 20 or newer):
```
cd server
npm install
npm test
```

**Game** (Godot 4.7, from the repo root). On a fresh clone, import once first:
```
godot --headless --path game --import
godot --headless --path game -s res://tests/test_customers.gd
```
Replace the file name to run another suite. Each prints `ok` / `FAIL` per check and exits with 1 if anything failed. The `tests/` folder is left out of the web export.

**Load tests** (manual, not in CI because they take a while and can hit the live server):
```
cd server
npm run load                                             # 3 scenarios against a local copy of the server
TARGET_URL=wss://pandemoonium.onrender.com/ws npm run load  # same, against the live server
npm run latency                                          # live server: cold start, connect time, lag both ways
ROOMS=10 npm run rooms                                   # 10 rooms at once, local copy
ROOMS=10 TARGET=https://pandemoonium.onrender.com npm run rooms  # 10 rooms at once, live server
```

## How the server tests grew

The end-to-end suite started as a review of the first multiplayer prototype (PR #1). Each gap it found became an issue, and each fix added tests that fail on the old code.

| Date | Branch | Pass | Known gaps | Change |
|---|---|---|---|---|
| 2026-11-05 | PR #1 (prototype) | 37 | 3 | Gaps: no private host → phone message, no host grace period, rate limit dropped button presses |
| 2026-11-08 | fix/private-messages (#14) | 42 | 2 | Private messages (+4 tests) |
| 2026-11-08 | fix/input-rate-limit (#15) | 47 | 1 | Button changes never rate limited (+4 tests) |
| 2026-11-08 | fix/host-grace-period (#16) | 55 | 0 | 30 s host reconnect grace period (host tests 2 → 9) |
| 2026-11-09 | fix/localstorage-token (#17) | 55 + 6 | 0 | New phone page suite. Old code fails 3 of 6, new code passes 6 of 6 |
| 2026-11-09 | fix/rejoin-stale-connection (#18) | 56 + 6 | 0 | Rejoining with a token replaces a stale socket (found on a real iPhone). The new test fails on the old code |
| 2026-11-17 | feat/meeting-vote-messages (#25) | 63 + 6 | 0 | Meetings and voting (+7 tests) |
| 2026-12-09 | test/server-suites | 63 + 6 + 4 | 0 | Moved into the repo and CI. Updated for later changes: phones can no longer start meetings directly (only the in-game button can), and the phone page now uses voting ballots and haptics |

## Checking that the tests catch bugs

A passing test only means something if it fails when the code is wrong. These were checked by breaking the code on purpose (or running the test against the old code):

- **Phone page:** the rejoin-token tests fail 3 of 6 on the code before #17.
- **Stale connection:** the token rejoin test fails on the code before #18.
- **Targeting:** turning off the keep-range "stickiness" makes 5 tests fail, including the real-map case where the target flickered between two coffee pots 48 px apart.
- **Sabotage:** removing the pause makes the mixer test fail (a jammed mixer must keep its ingredients).

## Load test results

### Local (MacBook), 2026-12-09, latest `dev`

| Scenario | Sent/s per phone | Forwarded/s | Dropped | Button changes sent → received | Lag p50 / p95 / max (ms) | Server CPU avg / peak |
|---|---|---|---|---|---|---|
| Realistic: 4 phones × 30/s, button every 300 ms | 26 | 26 | 0% | 15 → 15, all phones | 0.5 / 1.2 / 5.8 | 2.1% / 3.4% |
| Worst case: 4 phones × 120/s, button every 150 ms | 103 | 63 | ~39% (joystick only, intended) | 32 → 32, all phones | 0.2 / 0.9 / 97 | 2.9% / 5.3% |
| Abuse: 3 phones × 60/s + 1 phone toggling a button @1000/s | 54 / abuser 895 | 54 / abuser 895 | 0% | normal 23–24 all; abuser 4475 → 4475 | 0.3 / 0.6 / 14 | 5.7% / 9.1% |

The worst-case drops are the joystick throttle working as designed: joystick updates closer than 12 ms are skipped, button changes never are.

### Live Render server (free tier), 2026-11-09

Run from a laptop on school Wi-Fi, so each lag is a full round trip (laptop → Render in Oregon → laptop).

| Scenario | Sent/s per phone | Forwarded/s | Dropped | Button changes sent → received | Lag p50 / p95 / max (ms) |
|---|---|---|---|---|---|
| Realistic | 27 | 27 | ~1% (joystick only) | 15 → 15, all phones | 37 / 43 / 96 |
| Worst case | 111 | 62 | ~44% (joystick only, intended) | 32 → 32, all phones | 35 / 40 / 52 |
| Abuse | 56 / abuser 937 | 54 / abuser 937 | normal 4–6% (joystick only) | normal 23 → 23; abuser 4685 → 4685 | 32 / 40 / 96 |

### Live Render server, 2026-12-09

**Latency probe** (`npm run latency`, 15 s, a press every 100 ms):
- First page load 17.4 s (the server was asleep), then 80–115 ms
- Phone → game: typical 55 ms, 95% under 72 ms, slowest 89 ms, 0 spikes over 150 ms
- Game → phone (private message): typical 49 ms, 95% under 63 ms
- **148 presses sent, 148 arrived**

**10 rooms at once** (`ROOMS=10 TARGET=https://pandemoonium.onrender.com npm run rooms`, 50 connections, 15 s):
- All 10 rooms created, filled and started in 3.6 s
- ~6000 messages (~400/s); **1920 button presses sent, 1920 arrived at the right game**
- **0 leaks between rooms** (every game only heard its own players)
- Press → game: typical 65 ms, 95% under 130 ms, slowest 232 ms

### What the results showed

- **No button press was lost** in any run, locally or live.
- **Cold starts, not load, explain the slow first connection.** The free tier sleeps when idle and takes up to a minute to wake. The game tells the host this while it connects.
- **An abusive phone doesn't hurt the others locally** (0% drops, same lag). Live, it raises the others' joystick drops from ~1% to ~5%, but still loses no button presses.
- **Known limit:** toggling a button on every message gets past the joystick throttle (~900 messages/s from one phone). A hard per-phone cap would fix it. It hasn't been needed in play.
- **The probe itself had a counting bug.** The first live run on 12-09 reported 9 to 14 "missing" presses. The probe assumed exactly 10 presses per second, and it only counted a reply that matched the latest press, so a press slower than 100 ms was skipped. After counting real sends and every reply, the result was 148 of 148.

## Manual testing

- **Real phones:** iPhone Safari on school Wi-Fi and cellular, against the live server. The stale-socket bug (#18) was only visible on a real iPhone, because Safari drops sockets without closing them when the tab is in the background.
- **Solo test mode:** F9 in the lobby (debug builds) starts a round with one keyboard player whose keys go through the same input path as a phone. Used to playtest station feel, sabotage and the customer AI without phones.
- **Teammates' PRs** (#21, #32, #33, #34, #37, #55, #56, #57) were merged into a scratch copy and run against all suites before merging.
