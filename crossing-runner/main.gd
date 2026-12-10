extends Node2D

const ARENA := Rect2(Vector2(-900, -560), Vector2(1800, 1120))
# Tilted-diorama projection: screen_y = world_y * TILT. Physics stays in
# logical coordinates; every drawable projects its visuals through this map.
const TILT := 0.62
const OBSTACLES := [
	Rect2(-580, -270, 210, 92),
	Rect2(-330, 110, 140, 220),
	Rect2(60, -350, 100, 210),
	Rect2(270, 30, 280, 95),
	Rect2(610, -150, 120, 250),
	Rect2(-690, 270, 260, 90),
]

var world_index := 0
var crossings_made := 0
var score := 0
var best_score := 0
var streak := 0
var misses := 0
var game_over := false
var respawn_delay := 0.0
var feedback_timer := 0.0
var missed_last := false
var restart_hold := 0.0
var fixed_duration := 0.0
var agent_mode := false
var playtest_log := false
var run_time := 0.0
var progress_time := 0.0
var fixed_spawn := Vector2(-620, 350)
var fixed_crossing := Vector2.INF
var last_position := Vector2.ZERO
var detour := Vector2.INF
var ruins: Array[PaperObstacle] = []
var cam_focus := Vector2.ZERO
var trauma := 0.0
var shake_t := 0.0
var hit_stop_id := 0
var shot_frame := -1

var rng := RandomNumberGenerator.new()
var audio := AudioStreamPlayer.new()
var cues: Array[AudioStreamWAV] = []
var last_tick := -1
var player: Player
var crossing: Crossing
var world: WorldBackdrop
var timer_label: Label
var score_label: Label
var message_label: Label
var camera: Camera2D

func _ready() -> void:
	y_sort_enabled = true
	var args := OS.get_cmdline_user_args()
	agent_mode = args.has("--agent")
	playtest_log = args.has("--playtest")
	rng.seed = int(_arg_value("--seed=", "0"))
	if rng.seed == 0:
		rng.randomize()
	fixed_spawn = _parse_vector(_arg_value("--spawn=", ""), fixed_spawn)
	fixed_crossing = _parse_vector(_arg_value("--crossing=", ""), fixed_crossing)
	fixed_duration = float(_arg_value("--crossing-time=", "0"))
	shot_frame = int(_arg_value("--shot=", "-1"))
	world = WorldBackdrop.new()
	add_child(world)

	for rect in OBSTACLES:
		var body := StaticBody2D.new()
		body.position = rect.position
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = rect.size
		shape.shape = box
		shape.position = rect.size * 0.5
		body.add_child(shape)
		add_child(body)
		var visual := PaperObstacle.new()
		ruins.append(visual)
		visual.rect = Rect2(Vector2.ZERO, rect.size)
		visual.position = rect.position
		add_child(visual)

	crossing = Crossing.new()
	add_child(crossing)
	crossing.body_entered.connect(_on_crossing_body_entered)
	crossing.closed.connect(_on_crossing_closed)

	player = Player.new()
	player.walk_speed = float(_arg_value("--walk-speed=", "265"))
	player.dash_speed = float(_arg_value("--dash-speed=", "650"))
	player.cooldown_max = float(_arg_value("--cooldown=", "0.78"))
	player.position = fixed_spawn
	last_position = player.position
	add_child(player)
	crossing.player = player
	player.dashed.connect(func() -> void: trauma = clampf(trauma + 0.12, 0.0, 1.0))

	camera = Camera2D.new()
	camera.zoom = Vector2(1.3, 1.3)
	add_child(camera)
	camera.make_current()
	camera.position = Vector2(fixed_spawn.x, fixed_spawn.y * TILT)
	cam_focus = camera.position

	add_child(audio)
	cues = [
		_make_tone(520.0, 780.0, 0.12),
		_make_tone(300.0, 900.0, 0.2),
		_make_tone(160.0, 70.0, 0.3),
		_make_tone(880.0, 880.0, 0.05),
	]
	_make_hud()
	_open_crossing()
	message_label.text = "Dash through the crossing before it closes" if not agent_mode else "Agent mode: chasing the crossing"

