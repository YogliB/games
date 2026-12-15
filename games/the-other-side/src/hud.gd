extends Control

const Battle = preload("res://src/battle.gd")

const INK := Color(0.055, 0.09, 0.18)
const PAPER := Color(0.91, 0.86, 0.71)
const PANEL := Color(0.91, 0.86, 0.71, 0.92)
const AMBER := Color(0.86, 0.53, 0.18)
const TEAL := Color(0.12, 0.48, 0.45)
const RED := Color(0.72, 0.18, 0.22)
const CARD_SIZE := Vector2(188, 68)
const CARD_Y := 642.0

var battle: Battle
var selected := -1
var agent_enabled := false
var font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	font = ThemeDB.fallback_font

func _process(_delta: float) -> void:
	queue_redraw()

func card_rect(index: int) -> Rect2:
	return Rect2(Vector2(22 + index * 200, CARD_Y), CARD_SIZE)

func card_at(point: Vector2) -> int:
	for i in 3:
		if card_rect(i).has_point(point):
			return i
	return -1

func restart_rect() -> Rect2:
	return Rect2(Vector2(540, 452), Vector2(200, 44))

func plan_rect() -> Rect2:
	return Rect2(555, 12, 202, 72)

func _draw() -> void:
	if battle == null:
		return
	_draw_objective()
	_draw_plan_button()
	_draw_clock()
	_draw_cards()
	_draw_hint()
	_draw_warning_text()
	if battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST:
		_draw_result()

func _text(text: String, pos: Vector2, size: int, color: Color = INK, width: float = -1.0) -> void:
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, color)

func _panel(rect: Rect2, fill: Color = PANEL) -> void:
	draw_rect(rect.grow(3), Color(0.04, 0.07, 0.13, 0.35))
	draw_rect(rect, fill)
	draw_rect(rect, INK, false, 2.0)

func _bar(rect: Rect2, value: float, color: Color) -> void:
	draw_rect(rect, INK)
	draw_rect(Rect2(rect.position + Vector2(2, 2), Vector2((rect.size.x - 4) * clampf(value, 0.0, 1.0), rect.size.y - 4)), color)

func _draw_objective() -> void:
	_panel(Rect2(18, 12, 520, 82))
	var title := "ORDER A SQUAD"
	var detail := "Capture the amber waystation on the high terrace"
	var progress := 0.0
	var color := AMBER
	if battle.phase == Battle.Phase.ASSAULT:
		title = "CAPTURE THE STATION  %ds / %ds" % [int(battle.capture), int(Battle.CAPTURE)]
		detail = "Occupy the station or a cardinal neighbor, uncontested"
		progress = battle.capture / Battle.CAPTURE
	elif battle.phase == Battle.Phase.HOLD:
		var status := battle._foothold_status()
		title = "HOLD THE STATION  %ds / %ds" % [int(battle.held), int(Battle.HOLD_TIME)]
		if status.friendly and status.hostile:
			detail = "Contested: clear the wardens from the station foothold"
		elif not status.friendly:
			detail = "No squad on the foothold: return to the station"
		else:
			detail = "Occupied uncontested: keep the station foothold clear"
		progress = battle.held / Battle.HOLD_TIME
		color = TEAL
	elif battle.phase == Battle.Phase.WON:
		title = "FOOTHOLD SECURED"
		detail = "The other side is ours"
		progress = 1.0
		color = TEAL
	elif battle.phase == Battle.Phase.LOST:
		title = "OPERATION FAILED"
		detail = "The station remains in warden hands"
		color = RED
	_text(title, Vector2(36, 39), 21)
	_text(detail, Vector2(36, 63), 14, Color(0.18, 0.22, 0.30), 480)
	_bar(Rect2(36, 73, 470, 10), progress, color)

func _draw_plan_button() -> void:
	if agent_enabled or battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST:
		return
	var rect := plan_rect()
	_panel(rect, Color(0.86, 0.53, 0.18, 0.94) if battle.planning else PANEL)
	var title := "SPACE / X"
	var detail := "Pause"
	if battle.planning:
		title = "PAUSED"
		detail = "SPACE / X   Resume"
	_text(title, rect.position + Vector2(18, 29), 17, INK)
	_text(detail, rect.position + Vector2(18, 53), 13, INK)

