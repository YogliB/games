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
	bg.color = Color(0.72, 0.5, 0.34)
	bg.size = Vector2(4000, 4000)
	bg.position = Vector2(-2000, -2000)
	bg.z_index = -10
	add_child(bg)
	spawn_door(Vector2(280, -60))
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
