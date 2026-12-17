extends Node3D

const Battle = preload("res://src/battle.gd")

const ROGUE: PackedScene = preload("res://assets/kaykit/Rogue.glb")
const BARBARIAN: PackedScene = preload("res://assets/kaykit/Barbarian.glb")
const HOODED: PackedScene = preload("res://assets/kaykit/Rogue_Hooded.glb")
const KNIGHT: PackedScene = preload("res://assets/kaykit/Knight.glb")
const TUNIC_TEX: Texture2D = preload("res://assets/kaykit/traveler_tunic.png")
const HEAVY_TEX: Texture2D = preload("res://assets/kaykit/traveler_heavy.png")
const WARDEN_TEX: Texture2D = preload("res://assets/kaykit/warden_cloth.png")

const IVORY := Color(0.91, 0.86, 0.72)
const PACK := Color(0.42, 0.34, 0.24)
const BEDROLL := Color(0.67, 0.59, 0.43)
const SCARF := Color(0.91, 0.42, 0.12)
const FLASH := Color(1.0, 0.66, 0.18)
const FIGURE_SCALE := 0.48
const DEATH_LINGER := 1.5
const SLOTS := [
	Vector3(-0.52, 0.0, -0.32),
	Vector3(0.0, 0.0, -0.40),
	Vector3(0.52, 0.0, -0.32),
	Vector3(-0.48, 0.0, 0.30),
	Vector3(0.04, 0.0, 0.36),
	Vector3(0.52, 0.0, 0.28),
]
const HIDE_TRAVELER := ["Knife_Offhand", "1H_Crossbow", "Knife", "Throwable", "Rogue_Cape"]
const HIDE_HEAVY := ["1H_Axe_Offhand", "Barbarian_Round_Shield", "1H_Axe", "Mug", "Barbarian_Hat", "Barbarian_Cape"]
const HIDE_WARDEN := ["Knife_Offhand", "Knife", "Throwable", "2H_Crossbow", "Rogue_Cape"]
const WALK_CLIP := "Walking_A"
const IDLE_CLIP := "Idle"
const DEATH_CLIP := "Death_A"
const ATTACK_CLIPS := {
	"Guards": "1H_Melee_Attack_Slice_Diagonal",
	"Rangers": "2H_Ranged_Shoot",
	"Heavy": "2H_Melee_Attack_Chop",
	"Warden": "1H_Melee_Attack_Slice_Diagonal",
}

var role := ""
var friendly := true
var figures: Array[Node3D] = []
var players: Array[AnimationPlayer] = []
var states: Array[Dictionary] = []
var materials := {}
var attack_glow: MeshInstance3D

func setup(new_role: String, new_friendly: bool) -> void:
	role = new_role
	friendly = new_friendly
	var donor: Node3D = KNIGHT.instantiate()
	var sword := _find_mesh(donor, "1H_Sword")
	var shield := _find_mesh(donor, "Round_Shield")
	var body_material := _body_material()
	for i in Battle.FIGURES:
		var figure := Node3D.new()
		figure.name = "Figure%d" % i
		figure.scale = Vector3.ONE * FIGURE_SCALE
		add_child(figure)
		var character := _build_character(figure, body_material, sword, shield)
		figure.position = SLOTS[i]
		figures.append(figure)
		var player := _find_player(character)
		players.append(player)
		states.append({"mode": "idle", "timer": 0.0})
		if player:
			_normalize_loops(player)
			if player.has_animation(IDLE_CLIP):
				player.play(IDLE_CLIP)
				player.seek(randf() * 1.5)
	donor.free()
	attack_glow = _sphere(self, Vector3(0.0, 0.42, -0.62), 0.11, FLASH, Vector3(1.0, 0.65, 1.0), 1.8)
	attack_glow.visible = false

func _body_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.roughness = 0.9
	material.metallic = 0.0
	if not friendly:
		material.albedo_texture = WARDEN_TEX
	elif role == "Heavy":
		material.albedo_texture = HEAVY_TEX
	else:
		material.albedo_texture = TUNIC_TEX
	return material

