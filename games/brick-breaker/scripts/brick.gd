extends Node2D

signal hit(brick, destroyed: bool)

const PaletteScript = preload("res://scripts/palette.gd")

var tier: Dictionary = {}
var hp := 1
var max_hp := 1
var points := 0
var bounds := Rect2()
var alive := true

func configure(tier_data: Dictionary, cell: Rect2) -> void:
	tier = tier_data
	bounds = cell
	position = cell.position
	hp = tier_data["hp"]
	max_hp = hp
	points = tier_data["points"]

func take_hit() -> void:
	hp -= 1
	if hp <= 0:
		alive = false
		hit.emit(self, true)
	else:
		hit.emit(self, false)
		queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, bounds.size)
	var fill: Color = tier["fill"]
	if hp < max_hp:
		fill = fill.darkened(0.25)
	draw_rect(Rect2(rect.position + PaletteScript.SHADOW_OFFSET, rect.size), PaletteScript.INK)
	draw_rect(rect, fill)
	draw_rect(rect, PaletteScript.PAPER, false, 2.0)
	if hp < max_hp:
		var width := bounds.size.x
		var height := bounds.size.y
		draw_line(
			Vector2(width * 0.3, 2.0),
			Vector2(width * 0.7, height - 2.0),
			PaletteScript.INK,
			1.5)
