extends Node2D

const WIDTH := 92.0
const HEIGHT := 14.0
const SPEED := 560.0
const PaletteScript = preload("res://scripts/palette.gd")

var bounds := Rect2()
var agent_target_x := INF
var mouse_x := INF

func _physics_process(delta: float) -> void:
	var next_x := position.x
	if agent_target_x != INF:
		next_x = move_toward(position.x, agent_target_x, SPEED * delta)
	elif mouse_x != INF:
		next_x = mouse_x
	else:
		next_x += Input.get_axis(&"move_left", &"move_right") * SPEED * delta
	position.x = clampf(next_x, bounds.position.x + WIDTH * 0.5, bounds.end.x - WIDTH * 0.5)
	queue_redraw()

func collision_rect() -> Rect2:
	return Rect2(position.x - WIDTH * 0.5, position.y - HEIGHT * 0.5, WIDTH, HEIGHT)

func _draw() -> void:
	var rect := Rect2(-WIDTH * 0.5, -HEIGHT * 0.5, WIDTH, HEIGHT)
	draw_rect(Rect2(rect.position + PaletteScript.SHADOW_OFFSET, rect.size), PaletteScript.INK)
	draw_rect(rect, PaletteScript.PADDLE)
	draw_rect(rect, PaletteScript.INK, false, 2.0)