func _build_character(figure: Node3D, body_material: StandardMaterial3D, sword: MeshInstance3D, shield: MeshInstance3D) -> Node3D:
	var character: Node3D
	if friendly:
		character = (BARBARIAN if role == "Heavy" else ROGUE).instantiate()
	else:
		character = HOODED.instantiate()
	figure.add_child(character)
	var hidden := HIDE_WARDEN if not friendly else HIDE_HEAVY if role == "Heavy" else HIDE_TRAVELER
	for part in hidden:
		var mesh := _find_mesh(character, part)
		if mesh:
			mesh.visible = false
	if friendly and role == "Guards":
		var crossbow := _find_mesh(character, "2H_Crossbow")
		if crossbow:
			crossbow.visible = false
	_apply_material(character, body_material)
	var skeleton := _find_skeleton(character)
	if skeleton == null:
		return character
	if friendly:
		var head := _bone_attachment(skeleton, "head")
		_cylinder(head, Vector3(0.0, 0.62, 0.02), 0.68, 0.07, IVORY)
		_sphere(head, Vector3(0.0, 0.70, 0.02), 0.34, IVORY, Vector3(1.0, 0.55, 1.0))
		var chest := _bone_attachment(skeleton, "chest")
		if role == "Guards":
			_box(chest, Vector3(0.0, -0.05, -0.42), Vector3(0.52, 0.6, 0.26), PACK)
			_cylinder(chest, Vector3(0.0, 0.38, -0.44), 0.13, 0.72, BEDROLL, Vector3(0.0, 0.0, PI * 0.5))
			_arm(skeleton, sword, "handslot.r")
			_arm(skeleton, shield, "handslot.l")
		elif role == "Rangers":
			_box(chest, Vector3(0.0, -0.05, -0.38), Vector3(0.38, 0.52, 0.2), PACK)
			_box(chest, Vector3(-0.55, 0.42, 0.05), Vector3(0.85, 0.13, 0.06), SCARF, Vector3(0.0, 0.15, -0.22))
		elif role == "Heavy":
			_box(chest, Vector3(0.0, -0.05, -0.44), Vector3(0.56, 0.6, 0.28), PACK)
			_box(chest, Vector3(-0.44, -0.38, 0.08), Vector3(0.26, 0.34, 0.28), PACK)
			_box(chest, Vector3(0.44, -0.38, 0.08), Vector3(0.26, 0.34, 0.28), PACK)
	return character

func _arm(skeleton: Skeleton3D, weapon: MeshInstance3D, slot: String) -> void:
	if weapon == null:
		return
	var attachment := _bone_attachment(skeleton, slot)
	var copy: MeshInstance3D = weapon.duplicate()
	copy.visible = true
	attachment.add_child(copy)
	copy.transform = Transform3D.IDENTITY

func _normalize_loops(player: AnimationPlayer) -> void:
	for clip in player.get_animation_list():
		var animation := player.get_animation(clip)
		if clip == WALK_CLIP or clip == IDLE_CLIP or clip == "Running_A":
			animation.loop_mode = Animation.LOOP_LINEAR
		else:
			animation.loop_mode = Animation.LOOP_NONE

func _bone_attachment(skeleton: Skeleton3D, bone: String) -> BoneAttachment3D:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	return attachment

func _find_mesh(node: Node, label: String) -> MeshInstance3D:
	if node is MeshInstance3D and node.name == label:
		return node
	for child in node.get_children():
		var found := _find_mesh(child, label)
		if found:
			return found
	return null

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found:
			return found
	return null

func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_player(child)
		if found:
			return found
	return null

func _apply_material(node: Node, material: StandardMaterial3D) -> void:
	if node is MeshInstance3D and node.mesh:
		for surface in node.mesh.get_surface_count():
			node.set_surface_override_material(surface, material)
	for child in node.get_children():
		_apply_material(child, material)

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

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, rotation := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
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

func _play(index: int, clip: String, mode: String) -> void:
	var player := players[index]
	if player == null or not player.has_animation(clip):
		return
	if states[index]["mode"] == mode:
		return
	states[index]["mode"] = mode
	player.play(clip)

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
	var pulse := 1.0 + squad.hit_flash * 0.35
	scale = Vector3.ONE * pulse
	var strength := maxi(0, squad.strength())
	var attack_clip: String = ATTACK_CLIPS.get(role, ATTACK_CLIPS["Warden"]) if friendly else ATTACK_CLIPS["Warden"]
	for i in figures.size():
		var figure := figures[i]
		var state: Dictionary = states[i]
		var alive := i < strength
		if not alive and state["mode"] != "dead" and state["mode"] != "dying":
			state["mode"] = "dying"
			state["timer"] = DEATH_LINGER
			var player := players[i]
			if player and player.has_animation(DEATH_CLIP):
				player.play(DEATH_CLIP)
		if state["mode"] == "dying":
			state["timer"] = float(state["timer"]) - get_process_delta_time()
			if float(state["timer"]) <= 0.0:
				state["mode"] = "dead"
				figure.visible = false
			continue
		if state["mode"] == "dead":
			if alive:
				state["mode"] = "idle"
				figure.visible = true
			else:
				continue
		figure.visible = alive
		if not figure.visible:
			continue
		if moving:
			_play(i, WALK_CLIP, "walk")
		elif squad.attack_flash > 0.0:
			_play(i, attack_clip, "attack")
		elif state["mode"] == "attack" and players[i] and players[i].is_playing():
			pass
		else:
			_play(i, IDLE_CLIP, "idle")
	attack_glow.visible = squad.attack_flash > 0.0
	if attack_glow.visible:
		var flash_scale := 0.7 + squad.attack_flash * 5.0
		attack_glow.scale = Vector3.ONE * flash_scale
