extends SceneTree

const Battle = preload("res://src/battle.gd")
const Main = preload("res://src/main.gd")

var failures := 0

func check(name: String, condition) -> void:
	if condition == true:
		print("[pass] ", name)
	else:
		failures += 1
		print("[fail] ", name)

func _initialize() -> void:
	await process_frame
	if call("run_contracts") != true:
		failures += 1
	print("failures=", failures)
	quit(1 if failures > 0 else 0)

func press_action(target: Node, action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	target._unhandled_input(event)

func key_at(target: Node, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	event.pressed = true
	target._unhandled_input(event)

func pad_at(target: Node, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	target._unhandled_input(event)

func click_at(target: Node, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = point
	target._unhandled_input(event)

func run_contracts() -> bool:
	var game := Battle.new()
	game.tick(1.0)
	check("awaits orders", game.elapsed == 0.0)
	check("illegal order", not game.order(0, Vector2i(-1, 0)))
	check("rock order rejected", not game.order(0, Vector2i(4, 3)))
	check("can advance", game.order(0, Battle.STATION))
	for i in 15000:
		if i % 60 == 0:
			game.command_agent()
		game.tick(1.0 / 60.0)
	check("agent wins", game.phase == Battle.Phase.WON and game.reinforced)

	var direct := Battle.new()
	direct.enemies.clear()
	check("direct order starts", direct.order(0, Vector2i(6, 3)))
	direct.tick(0.1)
	var direct_expected := Vector2(7, 6).move_toward(Vector2(6, 3), 0.17)
	check("open ground uses direct line", direct.allies[0].pos.is_equal_approx(direct_expected))
	var fractional := direct.allies[0].pos
	check("reorder in flight starts", direct.order(0, Vector2i(7, 3)))
	direct.tick(0.1)
	var travel := (direct.allies[0].pos - fractional).normalized()
	var intended := (Vector2(7, 3) - fractional).normalized()
	check("reorder continues from exact position", travel.dot(intended) > 0.999)

	var crossing := Battle.new()
	crossing.enemies.clear()
	check("crossing order starts", crossing.order(1, Battle.STATION))
	var entered_blocked := false
	var blocked := [Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 5), Vector2i(4, 6)]
	for i in 720:
		crossing.tick(1.0 / 60.0)
		for tile in blocked:
			if absf(crossing.allies[1].pos.x - tile.x) < 0.49 and absf(crossing.allies[1].pos.y - tile.y) < 0.49:
				entered_blocked = true
		if crossing.allies[1].route.is_empty():
			break
	check("long route reaches station without train siding", crossing.allies[1].pos.distance_to(Vector2(Battle.STATION)) < 0.01 and not entered_blocked)

	var corner := Battle.new()
	corner.enemies.clear()
	corner.allies[0].pos = Vector2(3, 3)
	check("corner order starts", corner.order(0, Vector2i(4, 1)))
	var corner_goal := Vector2i(4, 1)
	check("blocked corner rejects direct graze", not (corner.allies[0].route.size() == 1 and corner.allies[0].route[0] == corner_goal))

	var contested := Battle.new()
	contested.order(0, Battle.STATION)
	contested.allies[0].pos = Vector2(Battle.STATION)
	contested.allies[0].route.clear()
	contested.enemies[0].pos = Vector2(Battle.STATION) + Vector2(1, 0)
	contested.enemies[0].route.clear()
	contested.capture = 5.0
	for i in 15:
		contested.tick(1.0 / 60.0)
	check("contested station paused", is_equal_approx(contested.capture, 5.0))

	var abandoned := Battle.new()
	check("starts", abandoned.order(0, Vector2i(6, 6)))
	abandoned.enemies.clear()
	for squad in abandoned.allies:
		squad.pos = Vector2(6, 6)
		squad.route.clear()
	abandoned.elapsed = 44.99
	abandoned.tick(0.02)
	check("unmanned gate misses refill", abandoned.reserves_checked and not abandoned.reinforced and not abandoned.crossing_open)

	var timeout := Battle.new()
	timeout.order(0, Vector2i(6, 6))
	timeout.elapsed = 239.99
	timeout.tick(0.02)
	check("timeout defeats operation", timeout.phase == Battle.Phase.LOST)

	var chase := Battle.new()
	var sole = chase.enemies[0]
	chase.enemies.clear()
	chase.enemies.append(sole)
	sole.pos = Vector2(Battle.STATION)
	sole.route.clear()
	chase.allies[0].pos = Vector2(3, 1)
	chase.allies[0].route.clear()
	chase.allies[1].pos = Vector2(7, 7)
	chase.allies[1].route.clear()
	chase.allies[2].pos = Vector2(7, 7)
	chase.allies[2].route.clear()
	check("chase fixture starts", chase.order(0, Vector2i(3, 1)))
	for i in 90:
		chase.tick(1.0 / 60.0)
	check("enemy chase reaches melee", chase.allies[0].hp < chase.allies[0].max_hp)

	var hold_reset := Battle.new()
	hold_reset.phase = Battle.Phase.HOLD
	hold_reset.held = 50.0
	hold_reset.enemies.clear()
	for squad in hold_reset.allies:
		squad.pos = Vector2(7, 7)
		squad.route.clear()
	hold_reset.tick(1.0 / 60.0)
	check("lost foothold resets hold", hold_reset.held == 0.0)

	var hold_keep := Battle.new()
	hold_keep.phase = Battle.Phase.HOLD
	hold_keep.held = 50.0
	hold_keep.enemies.clear()
	hold_keep.allies[0].pos = Vector2(Battle.STATION)
	hold_keep.allies[0].route.clear()
	hold_keep.tick(1.0 / 60.0)
	check("occupied foothold keeps hold", hold_keep.held > 50.0)

	var los := Battle.new()
	var shooter := los.allies[1]
	shooter.pos = Vector2(3, 2)
	var behind_train := los._make_squad("Wardens", Vector2i(5, 2))
	var open_target := los._make_squad("Wardens", Vector2i(3, 4))
	var blocked_foes: Array[Battle.Squad] = []
	blocked_foes.append(behind_train)
	var open_foes: Array[Battle.Squad] = []
	open_foes.append(open_target)
	check("train blocks ranger shots", los._nearest_foe(shooter, blocked_foes) == null)
	check("clear line allows ranger shots", los._nearest_foe(shooter, open_foes) == open_target)

	var wave_skip := Battle.new()
	wave_skip.phase = Battle.Phase.HOLD
	wave_skip.enemies.clear()
	wave_skip.allies[0].pos = Vector2(Battle.STATION)
	wave_skip.allies[0].route.clear()
	wave_skip.held = 1.0
	wave_skip.tick(5.0)
	wave_skip.tick(0.1)
	check("wave telegraph survives tick jump", wave_skip.wave_telegraphed[0])

	var self_order := Battle.new()
	check("self order accepted", self_order.order(0, Vector2i(7, 6)))
	check("stationary order keeps engagement", self_order.allies[0].override_timer == 0.0)

	var smoke := Main.new()
	root.add_child(smoke)
	var upper_projection: Vector2 = smoke.battlefield.project(Vector2(6, 4))
	var lower_projection: Vector2 = smoke.battlefield.project(Vector2(6, 5))
	var midpoint_projection: Vector2 = smoke.battlefield.project(Vector2(6, 4.5))
	var guards_screen := smoke.battlefield.screen_position(Vector2(7, 6))
	var station_screen := smoke.battlefield.screen_position(Vector2(Battle.STATION))
	var invalid_screen := smoke.battlefield.screen_position(Vector2(Battle.GATE)) + Vector2(480, 0)
	check("projection smooth between terrace rows", midpoint_projection.is_equal_approx((upper_projection + lower_projection) * 0.5))
	check("isolated guards draw at exact center", smoke.battlefield._squad_center(smoke.battle.allies[0], 0, true).is_equal_approx(smoke.battlefield.project(smoke.battle.allies[0].pos)))
	click_at(smoke, guards_screen)
	click_at(smoke, station_screen)
	smoke._physics_process(0.1)
	check("first order starts battle", smoke.battle.elapsed > 0.0 and smoke.battle.allies[0].pos != Vector2(7, 6))
	var elapsed := smoke.battle.elapsed
	var moving_start := smoke.battle.allies[0].pos
	press_action(smoke, &"select_2")
	smoke._physics_process(0.1)
	check("selection keeps battle at full speed", smoke.selected == 1 and is_equal_approx(smoke.battle.elapsed, elapsed + 0.1) and smoke.battle.allies[0].pos != moving_start)
	elapsed = smoke.battle.elapsed
	press_action(smoke, &"cursor_up")
	press_action(smoke, &"confirm")
	smoke._physics_process(0.1)
	check("cursor order moves squad", smoke.battle.elapsed > elapsed and smoke.battle.allies[1].pos != Vector2(7, 7))
	elapsed = smoke.battle.elapsed
	press_action(smoke, &"select_3")
	click_at(smoke, invalid_screen)
	smoke._physics_process(0.1)
	check("invalid destination keeps selection and time running", smoke.selected == 2 and is_equal_approx(smoke.battle.elapsed, elapsed + 0.1))
	elapsed = smoke.battle.elapsed
	press_action(smoke, &"cancel")
	smoke._physics_process(0.1)
	check("cancel keeps battle running", smoke.selected == -1 and is_equal_approx(smoke.battle.elapsed, elapsed + 0.1))
	press_action(smoke, &"restart")
	key_at(smoke, KEY_SPACE)
	click_at(smoke, guards_screen)
	check("click guards figure selects guards", smoke.selected == 0)
	click_at(smoke, station_screen)
	check("click station orders selected squad", smoke.selected == -1 and not smoke.battle.allies[0].route.is_empty())
	var guards := smoke.battle.allies[0]
	var rangers := smoke.battle.allies[1]
	var heavy := smoke.battle.allies[2]
	var guard_start := guards.pos
	var ranger_start := rangers.pos
	var heavy_start := heavy.pos
	smoke._physics_process(0.1)
	check("orders wait after deselection", smoke.battle.elapsed == 0.0 and guards.pos == guard_start)
	press_action(smoke, &"select_2")
	press_action(smoke, &"cursor_up")
	press_action(smoke, &"confirm")
	press_action(smoke, &"select_1")
	click_at(smoke, smoke.battlefield.project(Vector2(7, 4)))
	smoke._physics_process(0.1)
	check("replanned guards and ranger orders wait", guards.route.back() == Vector2i(7, 4) and rangers.route.back() == Vector2i(7, 6) and smoke.battle.elapsed == 0.0)
	key_at(smoke, KEY_SPACE)
	smoke._physics_process(0.1)
	check("space executes planned orders together", smoke.battle.elapsed > 0.0 and guards.pos != guard_start and rangers.pos != ranger_start and heavy.pos == heavy_start)
	var running_elapsed := smoke.battle.elapsed
	var guard_running := guards.pos
	var ranger_running := rangers.pos
	press_action(smoke, &"select_3")
	key_at(smoke, KEY_SPACE)
	check("manual pause keeps selection", smoke.selected == 2 and smoke.battle.planning)
	press_action(smoke, &"cancel")
	smoke._physics_process(0.1)
	check("cancel leaves planning frozen", smoke.battle.elapsed == running_elapsed and guards.pos == guard_running and rangers.pos == ranger_running)
	pad_at(smoke, JOY_BUTTON_X)
	smoke._physics_process(0.1)
	check("gamepad x resumes previous routes", smoke.battle.elapsed > running_elapsed and guards.pos != guard_running and rangers.pos != ranger_running)
	running_elapsed = smoke.battle.elapsed
	guard_running = guards.pos
	press_action(smoke, &"toggle_plan")
	smoke._physics_process(0.1)
	check("manual pause freezes without selection", smoke.battle.planning and smoke.battle.elapsed == running_elapsed and guards.pos == guard_running)
	click_at(smoke, smoke.hud.plan_rect().get_center())
	check("mouse plan button resumes", not smoke.battle.planning)
	click_at(smoke, smoke.hud.plan_rect().get_center())
	check("mouse plan button pauses", smoke.battle.planning)
	press_action(smoke, &"restart")
	check("restart while paused clears planning", smoke.battle.phase == Battle.Phase.READY and smoke.selected == -1 and not smoke.battle.planning)
	smoke.battle.phase = Battle.Phase.WON
	press_action(smoke, &"toggle_plan")
	check("terminal phase immune to pause toggle", not smoke.battle.planning)
	press_action(smoke, &"restart")
	smoke.agent_enabled = true
	press_action(smoke, &"toggle_plan")
	check("agent immune to pause toggle", not smoke.battle.planning)
	smoke.agent_enabled = false
	press_action(smoke, &"cycle")
	check("gamepad cycle selects living squad", smoke.selected == 0)
	smoke.agent_timer = 0.7
	smoke.playtest_elapsed = 12.0
	press_action(smoke, &"restart")
	check("restart resets agent timers", smoke.agent_timer == 0.0 and smoke.playtest_elapsed == 0.0)
	check("png screenshot path valid", smoke._valid_screenshot_path("/tmp/probe.png"))
	check("non-png screenshot path rejected", not smoke._valid_screenshot_path("/tmp/probe.txt"))
	check("traversal screenshot path rejected", not smoke._valid_screenshot_path("/tmp/../probe.png"))
	smoke.queue_free()

	var defeat := Battle.new()
	defeat.order(0, Battle.STATION)
	for squad in defeat.allies:
		squad.hp = 0.0
	defeat.tick(1.0 / 60.0)
	check("defeat on annihilation", defeat.phase == Battle.Phase.LOST)
	var replay := Battle.new()
	check("fresh replay state", replay.phase == Battle.Phase.READY and replay.allies[0].hp == replay.allies[0].max_hp)
	return true
