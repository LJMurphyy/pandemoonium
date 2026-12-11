# Phone controller: decisions

This branch started as PR #21, an isolated trial of a second phone controller (`/controller-v2.html`) that ran alongside the existing one. After testing it next to the restyled main controller, we folded the parts we wanted into the main controller (`server/public/index.html`, `style.css`, `controller.js`) and removed the v2 page.

The original v2 work is still in history at commit `f14824a`. To look at or restore a file: `git show f14824a:server/public/controller-v2.js` or `git checkout f14824a -- <path>`.

## One controller, not two

- **Kept the main controller's logic, dropped v2's.** The main controller already had the reconnect fixes (rejoin token in `localStorage`, replacing stale sockets, host grace period) and the lobby design from PR #32. Keeping two pages meant two places to fix every bug and two looks for players to compare.
- **Dropped with v2:** the connection-status dot, keyboard controls (WASD/Space/Q), vibration and the left-handed swap. Any of these can be brought back into `controller.js` if we miss them.

## Look

- Matches the "PandeMOOnium Lobby" design used for the laptop lobby: same palette, fonts (served by the relay from `server/public/fonts/`), cow sprites and chunky buttons.
- **All four P1–P4 roster chips are the same size.** Your own chip's highlight ring is drawn inside the chip (inset shadow), not as an outline around it, which made it look bigger.
- **No shadow under the room-code box.** It looked odd next to the focus outline.

## Upright lobby, sideways round

- **Everything before the round stays upright** (join, errors, lobby, host reconnecting). These screens are about reading and tapping one big button.
- **The round is played sideways**, because it needs two thumbs at once: movement on the left, actions on the right.
- **Phones can't be forced to rotate** from a web page (iOS doesn't allow it). If a player holds the phone upright mid-round, a "Turn your phone sideways" screen appears. **"Play upright instead"** dismisses it for players with rotation lock on, and the controls stack vertically.

## Controls

Based on common mobile game guidelines: size buttons by how often they're used, make touch areas bigger than the visible button (at least 48×48), and leave gaps between buttons that shouldn't be pressed together.

- **Floating joystick on the left half.** Put a thumb down anywhere on the left half and the joystick appears under it, so players don't have to find a fixed stick without looking. Dragging past the edge keeps the knob at full tilt. **The stick does not follow the thumb**: we tried that and it felt wrong. Letting go returns it to a faint resting spot, which doubles as the "move here" cue.
- **Interact and Sabotage are the same size**, as circles side by side. Sabotage is on the left and a little higher, Interact on the right and a little lower.
- **Half a button's width of dead space separates them**, so a hurried Interact can't trigger a Sabotage and give the impostor away.
- **Tap areas fill their whole column**, much bigger than the circles. Interact's column is wider because it's used most. Baristas have no Sabotage, so the whole right half is Interact.
- **Leave is a small 48×48 icon in the top-left corner**, away from both thumbs, and asks "Leave the round?" first.

## No zooming

- Double-tapping text or empty space zoomed the page. **iOS Safari ignores `user-scalable=no`**, and `touch-action: manipulation` only applies to the element it's set on, so it was only blocking zoom on the page root.
- **Fix:** `touch-action: manipulation` on every element (`*`), plus a small script that cancels a quick second tap and pinch gestures on older iOS. The room-code input still works normally. Long-press text selection is also turned off.

## No text hints during the round; Sabotage shows its own cooldown

- **Round messages (`game_event`) are hidden on phones during play.** Players should be watching the big screen, not reading their phone. They still show in the lobby, and "Connection lost. Reconnecting…" still shows.
- **The Sabotage button shows its cooldown.** It fades and a dark clock-style sweep empties over the 18 seconds, and it ignores taps until it's ready.
- **The game sends the cooldown privately** to the impostor's phone with the existing `to_player` relay (`{type: 'sabotage_cooldown', seconds, total}` from `_send_cooldown()` in `game/scripts/main.gd`), so the server needed no change.
- **The game no longer announces "Sabotage recharging" or "get near a station to sabotage" to everyone.** Those public messages revealed who the impostor was. "A station was sabotaged!" is still public.

## Known follow-ups

- **Phones don't show the round result** ("BARISTAS WIN" / "IMPOSTOR WINS"), because it's sent as a round message, which is now hidden during play. It needs its own message type (for example `round_over`) that the controller always shows.
- The laptop lobby doesn't show the design's QR code yet.
