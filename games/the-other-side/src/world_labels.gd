extends Control

const Battle = preload("res://src/battle.gd")

const INK := Color(0.055, 0.09, 0.18)
const PAPER := Color(0.94, 0.89, 0.73)
const FRIENDLY_HP := Color(0.47, 0.84, 0.45)
const ENEMY_HP := Color(0.88, 0.20, 0.20)
const BANNER_OFFSET := Vector2(-38, -15)
const BANNER_SIZE := Vector2(22, 16)
const BAR_OFFSET := Vector2(-20, -28)
const BAR_SIZE := Vector2(40, 5)

var battle: Battle
var camera: Camera3D
var battlefield
var font: Font

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	font = ThemeDB.fallback_font

func _process(_delta: float) -> void:
	queue_redraw()

func anchor_for(pos: Vector2) -> Vector2:
	return camera.unproject_position(battlefield.surface_position(pos) + Vector3(0.0, 0.92, 0.0))

func banner_rect_for(pos: Vector2) -> Rect2:
	return Rect2(anchor_for(pos) + BANNER_OFFSET, BANNER_SIZE)

func _draw() -> void:
	if battle == null or camera == null or battlefield == null:
		return
	for i in battle.allies.size():
		var squad: Battle.Squad = battle.allies[i]
		if squad.alive():
			_draw_squad_label(squad, i, true)
	for i in battle.enemies.size():
		var squad: Battle.Squad = battle.enemies[i]
		if squad.alive():
			_draw_squad_label(squad, i, false)
	_draw_destination_numbers()

func _draw_squad_label(squad: Battle.Squad, index: int, is_friendly: bool) -> void:
	var anchor := anchor_for(squad.pos)
	var data: Dictionary = Battle.STATS[squad.role]
	var color: Color = data.color
	if is_friendly:
		var rect := Rect2(anchor + BANNER_OFFSET, BANNER_SIZE)
		draw_rect(rect.grow(1.5), INK)
		draw_rect(rect, color)
		draw_string(font, rect.position + Vector2(7, 12), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)
	else:
		var root := anchor + Vector2(24, -17)
		var pennant := [root, root + Vector2(19, 7), root + Vector2(0, 14)]
		draw_colored_polygon(pennant, INK)
		draw_colored_polygon([root + Vector2(2, 2), root + Vector2(16, 7), root + Vector2(2, 11)], color)
	var bar := Rect2(anchor + BAR_OFFSET, BAR_SIZE)
	draw_rect(bar.grow(1.0), Color(0.03, 0.05, 0.09, 0.88))
	var fill := Rect2(bar.position + Vector2.ONE, Vector2((bar.size.x - 2.0) * clampf(squad.hp / squad.max_hp, 0.0, 1.0), bar.size.y - 2.0))
	draw_rect(fill, FRIENDLY_HP if is_friendly else ENEMY_HP)

func _draw_destination_numbers() -> void:
	for i in battle.allies.size():
		var squad: Battle.Squad = battle.allies[i]
		if not squad.alive() or squad.route.is_empty():
			continue
		var destination := Vector2(squad.route.back())
		var anchor := camera.unproject_position(battlefield.surface_position(destination) + Vector3(0.0, 0.72, 0.0))
		var data: Dictionary = Battle.STATS[squad.role]
		var rect := Rect2(anchor - Vector2(8, 8), Vector2(16, 16))
		draw_rect(rect.grow(1.2), INK)
		draw_rect(rect, data.color)
		draw_string(font, rect.position + Vector2(5, 12), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)
