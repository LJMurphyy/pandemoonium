extends RefCounted
## Turns an SVG string into a texture (cached), for decor drawn from the palette instead of PNGs.
## Rendered at RENDER_SCALE so it stays sharp when drawn at its normal size.

const RENDER_SCALE := 2.0
static var _cache := {}

static func texture(svg: String) -> Texture2D:
	if not _cache.has(svg):
		var img := Image.new()
		img.load_svg_from_string(svg, RENDER_SCALE)
		img.generate_mipmaps()
		_cache[svg] = ImageTexture.create_from_image(img)
	return _cache[svg]

## Draws `svg` (authored at its own width x height) with its top-left at `at`, at 1:1 size.
static func draw(canvas: CanvasItem, svg: String, at: Vector2) -> void:
	var tex := texture(svg)
	canvas.draw_texture_rect(tex, Rect2(at, tex.get_size() / RENDER_SCALE), false)

static func hex(c: Color) -> String:
	return "#" + c.to_html(false)
