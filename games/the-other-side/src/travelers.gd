extends Node3D

const Battle = preload("res://src/battle.gd")

const IVORY := Color(0.91, 0.86, 0.72)
const FACE := Color(0.12, 0.085, 0.07)
const COAT := Color(0.78, 0.31, 0.12)
const SCARF := Color(0.91, 0.42, 0.12)
const BOOT := Color(0.075, 0.065, 0.06)
const PACK := Color(0.42, 0.34, 0.24)
const BEDROLL := Color(0.67, 0.59, 0.43)
const RIFLE := Color(0.09, 0.08, 0.075)
const WARDEN := Color(0.15, 0.19, 0.40)
const WARDEN_DARK := Color(0.065, 0.075, 0.17)
const FLASH := Color(1.0, 0.66, 0.18)
const SLOTS := [
	Vector3(-0.37, 0.0, -0.22),
	Vector3(0.0, 0.0, -0.28),
	Vector3(0.37, 0.0, -0.22),
	Vector3(-0.33, 0.0, 0.20),
	Vector3(0.04, 0.0, 0.25),
	Vector3(0.37, 0.0, 0.18),
]

var role := ""
var friendly := true
var figures: Array[Node3D] = []
var materials := {}
var attack_glow: MeshInstance3D

func setup(new_role: String, new_friendly: bool) -> void:
	role = new_role
	friendly = new_friendly
	for i in Battle.FIGURES:
		var figure := Node3D.new()
		figure.name = "Figure%d" % i
		add_child(figure)
		if friendly:
			_build_traveler(figure)
		else:
			_build_warden(figure)
		figure.scale = Vector3.ONE * 1.12
		figures.append(figure)
	attack_glow = _sphere(self, Vector3(0.0, 0.28, -0.42), 0.09, FLASH, Vector3(1.0, 0.65, 1.0), 1.8)
	attack_glow.visible = false

func _material(color: Color, emission := 0.0) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), str(emission)]
	if materials.has(key):
		return materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	material.metallic = 0.0
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	materials[key] = material
	return material

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation = rotation
	node.material_override = _material(color)
	parent.add_child(node)
	return node

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, rotation := Vector3.ZERO, segments := 14) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation = rotation
	node.material_override = _material(color)
	parent.add_child(node)
	return node

