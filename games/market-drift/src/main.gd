extends Node3D

const Circuit = preload("res://circuit.gd")
const Scenery = preload("res://scenery.gd")
const RaceHud = preload("res://hud.gd")
const FUME_LIMIT := 24
var route := Circuit.new()
var scenery: Scenery
var view: Camera3D
var hud: RaceHud
var cars: Array[Node3D] = []
var smoke: Array[MeshInstance3D] = []
var fume_time: PackedFloat32Array
var smoke_slot := 0
var smoke_clock := 0.0
var running := false
var pilot := false
var pressed := {}
var camera_ready := false
var shot := ""
var capture_time := 2.8
var capture_pending := false
var web_touch := false
var wants_start := false

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--playtest"):
		_run_playtest()
		return
	pilot = args.has("--agent") or (OS.has_feature("web") and bool(JavaScriptBridge.eval("new URLSearchParams(location.search).has('agent')")))
	var shot_index := args.find("--screenshot")
	if shot_index >= 0 and shot_index+1 < args.size():
		shot = args[shot_index+1]
		capture_pending = true
		pilot = true
		var mark := args.find("--at")
		if mark >= 0 and mark+1 < args.size():
			capture_time = clampf(args[mark+1].to_float(),0,90)
		if DisplayServer.get_name() == "headless":
			push_error("Screenshot requires a renderer. Use xvfb-run instead of --headless.")
			get_tree().quit(2)
			return
	_build_scene()
	if pilot:
		running = true
		hud.active = true
	_place_cars()
	_follow_camera(1.0)

func _build_scene() -> void:
	scenery = Scenery.new()
	add_child(scenery)
	scenery.build(route)
	for car in route.cars:
		cars.append(scenery.car(car.id))
	for i in FUME_LIMIT:
		var cloud := scenery.puff(scenery, .25 + (i%4)*.045)
		cloud.visible = false
		smoke.append(cloud)
		fume_time.append(0.0)
	view = Camera3D.new()
	view.fov = 66.0
	view.near = .18
	view.far = 350.0
	view.current = true
	add_child(view)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = RaceHud.new()
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.race = route
	web_touch = OS.has_feature("web") and bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 0"))
	hud.touch = web_touch or DisplayServer.is_touchscreen_available()
	get_window().size_changed.connect(_resize_view)
	_resize_view()

func _resize_view() -> void:
	var window := get_window()
	if web_touch:
		var pixel_ratio := maxf(1.0, float(JavaScriptBridge.eval("window.devicePixelRatio")))
		window.msaa_3d = Viewport.MSAA_DISABLED
		window.scaling_3d_scale = clampf(1.5 / pixel_ratio, 0.5, 1.0)
		var css_size := Vector2i((Vector2(window.size) / pixel_ratio).round())
		if css_size.x > 0 and css_size.y > 0 and window.content_scale_size != css_size:
			pressed.clear()
			window.content_scale_size = css_size
	var aspect := float(window.size.x) / maxf(1.0, window.size.y)
	view.fov = clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(28.0)) / maxf(aspect, 0.1))), 66.0, 105.0)

func _reset() -> void:
	route.reset()
	running = true
	hud.active = true
	camera_ready = false
	for i in smoke.size():
		smoke[i].visible = false
		fume_time[i] = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if hud == null:
		return
	if not event.is_echo() and event.is_action_pressed("race_restart"):
		_reset()
	if event is InputEventScreenTouch:
		hud.touch = true
		if event.pressed:
			for name in RaceHud.TOUCH_ACTIONS:
				if hud.touch_rect(name).has_point(event.position):
					pressed[event.index] = name
					if name == "GAS" and (not running or route.player.place > 0):
						_reset()
					break
		else:
			pressed.erase(event.index)
	elif event is InputEventScreenDrag and pressed.get(event.index) in ["<", ">"]:
		var x: float = event.position.x
		if x < hud.touch_rect("<").end.x:
			pressed[event.index] = "<"
		elif x >= hud.touch_rect(">").position.x:
			pressed[event.index] = ">"

func _input_sample() -> Vector4:
	if pilot:
		return route.pilot()
	var steer := Input.get_axis("race_left", "race_right")
	steer += float(pressed.values().has(">")) - float(pressed.values().has("<"))
	var throttle := maxf(Input.get_action_strength("race_gas"), float(pressed.values().has("GAS")))
	var brake := maxf(Input.get_action_strength("race_brake"), float(pressed.values().has("BRAKE")))
	var drift := Input.is_action_pressed("race_drift") or pressed.values().has("DRIFT")
	var start_or_gas := Input.is_action_pressed("race_start") or throttle > .35
	if start_or_gas and not wants_start and (not running or route.player.place > 0):
		_reset()
	wants_start = start_or_gas
	return Vector4(throttle,brake,clampf(steer,-1,1),float(drift))

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pressed.clear()

