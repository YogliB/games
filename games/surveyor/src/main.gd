extends Node2D

const TILT := 0.62
const WALK_SPEED := 220.0
const ASSETS := "res://assets/clean/"
const DOOR_RADIUS := 60.0
const SUPPLY_DRAIN := 1.2
const RETURN_OPEN_TIME := 25.0
const RETURN_GAP_MIN := 20.0
const RETURN_GAP_MAX := 50.0

const SCENES := {
	"hub": {
		"ground_tint": Color(1, 1, 1),
		"sky_color": Color(0.55, 0.35, 0.22),
		"props": [
			["prop-crate.png", Vector2(-140, 90), 0.35],
			["prop-crate.png", Vector2(-180, 60), 0.35],
			["prop-lantern.png", Vector2(-80, 30), 0.35],
			["prop-lantern.png", Vector2(200, 120), 0.35],
			["prop-signpost.png", Vector2(40, 140), 0.35],
			["prop-bedroll.png", Vector2(-220, 140), 0.35],
			["prop-jug.png", Vector2(-120, 150), 0.35],
		],
		"building": true,
		"door_pos": Vector2(280, -60),
		"spawn": Vector2(0, 0),
		"drains_supplies": false,
	},
	"winter": {
		"ground_tint": Color(0.75, 0.85, 1.0),
		"sky_color": Color(0.45, 0.55, 0.7),
		"props": [
			["prop-crate.png", Vector2(-100, 80), 0.35],
			["prop-signpost.png", Vector2(150, 40), 0.35],
			["prop-bedroll.png", Vector2(-180, 120), 0.35],
		],
		"building": false,
		"door_pos": Vector2(-240, -80),
		"spawn": Vector2(240, 60),
		"drains_supplies": false,
		"chart_points": [
			["frozen-camp", Vector2(-320, 160), "An abandoned camp. Bedroll frozen stiff, supplies left behind - whoever was here left in a hurry, or never left at all."],
			["dead-pines", Vector2(180, -180), "A row of dead pines, snapped at the trunk. Whatever froze this place did it fast."],
			["stone-foundations", Vector2(420, 200), "Stone foundations under the ice. Someone built here, long before the cold."],
			["strange-tracks", Vector2(-80, -240), "Tracks in the snow, too big for anything you know. They end at the crossing site."],
		],
	},
}

var player: Sprite2D
var player_pos := Vector2(0, 0)
var camera: Camera2D
var world: Node2D
var hud: CanvasLayer
var supply_bar: ProgressBar
var door_label: Label
var scene_label: Label

var current_scene := "hub"
var discovered := {}
var chart_markers := []
var toast_label: Label
var supplies := 100.0
var door_state := "open"
var door_timer := 0.0
var rng := RandomNumberGenerator.new()
var agent_mode := false
var agent_state := "to_door"
var playtest := false
var crossings := 0
var elapsed := 0.0
var log_tick := 0.0
var fade: ColorRect
var busy := false

func project(p: Vector2) -> Vector2:
	return Vector2(p.x, p.y * TILT)

func tex(file: String) -> Texture2D:
	var path := ASSETS + file
	if ResourceLoader.exists(path):
		return load(path)
	var abs_path := ProjectSettings.globalize_path(path)
	if not FileAccess.file_exists(abs_path):
		return null
	var img := Image.load_from_file(abs_path)
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	agent_mode = "--agent" in args
	playtest = "--playtest" in args
	var seeded := false
	for arg in args:
		if arg.begins_with("--seed="):
			rng.seed = int(arg.trim_prefix("--seed="))
			seeded = true
	if not seeded:
		rng.randomize()
	hud = CanvasLayer.new()
	add_child(hud)
	supply_bar = ProgressBar.new()
	supply_bar.min_value = 0
	supply_bar.max_value = 100
	supply_bar.size = Vector2(200, 18)
	supply_bar.position = Vector2(20, 20)
	hud.add_child(supply_bar)
	door_label = Label.new()
	door_label.position = Vector2(20, 44)
	hud.add_child(door_label)
	scene_label = Label.new()
	scene_label.position = Vector2(20, 68)
	hud.add_child(scene_label)
	toast_label = Label.new()
	toast_label.position = Vector2(20, 620)
	toast_label.size = Vector2(900, 60)
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(toast_label)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.size = Vector2(1280, 720)
	fade.z_index = 100
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 10
	add_child(fade_layer)
	fade_layer.add_child(fade)
	camera = Camera2D.new()
	camera.zoom = Vector2(1.6, 1.6)
	add_child(camera)
	build_scene(current_scene)
	if "--shot" in args:
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("/tmp/surveyor-shot.png")
		print("shot saved")