func _process(delta: float) -> void:
	run_time += delta
	feedback_timer = maxf(feedback_timer - delta, 0.0)
	if shot_frame >= 0:
		shot_frame -= 1
		if shot_frame < 0:
			var path := _arg_value("--shot-out=", "user://shot.png")
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
			print("SHOT saved ", path)
			get_tree().quit()
	if playtest_log:
		progress_time += delta
		if progress_time >= 1.0:
			print("PLAYTEST t=%.1f pos=%s moved=%.1f crossing=%s distance=%.1f crossings=%d" % [run_time, player.global_position, player.global_position.distance_to(last_position), crossing.is_open, player.global_position.distance_to(crossing.global_position), crossings_made])
			last_position = player.global_position
			progress_time = 0.0
	var target := Vector2(player.position.x, player.position.y * TILT)
	var to_target := target - cam_focus
	var dz := Vector2(36, 24)
	cam_focus.x += clampf(absf(to_target.x) - dz.x, 0.0, INF) * signf(to_target.x)
	cam_focus.y += clampf(absf(to_target.y) - dz.y, 0.0, INF) * signf(to_target.y)
	if crossing.is_open:
		cam_focus += (Vector2(crossing.position.x, crossing.position.y * TILT) - target).limit_length(110.0) * 0.22
	var half_view := Vector2(1280, 720) * 0.5 / camera.zoom.x
	var bx0 := ARENA.position.x + half_view.x - 70.0
	var bx1 := ARENA.end.x - half_view.x + 70.0
	var by0 := ARENA.position.y * TILT + half_view.y - 60.0
	var by1 := ARENA.end.y * TILT - half_view.y + 90.0
	cam_focus.x = clampf(cam_focus.x, minf(bx0, bx1), maxf(bx0, bx1))
	cam_focus.y = clampf(cam_focus.y, minf(by0, by1), maxf(by0, by1))
	var t := 1.0 - exp(-7.0 * delta)
	camera.position = camera.position.lerp(cam_focus, t)
	if trauma > 0.0:
		var real_dt := delta / maxf(Engine.time_scale, 0.0001)
		trauma = maxf(trauma - 1.4 * real_dt, 0.0)
		var shake := trauma * trauma
		shake_t += real_dt * 30.0
		camera.offset = Vector2(11.0 * shake * sin(shake_t * 1.7), 8.0 * shake * sin(shake_t * 2.3))
		if trauma == 0.0:
			camera.offset = Vector2.ZERO
	if Input.is_action_pressed("restart"):
		restart_hold += delta
		if restart_hold >= 0.6:
			_reset_round()
	else:
		restart_hold = 0.0
	if game_over:
		player.agent_target = Vector2.INF
		player.agent_dash = false
		_update_hud()
		return
	if crossing.is_open:
		var tick := int(crossing.time_left * 2.0)
		if crossing.time_left < 2.0 and tick != last_tick:
			last_tick = tick
			_play_cue(3)
		if agent_mode:
			var from := player.global_position
			var to := crossing.global_position
			var distance := from.distance_to(to)
			if _agent_path_clear(from, to):
				detour = Vector2.INF
				player.agent_target = to
				player.agent_dash = distance > 360.0
			else:
				if detour == Vector2.INF or from.distance_to(detour) < 30.0:
					detour = _find_detour(from, to)
				player.agent_target = detour if detour != Vector2.INF else to
				player.agent_dash = false
	elif respawn_delay > 0.0:
		player.agent_target = Vector2.INF
		player.agent_dash = false
		respawn_delay -= delta
		if respawn_delay <= 0.0:
			_open_crossing()
	else:
		player.agent_target = Vector2.INF
		player.agent_dash = false
	_update_hud()

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var indicator := DirectionIndicator.new()
	indicator.player = player
	indicator.crossing = crossing
	layer.add_child(indicator)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	layer.add_child(margin)
	var stack := VBoxContainer.new()
	margin.add_child(stack)
	var top := HBoxContainer.new()
	stack.add_child(top)
	var title := Label.new()
	title.text = "CROSSING RUNNER"
	title.add_theme_font_size_override("font_size", 14)
	_label_outline(title)
	top.add_child(title)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	timer_label = Label.new()
	timer_label.add_theme_font_size_override("font_size", 30)
	_label_outline(timer_label)
	top.add_child(timer_label)
	message_label = Label.new()
	message_label.add_theme_font_size_override("font_size", 20)
	_label_outline(message_label)
	stack.add_child(message_label)
	score_label = Label.new()
	score_label.add_theme_font_size_override("font_size", 18)
	_label_outline(score_label)
	stack.add_child(score_label)
	var help := Label.new()
	help.text = "Arrows/WASD or stick move · Space/A dash · hold R to restart"
	help.add_theme_font_size_override("font_size", 16)
	_label_outline(help)
	help.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	help.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(help)

func _label_outline(label: Label) -> void:
	label.add_theme_color_override("font_outline_color", Color("#263749"))
	label.add_theme_constant_override("outline_size", 6)

func _update_hud() -> void:
	var seconds := crossing.time_left if crossing.is_open else respawn_delay
	timer_label.text = ("CLOSES %04.1f" if crossing.is_open else "NEXT %04.1f") % maxf(seconds, 0.0)
	timer_label.add_theme_color_override("font_color", Color("#e74c3c") if crossing.is_open and crossing.time_left < 2.0 else Color("#f7ead0"))
	score_label.text = "Score %d · Best %d · Misses %d/3" % [score, best_score, misses]
	if game_over:
		message_label.text = "Run over — %d crossings, score %d. Hold R to run again" % [crossings_made, score]
	elif feedback_timer > 0.0:
		message_label.text = "You emerge in %s" % ("Deep Winter" if world_index == 1 else "Rust Desert")
	elif crossing.is_open:
		if crossing.time_left < 2.0:
			message_label.text = "The crossing is closing"
	elif missed_last:
		message_label.text = "Missed crossing — another opening soon"
	elif respawn_delay > 0.0:
		message_label.text = "Another opening is forming"
	else:
		message_label.text = "The crossing has closed"

func _arg_value(prefix: String, fallback: String) -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):
			return arg.trim_prefix(prefix)
	return fallback

func _parse_vector(text: String, fallback: Vector2) -> Vector2:
	var parts := text.split(",")
	if parts.size() != 2:
		return fallback
	return Vector2(float(parts[0]), float(parts[1]))

