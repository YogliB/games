extends Control

const INK := Color("151625")
const PAPER := Color("fff0d4")
const GOLD := Color("ffd059")
const CORAL := Color("ef8569")
const WHITE := Color("fff9e9")
const TOUCH_ACTIONS := ["<", ">", "BRAKE", "DRIFT", "GAS"]
const BUTTON_GAP := 6.0
const TOUCH_MARGIN := 10.0
const TOUCH_HEIGHT := 58.0
var race
var active := false
var touch := false
var held: Array = []
var idle_button := _touch_style(false)
var held_button := _touch_style(true)
var bold := SystemFont.new()
var display := SystemFont.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bold.font_names = PackedStringArray(["DejaVu Sans", "Arial"])
	bold.font_weight = 800
	display.font_names = PackedStringArray(["DejaVu Sans", "Arial"])
	display.font_weight = 950
	display.font_italic = true

func _letter(text: String, at: Vector2, font_size: int, color: Color, large := false) -> void:
	var font := display if large else bold
	if not font.has_char(65):
		draw_string(ThemeDB.fallback_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		return
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _plate(at: Vector2, w: float, h: float, fill: Color, edge: Color) -> void:
	var p := PackedVector2Array([at+Vector2(16,0),at+Vector2(w,0),at+Vector2(w-16,h),at+Vector2(0,h)])
	var shadow := PackedVector2Array()
	for v in p:
		shadow.append(v+Vector2(4,5))
	draw_colored_polygon(shadow,Color("141421aa"))
	draw_colored_polygon(p, fill)
	p.append(p[0])
	draw_polyline(p,edge,2.3,true)

func _draw() -> void:
	if race == null:
		return
	var viewport := get_viewport_rect().size
	var show_title: bool = not active or race.player.place > 0
	if not touch or not show_title:
		_draw_status(viewport)
	if show_title:
		_title(viewport)
	if touch:
		_draw_touch_controls()

func _draw_status(viewport: Vector2) -> void:
	var narrow := viewport.x < 880
	var top := 27.0 if not narrow else 16.0
	var edge := 32.0 if not narrow else 14.0
	var w := viewport.x
	var h := viewport.y
	_plate(Vector2(edge,top),123,56,INK,PAPER)
	_letter("%d" % race.position(),Vector2(edge+22,top+44),43,GOLD,true)
	_letter("/6",Vector2(edge+57,top+42),27,PAPER,true)
	_plate(Vector2(w-edge-154,top),154,56,INK,PAPER)
	_letter("LAP",Vector2(w-edge-129,top+35),20,PAPER,true)
	_letter("%d/3" % race.lap(),Vector2(w-edge-79,top+39),30,GOLD,true)
	var footer := TOUCH_HEIGHT + TOUCH_MARGIN + 14.0 if touch else 29.0
	var bottom := h-footer
	_speedometer(w-edge, bottom, touch and w < 500.0)
	if active and race.player.place == 0:
		var shout := ""
		if race.player.wall > 0:
			shout = "SCRAPE!"
		elif race.player.boost > 0:
			shout = "BOOST!"
		elif race.player.drifting:
			shout = "DRIFT %d%%" % roundi(race.player.charge*100)
		if not shout.is_empty():
			var compact := touch and w < 500.0
			_plate(Vector2(edge,bottom-56),151 if compact else 171,50,GOLD,INK)
			_letter(shout,Vector2(edge+16,bottom-23),20 if compact else 24,INK,true)
		elif not narrow and not touch:
			_letter("ARROWS / WASD   ·   SPACE DRIFT   ·   R RETRY",Vector2(edge,bottom-9),13,PAPER)

func _draw_touch_controls() -> void:
	for name in TOUCH_ACTIONS:
		var region := touch_rect(name)
		var down := held.has(name)
		draw_style_box(held_button if down else idle_button, region)
		var font_size := 21 if name in ["<", ">"] else 14
		var font := bold if bold.has_char(65) else ThemeDB.fallback_font
		var width := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var label := region.get_center() - Vector2(width * .5, -font_size * .32)
		_letter(name, label, font_size, INK if down else PAPER)

func _speedometer(right: float, bottom: float, compact: bool) -> void:
	var width := 130.0 if compact else 210.0
	var x := right - width
	var inset := 12.0 if compact else 20.0
	var bar_length := width - 2.0 * inset - 7.0
	_plate(Vector2(x,bottom-81),width,76,INK,PAPER)
	_letter("%03d" % roundi(race.player.speed*3.6),Vector2(x+inset+6,bottom-34),32 if compact else 44,WHITE,true)
	_letter("KM/H",Vector2(right-(47.0 if compact else 78.0),bottom-36),10 if compact else 14,PAPER,true)
	var power := clampf(race.player.speed/32.0,0,1)
	draw_rect(Rect2(x+inset,bottom-22,bar_length,8),Color("494254"))
	draw_rect(Rect2(x+inset,bottom-22,bar_length*power,8),GOLD)
	for i in [1,2,3]:
		var notch := x + inset + bar_length * float(i) / 4.0
		draw_line(Vector2(notch,bottom-22),Vector2(notch-2,bottom-14),INK,2)

func _touch_style(down: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = GOLD if down else INK
	style.border_color = PAPER
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	return style

func touch_rect(name: String) -> Rect2:
	var screen := get_viewport_rect().size
	var max_width := (screen.x - 2.0 * TOUCH_MARGIN - 5.0 * BUTTON_GAP) / 5.0
	var button_width := clampf(max_width, 1.0, 86.0)
	var index := TOUCH_ACTIONS.find(name)
	var step := button_width + BUTTON_GAP
	var x := TOUCH_MARGIN + index * step if index < 2 else screen.x - TOUCH_MARGIN - button_width - (4 - index) * step
	return Rect2(x,screen.y-TOUCH_MARGIN-TOUCH_HEIGHT,button_width,TOUCH_HEIGHT)

func _title(viewport: Vector2) -> void:
	var narrow := viewport.x < 790
	var width := minf(viewport.x-36,460.0)
	var compact := touch and viewport.x < 500.0
	var x := 35.0 if not narrow else (viewport.x-width)*.50
	var y := viewport.y*.42
	if touch:
		var available_height := viewport.y - TOUCH_HEIGHT - TOUCH_MARGIN - 12.0
		y = clampf((available_height - 186.0) * .5, 8.0, maxf(8.0, available_height - 186.0))
	var point := Vector2(x,y)
	_plate(point,width,186,PAPER,INK)
	var completed: bool = race.player.place > 0
	var accent := Color("984e66")
	if compact:
		_letter("THERE COMES A TIME",point+Vector2(27,27),13,accent)
		_letter("CLIFFSIDE CIRCUIT",point+Vector2(27,45),13,accent)
	else:
		_letter("THERE COMES A TIME   /   CLIFFSIDE CIRCUIT",point+Vector2(27,33),13,accent)
	var title := "MARKET DRIFT"
	var detail := "Three laps. Five rivals. Hold drift, then release to boost."
	if completed:
		title = "MARKET CHAMP!" if race.player.place == 1 else "FINISH  %d / 6" % race.player.place
		detail = "%.2f SEC    /    %d DRIFT BOOSTS" % [race.elapsed,race.boosts]
	_letter(title,point+Vector2(21,91),30 if compact else (40 if narrow else 48),INK,true)
	if compact and not completed:
		_letter("Three laps. Five rivals.",point+Vector2(24,115),13,INK)
		_letter("Hold drift, then release to boost.",point+Vector2(24,135),13,INK)
	else:
		_letter(detail,point+Vector2(24,121),13,INK)
	_letter("TAP GAS TO RACE" if touch else "ENTER  /  GAS TO RACE",point+Vector2(24,165 if compact else 156),17,accent,true)