func _sphere(parent: Node3D, pos: Vector3, radius: float, color: Color, scale := Vector3.ONE, emission := 0.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.scale = scale
	node.material_override = _material(color, emission)
	parent.add_child(node)
	return node

func _build_traveler(figure: Node3D) -> void:
	var heavy := role == "Heavy"
	var ranger := role == "Rangers"
	var body_width := 0.23 if heavy else 0.15 if ranger else 0.18
	var stance := 0.068 if heavy else 0.048
	var boot_width := 0.067 if heavy else 0.054
	_box(figure, Vector3(-stance, 0.035, 0.0), Vector3(boot_width, 0.07, 0.09), BOOT)
	_box(figure, Vector3(stance, 0.035, 0.0), Vector3(boot_width, 0.07, 0.09), BOOT)
	_box(figure, Vector3(-stance * 0.82, 0.115, 0.0), Vector3(0.046, 0.105, 0.052), COAT.darkened(0.18))
	_box(figure, Vector3(stance * 0.82, 0.115, 0.0), Vector3(0.046, 0.105, 0.052), COAT.darkened(0.18))
	_box(figure, Vector3(0.0, 0.265, 0.0), Vector3(body_width, 0.225, 0.135), COAT)
	_box(figure, Vector3(-body_width * 0.62, 0.275, -0.005), Vector3(0.047, 0.16, 0.052), COAT.darkened(0.05), Vector3(0.0, 0.0, -0.12))
	_box(figure, Vector3(body_width * 0.62, 0.275, -0.005), Vector3(0.047, 0.16, 0.052), COAT.darkened(0.05), Vector3(0.0, 0.0, 0.12))
	_sphere(figure, Vector3(-body_width * 0.65, 0.19, -0.018), 0.025, FACE)
	_sphere(figure, Vector3(body_width * 0.65, 0.19, -0.018), 0.025, FACE)
	_box(figure, Vector3(0.0, 0.392, -0.055), Vector3(0.078, 0.064, 0.032), FACE)
	var brim_tilt := 0.17 if ranger else 0.0
	_cylinder(figure, Vector3(0.0, 0.438, 0.0), 0.112, 0.025, IVORY, Vector3(0.0, 0.0, brim_tilt), 20)
	_sphere(figure, Vector3(0.0, 0.456, 0.0), 0.077, IVORY, Vector3(1.0, 0.62, 1.0))
	var pack_width := 0.105 if ranger else 0.135
	_box(figure, Vector3(0.0, 0.275, 0.093), Vector3(pack_width, 0.17, 0.07), PACK)
	_box(figure, Vector3(0.0, 0.255, -0.086), Vector3(body_width * 0.82, 0.026, 0.026), RIFLE, Vector3(0.0, 0.0, -0.18))
	if role == "Guards":
		_cylinder(figure, Vector3(0.0, 0.382, 0.105), 0.036, 0.22, BEDROLL, Vector3(0.0, 0.0, PI * 0.5), 12)
	elif ranger:
		_box(figure, Vector3(-0.115, 0.365, 0.01), Vector3(0.19, 0.026, 0.045), SCARF, Vector3(0.0, -0.15, 0.12))
	elif heavy:
		_box(figure, Vector3(-body_width * 0.68, 0.155, 0.025), Vector3(0.055, 0.075, 0.065), PACK)
		_box(figure, Vector3(body_width * 0.68, 0.155, 0.025), Vector3(0.055, 0.075, 0.065), PACK)

func _build_warden(figure: Node3D) -> void:
	_box(figure, Vector3(-0.045, 0.04, 0.0), Vector3(0.052, 0.08, 0.082), WARDEN_DARK)
	_box(figure, Vector3(0.045, 0.04, 0.0), Vector3(0.052, 0.08, 0.082), WARDEN_DARK)
	_box(figure, Vector3(-0.035, 0.15, 0.0), Vector3(0.04, 0.15, 0.046), WARDEN_DARK)
	_box(figure, Vector3(0.035, 0.15, 0.0), Vector3(0.04, 0.15, 0.046), WARDEN_DARK)
	_box(figure, Vector3(0.0, 0.34, 0.0), Vector3(0.145, 0.27, 0.105), WARDEN)
	_box(figure, Vector3(-0.095, 0.345, 0.0), Vector3(0.038, 0.19, 0.043), WARDEN.darkened(0.08))
	_box(figure, Vector3(0.095, 0.345, 0.0), Vector3(0.038, 0.19, 0.043), WARDEN.darkened(0.08))
	_box(figure, Vector3(0.0, 0.492, -0.043), Vector3(0.061, 0.064, 0.027), FACE)
	_cylinder(figure, Vector3(0.0, 0.55, 0.0), 0.057, 0.115, WARDEN_DARK, Vector3.ZERO, 16)
	_box(figure, Vector3(0.0, 0.325, -0.068), Vector3(0.18, 0.022, 0.022), RIFLE, Vector3(0.0, 0.0, 0.12))

func update_squad(squad: Battle.Squad, world_pos: Vector3, time: float) -> void:
	visible = squad.alive()
	if not visible:
		return
	position = world_pos
	var moving := not squad.route.is_empty()
	if moving:
		var logical_delta := Vector2(squad.route[0]) - squad.pos
		var direction := Vector3(logical_delta.x, 0.0, logical_delta.y)
		if direction.length_squared() > 0.0001:
			look_at(global_position + direction.normalized(), Vector3.UP)
	var pulse := 1.0 + squad.hit_flash * 0.85
	scale = Vector3.ONE * pulse
	var strength := maxi(0, squad.strength())
	for i in figures.size():
		var figure := figures[i]
		figure.visible = i < strength
		if not figure.visible:
			continue
		var phase := time * (9.0 if moving else 1.7) + float(i) * 0.83
		var sway := sin(phase)
		figure.position = SLOTS[i] + Vector3(0.0, absf(sway) * (0.035 if moving else 0.008), 0.0)
		figure.rotation.x = -0.11 if moving else sway * 0.018
		figure.rotation.z = sway * (0.035 if moving else 0.018)
	attack_glow.visible = squad.attack_flash > 0.0
	if attack_glow.visible:
		var flash_scale := 0.7 + squad.attack_flash * 5.0
		attack_glow.scale = Vector3.ONE * flash_scale
