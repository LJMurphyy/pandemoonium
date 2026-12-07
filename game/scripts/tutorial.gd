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
	["WELCOME TO THE COHO", "Serve drinks before the shift ends.", "Move with the joystick. INTERACT picks up or places items."],
	["READ THE TICKET", "Match the ingredients before time runs out.", ""],
	["HOT OR ICED", "Hot = steamed milk.", "Iced = milk + ice."],
	["MIX AND SERVE", "Ingredients → mixer → drink → serve tray.", "Hold INTERACT to mix."],
	["WATCH FOR SABOTAGE", "The impostor can jam machines.", "Red machine = sabotaged."],
	["CALL A MEETING", "Use the bell when you need to vote.", "Vote out the impostor."],
	["START YOUR SHIFT", "Serve drinks. Earn stars. Beat the clock.", "Player 1 starts when ready."]
]
# VISUAL_REFRESH_DONE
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
	_panel(Rect2(100,188,760,276), Color("E8D0A8"), 22)
	_panel(Rect2(118,206,724,240), Color("F4E5C8"), 18)
	var font: Font = body_font
	match page:
		0:
			_asset(COW, Vector2(480,318), 195)
		1:
			# TICKET_SLIDE_FIXED: one clear card, with three visual callouts.
			_panel(Rect2(100,188,760,276), Color("2E1B12"), 22)
			_panel(Rect2(344,207,272,240), Color("120A06"), 15)
			_panel(Rect2(340,202,272,240), Color("F6D9A8"), 15)
			_panel(Rect2(350,212,252,32), Color("D9534F"), 9)
			draw_string(TITLE_FONT, Vector2(350,235), "HOT LATTE", HORIZONTAL_ALIGNMENT_CENTER, 252, 22, CREAM)
			_drink(false,476,324,72)
			_item("coffee",414,393,62)
			_item("steamed_milk",538,393,62)
			draw_string(font, Vector2(460,374), "+", HORIZONTAL_ALIGNMENT_CENTER, 32, 30, INK)
			_panel(Rect2(359,418,234,10), Color("B89A82"), 5)
			_panel(Rect2(359,418,175,10), Color("5BBF6A"), 5)
			# Arrows point to the drink, recipe ingredients, and time bar.
			draw_string(TITLE_FONT, Vector2(118,284), "DRINK", HORIZONTAL_ALIGNMENT_CENTER, 185, 24, CREAM)
			draw_line(Vector2(260,295), Vector2(424,295), LATTE, 3, true)
			draw_line(Vector2(424,295), Vector2(413,287), LATTE, 3, true)
			draw_line(Vector2(424,295), Vector2(413,303), LATTE, 3, true)
			draw_string(TITLE_FONT, Vector2(628,346), "INGREDIENTS", HORIZONTAL_ALIGNMENT_CENTER, 214, 22, CREAM)
			draw_line(Vector2(702,360), Vector2(579,360), LATTE, 3, true)
			draw_line(Vector2(579,360), Vector2(590,352), LATTE, 3, true)
			draw_line(Vector2(579,360), Vector2(590,368), LATTE, 3, true)
			draw_string(TITLE_FONT, Vector2(118,410), "PATIENCE", HORIZONTAL_ALIGNMENT_CENTER, 185, 23, CREAM)
			draw_line(Vector2(260,423), Vector2(350,423), LATTE, 3, true)
			draw_line(Vector2(350,423), Vector2(339,415), LATTE, 3, true)
			draw_line(Vector2(350,423), Vector2(339,431), LATTE, 3, true)
		2:
			_item("steamed_milk",315,318,105)
			_drink(false,315,430,96)
			_item("milk",560,318,100)
			_item("ice",690,318,100)
			_drink(true,625,430,96)
			draw_string(font,Vector2(238,224),"HOT",HORIZONTAL_ALIGNMENT_CENTER,140,24,Color("d9534f"))
			draw_string(font,Vector2(390,327),"↓",HORIZONTAL_ALIGNMENT_CENTER,30,34,INK)
			draw_string(font,Vector2(555,224),"ICED",HORIZONTAL_ALIGNMENT_CENTER,140,24,Color("4a90d9"))
			draw_string(font,Vector2(625,327),"↓",HORIZONTAL_ALIGNMENT_CENTER,30,34,INK)
		3:
			_item("coffee",220,355,92)
			_item("steamed_milk",355,355,92)
			_asset(MIXER,Vector2(520,320),150)
			_drink(false,730,365,112)
			draw_string(font,Vector2(424,325),"→",HORIZONTAL_ALIGNMENT_LEFT,-1,38,INK)
			draw_string(font,Vector2(610,325),"→",HORIZONTAL_ALIGNMENT_LEFT,-1,38,INK)
		4:
			_asset(MIXER,Vector2(480,320),165)
			draw_arc(Vector2(480,320),95,0,TAU,64,Color("d9534f"),7,true)
		5:
			_asset(BELL,Vector2(480,320),160)
			draw_string(font, Vector2(375, 414), "BELL  →  VOTE", HORIZONTAL_ALIGNMENT_CENTER, 210, 22, INK)
		6:
			for i in range(3):
				var points := PackedVector2Array()
				var center := Vector2(340 + i*140,320)
				for j in range(10):
					var angle := -PI/2 + j*PI/5
					points.append(center + Vector2(cos(angle),sin(angle))*(52.0 if j%2==0 else 23.0))
				draw_colored_polygon(points,Color("eab34f"))
	_center(str(SLIDES[page][1]), 504, 23)
	if not str(SLIDES[page][2]).is_empty():
		_center(str(SLIDES[page][2]), 538, 18, MUTED)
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