func _draw_clock() -> void:
	_panel(Rect2(947, 12, 315, 82))
	var remaining := maxf(0.0, Battle.DEADLINE - battle.elapsed)
	_text("DEADLINE %d:%02d" % [int(remaining) / 60, int(remaining) % 60], Vector2(965, 37), 18)
	if battle.crossing_open:
		var reserve_in := ceili(maxf(0.0, Battle.RESERVES_AT - battle.elapsed))
		_text("RESERVES IN %ds" % reserve_in, Vector2(965, 61), 15, Color(0.48, 0.20, 0.72))
		_text("Hold the gate to replenish squads", Vector2(965, 82), 12, Color(0.18, 0.22, 0.30))
	elif battle.reinforced:
		_text("RESERVES ARRIVED", Vector2(965, 61), 15, TEAL)
		_text("The crossing is closed", Vector2(965, 82), 12, Color(0.18, 0.22, 0.30))
	else:
		_text("RESERVES MISSED", Vector2(965, 61), 15, RED)
		_text("Gate closed. No reserves crossed.", Vector2(965, 82), 12, RED)

func _draw_cards() -> void:
	for i in 3:
		var rect := card_rect(i)
		var squad = battle.allies[i]
		var data: Dictionary = Battle.STATS[squad.role]
		_panel(rect, Color(0.91, 0.86, 0.71, 0.94) if squad.alive() else Color(0.55, 0.52, 0.47, 0.9))
		if i == selected:
			draw_rect(rect.grow(4), Color(1.0, 0.74, 0.20), false, 4.0)
		draw_rect(Rect2(rect.position + Vector2(10, 11), Vector2(28, 24)), data.color)
		draw_rect(Rect2(rect.position + Vector2(10, 11), Vector2(28, 24)), INK, false, 1.5)
		_text(str(i + 1), rect.position + Vector2(20, 30), 17, PAPER)
		_text(squad.role.to_upper(), rect.position + Vector2(48, 29), 16)
		var strength := squad.strength() if squad.alive() else 0
		for pip in Battle.FIGURES:
			var fill: Color = data.color if pip < strength else Color(0.24, 0.25, 0.28)
			draw_circle(rect.position + Vector2(53 + pip * 20, 48), 6.0, fill)
			draw_circle(rect.position + Vector2(53 + pip * 20, 48), 6.0, INK, false, 1.0)
		if not squad.alive():
			_text("LOST", rect.position + Vector2(136, 29), 15, RED)

func _draw_hint() -> void:
	var text := "Select a squad (1-3) and click a tile to move. Space pauses for group orders."
	if battle.planning:
		if selected >= 0:
			text = "%s: choose a tile. Esc cancels selection. Space resumes." % battle.allies[selected].role
		else:
			text = "Choose a squad (1-3), then a tile. Space resumes all orders."
	elif selected >= 0:
		text = "%s: choose a tile to move. Esc cancels. Space pauses." % battle.allies[selected].role
	if battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST:
		text = "Press R or Start, or click replay, for another attempt."
	var rect := Rect2(650, 650, 604, 50)
	_panel(rect, Color(0.91, 0.86, 0.71, 0.82))
	_text(text, rect.position + Vector2(15, 31), 14, INK, 575)

func _draw_warning_text() -> void:
	if battle.warnings.is_empty():
		return
	var warning: Dictionary = battle.warnings[battle.warnings.size() - 1]
	var rect := Rect2(405, 105, 470, 38)
	_panel(rect, Color(0.95, 0.76, 0.52, 0.94))
	_text(str(warning.text), rect.position + Vector2(14, 26), 14, RED, 445)

func _draw_result() -> void:
	var rect := Rect2(410, 210, 460, 300)
	_panel(rect)
	var won := battle.phase == Battle.Phase.WON
	_text("FOOTHOLD SECURED" if won else "OPERATION FAILED", Vector2(450, 260), 29, TEAL if won else RED)
	var lost := 0
	var surviving := 0
	for squad in battle.allies:
		var strength := maxi(0, squad.strength())
		surviving += strength
		lost += Battle.FIGURES - strength
	var total_figures := Battle.FIGURES * 3 + battle.replacements
	var total_lost := lost + battle.replacements
	var enemies_down := 0
	for squad in battle.enemies:
		if not squad.alive():
			enemies_down += 1
	_text("operation time  %d:%02d" % [int(battle.elapsed) / 60, int(battle.elapsed) % 60], Vector2(450, 300), 17)
	_text("surviving figures  %d / %d" % [surviving, total_figures], Vector2(450, 329), 17)
	_text("friendly figures lost  %d / %d" % [total_lost, total_figures], Vector2(450, 358), 17)
	_text("warden squads broken  %d" % enemies_down, Vector2(450, 387), 17)
	_text("reserves  %s" % ("arrived" if battle.reinforced else "missed"), Vector2(450, 416), 17, TEAL if battle.reinforced else RED)
	var button := restart_rect()
	draw_rect(button, AMBER)
	draw_rect(button, INK, false, 2.0)
	_text("REPLAY  (R)", button.position + Vector2(32, 30), 18, INK)
