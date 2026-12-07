extends Control
## Shared tutorial screen. The host accepts slide navigation only from P1.
const ITEMS = preload("res://scripts/item.gd")
const MIXER = preload("res://assets/sprites/stations/mixer.png")
const BELL = preload("res://assets/sprites/stations/emergency_button.png")
const COW = preload("res://assets/sprites/player/default/cow_idle.png")
const CREAM := Color("fff6e8")
const INK := Color("24150E")
const PANEL := Color("3A2418")
const LINE := Color("5A3A28")
const LATTE := Color("F6D9A8")
const MUTED := Color("B89A82")
const TITLE_FONT = preload("res://assets/fonts/LilitaOne-Regular.ttf")
const BODY_FONT = preload("res://assets/fonts/Fredoka.ttf")
var body_font: FontVariation
const SLIDES := [
	["WELCOME TO THE COHO", "Work together to serve drinks before the shift ends.", "Move with your phone joystick. Tap INTERACT to pick up or place an item."],
	["READ THE ORDER TICKETS", "Match the drink and its HOT or ICED label.", "The ingredient icons tell you exactly what to collect. Watch the patience bar!"],
	["HOT OR ICED?", "For hot drinks, hold INTERACT at the steamer with milk.", "For iced drinks, use plain milk and ice instead. Follow your ticket."],
	["MIX AND SERVE", "Add the listed ingredients to a mixer, then hold INTERACT to mix.", "Pick up the finished drink and place it at the serving counter. Customers collect it."],
	["WATCH FOR THE IMPOSTOR", "One player can secretly sabotage machines. A jammed machine turns red.", "Baristas: watch for suspicious behavior while earning points by serving drinks."],
	["CALL AN EMERGENCY MEETING", "Walk up to the red bell and tap INTERACT when it is available.", "Discuss and vote on your phones. A majority can vote someone out. Calls are limited."],
	["READY TO PLAY?", "Serve drinks, earn points and stars, and watch the three-minute clock.", "Baristas win if the impostor is voted out. Otherwise the impostor wins."]
]
var page := 0
var recipes: Array = []
var keyboard := false
var owner_present := true
var images: Dictionary = {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	body_font = FontVariation.new()
	body_font.base_font = BODY_FONT
	body_font.variation_opentype = {"wght": 600}
	hide()

func _panel(rect: Rect2, color: Color, radius: int = 20) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)

func _center(text: String, y: float, font_size: int, color: Color = CREAM) -> void:
	var font: Font = TITLE_FONT if font_size >= 30 else body_font
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, 960, font_size, color)

func _asset(tex: Texture2D, at: Vector2, box: float) -> void:
	if not images.has(tex):
		images[tex] = Rect2(tex.get_image().get_used_rect())
	var src: Rect2 = images[tex]
	if src.size.x <= 0 or src.size.y <= 0:
		return
	var dest := src.size * (box / maxf(src.size.x, src.size.y))
	draw_texture_rect_region(tex, Rect2(at - dest / 2.0, dest), src)

func _item(id: String, x: float, y: float, box: float = 92.0) -> void:
	ITEMS.from_id(id).draw_at(self, Vector2(x,y), box)

func _drink(cold: bool, x: float, y: float, box: float = 92.0) -> void:
	if not recipes.is_empty():
		ITEMS.drink(recipes[0], cold).draw_at(self, Vector2(x,y), box)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(960,720)), INK)
	_panel(Rect2(34,34,892,652), LINE, 30)
	_panel(Rect2(38,38,884,644), PANEL, 28)
	_center("PANDEMOONIUM  /  HOW TO PLAY", 92, 18, LATTE)
	draw_string(body_font, Vector2(790,92), "%d / %d" % [page+1, SLIDES.size()], HORIZONTAL_ALIGNMENT_CENTER, 90, 17, MUTED)
	_center(str(SLIDES[page][0]), 155, 35)
	_panel(Rect2(100,188,760,276), Color("FFF6E8"))
	var font: Font = body_font
	match page:
		0:
			_asset(COW, Vector2(480,310), 150)
		1:
			_panel(Rect2(342,205,276,243), Color.WHITE, 12)
			draw_string(font, Vector2(342,237), "HOT LATTE", HORIZONTAL_ALIGNMENT_CENTER,276,23,INK)
			_drink(false,480,323,75)
			_item("coffee",420,400,58)
			_item("steamed_milk",540,400,58)
			draw_string(font,Vector2(467,380),"+",HORIZONTAL_ALIGNMENT_LEFT,-1,28,INK)
			_panel(Rect2(360,423,240,9), Color("5bbf6a"),4)
		2:
			_item("steamed_milk",340,330)
			_drink(false,340,430,82)
			_item("milk",570,330)
			_item("ice",680,330)
			_drink(true,625,430,82)
			draw_string(font,Vector2(270,224),"HOT",HORIZONTAL_ALIGNMENT_CENTER,140,22,Color("d9534f"))
			draw_string(font,Vector2(555,224),"ICED",HORIZONTAL_ALIGNMENT_CENTER,140,22,Color("4a90d9"))
		3:
			_item("coffee",235,355)
			_item("steamed_milk",365,355)
			_asset(MIXER,Vector2(520,320),140)
			_drink(false,725,365,100)
			draw_string(font,Vector2(425,325),">",HORIZONTAL_ALIGNMENT_LEFT,-1,35,INK)
			draw_string(font,Vector2(610,325),">",HORIZONTAL_ALIGNMENT_LEFT,-1,35,INK)
		4:
			_asset(MIXER,Vector2(480,320),155)
			draw_arc(Vector2(480,320),95,0,TAU,64,Color("d9534f"),7,true)
		5:
			_asset(BELL,Vector2(480,320),150)
		6:
			for i in range(3):
				var points := PackedVector2Array()
				var center := Vector2(340 + i*140,320)
				for j in range(10):
					var angle := -PI/2 + j*PI/5
					points.append(center + Vector2(cos(angle),sin(angle))*(52.0 if j%2==0 else 23.0))
				draw_colored_polygon(points,Color("eab34f"))
	_center(str(SLIDES[page][1]), 510, 21)
	_center(str(SLIDES[page][2]), 548, 18, MUTED)
	for i in range(SLIDES.size()):
		draw_circle(Vector2(480+(i-3)*24,580),6,LATTE if i==page else LINE)
	_panel(Rect2(200,617,560,52), Color("C9A57A"), 16)
	_panel(Rect2(200,610,560,52), CREAM, 16)
	var button_name := "SPACE" if keyboard else "INTERACT"
	var action := "START SHIFT" if page == SLIDES.size() - 1 else "CONTINUE"
	var prompt := "PRESS %s TO %s" % [button_name, action]
	if not keyboard:
		prompt = "PLAYER 1: " + prompt
	if not owner_present:
		prompt = "WAITING FOR PLAYER 1 TO RECONNECT"
	_center(prompt, 642, 20, INK)
