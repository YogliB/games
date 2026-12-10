extends Node2D

var out_dir := "/Users/yboaronben/dev/oss/games/assets/paper-craft/output/"

func tex(file: String) -> ImageTexture:
	var img := Image.load_from_file(out_dir + file)
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	get_window().size = Vector2i(960, 540)
	var ground_d := tex("ground-desert.png")
	var ground_w := tex("ground-winter.png")
	for x in range(4):
		var sp := Sprite2D.new()
		sp.texture = ground_d if x < 2 else ground_w
		sp.position = Vector2(x * 256 - 128, -200)
		sp.centered = false
		add_child(sp)
	place("ruin-desert-a.png", Vector2(240, 200), 0.8)
	place("ruin-desert-b.png", Vector2(440, 140), 0.8)
	place("ruin-winter-a.png", Vector2(680, 220), 0.8)
	place("ruin-winter-b.png", Vector2(720, 100), 0.6)
	place("tear-rim.png", Vector2(350, 150), 0.75)
	place("traveler.png", Vector2(240, 230), 1.0)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/paper-ingame.png")
	print("shot saved")

func place(file: String, pos: Vector2, s: float) -> void:
	var sp := Sprite2D.new()
	sp.texture = tex(file)
	sp.position = pos
	sp.scale = Vector2(s, s)
	add_child(sp)
