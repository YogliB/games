extends Node2D

const ARENA := Rect2(Vector2(-900, -560), Vector2(1800, 1120))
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
	var args := OS.get_cmdline_user_args()
	agent_mode = args.has("--agent")
	playtest_log = args.has("--playtest")
	rng.seed = int(_arg_value("--seed=", "0"))
	if rng.seed == 0:
		rng.randomize()
	fixed_spawn = _parse_vector(_arg_value("--spawn=", ""), fixed_spawn)
	fixed_crossing = _parse_vector(_arg_value("--crossing=", ""), fixed_crossing)
	fixed_duration = float(_arg_value("--crossing-time=", "0"))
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

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.zoom = Vector2(0.82, 0.82)
	player.add_child(camera)
	camera.make_current()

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
	if playtest_log:
		progress_time += delta
		if progress_time >= 1.0:
			print("PLAYTEST t=%.1f pos=%s moved=%.1f crossing=%s distance=%.1f crossings=%d" % [run_time, player.global_position, player.global_position.distance_to(last_position), crossing.is_open, player.global_position.distance_to(crossing.global_position), crossings_made])
			last_position = player.global_position
			progress_time = 0.0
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
	_play_cue(1)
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
		var target := crossing.get_global_transform_with_canvas().origin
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

	func _init() -> void:
		z_index = -10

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
		if blend < 1.0 and from_index != world_index:
			_draw_world(from_index, 1.0 - blend)
			_draw_world(world_index, blend)
		else:
			_draw_world(world_index, 1.0)

	func _draw_world(index: int, alpha: float) -> void:
		var palette: Array = PALETTES[index]
		var base: Color = palette[0]
		base.a = alpha
		draw_rect(ARENA.grow(1500), base)
		for i in 3:
			var color: Color = palette[i + 1]
			color.a = alpha
			_draw_band(BANDS[index][i], color, alpha)
		for i in 14:
			var x := -1050 + i * 155
			var grain: Color = palette[4]
			grain.a *= alpha
			_draw_grain(Vector2(x, -500 + (i % 5) * 210), grain)

	func _draw_band(points: PackedVector2Array, color: Color, alpha: float) -> void:
		var offset := PackedVector2Array()
		for point in points:
			offset.append(point + Vector2(9, 13))
		draw_colored_polygon(offset, Color(0.13, 0.18, 0.24, 0.10 * alpha))
		draw_colored_polygon(points, color)

	func _draw_grain(pos: Vector2, color: Color) -> void:
		draw_line(pos, pos + Vector2(34, 10), color, 2.0)
		draw_line(pos + Vector2(8, 18), pos + Vector2(42, 28), color, 1.5)

class PaperObstacle:
	extends Node2D
	var rect := Rect2()

	func _draw() -> void:
		draw_rect(Rect2(rect.position + Vector2(10, 14), rect.size), Color(0.12, 0.17, 0.22, 0.26))
		draw_rect(rect, Color("#eadcc4"))
		draw_rect(Rect2(rect.position + Vector2(8, 8), rect.size - Vector2(16, 16)), Color("#d0b99a"))
		draw_rect(Rect2(rect.position + Vector2(8, 8), Vector2(rect.size.x - 16, 8)), Color("#f5ead2"))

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
		if is_open:
			var fraction := clampf(time_left / duration, 0.0, 1.0)
			var ring_color := Color("#e74c3c") if time_left < 2.0 else Color("#f7ead0")
			draw_arc(Vector2.ZERO, 92.0, -PI * 0.5, -PI * 0.5 + TAU * fraction, 48, ring_color, 4.0)
			for i in 8:
				var a0 := TAU * i / 8.0
				draw_arc(Vector2.ZERO, HIT_RADIUS, a0 + 0.12, a0 + 0.55, 6, Color(0.15, 0.22, 0.28, 0.5), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * shown_scale)
		var shadowed := PackedVector2Array()
		var rim := PackedVector2Array()
		var inner := PackedVector2Array()
		for point in tear:
			shadowed.append(point + Vector2(6, 8))
			rim.append(point)
			inner.append(point * 0.78)
		draw_colored_polygon(shadowed, Color(0.13, 0.18, 0.24, 0.35))
		draw_colored_polygon(rim, Color("#f7e9c9"))
		var inside := Color("#eaf8ff") if destination_world == 1 else Color("#e2a172")
		draw_colored_polygon(inner, inside)
		var edge := tear.duplicate()
		edge.append(tear[0])
		draw_polyline(edge, Color("#9cc8d8") if destination_world == 1 else Color("#c9603e"), 3.0)
		for i in [3, 11, 19, 26]:
			var p := tear[i]
			draw_line(p, p * 0.92, Color("#ffffff"), 3.0)
		if destination_world == 1:
			_draw_pine(Vector2(-22, 10), 0.9)
			_draw_pine(Vector2(10, 8), 1.1)
			_draw_pine(Vector2(31, 15), 0.72)
			draw_line(Vector2(-33, 30), Vector2(32, 28), Color("#9cc8d8"), 5.0)
		else:
			draw_line(Vector2(-30, 16), Vector2(28, 10), Color("#a65342"), 7.0)
			draw_rect(Rect2(-24, -2, 48, 10), Color("#d0b99a"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_pine(origin: Vector2, size: float) -> void:
		var points := PackedVector2Array([origin + Vector2(0, -28) * size, origin + Vector2(-16, 9) * size, origin + Vector2(16, 9) * size])
		draw_colored_polygon(points, Color("#315d5a"))
		draw_line(origin + Vector2(0, 5) * size, origin + Vector2(0, 18) * size, Color("#315d5a"), 4.0)

class Player:
	extends CharacterBody2D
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
		for i in range(1, scarf.size()):
			var alpha := 1.0 - float(i) / scarf.size()
			draw_line(to_local(scarf[i - 1]), to_local(scarf[i]), Color(0.78, 0.12, 0.08, alpha * 0.75), 8.0 * alpha + 1.0)
		if cooldown > 0.0:
			var ready := 1.0 - cooldown / cooldown_max
			draw_arc(Vector2(0, 22), 12.0, -PI * 0.5, -PI * 0.5 + TAU * ready, 24, Color(0.15, 0.22, 0.28, 0.7), 3.0)
		draw_circle(Vector2(5, 7), 14.0, Color(0.12, 0.17, 0.22, 0.24))
		draw_circle(Vector2.ZERO, 14.0, Color("#263749"))
		draw_circle(Vector2(4, -4), 7.0, Color("#eadcc4") if not cold else Color("#f7fbfb"))
		draw_line(Vector2.ZERO, direction * 22.0, Color("#263749"), 9.0)
		draw_line(Vector2.ZERO, direction * 22.0, Color("#d92719"), 5.0)
		draw_circle(direction * 10.0, 4.0, Color("#d92719"))
