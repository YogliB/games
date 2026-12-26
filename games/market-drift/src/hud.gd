extends Control

const INK := Color("151625")
const PAPER := Color("fff0d4")
const GOLD := Color("ffd059")
const CORAL := Color("ef8569")
const WHITE := Color("fff9e9")
var race
var active := false
var touch := false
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
	var footer := 84.0 if touch else 29.0
	var bottom := h-footer
	_plate(Vector2(w-edge-210,bottom-81),210,76,INK,PAPER)
	_letter("%03d" % roundi(race.player.speed*3.6),Vector2(w-edge-176,bottom-34),44,WHITE,true)
	_letter("KM/H",Vector2(w-edge-78,bottom-36),14,PAPER,true)
	var power := clampf(race.player.speed/32.0,0,1)
	draw_rect(Rect2(w-edge-195,bottom-22,163,8),Color("494254"))
	draw_rect(Rect2(w-edge-195,bottom-22,163*power,8),GOLD)
	for i in [1,2,3]:
		draw_line(Vector2(w-edge-195+i*40,bottom-22),Vector2(w-edge-197+i*40,bottom-14),INK,2)
	if active and race.player.place == 0:
		var shout := ""
		if race.player.wall > 0:
			shout = "SCRAPE!"
		elif race.player.boost > 0:
			shout = "BOOST!"
		elif race.player.drifting:
			shout = "DRIFT %d%%" % roundi(race.player.charge*100)
		if not shout.is_empty():
			_plate(Vector2(edge,bottom-56),171,50,GOLD,INK)
			_letter(shout,Vector2(edge+19,bottom-23),24,INK,true)
		elif not narrow and not touch:
			_letter("ARROWS / WASD   ·   SPACE DRIFT   ·   R RETRY",Vector2(edge,bottom-9),13,PAPER)
	if not active or race.player.place > 0:
		_title(viewport)
	if touch:
		for name in ["<", ">", "BRAKE", "DRIFT", "GAS"]:
			var region := touch_rect(name)
			_plate(region.position,region.size.x,region.size.y,INK,PAPER)
			_letter(name,region.position+Vector2(19,29),16,PAPER)

func touch_rect(name: String) -> Rect2:
	var screen := get_viewport_rect().size
	var y := screen.y-60
	var widths := {"<": 48.0, ">":48.0, "BRAKE":76.0,"DRIFT":76.0,"GAS":64.0}
	var positions := {"<": 8.0, ">":59.0,"BRAKE":screen.x-237,"DRIFT":screen.x-154,"GAS":screen.x-72}
	return Rect2(positions[name],y,widths[name],46.0)

func _title(viewport: Vector2) -> void:
	var narrow := viewport.x < 790
	var width := minf(viewport.x-36,460.0)
	var x := 35.0 if not narrow else (viewport.x-width)*.50
	var y := viewport.y*.42
	var point := Vector2(x,y)
	_plate(point,width,186,PAPER,INK)
	var completed: bool = race.player.place > 0
	_letter("THERE COMES A TIME   /   CLIFFSIDE CIRCUIT",point+Vector2(27,33),13,Color("984e66"))
	var title := "MARKET DRIFT"
	var detail := "Three laps. Five rivals. Hold drift, then release to boost."
	if completed:
		title = "MARKET CHAMP!" if race.player.place == 1 else "FINISH  %d / 6" % race.player.place
		detail = "%.2f SEC    /    %d DRIFT BOOSTS" % [race.elapsed,race.boosts]
	_letter(title,point+Vector2(21,91),40 if narrow else 48,INK,true)
	_letter(detail,point+Vector2(24,121),13,INK)
	_letter("TAP GAS TO RACE" if touch else "ENTER  /  GAS TO RACE",point+Vector2(20,156),17,Color("984e66"),true)
