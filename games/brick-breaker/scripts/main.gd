extends Node2D

enum Phase { TITLE, SERVE, PLAY, CLEAR, OVER, WIN }

const PaddleScript = preload("res://scripts/paddle.gd")
const BallScript = preload("res://scripts/ball.gd")
const BrickScript = preload("res://scripts/brick.gd")
const PaletteScript = preload("res://scripts/palette.gd")

const VIEW_SIZE := Vector2(480, 720)
const WALL_INSET := 20.0
const HUD_HEIGHT := 100.0
const ARENA := Rect2(
	WALL_INSET,
	HUD_HEIGHT + 8.0,
	VIEW_SIZE.x - WALL_INSET * 2.0,
	VIEW_SIZE.y - WALL_INSET - HUD_HEIGHT - 42.0)
const PADDLE_Y := 632.0
const DEATH_Y := 668.0
const BRICK_COLS := 10
const BRICK_GAP := 8.0
const BRICK_HEIGHT := 18.0
const BRICK_ROW_GAP := 8.0
const BRICK_TOP := ARENA.position.y + 16.0
const BRICK_WIDTH := (ARENA.size.x - BRICK_GAP * (BRICK_COLS - 1)) / BRICK_COLS
const START_LIVES := 3
const SERVE_DELAY := 1.0
const CLEAR_DELAY := 1.6
const RESULT_DELAY := 1.6
const AGENT_START_DELAY := 0.5
const MOUSE_MEMORY := 1.5
const SCREENSHOT_FRAME := 30
const SERVE_SPREAD_DEGREES := 60.0
const AGENT_LAUNCH_SPREAD := 1.1
const TIER_CHARS := "123"
const PANEL_BOTTOM := 690.0
const STAR_COUNT := 26
const LEVELS := [
	[
		"1111111111",
		"1111111111",
		"2222222222",
		"2222222222",
		"3333333333",
	],
	[
		"..111111..",
		".11222211.",
		"1122332211",
		"1122332211",
		".11222211.",
		"..111111..",
	],
	[
		"3.2....2.3",
		".1.2..2.1.",
		"..131113..",
		".1.2..2.1.",
		"3.2....2.3",
	],
]

var paddle := PaddleScript.new()
var ball := BallScript.new()
var bricks: Array = []
var phase := Phase.TITLE
var phase_timer := 0.0
var score := 0
var lives := START_LIVES
var level_index := 0
var alive_bricks := 0
var agent_enabled := false
var playtest_seconds := 0.0
var playtest_elapsed := 0.0
var status_timer := 0.0
var screenshot_path := ""
var frame_count := 0
var mouse_x := INF
var mouse_idle := MOUSE_MEMORY + 1.0
var hud_layer: CanvasLayer
var hud_score: Label
var hud_level: Label
var hud_lives: Label
var center_label: Label
var hint_label: Label

func _ready() -> void:
	_parse_args()
	_setup_input()
	_build_hud()
	paddle.bounds = ARENA
	paddle.position = Vector2(ARENA.get_center().x, PADDLE_Y)
	add_child(paddle)
	ball.game = self
	ball.arena = ARENA
	add_child(ball)
	load_level(0)
	_serve_ball()
	phase = Phase.TITLE
	_set_center_text("BRICK BREAKER", "press SPACE or A to serve - arrows, A/D or mouse to move")
	_refresh_hud()

func _parse_args() -> void:
	var args := OS.get_cmdline_user_args()
	var i := 0
	while i < args.size():
		var arg := args[i]
		if arg == "--agent":
			agent_enabled = true
		elif arg == "--playtest":
			agent_enabled = true
			if i + 1 < args.size() and args[i + 1].is_valid_float():
				playtest_seconds = args[i + 1].to_float()
				i += 1
			else:
				playtest_seconds = 30.0
		elif arg.begins_with("--playtest="):
			agent_enabled = true
			playtest_seconds = arg.get_slice("=", 1).to_float()
		elif arg == "--screenshot":
			if i + 1 < args.size():
				screenshot_path = args[i + 1]
				i += 1
		elif arg.begins_with("--screenshot="):
			screenshot_path = arg.get_slice("=", 1)
		i += 1

