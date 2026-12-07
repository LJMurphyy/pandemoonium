extends RefCounted
## How big the art is drawn, in one place. Change these to resize everything of that kind;
## shadows, highlights, jam overlays and carried items follow.
##
## Station, bell and item art is drawn at 4x (a 192 x 288 artboard, see docs/STYLE_GUIDE.md), so
## 0.25 would make it exactly one 48 px tile wide. STATION enlarges it past its tile, around the
## tile's centre, so a station still stands on the tile it's placed on.

const STATION := 1.3
const COW := 0.32       # player cows (320 x 320 artboards)
const CUSTOMER := 0.27  # customers: a little smaller, so the queue fits the bottom strip

## Where a station's 192 x 288 artboard is drawn, relative to the station (its bottom tile's centre).
const STATION_ART_RECT := Rect2(Vector2(-24, -48) * STATION, Vector2(48, 72) * STATION)

## Carried items were placed for cows at 0.25; this keeps them in the same spot on a bigger cow.
const COW_GROWTH := COW / 0.25
