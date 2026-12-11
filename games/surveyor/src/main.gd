extends Node2D

const TILT := 0.62
const WALK_SPEED := 220.0
const ASSETS := "res://assets/clean/"

var player: Sprite2D
var player_pos := Vector2(0, 0)
var camera: Camera2D
var ground: Node2D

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
	ground = Node2D.new()
	add_child(ground)
	var bg := ColorRect.new()
	bg.color = Color(0.55, 0.35, 0.22)
	bg.size = Vector2(4000, 4000)
	bg.position = Vector2(-2000, -2000)
	bg.z_index = -10
	add_child(bg)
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
				add_child(tile)
	spawn_door(Vector2(280, -60))
	spawn_building(Vector2(-230, -130))
	spawn_prop("prop-crate.png", Vector2(-140, 90), 0.35)
	spawn_prop("prop-crate.png", Vector2(-180, 60), 0.35)
	spawn_prop("prop-lantern.png", Vector2(-80, 30), 0.35)
	spawn_prop("prop-lantern.png", Vector2(200, 120), 0.35)
	spawn_prop("prop-signpost.png", Vector2(40, 140), 0.35)
	spawn_prop("prop-bedroll.png", Vector2(-220, 140), 0.35)
	spawn_prop("prop-jug.png", Vector2(-120, 150), 0.35)
	player = Sprite2D.new()
	player.texture = tex("02-surveyor.png")
	player.scale = Vector2(2, 2)
	player.z_index = 1
	add_child(player)
	camera = Camera2D.new()
	camera.zoom = Vector2(1.6, 1.6)
	add_child(camera)
	if "--shot" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png("/tmp/surveyor-shot.png")
		print("shot saved")

func spawn_door(pos: Vector2) -> void:
	var door := Sprite2D.new()
	var t := tex("03-crossing-door.png")
	if t == null:
		var img := Image.create(32, 48, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.6, 0.3, 0.9, 0.9))
		t = ImageTexture.create_from_image(img)
	door.texture = t
	door.scale = Vector2(1.5, 1.5)
	door.position = project(pos)
	door.z_index = 0
	add_child(door)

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
	add_child(sp)

func spawn_prop(file: String, pos: Vector2, s: float) -> void:
	var sp := Sprite2D.new()
	var t := tex(file)
	if t == null:
		return
	sp.texture = t
	sp.scale = Vector2(s, s)
	sp.position = project(pos)
	add_child(sp)

func _process(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1
	if dir != Vector2.ZERO:
		player_pos += dir.normalized() * WALK_SPEED * delta
	player.position = project(player_pos)
	camera.position = project(player_pos)
