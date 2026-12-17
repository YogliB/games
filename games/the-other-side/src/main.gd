extends Node3D

const Battle = preload("res://src/battle.gd")
const Battlefield = preload("res://src/battlefield.gd")
const Hud = preload("res://src/hud.gd")
const WorldLabels = preload("res://src/world_labels.gd")

var battle: Battle
var battlefield: Battlefield
var hud: Hud
var labels: WorldLabels
var overlay_layer: CanvasLayer
var ready_complete := false
var selected := -1
var last_selected := -1
var cursor := Vector2i(6, 6)
var cursor_visible := false
var agent_enabled := false
var playtest_seconds := 0.0
var playtest_elapsed := 0.0
var status_timer := 0.0
var agent_timer := 0.0
var screenshot_path := ""
var terminal_logged := false
var screenshot_requested := false

func _ready() -> void:
	if ready_complete:
		return
	ready_complete = true
	_parse_args()
	_setup_input()
	overlay_layer = CanvasLayer.new()
	overlay_layer.layer = 5
	add_child(overlay_layer)
	_new_battle()
	if screenshot_path != "" and not _valid_screenshot_path(screenshot_path):
		printerr("[screenshot] invalid path %s: use a .png file without .. segments" % screenshot_path)
		get_tree().quit(1)
		return
	if screenshot_path != "" and DisplayServer.get_name() == "headless":
		printerr("[screenshot] cannot capture in headless mode; run without --headless")
		get_tree().quit(1)
		return
	if screenshot_path != "" and agent_enabled:
		_fast_forward(25.0)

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
				playtest_seconds = 60.0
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
	_bind(&"select_1", [KEY_1], [], [])
	_bind(&"select_2", [KEY_2], [], [])
	_bind(&"select_3", [KEY_3], [], [])
	_bind(&"cycle", [KEY_TAB], [JOY_BUTTON_RIGHT_SHOULDER], [])
	_bind(&"cancel", [KEY_ESCAPE, KEY_B], [JOY_BUTTON_B], [])
	_bind(&"confirm", [KEY_ENTER], [JOY_BUTTON_A], [])
	_bind(&"restart", [KEY_R], [JOY_BUTTON_START], [])
	_bind(&"toggle_plan", [KEY_SPACE], [JOY_BUTTON_X], [])
	_bind(&"cursor_up", [KEY_UP], [JOY_BUTTON_DPAD_UP], [[JOY_AXIS_LEFT_Y, -1.0]])
	_bind(&"cursor_down", [KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], [[JOY_AXIS_LEFT_Y, 1.0]])
	_bind(&"cursor_left", [KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], [[JOY_AXIS_LEFT_X, -1.0]])
	_bind(&"cursor_right", [KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]])
	_bind(&"cam_pan_left", [KEY_A], [], [])
	_bind(&"cam_pan_right", [KEY_D], [], [])
	_bind(&"cam_pan_up", [KEY_W], [], [])
	_bind(&"cam_pan_down", [KEY_S], [], [])
	_bind(&"cam_rotate_left", [KEY_Q], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_bind(&"cam_rotate_right", [KEY_E], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_bind(&"cam_zoom_in", [KEY_EQUAL], [], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]])
	_bind(&"cam_zoom_out", [KEY_MINUS], [], [[JOY_AXIS_TRIGGER_LEFT, 1.0]])

func _bind(action: StringName, keys: Array[int], buttons: Array[int], axes: Array) -> void:
	if InputMap.has_action(action):
		return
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

func _new_battle() -> void:
	if battlefield != null:
		battlefield.queue_free()
	if labels != null:
		labels.queue_free()
	if hud != null:
		hud.queue_free()
	battle = Battle.new()
	battlefield = Battlefield.new()
	battlefield.battle = battle
	battlefield.selected = selected
	battlefield.cursor = cursor
	battlefield.cursor_visible = cursor_visible
	add_child(battlefield)
	labels = WorldLabels.new()
	labels.battle = battle
	labels.camera = battlefield.camera
	labels.battlefield = battlefield
	overlay_layer.add_child(labels)
	hud = Hud.new()
	hud.battle = battle
	hud.selected = selected
	hud.agent_enabled = agent_enabled
	overlay_layer.add_child(hud)
	terminal_logged = false

func _physics_process(delta: float) -> void:
	if agent_enabled:
		agent_timer += delta
		if agent_timer >= 1.0:
			agent_timer = 0.0
			battle.command_agent()
		if selected >= 0:
			selected = -1
	battle.tick(delta)
	if selected >= 0 and (selected >= battle.allies.size() or not battle.allies[selected].alive()):
		selected = -1
	_sync_views()
	_update_playtest(delta)
	if (battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST) and not terminal_logged:
		terminal_logged = true
		print("[terminal] outcome=%s elapsed=%.1f capture=%.1f hold=%.1f reinforced=%s" % [Battle.Phase.keys()[battle.phase], battle.elapsed, battle.capture, battle.held, str(battle.reinforced)])
		if playtest_seconds > 0.0:
			get_tree().quit()