func _physics_process(dt: float) -> void:
	if hud == null:
		return
	var controls := _input_sample()
	if running and route.player.place == 0:
		route.advance(controls,dt)
		_update_smoke(dt)
	_place_cars()
	if capture_pending and (route.elapsed >= capture_time or route.player.place > 0):
		capture_pending = false
		_save_frame.call_deferred()

func _process(dt: float) -> void:
	if hud == null:
		return
	hud.held = pressed.values()
	_follow_camera(dt)
	hud.queue_redraw()

func _place_cars() -> void:
	for i in cars.size():
		var data := route.cars[i]
		var dir := route.direction(data.distance)
		var center := route.point(data.distance,data.side) + Vector3.UP*.067
		var pitch := (route.center(data.distance+1.8).y-route.center(data.distance-1.8).y)/3.6
		var facing := dir.rotated(Vector3.UP,-data.yaw) + Vector3.UP * pitch
		cars[i].look_at_from_position(center,center+facing,Vector3.UP)

func _follow_camera(dt: float) -> void:
	var data := route.player
	var car := cars[0]
	var along := route.direction(data.distance-2.5)
	var shoulder := Vector3(-along.z,0,along.x)
	var target := car.position - along*(5.80 + data.speed*.022) + Vector3.UP*2.71 + shoulder*(.66-data.yaw*1.75)
	var ahead := route.point(data.distance+9.6,data.side*.49) + Vector3.UP*1.11
	var smoothing := 1.0 if not camera_ready else 1-exp(-8.0*minf(dt,.1))
	view.position = view.position.lerp(target,smoothing)
	view.look_at(ahead,Vector3.UP)
	camera_ready = true

func _update_smoke(dt: float) -> void:
	var p := route.player
	smoke_clock -= dt
	if (p.drifting or p.boost > 0) and smoke_clock <= 0:
		smoke_clock = .047
		var aft := route.direction(p.distance).rotated(Vector3.UP,-p.yaw)
		var side := Vector3(-aft.z,0,aft.x)
		var puff := smoke[smoke_slot]
		puff.position = route.point(p.distance,p.side)-aft*1.6+side*(-.78 if smoke_slot%2 == 0 else .82)+Vector3.UP*.38
		puff.scale = Vector3.ONE*.68
		puff.visible = true
		fume_time[smoke_slot] = .84
		smoke_slot = (smoke_slot + 1)%smoke.size()
	for i in smoke.size():
		if fume_time[i] <= 0:
			continue
		fume_time[i] = maxf(0,fume_time[i]-dt)
		smoke[i].position.y += dt*.55
		var growth := .80 + (.84-fume_time[i])*1.74
		smoke[i].scale = Vector3(growth,growth*.74,growth)
		smoke[i].visible = fume_time[i] > 0

func _save_frame() -> void:
	await RenderingServer.frame_post_draw
	var error := get_viewport().get_texture().get_image().save_png(shot)
	if error != OK:
		push_error("Could not write screenshot: %s" % shot)
		get_tree().quit(1)
		return
	print("screenshot=", shot, " race=",JSON.stringify(route.result()))
	get_tree().quit()

func _run_playtest() -> void:
	var passed := true
	var recorded_lap := 1
	var position_changed := false
	var initial_position := route.position()
	var tick_count := 0
	for i in int(90.0 / Circuit.STEP):
		route.advance(route.pilot())
		tick_count += 1
		if route.lap() < recorded_lap:
			passed = false
		recorded_lap = route.lap()
		position_changed = position_changed or route.position() != initial_position
		if i % int(5.0 / Circuit.STEP) == 0 or route.player.place > 0:
			print("market-drift ",JSON.stringify(route.result()))
		if route.player.place > 0:
			break
	passed = passed and route.player.place in range(1,7) and recorded_lap == Circuit.LAPS and route.boosts > 0 and route.drift_seconds > 1.0 and position_changed
	var sample := route.result()
	sample["passed"] = passed
	sample["ticks"] = tick_count
	print("playtest ",JSON.stringify(sample))
	get_tree().quit(0 if passed else 1)