func _ray_hit(from: Vector2, to: Vector2) -> Dictionary:
	var query := PhysicsRayQueryParameters2D.create(from, to)
	query.exclude = [player.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(query)

func _agent_path_clear(from: Vector2, to: Vector2) -> bool:
	return _ray_hit(from, to).is_empty()

func _find_detour(from: Vector2, to: Vector2) -> Vector2:
	var hit := _ray_hit(from, to)
	if hit.is_empty():
		return Vector2.INF
	var rect: Rect2
	var found := false
	for candidate in OBSTACLES:
		if candidate.grow(30.0).has_point(hit.position):
			rect = candidate
			found = true
			break
	if not found:
		return Vector2.INF
	var grown: Rect2 = rect.grow(60.0)
	var best := Vector2.INF
	var best_cost := INF
	for way in [grown.position, grown.position + Vector2(grown.size.x, 0), grown.position + grown.size, grown.position + Vector2(0, grown.size.y)]:
		if from.distance_to(way) < 40.0:
			continue
		var blocked := false
		for other in OBSTACLES:
			if other.grow(20.0).has_point(way):
				blocked = true
		if blocked or not _agent_path_clear(from, way):
			continue
		var cost: float = from.distance_to(way) + way.distance_to(to)
		if cost < best_cost:
			best_cost = cost
			best = way
	return best

func _open_crossing() -> void:
	missed_last = false
	var target_world := 1 - world_index
	if crossings_made == 0 and fixed_crossing == Vector2.INF:
		var first := Vector2(-450, 60)
		if _position_is_clear(first):
			_open_at(first, target_world)
			return
	if fixed_crossing != Vector2.INF and crossings_made == 0:
		if _position_is_clear(fixed_crossing):
			_open_at(fixed_crossing, target_world)
			return
		_log_playtest("rejected fixed pos=%s" % fixed_crossing)
	for i in 24:
		var pos := ARENA.position + Vector2(rng.randf() * ARENA.size.x, rng.randf() * ARENA.size.y)
		if _position_is_clear(pos):
			_open_at(pos, target_world)
			return
	_open_at(ARENA.get_center(), target_world)

func _open_at(pos: Vector2, target_world: int) -> void:
	var distance := player.global_position.distance_to(pos)
	if fixed_duration > 0.0:
		crossing.duration = fixed_duration
	else:
		crossing.duration = maxf(clampf(distance / 340.0 + 2.5, 4.5, 10.0) - minf(crossings_made * 0.05, 1.0), 4.0)
	crossing.open(pos, target_world)
	_play_cue(0)
	_log_playtest("open pos=%s target=%d duration=%.2f" % [pos, target_world, crossing.duration])
	message_label.text = "Crossing to %s is open" % ("Deep Winter" if target_world == 1 else "Rust Desert")

func _position_is_clear(pos: Vector2) -> bool:
	if pos.distance_to(player.global_position) < 260.0:
		return false
	for rect in OBSTACLES:
		if rect.grow(90).has_point(pos):
			return false
	return true

func _play_cue(index: int) -> void:
	if index < cues.size():
		audio.stream = cues[index]
		audio.play()

func _hit_stop(duration: float, slow := 0.1) -> void:
	hit_stop_id += 1
	var my_id := hit_stop_id
	Engine.time_scale = slow
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == hit_stop_id:
		Engine.time_scale = 1.0

func _make_tone(freq_from: float, freq_to: float, seconds: float) -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * seconds)
	var data := PackedByteArray()
	data.resize(count)
	for i in count:
		var p := float(i) / count
		var freq := lerpf(freq_from, freq_to, p)
		var sample := sin(TAU * freq * i / rate) * (1.0 - p) * 0.5
		data[i] = int((sample * 0.5 + 0.5) * 255.0)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav

func _on_crossing_body_entered(body: Node2D) -> void:
	if body != player or not crossing.is_open or game_over:
		return
	var close_call := crossing.time_left < 2.0
	streak += 1
	crossings_made += 1
	score += (3 if close_call else 1) * streak
	world_index = crossing.destination_world
	missed_last = false
	feedback_timer = 1.0
	world.switch_world(world_index)
	crossing.close("crossed")
	respawn_delay = 0.8
	player.on_world_changed(world_index)
	for ruin in ruins:
		ruin.cold = world_index == 1
		ruin.queue_redraw()
	_play_cue(1)
	trauma = clampf(trauma + (0.5 if close_call else 0.35), 0.0, 1.0)
	_hit_stop(0.06 if close_call else 0.04)
	_log_playtest("crossed=%d world=%d score=%d streak=%d pos=%s" % [crossings_made, world_index, score, streak, player.global_position])
	message_label.text = "You emerge in %s%s" % [("Deep Winter" if world_index == 1 else "Rust Desert"), " — close call!" if close_call else ""]

func _on_crossing_closed(reason: String) -> void:
	last_tick = -1
	player.agent_target = Vector2.INF
	player.agent_dash = false
	if reason == "closed":
		missed_last = true
		streak = 0
		misses += 1
		_play_cue(2)
		if misses >= 3:
			game_over = true
			best_score = maxf(best_score, score)
			_log_playtest("gameover score=%d crossings=%d" % [score, crossings_made])
		else:
			respawn_delay = 1.15
	_log_playtest("closed reason=%s remaining=%.2f" % [reason, maxf(crossing.time_left, 0.0)])

func _log_playtest(text: String) -> void:
	if playtest_log:
		print("PLAYTEST " + text)

func _reset_round() -> void:
	crossings_made = 0
	score = 0
	streak = 0
	misses = 0
	game_over = false
	world_index = 0
	missed_last = false
	feedback_timer = 0.0
	restart_hold = 0.0
	player.position = Vector2(-620, 350)
	player.velocity = Vector2.ZERO
	world.switch_world(0)
	crossing.close("reset")
	respawn_delay = 0.25

