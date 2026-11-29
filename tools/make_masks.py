#!/usr/bin/env python3
import sys
from collections import deque
from pathlib import Path
from PIL import Image

BODY = (255, 243, 227)   # body color as drawn, #FFF3E3
INK = (42, 36, 32)       # outline color, #2A2420
SEED_TOLERANCE = 3       # how close to BODY a pixel must be to start the search
BLEND_DISTANCE = 12      # how far (0-255 units) a pixel may sit from a body blend
MIN_SHADOW = 0.25        # darkest shadow (fraction of body brightness) still counted
MIN_EDGE = 0.35          # how much body an outline-edge pixel needs to count
GROW = 2                 # pixels to extend the mask into the outline's soft edge


def blend_distance(p, a, b):
    """Distance from color p to the blend between colors a and b, and how far along it."""
    ab = [b[i] - a[i] for i in range(3)]
    ap = [p[i] - a[i] for i in range(3)]
    length2 = sum(v * v for v in ab)
    t = max(0.0, min(1.0, sum(ap[i] * ab[i] for i in range(3)) / length2))
    closest = [a[i] + t * ab[i] for i in range(3)]
    return sum((p[i] - closest[i]) ** 2 for i in range(3)) ** 0.5, t


def is_body_like(p):
    d, t = blend_distance(p, (0, 0, 0), BODY)        # body under the shadow layer
    if d <= BLEND_DISTANCE and t >= MIN_SHADOW:
        return True
    d, t = blend_distance(p, INK, BODY)              # body fading into the outline
    if d <= BLEND_DISTANCE and t >= MIN_EDGE:
        return True
    d, _ = blend_distance(p, BODY, (255, 255, 255))  # body under a highlight
    return d <= BLEND_DISTANCE


def make_mask(src: Path, out_dir: Path) -> None:
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()

    mask = [[False] * w for _ in range(h)]
    queue = deque()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0 and max(abs(r - BODY[0]), abs(g - BODY[1]), abs(b - BODY[2])) <= SEED_TOLERANCE:
                mask[y][x] = True
                queue.append((x, y))
    seeds = len(queue)

    while queue:
        x, y = queue.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not mask[ny][nx]:
                r, g, b, a = px[nx, ny]
                if a > 0 and is_body_like((r, g, b)):
                    mask[ny][nx] = True
                    queue.append((nx, ny))

    # Grow a little into the outline so its soft edge blends into the new color.
    # Pure outline pixels are left unchanged by the shader, so this is safe.
    for _ in range(GROW):
        grown = [row[:] for row in mask]
        for y in range(h):
            for x in range(w):
                if mask[y][x]:
                    continue
                if px[x, y][3] == 0:
                    continue
                if any(0 <= x + dx < w and 0 <= y + dy < h and mask[y + dy][x + dx]
                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    grown[y][x] = True
        mask = grown

    out = Image.new("L", (w, h), 0)
    opx = out.load()
    count = 0
    for y in range(h):
        for x in range(w):
            if mask[y][x]:
                opx[x, y] = 255
                count += 1

    out_dir.mkdir(exist_ok=True)
    path = out_dir / (src.stem + "_mask.png")
    out.save(path)
    print(f"{src.name}: {seeds} body-color pixels, mask covers {count} px -> {path}")


def main() -> None:
    files = [Path(p).expanduser() for p in sys.argv[1:]]
    if not files:
        print(__doc__)
        sys.exit(1)
    for f in files:
        if f.suffix.lower() != ".png" or f.stem.endswith("_mask"):
            print(f"skipping {f.name}")
            continue
        make_mask(f, f.parent / "masks")


if __name__ == "__main__":
    main()