func _setup_input() -> void:
	_bind(&"move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_bind(&"move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_bind(&"launch", [KEY_SPACE, KEY_ENTER], [JOY_BUTTON_A], [])
	_bind(&"restart", [KEY_R], [JOY_BUTTON_START], [])

func _bind(action: StringName, keys: Array, buttons: Array, axes: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_set_deadzone(action, 0.25)
	for keycode in keys:
		var key := InputEventKey.new()
		key.physical_keycode = keycode
		key.device = -1
		InputMap.action_add_event(action, key)
	for button in buttons:
		var pad_button := InputEventJoypadButton.new()
		pad_button.button_index = button
		pad_button.device = -1
		InputMap.action_add_event(action, pad_button)
	for axis in axes:
		var pad_axis := InputEventJoypadMotion.new()
		pad_axis.axis = axis[0]
		pad_axis.axis_value = axis[1]
		pad_axis.device = -1
		InputMap.action_add_event(action, pad_axis)

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	hud_score = _make_label(14.0, HORIZONTAL_ALIGNMENT_LEFT, 22, 16.0)
	hud_level = _make_label(14.0, HORIZONTAL_ALIGNMENT_CENTER, 22)
	hud_lives = _make_label(14.0, HORIZONTAL_ALIGNMENT_RIGHT, 22, 16.0)
	center_label = _make_label(280.0, HORIZONTAL_ALIGNMENT_CENTER, 36)
	hint_label = _make_label(336.0, HORIZONTAL_ALIGNMENT_CENTER, 17)

func _make_label(top_y: float, align: HorizontalAlignment, font_size: int, margin: float = 0.0) -> Label:
	var label := Label.new()
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top_y
	label.offset_bottom = top_y + font_size * 1.7
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", PaletteScript.PAPER)
	label.add_theme_color_override("font_shadow_color", PaletteScript.INK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	if align == HORIZONTAL_ALIGNMENT_LEFT:
		label.offset_left = margin
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		label.offset_right = -margin
	hud_layer.add_child(label)
	return label

func _physics_process(delta: float) -> void:
	phase_timer += delta
	mouse_idle += delta
	if mouse_idle > MOUSE_MEMORY:
		mouse_x = INF
	paddle.mouse_x = mouse_x if mouse_idle <= MOUSE_MEMORY else INF
	if phase == Phase.TITLE or phase == Phase.SERVE:
		ball.position = _serve_position()
	if phase == Phase.TITLE:
		if agent_enabled and phase_timer >= AGENT_START_DELAY:
			_start_run()
	elif phase == Phase.SERVE:
		if agent_enabled and phase_timer >= SERVE_DELAY:
			_agent_launch()
	elif phase == Phase.PLAY:
		ball.step(delta)
		if ball.seconds_since_brick > BallScript.STUCK_SECONDS or ball.seconds_low_horizontal > BallScript.LOW_HORIZONTAL_SECONDS:
			ball.nudge()
		if ball.position.y - BallScript.RADIUS > DEATH_Y:
			_on_ball_lost()
	elif phase == Phase.CLEAR:
		if phase_timer >= CLEAR_DELAY:
			_advance_level()
	elif phase == Phase.OVER or phase == Phase.WIN:
		if agent_enabled and phase_timer >= RESULT_DELAY:
			_start_run()
	if agent_enabled and (phase == Phase.SERVE or phase == Phase.PLAY):
		paddle.agent_target_x = _agent_paddle_target()
	else:
		paddle.agent_target_x = INF
	_update_playtest(delta)

func _process(_delta: float) -> void:
	frame_count += 1
	if screenshot_path != "" and _screenshot_ready():
		_capture_screenshot()

func _screenshot_ready() -> bool:
	if agent_enabled:
		return phase == Phase.PLAY or frame_count > 600
	return frame_count >= SCREENSHOT_FRAME

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_x = event.position.x
		mouse_idle = 0.0
	elif event.is_action_pressed(&"launch"):
		_on_launch_pressed()
	elif event.is_action_pressed(&"restart"):
		_on_restart_pressed()

func _on_launch_pressed() -> void:
	if phase == Phase.TITLE:
		_start_run()
	elif phase == Phase.SERVE:
		_launch_ball(_human_launch_direction())

func _on_restart_pressed() -> void:
	if phase == Phase.OVER or phase == Phase.WIN:
		_start_run()

func _start_run() -> void:
	score = 0
	lives = START_LIVES
	level_index = 0
	load_level(0)
	_serve_ball()
	phase = Phase.SERVE
	phase_timer = 0.0
	_set_center_text("", "")
	_refresh_hud()
	if agent_enabled:
		print("[agent] run start")

func _serve_ball() -> void:
	ball.attached = true
	ball.velocity = Vector2.ZERO
	ball.position = _serve_position()
	ball.queue_redraw()

func _serve_position() -> Vector2:
	return Vector2(
		paddle.position.x,
		PADDLE_Y - PaddleScript.HEIGHT * 0.5 - BallScript.RADIUS - 1.0)

func _launch_ball(direction: Vector2) -> void:
	ball.launch(direction)
	phase = Phase.PLAY
	phase_timer = 0.0
	_set_center_text("", "")
	if agent_enabled:
		print("[agent] launch")

func _human_launch_direction() -> Vector2:
	var offset := clampf(
		(ball.position.x - paddle.position.x) / (PaddleScript.WIDTH * 0.5),
		-1.0, 1.0)
	var angle := offset * deg_to_rad(SERVE_SPREAD_DEGREES)
	return Vector2(sin(angle), -cos(angle))

func _agent_launch() -> void:
	var target := Vector2(ARENA.get_center().x, BRICK_TOP + BRICK_HEIGHT)
	if not bricks.is_empty():
		target = bricks.pick_random().bounds.get_center()
	var angle := (target - ball.position).angle()
	angle = clampf(
		angle,
		-PI * 0.5 - AGENT_LAUNCH_SPREAD,
		-PI * 0.5 + AGENT_LAUNCH_SPREAD)
	_launch_ball(Vector2.from_angle(angle))

func _agent_paddle_target() -> float:
	if ball.attached:
		return ball.position.x
	var pos := ball.position
	var vel := ball.velocity
	var paddle_plane := PADDLE_Y - PaddleScript.HEIGHT * 0.5 - BallScript.RADIUS
	if pos.y > paddle_plane and vel.y > 0.0:
		return pos.x
	var left := ARENA.position.x + BallScript.RADIUS
	var right := ARENA.end.x - BallScript.RADIUS
	var top := ARENA.position.y + BallScript.RADIUS
	var dt := 1.0 / 120.0
	for _i in 720:
		var prev_y := pos.y
		pos += vel * dt
		if pos.x < left:
			pos.x = left + (left - pos.x)
			vel.x = absf(vel.x)
		elif pos.x > right:
			pos.x = right - (pos.x - right)
			vel.x = -absf(vel.x)
		if pos.y < top:
			pos.y = top + (top - pos.y)
			vel.y = absf(vel.y)
		if vel.y > 0.0 and prev_y <= paddle_plane and pos.y >= paddle_plane:
			return clampf(
				pos.x,
				ARENA.position.x + PaddleScript.WIDTH * 0.5,
				ARENA.end.x - PaddleScript.WIDTH * 0.5)
	return ball.position.x

func _on_ball_lost() -> void:
	lives -= 1
	_refresh_hud()
	if lives <= 0:
		phase = Phase.OVER
		phase_timer = 0.0
		_set_center_text("GAME OVER", "press R to play again")
		if agent_enabled:
			print("[agent] game over score=%d" % score)
	else:
		_serve_ball()
		phase = Phase.SERVE
		phase_timer = 0.0
		_set_center_text("", "")

func _on_brick_hit(brick, destroyed: bool) -> void:
	if not destroyed:
		return
	score += brick.points
	alive_bricks -= 1
	bricks.erase(brick)
	brick.queue_free()
	_refresh_hud()
	if alive_bricks == 0:
		phase = Phase.CLEAR
		phase_timer = 0.0
		_set_center_text("LEVEL CLEAR", "")
		if agent_enabled:
			print("[agent] level clear score=%d" % score)

func _advance_level() -> void:
	if level_index + 1 >= LEVELS.size():
		phase = Phase.WIN
		phase_timer = 0.0
		_set_center_text("YOU WIN", "press R to play again")
		if agent_enabled:
			print("[agent] win score=%d" % score)
	else:
		level_index += 1
		load_level(level_index)
		_serve_ball()
		phase = Phase.SERVE
		phase_timer = 0.0
		_set_center_text("LEVEL %d" % (level_index + 1), "")

func load_level(index: int) -> void:
	level_index = index
	for brick in bricks:
		brick.queue_free()
	bricks.clear()
	alive_bricks = 0
	var layout: Array = LEVELS[index]
	var row_y := BRICK_TOP
	for row in layout.size():
		var row_text: String = layout[row]
		for col in BRICK_COLS:
			if col >= row_text.length():
				continue
			var tier_index := TIER_CHARS.find(row_text.substr(col, 1))
			if tier_index < 0:
				continue
			var cell := Rect2(
				ARENA.position.x + col * (BRICK_WIDTH + BRICK_GAP),
				row_y,
				BRICK_WIDTH,
				BRICK_HEIGHT)
			var brick := BrickScript.new()
			brick.configure(PaletteScript.BRICK_TIERS[tier_index], cell)
			brick.hit.connect(_on_brick_hit)
			add_child(brick)
			bricks.append(brick)
			alive_bricks += 1
		row_y += BRICK_HEIGHT + BRICK_ROW_GAP

func bricks_snapshot() -> Array:
	return bricks.duplicate()

func paddle_rect() -> Rect2:
	return paddle.collision_rect()

func _update_playtest(delta: float) -> void:
	if playtest_seconds <= 0.0:
		return
	playtest_elapsed += delta
	status_timer += delta
	if status_timer >= 1.0:
		status_timer = 0.0
		print("[playtest] t=%.1f phase=%s level=%d score=%d lives=%d bricks=%d ball=(%.0f,%.0f) v=(%.0f,%.0f)" % [
			playtest_elapsed,
			Phase.keys()[phase],
			level_index + 1,
			score,
			lives,
			alive_bricks,
			ball.position.x,
			ball.position.y,
			ball.velocity.x,
			ball.velocity.y,
		])
	if playtest_elapsed >= playtest_seconds:
		print("[playtest] done t=%.1f phase=%s score=%d level=%d" % [
			playtest_elapsed,
			Phase.keys()[phase],
			score,
			level_index + 1,
		])
		get_tree().quit()

func _capture_screenshot() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("[screenshot] cannot capture in headless mode; run without --headless")
		get_tree().quit(1)
		return
	var image := get_viewport().get_texture().get_image()
	var parent_dir := screenshot_path.get_base_dir()
	if parent_dir != "" and parent_dir != ".":
		DirAccess.make_dir_recursive_absolute(parent_dir)
	var error := image.save_png(screenshot_path)
	if error == OK:
		print("[screenshot] wrote %s" % screenshot_path)
		get_tree().quit()
	else:
		printerr("[screenshot] failed to write %s (error %d)" % [screenshot_path, error])
		get_tree().quit(1)

func _refresh_hud() -> void:
	hud_score.text = "SCORE %d" % score
	hud_level.text = "LEVEL %d/%d" % [level_index + 1, LEVELS.size()]
	hud_lives.text = "BALLS %d" % lives

func _set_center_text(title: String, hint: String) -> void:
	center_label.text = title
	hint_label.text = hint

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), PaletteScript.NIGHT)
	var panel := Rect2(
		ARENA.position,
		Vector2(ARENA.size.x, PANEL_BOTTOM - ARENA.position.y))
	draw_rect(panel, PaletteScript.FIELD)
	for i in STAR_COUNT:
		var sx := ARENA.position.x + 18.0 + fposmod(i * 61.7 + i * i * 3.1, ARENA.size.x - 36.0)
		var sy := ARENA.position.y + 14.0 + fposmod(i * 37.3 + i * i * 7.7, 170.0)
		var sr := 1.2 + fposmod(i * 1.7, 1.4)
		draw_circle(Vector2(sx, sy), sr, PaletteScript.PAPER)
	draw_rect(panel, PaletteScript.PAPER, false, 2.0)