func _sync_views() -> void:
	battlefield.selected = selected
	battlefield.cursor = cursor
	battlefield.cursor_visible = cursor_visible
	hud.selected = selected

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		cursor_visible = false
		battlefield.hover_tile = battlefield.tile_at(event.position)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel_selection()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_click(event.position)
	elif event.is_action_pressed(&"select_1"):
		_select(0)
	elif event.is_action_pressed(&"select_2"):
		_select(1)
	elif event.is_action_pressed(&"select_3"):
		_select(2)
	elif event.is_action_pressed(&"cycle"):
		_cycle_selection()
	elif event.is_action_pressed(&"cancel"):
		_cancel_selection()
	elif event.is_action_pressed(&"restart"):
		_restart()
	elif event.is_action_pressed(&"toggle_plan"):
		_toggle_plan()
	elif event.is_action_pressed(&"confirm"):
		_confirm_cursor()
	elif event.is_action_pressed(&"cursor_up"):
		_move_cursor(Vector2i(0, -1))
	elif event.is_action_pressed(&"cursor_down"):
		_move_cursor(Vector2i(0, 1))
	elif event.is_action_pressed(&"cursor_left"):
		_move_cursor(Vector2i(-1, 0))
	elif event.is_action_pressed(&"cursor_right"):
		_move_cursor(Vector2i(1, 0))

func _click(point: Vector2) -> void:
	if battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST:
		if hud.restart_rect().has_point(point):
			_restart()
		return
	if hud.plan_rect().has_point(point):
		_toggle_plan()
		return
	if point.y <= 145.0:
		return
	if selected == -1:
		var direct_ally := battlefield.ally_at_point(point)
		if direct_ally >= 0:
			_select(direct_ally)
			return
	var card := hud.card_at(point)
	if card >= 0:
		_select(card)
		return
	if point.y >= 630.0:
		return
	var tile := battlefield.tile_at(point)
	if tile.x < 0:
		return
	cursor = tile
	cursor_visible = false
	if selected >= 0:
		if battle.order(selected, tile):
			selected = -1
		return
	var ally := battlefield.ally_at_tile(tile)
	if ally >= 0:
		_select(ally)

func _select(index: int) -> void:
	if agent_enabled or battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST:
		return
	if index >= 0 and index < battle.allies.size() and battle.allies[index].alive():
		selected = index
		last_selected = index
		cursor = Vector2i(roundi(battle.allies[index].pos.x), roundi(battle.allies[index].pos.y))

func _cycle_selection() -> void:
	for step in range(1, battle.allies.size() + 1):
		var index := (last_selected + step + battle.allies.size()) % battle.allies.size()
		if battle.allies[index].alive():
			_select(index)
			return

func _cancel_selection() -> void:
	selected = -1

func _confirm_cursor() -> void:
	cursor_visible = true
	if battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST:
		_restart()
		return
	if selected < 0:
		var ally := battlefield.ally_at_tile(cursor)
		if ally >= 0:
			_select(ally)
	elif battle.order(selected, cursor):
		selected = -1

func _move_cursor(step: Vector2i) -> void:
	cursor_visible = true
	cursor = Vector2i(clampi(cursor.x + step.x, 0, Battle.SIZE - 1), clampi(cursor.y + step.y, 0, Battle.SIZE - 1))

func _toggle_plan() -> void:
	if agent_enabled or battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST:
		return
	battle.planning = not battle.planning
	if not battle.planning:
		selected = -1

func _restart() -> void:
	selected = -1
	last_selected = -1
	cursor = Vector2i(6, 6)
	cursor_visible = false
	agent_timer = 0.0
	status_timer = 0.0
	playtest_elapsed = 0.0
	_new_battle()

func _fast_forward(seconds: float) -> void:
	var steps := int(seconds * 60.0)
	for i in steps:
		if i % 60 == 0:
			battle.command_agent()
		battle.tick(1.0 / 60.0)
		if battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST:
			break

func _process(_delta: float) -> void:
	if screenshot_path != "" and not screenshot_requested:
		screenshot_requested = true
		_capture_after_draw()

func _capture_after_draw() -> void:
	await RenderingServer.frame_post_draw
	_capture_screenshot()

func _valid_screenshot_path(path: String) -> bool:
	if path.get_extension().to_lower() != "png":
		return false
	return not path.replace("\\", "/").split("/", false).has("..")

func _capture_screenshot() -> void:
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

func _update_playtest(delta: float) -> void:
	if playtest_seconds <= 0.0:
		return
	playtest_elapsed += delta
	status_timer += delta
	if status_timer >= 1.0:
		status_timer = 0.0
		var strengths := []
		for squad in battle.allies:
			strengths.append("%s:%d/6" % [squad.role, max(0, squad.strength())])
		var foes := 0
		for squad in battle.enemies:
			if squad.alive():
				foes += 1
		print("[playtest] t=%.1f phase=%s battle_t=%.1f capture=%.1f hold=%.1f squads=%s enemies=%d crossing=%s reinforced=%s" % [
			playtest_elapsed,
			Battle.Phase.keys()[battle.phase],
			battle.elapsed,
			battle.capture,
			battle.held,
			",".join(strengths),
			foes,
			"open" if battle.crossing_open else "closed",
			str(battle.reinforced),
		])
	if playtest_elapsed >= playtest_seconds:
		print("[playtest] done t=%.1f phase=%s outcome=%s" % [playtest_elapsed, Battle.Phase.keys()[battle.phase], "terminal" if battle.phase == Battle.Phase.WON or battle.phase == Battle.Phase.LOST else "limit"])
		get_tree().quit()
