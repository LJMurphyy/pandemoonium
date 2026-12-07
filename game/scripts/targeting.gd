extends RefCounted
## Picks which station a player's INTERACT press goes to.
##
## Replaces "closest station wins". Ideas adapted from how Celeste helps the player
## (see docs/STATION_FEEL.md):
##   - Facing bonus: prefer the station you're facing / walking toward.
##   - Sticky bonus: keep your current target so it doesn't flicker between neighbours.
##   - Two ranges: a station becomes your target within ENTER_RANGE, but your current
##     target stays until KEEP_RANGE. This is coyote time done with distance instead of a timer.
##   - Preferred stations win outright when in range (e.g. SERVE while holding a drink).
##
## Pure function: it only reads `position` from the nodes it's given, so it works with any
## map and either station system. All positions must be in the same coordinate space.
## Tests: game/tests/test_targeting.gd

## Starting values, measured on World.tscn (#45): the hardest stations to get close to
## (pots, CounterB) are 60 px away at best. Tune these in playtests.
const ENTER_RANGE := 65.0 ## a station can become your target within this distance
const KEEP_RANGE := 80.0 ## your current target stays until you're farther than this
const FACING_BONUS := 15.0 ## max px taken off when facing a station head-on (0 turns it off)
const STICKY_BONUS := 20.0 ## px taken off your current target

## Returns the station the player should target, or null if none is in range.
## pos: player position. facing: player's facing direction (zero vector = no facing bonus).
## stations: candidate nodes. current: last frame's target (or null).
## preferred: stations that beat everything else when in range (closest preferred wins).
static func pick_target(pos: Vector2, facing: Vector2, stations: Array, current, preferred := []):
	var best = null
	var best_score := INF
	var best_preferred = null
	var best_preferred_distance := INF
	for st in stations:
		var offset: Vector2 = st.position - pos
		var distance := offset.length()
		var is_current: bool = st == current
		var reach := KEEP_RANGE if is_current else ENTER_RANGE
		if "reach_extra" in st:
			reach += st.reach_extra
		if distance > reach:
			continue
		if st in preferred:
			if distance < best_preferred_distance:
				best_preferred = st
				best_preferred_distance = distance
			continue
		var score := distance
		if distance > 0.0 and facing != Vector2.ZERO:
			score -= FACING_BONUS * maxf(0.0, facing.normalized().dot(offset / distance))
		if is_current:
			score -= STICKY_BONUS
		if score < best_score:
			best = st
			best_score = score
	return best_preferred if best_preferred != null else best
