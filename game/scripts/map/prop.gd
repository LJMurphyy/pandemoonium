@tool
extends Node2D
## Something that stands on the map but isn't used: the register, the cup stack, a plant pot...
## Place Prop.tscn (scenes/map/) under World/Props, pick the Texture and set Height; the
## shadow and draw order follow on their own. Put the node on the tile it stands on.

const GroundShadow = preload("res://scripts/map/ground_shadow.gd")

@export var texture: Texture2D:
	set(value):
		texture = value
		_used = Rect2()
		queue_redraw()
## On-screen height of the visible part of the texture, in px (width keeps the aspect ratio).
@export var height := 48.0:
	set(value):
		height = value
		queue_redraw()
## Where the bottom of the visible art sits, relative to this node (0 = the tile's centre,
## about where the top of a counter is).
@export var base_y := 0.0:
	set(value):
		base_y = value
		queue_redraw()
@export var flip_h := false:
	set(value):
		flip_h = value
		queue_redraw()
@export var shadow := true:
	set(value):
		shadow = value
		queue_redraw()
## Footprint in px. Counter tiles under it can't hold items (see world.gd get_counter_spots()).
@export var size := Vector2(48, 48)
@export var blocks_counter := true

var _used := Rect2() # visible pixels of the texture

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

## The visible art, in this node's coordinates.
func bounds() -> Rect2:
	if texture == null:
		return Rect2()
	if _used.size == Vector2.ZERO:
		var img := texture.get_image()
		_used = Rect2(img.get_used_rect()) if img != null else Rect2(Vector2.ZERO, texture.get_size())
	var k := height / _used.size.y
	var w := _used.size.x * k
	return Rect2(-w / 2.0, base_y - height, w, height)

func _draw() -> void:
	if texture == null:
		return
	var r := bounds()
	if shadow:
		GroundShadow.draw_under(self, r)
	var src := _used
	if flip_h:
		r = Rect2(r.end.x, r.position.y, -r.size.x, r.size.y)
	draw_texture_rect_region(texture, r, src)