func build_scene(name: String) -> void:
	if world != null:
		world.queue_free()
	world = Node2D.new()
	add_child(world)
	var def: Dictionary = SCENES[name]
	var bg := ColorRect.new()
	bg.color = def["sky_color"]
	bg.size = Vector2(6000, 6000)
	bg.position = Vector2(-3000, -3000)
	bg.z_index = -10
	world.add_child(bg)
	var tile_tex := tex("tile-ground-desert.png")
	if tile_tex != null:
		for gx in range(-2, 3):
			for gy in range(-2, 3):
				var tile := Sprite2D.new()
				tile.texture = tile_tex
				tile.centered = false
				tile.scale = Vector2(1, TILT)
				tile.position = project(Vector2(gx * 512, gy * 512))
				tile.z_index = -9
				tile.modulate = def["ground_tint"]
				world.add_child(tile)
	if def["building"]:
		spawn_building(Vector2(-230, -130))
	for entry in def["props"]:
		spawn_prop(entry[0], entry[1], entry[2])
	chart_markers = []
	for point in def.get("chart_points", []):
		spawn_chart_marker(point)
	spawn_door(def["door_pos"])
	player_pos = def["spawn"]
	if player == null:
		player = Sprite2D.new()
		player.texture = tex("02-surveyor.png")
		player.scale = Vector2(2, 2)
		player.z_index = 1
		add_child(player)
	else:
		player.get_parent().remove_child(player)
		add_child(player)
	player.position = project(player_pos)
	camera.position = project(player_pos)
	scene_label.text = name + "  crossings: " + str(crossings)
	door_state = "open" if name == "hub" else "closed"
	door_timer = rng.randf_range(RETURN_GAP_MIN, RETURN_GAP_MAX)

func spawn_building(pos: Vector2) -> void:
	var sp := Sprite2D.new()
	var t := tex("building-waystation.png")
	if t == null:
		return
	var s := 0.4
	sp.texture = t
	sp.scale = Vector2(s, s)
	var foot := project(pos)
	sp.position = foot + Vector2(0, -t.get_height() * s / 2)
	sp.z_index = 0
	world.add_child(sp)

func spawn_prop(file: String, pos: Vector2, s: float) -> void:
	var sp := Sprite2D.new()
	var t := tex(file)
	if t == null:
		return
	sp.texture = t
	sp.scale = Vector2(s, s)
	sp.position = project(pos)
	world.add_child(sp)

func spawn_chart_marker(point: Array) -> void:
	var marker := Node2D.new()
	marker.position = project(point[1])
	var dot := Sprite2D.new()
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(1.0, 0.85, 0.3, 0.9))
	dot.texture = ImageTexture.create_from_image(img)
	dot.scale = Vector2(1, 1) if not discovered.has(point[0]) else Vector2(0.5, 0.5)
	marker.add_child(dot)
	marker.z_index = 0
	world.add_child(marker)
	chart_markers.append({"id": point[0], "pos": point[1], "text": point[2], "node": dot})

var door_sprite: Sprite2D

func spawn_door(pos: Vector2) -> void:
	door_sprite = Sprite2D.new()
	var t := tex("03-crossing-door.png")
	if t == null:
		var img := Image.create(32, 48, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.6, 0.3, 0.9, 0.9))
		t = ImageTexture.create_from_image(img)
	door_sprite.texture = t
	door_sprite.scale = Vector2(1.5, 1.5)
	door_sprite.position = project(pos)
	door_sprite.z_index = 0
	world.add_child(door_sprite)

func door_pos() -> Vector2:
	return SCENES[current_scene]["door_pos"]

func move_player(dir: Vector2, delta: float) -> void:
	if dir != Vector2.ZERO:
		player_pos += dir.normalized() * WALK_SPEED * delta
	player.position = project(player_pos)
	camera.position = project(player_pos)

func input_dir() -> Vector2:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1
	return dir