class DirectionIndicator:
	extends Control
	var player: Player
	var crossing: Crossing

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if player == null or crossing == null or not crossing.is_open:
			return
		var bounds := Rect2(Vector2(28, 28), size - Vector2(56, 56))
		# Crossing is rendered at its tilted (projected) position: squash the
		# world-space offset relative to the camera's follow target.
		var player_screen := player.get_global_transform_with_canvas().origin
		var raw_target := crossing.get_global_transform_with_canvas().origin
		var target := player_screen + (raw_target - player_screen) * Vector2(1.0, TILT)
		target.y += player.position.y * (TILT - 1.0) * get_viewport().get_camera_2d().zoom.y
		if bounds.has_point(target):
			return
		var center := size * 0.5
		var direction := (target - center).normalized()
		if direction == Vector2.ZERO:
			return
		var distance_x := INF if absf(direction.x) < 0.001 else (bounds.size.x * 0.5 - 12.0) / absf(direction.x)
		var distance_y := INF if absf(direction.y) < 0.001 else (bounds.size.y * 0.5 - 12.0) / absf(direction.y)
		var edge := center + direction * minf(distance_x, distance_y)
		var back := edge - direction * 22.0
		var side := Vector2(-direction.y, direction.x)
		var arrow := PackedVector2Array([edge + direction * 18.0, back + side * 11.0, back - side * 11.0])
		draw_colored_polygon(arrow, Color("#f7ead0"))
		var outline := arrow.duplicate()
		outline.append(arrow[0])
		draw_polyline(outline, Color("#263749"), 4.0)

class WorldBackdrop:
	extends Node2D
	# Palettes: [base, band1, band2, band3, grain]. One entry per world.
	const PALETTES := [
		["#c97957", "#dda17f", "#b9654a", "#e2ad82", Color(0.13, 0.18, 0.24, 0.22)],
		["#dceef2", "#f7fbfb", "#b8d6df", "#eef8f8", Color(0.15, 0.32, 0.37, 0.16)],
	]
	static var BANDS := [
		[
			PackedVector2Array([Vector2(-1200, -170), Vector2(-250, -430), Vector2(1200, -230), Vector2(1200, -40), Vector2(-100, 10), Vector2(-1200, 100)]),
			PackedVector2Array([Vector2(-1200, 260), Vector2(-390, 120), Vector2(280, 270), Vector2(1200, 180), Vector2(1200, 390), Vector2(300, 500), Vector2(-1200, 460)]),
			PackedVector2Array([Vector2(-1200, 620), Vector2(-300, 500), Vector2(430, 650), Vector2(1200, 560), Vector2(1200, 780), Vector2(-1200, 780)]),
		],
		[
			PackedVector2Array([Vector2(-1200, -180), Vector2(-330, -420), Vector2(1200, -260), Vector2(1200, -70), Vector2(70, -20), Vector2(-1200, 60)]),
			PackedVector2Array([Vector2(-1200, 220), Vector2(-240, 80), Vector2(250, 240), Vector2(1200, 150), Vector2(1200, 370), Vector2(180, 470), Vector2(-1200, 430)]),
			PackedVector2Array([Vector2(-1200, 620), Vector2(-390, 470), Vector2(260, 610), Vector2(1200, 540), Vector2(1200, 790), Vector2(-1200, 790)]),
		],
	]
	const BLEND_TIME := 0.4
	var world_index := 0
	var from_index := 0
	var blend := 1.0
	var scatter: Array[Dictionary] = []

	func _init() -> void:
		z_index = -10
		var srng := RandomNumberGenerator.new()
		srng.seed = 4242
		for i in 90:
			scatter.append({
				"p": Vector2(srng.randf_range(ARENA.position.x, ARENA.end.x), srng.randf_range(ARENA.position.y, ARENA.end.y)),
				"t": srng.randi() % 3,
			})

	func switch_world(next: int) -> void:
		if next == world_index:
			return
		from_index = world_index
		world_index = next
		blend = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if blend < 1.0:
			blend = minf(blend + delta / BLEND_TIME, 1.0)
			queue_redraw()

	func _draw() -> void:
		_draw_table()
		_draw_board()
		if blend < 1.0 and from_index != world_index:
			_draw_world(from_index, 1.0 - blend)
			_draw_world(world_index, blend)
		else:
			_draw_world(world_index, 1.0)

	func _draw_table() -> void:
		# Table surface, horizon line, and distant hills behind the board
		var t := ARENA.grow(4000)
		draw_rect(Rect2(t.position.x, t.position.y * TILT - 300, t.size.x, t.size.y * TILT + 600), Color("#5b4a48"))
		var grain := Color("#4e403f")
		grain.a = 0.5
		for i in 24:
			var gy := (ARENA.position.y - 300) * TILT - 260 + i * 62.0
			var gx := t.position.x + (i % 3) * 600.0
			draw_line(Vector2(gx, gy), Vector2(gx + 900 + (i % 5) * 130, gy + sin(float(i)) * 10.0), grain, 2.0)
		# Vignette bands at top and bottom of the table
		draw_rect(Rect2(t.position.x, t.position.y * TILT - 300, t.size.x, 60), Color(0.08, 0.07, 0.09, 0.18))
		draw_rect(Rect2(t.position.x, t.end.y * TILT + 240, t.size.x, 60), Color(0.08, 0.07, 0.09, 0.18))
		var hy := (ARENA.position.y - 300) * TILT - 300
		draw_rect(Rect2(t.position.x, hy - 340, t.size.x, 340), Color("#6e5a55"))
		var hills := PackedVector2Array([
			Vector2(t.position.x, hy), Vector2(-1400, hy - 130), Vector2(-700, hy - 60),
			Vector2(100, hy - 150), Vector2(800, hy - 70), Vector2(1600, hy - 140),
			Vector2(t.end.x, hy - 40), Vector2(t.end.x, hy), Vector2(t.position.x, hy)])
		draw_colored_polygon(hills, Color("#4e403f"))
		draw_line(Vector2(t.position.x, hy), Vector2(t.end.x, hy), Color("#8a7168"), 3.0)

	func _draw_board() -> void:
		# The arena is a paper board: drop shadow, front + right side faces, top
		var x0 := ARENA.position.x
		var x1 := ARENA.end.x
		var y0 := ARENA.position.y * TILT
		var y1 := ARENA.end.y * TILT
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 26, y0 + 34), Vector2(x1 + 26, y0 + 34),
			Vector2(x1 + 26, y1 + 44), Vector2(x0 + 26, y1 + 44)]), Color(0.10, 0.12, 0.18, 0.35))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0, y1), Vector2(x1, y1), Vector2(x1, y1 + 26), Vector2(x0, y1 + 26)]), Color("#6b4438"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x1, y0), Vector2(x1, y1), Vector2(x1, y1 + 26), Vector2(x1, y0 + 26)]), Color("#7a5040"))
		draw_line(Vector2(x0, y1 + 26), Vector2(x1, y1 + 26), Color("#4a2f27"), 2.0)
		draw_line(Vector2(x0, y0), Vector2(x0, y1), Color(0.12, 0.16, 0.20, 0.4), 3.0)
		draw_line(Vector2(x1, y0), Vector2(x1, y1), Color(0.12, 0.16, 0.20, 0.4), 3.0)

	func _draw_world(index: int, alpha: float) -> void:
		var palette: Array = PALETTES[index]
		var base: Color = palette[0]
		base.a = alpha
		var a := Rect2(ARENA.position.x, ARENA.position.y * TILT, ARENA.size.x, ARENA.size.y * TILT)
		draw_rect(a, base)
		for s in scatter:
			var p: Vector2 = s["p"]
			var detail: Color = palette[4]
			detail.a = minf(detail.a + 0.08, 0.5) * alpha
			var pt := Vector2(p.x, p.y * TILT)
			match s["t"]:
				0: draw_circle(pt, 3.0, detail)
				1: draw_line(pt, pt + Vector2(4, -6), detail, 2.0)
				2: draw_line(pt, pt + Vector2(10, 2), detail, 2.0)
		for i in 3:
			var color: Color = palette[i + 1]
			color.a = alpha
			_draw_band(BANDS[index][i], color, alpha)
		for i in 14:
			var x := -1050 + i * 155
			var grain: Color = palette[4]
			grain.a *= alpha
			_draw_grain(Vector2(x, (-500 + (i % 5) * 210) * TILT), grain)

	func _draw_band(points: PackedVector2Array, color: Color, alpha: float) -> void:
		var projected := PackedVector2Array()
		var offset := PackedVector2Array()
		for point in points:
			var p := Vector2(point.x * 0.75, point.y * TILT * 0.72)
			projected.append(p)
			offset.append(p + Vector2(9, 13))
		draw_colored_polygon(offset, Color(0.13, 0.18, 0.24, 0.10 * alpha))
		draw_colored_polygon(projected, color)

	func _draw_grain(pos: Vector2, color: Color) -> void:
		draw_line(pos, pos + Vector2(34, 10), color, 2.0)
		draw_line(pos + Vector2(8, 18), pos + Vector2(42, 28), color, 1.5)

