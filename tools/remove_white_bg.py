#!/usr/bin/env python3
import sys
from collections import deque
from pathlib import Path
from PIL import Image

WHITE_MIN = 245          # a pixel counts as background if every channel is at least this
INK = (42, 36, 32)       # outline color, #2a2420
EDGE_BAND = 2            # how many pixels next to the background get edge cleanup
SPECK_MAX = 30           # separate blobs smaller than this many pixels are deleted as stray marks
SLIVER_SPREAD = 12       # how grey (uncolored) a pixel must be to count as a background sliver
SLIVER_MIN = 110         # slivers lighter than this get cleared; darker pixels are outline


def luminance(r, g, b):
    return 0.299 * r + 0.587 * g + 0.114 * b


def process(src: Path, out_dir: Path, holes: bool = False) -> None:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()

    # 1. Flood-fill near-white pixels starting from the image border.
    bg = [[False] * w for _ in range(h)]
    queue = deque()
    def is_white(x, y):
        r, g, b, _ = px[x, y]
        return r >= WHITE_MIN and g >= WHITE_MIN and b >= WHITE_MIN
    for x in range(w):
        for y in (0, h - 1):
            if is_white(x, y) and not bg[y][x]:
                bg[y][x] = True
                queue.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if is_white(x, y) and not bg[y][x]:
                bg[y][x] = True
                queue.append((x, y))
    if holes:
        # --holes: white areas fully enclosed by the drawing are background too
        # (e.g. the gap between a machine's arm, column and base). Don't use this
        # on sprites with white parts, like the cow's apron.
        for y in range(h):
            for x in range(w):
                if is_white(x, y) and not bg[y][x]:
                    bg[y][x] = True
                    queue.append((x, y))
    while queue:
        x, y = queue.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and is_white(nx, ny):
                bg[ny][nx] = True
                queue.append((nx, ny))

    # 1b. Keep spreading from the background through light grey pixels. These are
    #     thin slivers of background squeezed between two outlines (e.g. between a
    #     hoof and the apron). Warm colors like the body cream are never entered.
    soft = [[False] * w for _ in range(h)]
    def is_sliver(x, y):
        r, g, b, _ = px[x, y]
        return max(r, g, b) - min(r, g, b) <= SLIVER_SPREAD and luminance(r, g, b) >= SLIVER_MIN
    queue = deque((x, y) for y in range(h) for x in range(w) if bg[y][x])
    while queue:
        x, y = queue.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and not soft[ny][nx] and is_sliver(nx, ny):
                soft[ny][nx] = True
                queue.append((nx, ny))

    # 2. Treat tiny isolated specks (stray taps in the drawing) as background too.
    seen = [[False] * w for _ in range(h)]
    specks = 0
    for sy in range(h):
        for sx in range(w):
            if bg[sy][sx] or soft[sy][sx] or seen[sy][sx]:
                continue
            blob, stack = [], [(sx, sy)]
            seen[sy][sx] = True
            while stack:
                x, y = stack.pop()
                blob.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and not soft[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            if len(blob) < SPECK_MAX:
                specks += 1
                for x, y in blob:
                    bg[y][x] = True

    # 3. Find the band of pixels just inside the background (the outline's soft edge).
    near = [[False] * w for _ in range(h)]
    frontier = [(x, y) for y in range(h) for x in range(w) if bg[y][x]]
    for _ in range(EDGE_BAND):
        nxt = []
        for x, y in frontier:
            for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if 0 <= nx < w and 0 <= ny < h and not bg[ny][nx] and not near[ny][nx]:
                    near[ny][nx] = True
                    nxt.append((nx, ny))
        frontier = nxt

    # 4. Clear the background and un-blend the edge pixels from white.
    ink_l = luminance(*INK)
    removed = softened = 0
    for y in range(h):
        for x in range(w):
            if bg[y][x]:
                px[x, y] = (0, 0, 0, 0)
                removed += 1
            elif near[y][x] or soft[y][x]:
                r, g, b, a = px[x, y]
                alpha = (255 - luminance(r, g, b)) / (255 - ink_l)
                if alpha < 0.12:          # almost-white leftovers: drop them completely
                    px[x, y] = (0, 0, 0, 0)
                    removed += 1
                elif alpha < 0.97:
                    px[x, y] = (*INK, round(alpha * a))
                    softened += 1

    out_dir.mkdir(exist_ok=True)
    out = out_dir / src.name
    im.save(out)
    print(f"{src.name}: cleared {removed} px, removed {specks} specks, softened {softened} edge px -> {out}")


def main() -> None:
    args = sys.argv[1:]
    holes = "--holes" in args
    files = [Path(p).expanduser() for p in args if p != "--holes"]
    if not files:
        print(__doc__)
        sys.exit(1)
    for f in files:
        if f.suffix.lower() != ".png":
            print(f"skipping {f.name}: not a PNG")
            continue
        process(f, f.parent / "transparent", holes)


if __name__ == "__main__":
    main()