func agent_dir() -> Vector2:
	if current_scene == "hub":
		return (door_pos() - player_pos).normalized() if player_pos.distance_to(door_pos()) > 10 else Vector2.ZERO
	match agent_state:
		"explore":
			var target := Vector2.ZERO
			var best := 1e9
			for marker in chart_markers:
				if discovered.has(marker["id"]):
					continue
				var d: float = player_pos.distance_to(marker["pos"])
				if d < best:
					best = d
					target = marker["pos"]
			if target != Vector2.ZERO:
				return (target - player_pos).normalized()
			if door_state == "open":
				agent_state = "return"
			return Vector2(sin(elapsed * 0.8), cos(elapsed * 0.6)).normalized()
		"return":
			return (door_pos() - player_pos).normalized() if player_pos.distance_to(door_pos()) > 10 else Vector2.ZERO
	return Vector2.ZERO

func try_cross() -> void:
	if busy:
		return
	if player_pos.distance_to(door_pos()) < DOOR_RADIUS and door_state == "open":
		busy = true
		crossings += 1
		if playtest:
			print("PLAYTEST cross scene=", current_scene, " t=", snapped(elapsed, 0.1), " supplies=", snapped(supplies, 0.1))
		var tween := create_tween()
		tween.tween_property(fade, "color:a", 1.0, 0.4)
		tween.tween_callback(finish_cross)
		tween.tween_property(fade, "color:a", 0.0, 0.4)

func finish_cross() -> void:
	current_scene = "winter" if current_scene == "hub" else "hub"
	if current_scene == "hub":
		supplies = 100.0
	agent_state = "explore"
	elapsed = 0.0
	build_scene(current_scene)
	busy = false

func update_door(delta: float) -> void:
	if current_scene == "hub":
		door_label.text = "crossing: open"
		return
	door_timer -= delta
	if door_timer <= 0:
		if door_state == "closed":
			door_state = "open"
			door_timer = RETURN_OPEN_TIME
			if playtest:
				print("PLAYTEST return-door opened t=", snapped(elapsed, 0.1))
		else:
			door_state = "closed"
			door_timer = rng.randf_range(RETURN_GAP_MIN, RETURN_GAP_MAX)
			if playtest:
				print("PLAYTEST return-door closed t=", snapped(elapsed, 0.1))
	if door_state == "open":
		door_label.text = "return crossing: OPEN " + str(int(door_timer)) + "s"
	else:
		door_label.text = "return crossing: closed"
	if door_sprite != null:
		door_sprite.modulate.a = 1.0 if door_state == "open" else 0.25

func _process(delta: float) -> void:
	elapsed += delta
	log_tick += delta
	var dir := agent_dir() if agent_mode else input_dir()
	move_player(dir, delta)
	try_cross()
	check_chart_points()
	update_door(delta)
	if SCENES[current_scene]["drains_supplies"]:
		supplies = max(0.0, supplies - SUPPLY_DRAIN * delta)
		if supplies <= 0 and not busy:
			busy = true
			if playtest:
				print("PLAYTEST supplies-exhausted t=", snapped(elapsed, 0.1))
			var tween := create_tween()
			tween.tween_property(fade, "color:a", 1.0, 0.8)
			tween.tween_callback(force_home)
			tween.tween_property(fade, "color:a", 0.0, 0.8)
	supply_bar.value = supplies
	if playtest and log_tick >= 1.0:
		log_tick = 0.0
		print("PLAYTEST t=", snapped(elapsed, 0.1), " scene=", current_scene, " pos=", player_pos.round(), " supplies=", snapped(supplies, 0.1), " door=", door_state)

func check_chart_points() -> void:
	for marker in chart_markers:
		if discovered.has(marker["id"]):
			continue
		if player_pos.distance_to(marker["pos"]) < 50.0:
			discovered[marker["id"]] = current_scene
			marker["node"].scale = Vector2(0.5, 0.5)
			marker["node"].modulate.a = 0.5
			toast_label.text = "Charted: " + marker["text"]
			scene_label.text = current_scene + "  charted: " + str(len(discovered)) + "  crossings: " + str(crossings)
			if playtest:
				print("PLAYTEST charted id=", marker["id"], " scene=", current_scene, " t=", snapped(elapsed, 0.1))

func force_home() -> void:
	current_scene = "hub"
	supplies = 100.0
	build_scene("hub")
	busy = false
	if playtest:
		print("PLAYTEST forced-return-to-hub")