class PaperObstacle:
	extends Node2D
	var rect := Rect2()
	var cold := false

	func _draw() -> void:
		# Directional cast shadow on the tilted plane + tight contact darkening
		var y0 := -position.y * (1.0 - TILT)
		var w := rect.size.x
		var card_h_pre := minf(rect.size.y * 0.45 + 34.0, 80.0)
		var run := card_h_pre * 0.7
		draw_colored_polygon(PackedVector2Array([
			Vector2(0, y0), Vector2(w, y0),
			Vector2(w + run * 0.8, y0 + run), Vector2(run * 0.8, y0 + run)]),
			Color(0.13, 0.18, 0.24, 0.38))
		draw_set_transform(Vector2(w * 0.5, y0 + 2), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, w * 0.45, Color(0.10, 0.14, 0.20, 0.28))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Upright ruin card rising from the far edge, torn top edge
		var card_h := minf(rect.size.y * 0.45 + 34.0, 80.0)
		var jag := PackedVector2Array()
		for i in 5:
			jag.append(Vector2(w * i / 4.0, y0 - card_h - (14.0 if i % 2 == 0 else 0.0)))
		var card := PackedVector2Array([Vector2(0, y0), jag[0], jag[1], jag[2], jag[3], jag[4], Vector2(w, y0)])
		var card_shadow := PackedVector2Array()
		for p in card:
			card_shadow.append(p + Vector2(10, 13))
		var face := Color("#dce8ea") if cold else Color("#eadcc4")
		var shade := Color("#a8bcc4") if cold else Color("#d0b99a")
		var lit := Color("#f2f8f8") if cold else Color("#f5ead2")
		var inner := Color("#7d99a3") if cold else Color("#9a8065")
		var crack := Color("#8fa8b2") if cold else Color("#b99f7f")
		draw_colored_polygon(card_shadow, Color(0.13, 0.18, 0.24, 0.45))
		# Fold tabs where the card meets the plane — the pop-up-book anchor
		for tx in [w * 0.18, w * 0.78]:
			draw_colored_polygon(PackedVector2Array([
				Vector2(tx - 10, y0), Vector2(tx + 10, y0),
				Vector2(tx + 14, y0 + 11), Vector2(tx - 14, y0 + 11)]), shade)
		draw_colored_polygon(card, face)
		# White cut-paper edge along the card's left and torn top
		draw_line(Vector2(0, y0), jag[0], Color("#ffffff"), 2.5)
		for i in 4:
			draw_line(jag[i], jag[i + 1], Color("#ffffff"), 2.0)
		# Facet shading: darker right third, lit top strip
		draw_colored_polygon(PackedVector2Array([
			Vector2(w * 0.66, y0 - card_h + 6), Vector2(w, y0 - card_h - 4),
			Vector2(w, y0), Vector2(w * 0.66, y0)]), shade)
		draw_line(jag[0] + Vector2(4, 8), jag[4] + Vector2(-6, 8), lit, 4.0)
		# Broken arch opening + cracks, so cards read as ruins not walls
		var ax := w * 0.5
		draw_colored_polygon(PackedVector2Array([
			Vector2(ax - 11, y0), Vector2(ax - 11, y0 - 20),
			Vector2(ax - 7, y0 - 30), Vector2(ax + 7, y0 - 30),
			Vector2(ax + 11, y0 - 20), Vector2(ax + 11, y0)]), inner)
		draw_line(Vector2(w * 0.2, y0 - card_h * 0.45), Vector2(w * 0.28, y0 - card_h * 0.7), crack, 2.0)
		draw_line(Vector2(w * 0.78, y0 - card_h * 0.3), Vector2(w * 0.74, y0 - card_h * 0.55), crack, 2.0)
		if cold:
			draw_line(jag[1] + Vector2(0, -4), jag[1] + Vector2(0, 8), Color("#eaf6f8"), 3.0)
			draw_line(jag[3] + Vector2(0, -4), jag[3] + Vector2(0, 10), Color("#eaf6f8"), 3.0)

