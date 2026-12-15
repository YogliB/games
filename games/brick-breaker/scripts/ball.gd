extends Node2D

const RADIUS := 7.0
const SPEED := 400.0
const MAX_BOUNCE_DEGREES := 65.0
const MIN_VERTICAL_RATIO := 0.22
const STUCK_SECONDS := 4.0
const LOW_HORIZONTAL_SPEED := 30.0
const LOW_HORIZONTAL_SECONDS := 1.5
const STUCK_NUDGE_RADIANS := 0.3
const SHADOW_OFFSET := Vector2(3, 3)
const PaletteScript = preload("res://scripts/palette.gd")

var game
var arena := Rect2()
var velocity := Vector2.ZERO
var attached := true
var seconds_since_brick := 0.0
var seconds_stuck := 0.0
var seconds_low_horizontal := 0.0
var escape_side := 1.0

func launch(direction: Vector2) -> void:
	velocity = direction.normalized() * SPEED
	attached = false
	seconds_since_brick = 0.0
	seconds_stuck = 0.0
	queue_redraw()

func nudge() -> void:
	var side := signf(position.x - arena.get_center().x)
	if side == 0.0:
		side = 1.0
	velocity = velocity.rotated(side * STUCK_NUDGE_RADIANS)
	seconds_since_brick = 0.0
	seconds_low_horizontal = 0.0
	queue_redraw()

func step(delta: float) -> void:
	seconds_since_brick += delta
	seconds_stuck += delta
	if absf(velocity.x) < LOW_HORIZONTAL_SPEED:
		seconds_low_horizontal += delta
	else:
		seconds_low_horizontal = 0.0
	var travel := velocity * delta
	var substeps := maxi(1, ceili(travel.length() / 3.0))
	var slice := travel / substeps
	var bricks: Array = game.bricks_snapshot()
	for _i in substeps:
		_advance(slice, bricks)
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if attached:
		queue_redraw()

func _advance(slice: Vector2, bricks: Array) -> void:
	position += slice
	_bounce_off_walls()
	if not _bounce_off_paddle():
		for brick in bricks:
			if brick.alive and _touches(brick.bounds):
				_bounce_off_brick(brick)
				break

func _bounce_off_walls() -> void:
	var left := arena.position.x + RADIUS
	var right := arena.end.x - RADIUS
	var top := arena.position.y + RADIUS
	if position.x < left:
		position.x = left + (left - position.x)
		velocity.x = absf(velocity.x)
	elif position.x > right:
		position.x = right - (position.x - right)
		velocity.x = -absf(velocity.x)
	if position.y < top:
		position.y = top + (top - position.y)
		velocity.y = absf(velocity.y)

func _bounce_off_paddle() -> bool:
	if velocity.y <= 0.0:
		return false
	var rect: Rect2 = game.paddle_rect()
	var closest := Vector2(
		clampf(position.x, rect.position.x, rect.end.x),
		clampf(position.y, rect.position.y, rect.end.y))
	if position.distance_squared_to(closest) > RADIUS * RADIUS:
		return false
	var offset := clampf(
		(position.x - rect.get_center().x) / (rect.size.x * 0.5),
		-1.0, 1.0)
	if seconds_stuck > STUCK_SECONDS:
		escape_side = -escape_side
		offset = escape_side * 0.7
	var angle := offset * deg_to_rad(MAX_BOUNCE_DEGREES)
	velocity = Vector2(sin(angle), -cos(angle)) * SPEED
	position.y = rect.position.y - RADIUS - 0.5
	return true

func _bounce_off_brick(brick) -> void:
	var bounds: Rect2 = brick.bounds
	var closest := Vector2(
		clampf(position.x, bounds.position.x, bounds.end.x),
		clampf(position.y, bounds.position.y, bounds.end.y))
	var offset := position - closest
	var normal: Vector2
	if offset.length_squared() > 0.001:
		normal = offset.normalized()
		position = closest + normal * (RADIUS + 0.5)
	else:
		normal = _push_out_of(bounds)
	velocity = velocity.bounce(normal)
	_enforce_min_vertical()
	seconds_since_brick = 0.0
	seconds_stuck = 0.0
	brick.take_hit()

func _push_out_of(rect: Rect2) -> Vector2:
	var left_gap := position.x - rect.position.x
	var right_gap := rect.end.x - position.x
	var top_gap := position.y - rect.position.y
	var bottom_gap := rect.end.y - position.y
	var smallest := minf(minf(left_gap, right_gap), minf(top_gap, bottom_gap))
	if smallest == left_gap:
		position.x = rect.position.x - RADIUS - 0.5
		return Vector2.LEFT
	if smallest == right_gap:
		position.x = rect.end.x + RADIUS + 0.5
		return Vector2.RIGHT
	if smallest == top_gap:
		position.y = rect.position.y - RADIUS - 0.5
		return Vector2.UP
	position.y = rect.end.y + RADIUS + 0.5
	return Vector2.DOWN

func _touches(rect: Rect2) -> bool:
	var closest := Vector2(
		clampf(position.x, rect.position.x, rect.end.x),
		clampf(position.y, rect.position.y, rect.end.y))
	return position.distance_squared_to(closest) <= RADIUS * RADIUS

func _enforce_min_vertical() -> void:
	var min_y := SPEED * MIN_VERTICAL_RATIO
	if absf(velocity.y) < min_y:
		velocity.y = min_y if velocity.y >= 0.0 else -min_y
		velocity = velocity.normalized() * SPEED

func _draw() -> void:
	draw_circle(SHADOW_OFFSET, RADIUS, PaletteScript.INK)
	draw_circle(Vector2.ZERO, RADIUS, PaletteScript.PAPER)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 24, PaletteScript.INK, 2.0)