class Crossing:
	extends Area2D
	signal closed(reason: String)
	const HIT_RADIUS := 54.0
	var duration := 8.0
	var time_left := 0.0
	var age := 0.0
	var destination_world := 0
	var is_open := false
	var visual_scale := 0.0
	var vanish := 0.0
	var tear := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	var player: Node2D
	var shape: CollisionShape2D

	func _init() -> void:
		z_index = 8
		monitoring = false
		monitorable = false
		shape = CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = HIT_RADIUS
		shape.shape = circle
		add_child(shape)
		rng.randomize()

	func open(pos: Vector2, target_world: int) -> void:
		position = pos
		destination_world = target_world
		time_left = duration
		age = 0.0
		visual_scale = 0.0
		vanish = 0.0
		tear.clear()
		for i in 28:
			var angle := TAU * i / 28.0
			var radius := 70.0 + sin(angle * 2.0) * 5.0 + rng.randf_range(-15.0, 15.0)
			tear.append(Vector2(cos(angle), sin(angle)) * radius)
		is_open = true
		set_deferred("monitoring", true)
		queue_redraw()

	func close(reason := "closed") -> void:
		if is_open:
			closed.emit(reason)
		is_open = false
		if reason == "crossed":
			vanish = 0.35
		set_deferred("monitoring", false)
		queue_redraw()

	func _process(delta: float) -> void:
		if vanish > 0.0:
			vanish -= delta
			queue_redraw()
		if not is_open:
			return
		age += delta
		time_left -= delta
		var open_part := clampf(age / 0.35, 0.0, 1.0)
		var close_part := clampf(time_left / duration, 0.22, 1.0)
		visual_scale = open_part * close_part
		if time_left <= 0.0:
			close()
		queue_redraw()

	func _draw() -> void:
		if not is_open and vanish <= 0.0:
			return
		var shown_scale := visual_scale
		if not is_open:
			shown_scale *= clampf(vanish / 0.35, 0.0, 1.0)
		var foot := Vector2(0, -position.y * (1.0 - TILT))
		# Faint runner's path converging on the tear
		if is_open and player != null:
			var src := Vector2(player.position.x - position.x, player.position.y * TILT - position.y)
			var mid := (src + foot) * 0.5 + Vector2(0, -30)
			var path_color := Color("#f7e9c9")
			path_color.a = 0.30
			var step := 1.0 / 14.0
			for i in range(0, 14, 2):
				var t0 := i * step
				var t1 := (i + 1) * step
				draw_line(src.bezier_interpolate(src, mid, foot, t0), src.bezier_interpolate(src, mid, foot, t1), path_color, 3.0)
		# Ground zone: hard directional cast shadow + squashed hit ring
		var cast := PackedVector2Array()
		for point in tear:
			var tp := Vector2(point.x, point.y * 1.35) * shown_scale
			cast.append(foot + Vector2(tp.x * 0.5 + tp.length() * 0.35 + 30, tp.y * 0.18 + 20))
		draw_colored_polygon(cast, Color(0.13, 0.18, 0.24, 0.35))
		draw_set_transform(foot, 0.0, Vector2(1.0, TILT))
		draw_circle(Vector2.ZERO, 62.0, Color(0.12, 0.17, 0.22, 0.20))
		if is_open:
			for i in 8:
				var a0 := TAU * i / 8.0
				draw_arc(Vector2.ZERO, HIT_RADIUS, a0 + 0.12, a0 + 0.55, 6, Color(0.15, 0.22, 0.28, 0.55), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Light of the destination world bleeding out onto the ground
		if is_open:
			var glow := Color("#bfe4f2") if destination_world == 1 else Color("#e8906a")
			draw_set_transform(foot, 0.0, Vector2(1.0, TILT))
			glow.a = 0.22
			draw_circle(Vector2.ZERO, 105.0 * shown_scale, glow)
			glow.a = 0.12
			draw_circle(Vector2(18, 14), 150.0 * shown_scale, glow)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			var mist := Color("#eaf8ff") if destination_world == 1 else Color("#e2a172")
			for i in 4:
				var drift := sin(age * 1.7 + i * 1.9) * 14.0
				mist.a = 0.16 - i * 0.02
				draw_set_transform(foot + Vector2(-40 + i * 26 + drift, -4 - i * 3), 0.0, Vector2(1.0, TILT))
				draw_circle(Vector2.ZERO, 22.0 + i * 7, mist)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Upright tear standing on the plane
		var center := foot + Vector2(0, -88.0 * shown_scale)
		if is_open:
			var fraction := clampf(time_left / duration, 0.0, 1.0)
			var ring_color := Color("#e74c3c") if time_left < 2.0 else Color("#f7ead0")
			# Hand-cut wobble so the ring reads as paper, not UI chrome
			var ring := PackedVector2Array()
			var under := PackedVector2Array()
			var span := TAU * fraction
			for i in 30:
				var a := -PI * 0.5 + span * i / 29.0
				var r := 112.0 * shown_scale + sin(a * 9.0) * 3.0
				ring.append(center + Vector2(cos(a), sin(a)) * r)
				under.append(center + Vector2(cos(a), sin(a)) * r + Vector2(2, 3))
			draw_polyline(under, Color(0.12, 0.16, 0.22, 0.55), 7.0)
			draw_polyline(ring, ring_color, 4.0)
		var shadowed := PackedVector2Array()
		var rim := PackedVector2Array()
		var inner := PackedVector2Array()
		for point in tear:
			var p := center + Vector2(point.x, point.y * 1.35) * shown_scale
			shadowed.append(p + Vector2(6, 8))
			rim.append(p)
			inner.append(center + Vector2(point.x, point.y * 1.35) * 0.78 * shown_scale)
		draw_colored_polygon(shadowed, Color(0.13, 0.18, 0.24, 0.35))
		draw_colored_polygon(rim, Color("#f7e9c9"))
		# Inner lip: darker recess ring so the tear reads as a hole, not a sticker
		var lip := PackedVector2Array()
		for point in tear:
			lip.append(center + Vector2(point.x, point.y * 1.35) * 0.9 * shown_scale)
		draw_colored_polygon(lip, Color("#b99f7f") if destination_world == 1 else Color("#8a4a34"))
		var inside := Color("#eaf8ff") if destination_world == 1 else Color("#e2a172")
		draw_colored_polygon(inner, inside)
		var edge := PackedVector2Array()
		for i in tear.size() + 1:
			var tp := tear[i % tear.size()]
			edge.append(center + Vector2(tp.x, tp.y * 1.35) * shown_scale)
		draw_polyline(edge, Color("#9cc8d8") if destination_world == 1 else Color("#c9603e"), 3.0)
		for i in [3, 11, 19, 26]:
			var tp := tear[i]
			var p := center + Vector2(tp.x, tp.y * 1.35) * shown_scale
			draw_line(p, center + Vector2(tp.x, tp.y * 1.35) * 0.92 * shown_scale, Color("#ffffff"), 3.0)
		# Peeled-back paper flaps around the rim — the page is torn open
		for i in [2, 9, 16, 24]:
			var anchor := center + Vector2(tear[i].x, tear[i].y * 1.35) * shown_scale
			var out := Vector2(tear[i].x, tear[i].y * 1.35).normalized()
			var side := Vector2(-out.y, out.x)
			draw_colored_polygon(PackedVector2Array([
				anchor - side * 14, anchor + side * 14,
				anchor + out * (26 + i % 3 * 8)]), Color("#d8c6a8"))
			draw_colored_polygon(PackedVector2Array([
				anchor - side * 14 + Vector2(4, 5), anchor + side * 14 + Vector2(4, 5),
				anchor + out * (26 + i % 3 * 8) + Vector2(4, 5)]), Color(0.13, 0.18, 0.24, 0.30))
		# Recessed destination scene: sky/ground bands + silhouettes inside the tear
		draw_set_transform(center, 0.0, Vector2.ONE * shown_scale)
		draw_line(Vector2(-60, -8), Vector2(60, -8), Color(0.15, 0.22, 0.28, 0.35), 6.0)
		if destination_world == 1:
			draw_line(Vector2(-55, -20), Vector2(55, -20), Color("#bfe4f2"), 8.0)
			_draw_pine(Vector2(-28, 6), 1.0)
			_draw_pine(Vector2(4, 2), 1.25)
			_draw_pine(Vector2(32, 10), 0.8)
			_draw_pine(Vector2(-10, 22), 0.65)
			draw_line(Vector2(-42, 30), Vector2(38, 27), Color("#9cc8d8"), 5.0)
		else:
			draw_line(Vector2(-55, -24), Vector2(55, -24), Color("#f0c090"), 8.0)
			draw_colored_polygon(PackedVector2Array([
				Vector2(-34, 12), Vector2(-34, -6), Vector2(-14, -6), Vector2(-14, 12)]), Color("#b9654a"))
			draw_colored_polygon(PackedVector2Array([
				Vector2(8, 12), Vector2(8, -12), Vector2(26, -12), Vector2(26, 12)]), Color("#a65342"))
			draw_line(Vector2(-44, 20), Vector2(40, 16), Color("#a65342"), 6.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_pine(origin: Vector2, size: float) -> void:
		var points := PackedVector2Array([origin + Vector2(0, -28) * size, origin + Vector2(-16, 9) * size, origin + Vector2(16, 9) * size])
		draw_colored_polygon(points, Color("#315d5a"))
		draw_line(origin + Vector2(0, 5) * size, origin + Vector2(0, 18) * size, Color("#315d5a"), 4.0)

class Player:
	extends CharacterBody2D
	signal dashed
	var walk_speed := 265.0
	var dash_speed := 650.0
	var dash_time := 0.0
	var cooldown := 0.0
	var cooldown_max := 0.78
	var direction := Vector2.RIGHT
	var agent_target := Vector2.INF
	var agent_dash := false
	var last_position := Vector2.INF
	var stuck_time := 0.0
	var avoid_time := 0.0
	var avoid_direction := Vector2.RIGHT
	var avoid_start := Vector2.INF
	var avoid_flipped := false
	var scarf: Array[Vector2] = []
	var cold := false

	func _init() -> void:
		z_index = 12
		var shape := CollisionShape2D.new()
		var capsule := CapsuleShape2D.new()
		capsule.radius = 11.0
		capsule.height = 28.0
		shape.shape = capsule
		add_child(shape)

	var dash_buffer := 0.0

	func _physics_process(delta: float) -> void:
		var input := _input_vector()
		if input.length() > 0.01:
			direction = input.normalized()
		cooldown = maxf(cooldown - delta, 0.0)
		dash_buffer = maxf(dash_buffer - delta, 0.0)
		if Input.is_action_just_pressed("dash"):
			dash_buffer = 0.12
		var wants_dash := agent_dash or dash_buffer > 0.0 or Input.is_action_pressed("dash")
		if wants_dash and cooldown <= 0.0:
			dash_time = 0.17
			cooldown = cooldown_max
			dash_buffer = 0.0
			dashed.emit()
		if dash_time > 0.0:
			dash_time -= delta
			velocity = direction * dash_speed
		else:
			velocity = input * walk_speed
		move_and_slide()
		_update_agent_stuck(delta, input)
		scarf.push_front(global_position)
		if scarf.size() > 13:
			scarf.pop_back()
		queue_redraw()

	func _input_vector() -> Vector2:
		if agent_target != Vector2.INF:
			if avoid_time > 0.0:
				return avoid_direction
			return (agent_target - global_position).normalized()
		return Input.get_vector("move_left", "move_right", "move_up", "move_down")

	func _update_agent_stuck(delta: float, input: Vector2) -> void:
		if agent_target == Vector2.INF:
			stuck_time = 0.0
			avoid_time = 0.0
			last_position = global_position
			return
		var moved := INF if last_position == Vector2.INF else global_position.distance_to(last_position)
		if avoid_time > 0.0:
			avoid_time -= delta
			if avoid_time <= 0.0:
				var escaped := global_position.distance_to(avoid_start) > 14.0
				if not escaped and not avoid_flipped:
					avoid_direction = -avoid_direction
					avoid_start = global_position
					avoid_flipped = true
					avoid_time = 0.65
				else:
					avoid_flipped = false
		elif input.length() > 0.01 and moved < 2.0:
			stuck_time += delta
			if stuck_time > 0.25:
				var to_target := agent_target - global_position
				var side := Vector2(-to_target.y, to_target.x).normalized()
				var collision := get_last_slide_collision()
				if collision != null:
					var tangent := Vector2(-collision.get_normal().y, collision.get_normal().x)
					if tangent.dot(to_target) < 0.0:
						tangent = -tangent
					side = tangent
				avoid_direction = side
				avoid_start = global_position
				avoid_flipped = false
				avoid_time = 0.65
				stuck_time = 0.0
		else:
			stuck_time = 0.0
		last_position = global_position

	func on_world_changed(next_world: int) -> void:
		cold = next_world == 1
		queue_redraw()

	func _draw() -> void:
		# Scarf trail + shadow lie on the tilted ground plane; figure stands upright
		var foot := Vector2(0, -position.y * (1.0 - TILT))
		for i in range(1, scarf.size()):
			var alpha := 1.0 - float(i) / scarf.size()
			draw_line(_proj_local(scarf[i - 1]), _proj_local(scarf[i]), Color(0.78, 0.12, 0.08, alpha * 0.75), 8.0 * alpha + 1.0)
		draw_set_transform(foot, 0.0, Vector2(1.0, TILT))
		draw_circle(Vector2.ZERO, 22.0, Color(0.12, 0.17, 0.22, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Upright traveler: boots, cloak, head, scarf blowing opposite the run
		var bob := sin(Time.get_ticks_msec() / 90.0) * 3.0 if velocity.length() > 40.0 else 0.0
		var squash := 0.8 if dash_time > 0.0 else 1.0
		var hip := foot + Vector2(0, -23.0 * squash)
		var waist := foot + Vector2(0, -44.0 * squash + bob)
		var head := foot + Vector2(0, -58.0 * squash + bob)
		draw_circle(hip + Vector2(-7, 20), 5.5, Color("#263749"))
		draw_circle(hip + Vector2(8, 19), 5.5, Color("#263749"))
		draw_colored_polygon(PackedVector2Array([
			hip + Vector2(-14, 0), hip + Vector2(14, 0),
			waist + Vector2(11, 0), waist + Vector2(-11, 0)]), Color("#263749"))
		draw_circle(head, 11.0, Color("#eadcc4") if not cold else Color("#f7fbfb"))
		var trail := Vector2(-direction.x, 0).normalized() if absf(direction.x) > 0.2 else Vector2.RIGHT
		var sway := sin(Time.get_ticks_msec() / 110.0) * 7.0
		var tip := head + trail * 38.0 + Vector2(0, -11 + sway)
		draw_colored_polygon(PackedVector2Array([
			head + trail * 6 + Vector2(0, 7), tip, tip + Vector2(0, 13)]), Color("#d92719"))
		draw_circle(head + trail * 7 + Vector2(0, 10), 5.5, Color("#d92719"))
		if cooldown > 0.0:
			var ready := 1.0 - cooldown / cooldown_max
			draw_arc(head + Vector2(0, -16), 10.0, -PI * 0.5, -PI * 0.5 + TAU * ready, 24, Color(0.15, 0.22, 0.28, 0.75), 3.0)

	func _proj_local(world_point: Vector2) -> Vector2:
		return Vector2(world_point.x - position.x, world_point.y * TILT - position.y)
