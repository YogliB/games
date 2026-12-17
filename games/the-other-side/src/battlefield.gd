extends Node3D

const Battle = preload("res://src/battle.gd")
const TravelerSquad = preload("res://src/travelers.gd")
const GRASS_TEX: Texture2D = preload("res://assets/gen/grass.png")
const ROCK_TEX: Texture2D = preload("res://assets/gen/rock.jpg")
const PAVING_TEX: Texture2D = preload("res://assets/gen/paving.jpg")
const GRAVEL_TEX: Texture2D = preload("res://assets/gen/gravel.jpg")
const TREE_TEX: Texture2D = preload("res://assets/gen/tree_alpha.png")
const SAND_TEX: Texture2D = preload("res://assets/gen/sand.png")

const TILE_M := 2.0
const CAM_PITCH := 0.5333
const CAM_DIST := 33.5
const CAM_FOCUS_Y := 0.65
const ZOOM_MIN := 9.0
const ZOOM_MAX := 22.0
const ZOOM_WHEEL := 1.12
const ZOOM_KEY_RATE := 1.6
const PAN_LIMIT := 5.5
const PAN_RATE := 7.0
const ROTATE_PAD_RATE := 1.9
const ELEVATION_M := 1.4
const CLIFF_BOTTOM := -1.75
const WATER_Y := -0.58
const GRASS_HIGH := Color(0.55, 0.71, 0.58)
const GRASS_MID := Color(0.46, 0.65, 0.53)
const GRASS_LOW := Color(0.38, 0.57, 0.47)
const CLIFF := Color(0.43, 0.33, 0.25)
const CLIFF_DARK := Color(0.30, 0.24, 0.20)
const PAVING := Color(0.66, 0.62, 0.51)
const PAVING_LIGHT := Color(0.75, 0.70, 0.58)
const GRAVEL := Color(0.29, 0.28, 0.25)
const WATER := Color(0.065, 0.33, 0.36)
const LIMESTONE := Color(0.82, 0.76, 0.62)
const LIMESTONE_LIGHT := Color(0.91, 0.85, 0.69)
const VIOLET := Color(0.60, 0.25, 0.96)
const VIOLET_GLOW := Color(0.77, 0.46, 1.0)
const TEAL := Color(0.12, 0.48, 0.46)
const TEAL_DARK := Color(0.06, 0.28, 0.30)
const STEEL := Color(0.15, 0.17, 0.18)
const WOOD := Color(0.25, 0.16, 0.11)
const MUSTARD := Color(0.82, 0.55, 0.12)
const CREAM_STRIPE := Color(0.91, 0.80, 0.55)
const WINDOW := Color(0.08, 0.12, 0.16)
const AMBER := Color(1.0, 0.68, 0.16)
const RED := Color(0.82, 0.14, 0.15)
const TRUNK := Color(0.25, 0.15, 0.10)
const LEAF := Color(0.30, 0.49, 0.35)
const LEAF_LIGHT := Color(0.43, 0.60, 0.40)
const FLOWER := Color(0.94, 0.91, 0.78)
const PAVED_TILES := [
	Vector2i(7, 7), Vector2i(6, 7), Vector2i(7, 6), Vector2i(6, 6), Vector2i(5, 7), Vector2i(7, 5), Vector2i(5, 6), Vector2i(6, 5),
	Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, 2), Vector2i(1, 3), Vector2i(3, 1), Vector2i(2, 0), Vector2i(0, 3),
	Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5), Vector2i(3, 6),
	Vector2i(5, 2), Vector2i(5, 3), Vector2i(5, 4), Vector2i(5, 5), Vector2i(5, 6),
]
const TREES := [Vector2(0.8, 3.1), Vector2(1.6, 4.5), Vector2(3.4, 1.2), Vector2(5.8, 2.1), Vector2(6.7, 4.8), Vector2(2.2, 6.5)]
const FLOWERS_AT := [Vector2(1.8, 2.5), Vector2(2.8, 3.2), Vector2(4.2, 1.7), Vector2(5.2, 5.5), Vector2(6.2, 6.5), Vector2(1.3, 5.2), Vector2(6.8, 3.5)]
const TUFTS := [Vector2(1.2, 2.1), Vector2(1.7, 3.1), Vector2(2.3, 3.8), Vector2(2.6, 1.5), Vector2(3.1, 1.7), Vector2(3.5, 4.7), Vector2(3.7, 5.7), Vector2(4.2, 6.5), Vector2(4.7, 1.4), Vector2(5.1, 3.5), Vector2(5.6, 6.2), Vector2(6.1, 5.1), Vector2(6.4, 3.4), Vector2(6.8, 2.4), Vector2(6.9, 6.8), Vector2(2.0, 6.8), Vector2(1.1, 5.8), Vector2(0.9, 4.5)]
const MAX_ROUTE_BEADS := 150

var battle: Battle
var selected := -1
var cursor := Vector2i(6, 6)
var hover_tile := Vector2i(-1, -1)
var cursor_visible := false
var camera: Camera3D
var materials := {}
var visual_time := 0.0
var cam_yaw := 0.9828
var cam_yaw_target := 0.9828
var zoom := 18.0
var zoom_target := 18.0
var pan_offset := Vector2.ZERO
var pan_target := Vector2.ZERO
var drag_panning := false
var drag_ground := Vector3.ZERO
var tree_billboards: Array[MeshInstance3D] = []
var squad_views := {}
var selection_ring: MeshInstance3D
var selection_disc: MeshInstance3D
var cursor_root: Node3D
var route_beads: Array[MeshInstance3D] = []
var route_flags: Array[Node3D] = []
var warning_markers: Array[MeshInstance3D] = []
var gate_threshold: MeshInstance3D
var gate_open_material: StandardMaterial3D
var gate_closed_material: StandardMaterial3D
var gate_light: OmniLight3D
var station_flag_mesh: MeshInstance3D
var station_ring: MeshInstance3D

func terrain_height(p: Vector2) -> float:
	var row := p.x + p.y
	var low := floorf(row)
	return lerpf(battle.height_at(Vector2(low, 0.0)), battle.height_at(Vector2(low + 1.0, 0.0)), row - low)

func world_position(p: Vector2) -> Vector3:
	return Vector3((p.x - 4.0) * TILE_M, terrain_height(p) * ELEVATION_M, (p.y - 4.0) * TILE_M)

func surface_position(p: Vector2) -> Vector3:
	var position := world_position(p)
	var bridge_x := (p.x - 4.0) * TILE_M
	var bridge_z := (p.y - 4.0) * TILE_M
	if absf(bridge_z) <= 0.48 and absf(bridge_x) <= 4.0:
		var span_lift := 1.52
		if absf(bridge_x) > 1.55:
			span_lift *= clampf((4.0 - absf(bridge_x)) / 2.45, 0.0, 1.0)
		position.y += span_lift
	return position

func screen_position(p: Vector2) -> Vector2:
	if camera == null:
		return Vector2.ZERO
	return camera.unproject_position(world_position(p))

func project(p: Vector2) -> Vector2:
	return screen_position(p)

func tile_at(point: Vector2) -> Vector2i:
	if camera == null:
		return Vector2i(-1, -1)
	var gate_distance := _structure_screen_distance(Battle.GATE, 3.0, point)
	if gate_distance <= 68.0:
		return Battle.GATE
	var station_distance := _structure_screen_distance(Battle.STATION, 1.7, point)
	if station_distance <= 64.0:
		return Battle.STATION
	var best := Vector2i(-1, -1)
	var best_distance := _tile_pick_radius()
	for x in Battle.SIZE:
		for y in Battle.SIZE:
			var tile := Vector2i(x, y)
			if not battle.legal(tile):
				continue
			var distance := screen_position(Vector2(tile)).distance_to(point)
			if distance < best_distance:
				best = tile
				best_distance = distance
	return best

func _tile_pick_radius() -> float:
	var a := screen_position(Vector2(4, 4))
	var b := screen_position(Vector2(5, 4))
	return clampf(a.distance_to(b) * 0.62, 22.0, 38.0)

func _structure_screen_distance(tile: Vector2i, height: float, point: Vector2) -> float:
	var best := INF
	for i in 7:
		var world := world_position(Vector2(tile)) + Vector3(0.0, height * float(i) / 6.0, 0.0)
		best = minf(best, camera.unproject_position(world).distance_to(point))
	return best

func ally_at_point(point: Vector2) -> int:
	var banner_hit := -1
	var body_hit := -1
	var body_distance := INF
	for i in battle.allies.size():
		var squad: Battle.Squad = battle.allies[i]
		if not squad.alive():
			continue
		var anchor := camera.unproject_position(surface_position(squad.pos) + Vector3(0.0, 0.92, 0.0))
		if Rect2(anchor + Vector2(-38, -15), Vector2(22, 16)).has_point(point):
			banner_hit = i
		var body := camera.unproject_position(surface_position(squad.pos) + Vector3(0.0, 0.28, 0.0))
		var distance := body.distance_to(point)
		if distance <= 35.0 and distance < body_distance:
			body_hit = i
			body_distance = distance
	return banner_hit if banner_hit >= 0 else body_hit

func ally_at_tile(tile: Vector2i) -> int:
	for i in battle.allies.size():
		if battle.allies[i].alive() and Vector2i(roundi(battle.allies[i].pos.x), roundi(battle.allies[i].pos.y)) == tile:
			return i
	return -1

func _init() -> void:
	_build_camera()

func _ready() -> void:
	_build_environment()
	_build_water()
	_build_sand_ring()
	_build_terrain()
	_build_tracks()
	_build_gate()
	_build_train()
	_build_footbridge()
	_build_station()
	_build_platform_props()
	_build_vegetation()
	_build_dynamic_markers()

func _material(color: Color, emission := 0.0) -> StandardMaterial3D:
	var key := "%s|%.3f|%s" % [color.to_html(), color.a, str(emission)]
	if materials.has(key):
		return materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	material.metallic = 0.0
	if color.a < 0.99:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	materials[key] = material
	return material

func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, rotation := Vector3.ZERO, emission := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation = rotation
	node.material_override = _material(color, emission)
	parent.add_child(node)
	return node

func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, rotation := Vector3.ZERO, segments := 16, emission := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.rotation = rotation
	node.material_override = _material(color, emission)
	parent.add_child(node)
	return node

func _cone(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, rotation := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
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

func _beam_between(parent: Node3D, a: Vector3, b: Vector3, width: float, height: float, color: Color, emission := 0.0) -> MeshInstance3D:
	var length := a.distance_to(b)
	var node := _box(parent, (a + b) * 0.5, Vector3(width, height, length), color, Vector3.ZERO, emission)
	if length > 0.001:
		node.look_at(b, Vector3.UP)
	return node

func _tinted(color: Color, tile: Vector2i, amount: float) -> Color:
	var n := fposmod(sin(float(tile.x) * 12.9898 + float(tile.y) * 78.233) * 43758.5453, 1.0)
	if n < 0.5:
		return color.darkened((0.5 - n) * amount)
	return color.lightened((n - 0.5) * amount)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "BattleCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 18.0
	camera.v_offset = 0.8
	camera.near = 0.1
	camera.far = 90.0
	camera.current = true
	add_child(camera)
	_update_camera_transform()

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.22, 0.28, 0.52)
	sky_material.sky_horizon_color = Color(0.95, 0.55, 0.39)
	sky_material.sky_curve = 0.16
	sky_material.sky_energy_multiplier = 0.9
	sky_material.ground_horizon_color = Color(0.34, 0.28, 0.34)
	sky_material.ground_bottom_color = Color(0.05, 0.12, 0.18)
	sky_material.ground_curve = 0.18
	sky_material.ground_energy_multiplier = 0.45
	sky_material.use_debanding = true
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 1.05
	environment.ambient_light_sky_contribution = 0.95
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = 1.12
	environment.glow_enabled = true
	environment.glow_intensity = 0.10
	environment.glow_strength = 0.32
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.name = "SunsetSun"
	sun.light_color = Color(1.0, 0.67, 0.43)
	sun.light_energy = 2.15
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.62
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_pancake_size = 28.0
	sun.shadow_bias = 0.035
	sun.rotation_degrees = Vector3(-49.0, -34.0, 0.0)
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.name = "SkyFill"
	fill.light_color = Color(0.48, 0.62, 0.76)
	fill.light_energy = 0.62
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-28.0, 132.0, 0.0)
	add_child(fill)

func _build_water() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(90.0, 90.0)
	var water := MeshInstance3D.new()
	water.name = "Water"
	water.mesh = mesh
	water.position = Vector3(0.0, WATER_Y, 0.0)
	water.material_override = _water_material()
	add_child(water)
	_build_shore_foam()

func _ground_material(tex: Texture2D, tint: Color, tex_scale: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled, diffuse_burley;

uniform sampler2D tex : repeat_disable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tex_scale = 4.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec2 mirror_uv(vec2 uv) {
	return abs(fract((uv + 1.0) * 0.5) * 2.0 - 1.0);
}

void fragment() {
	vec2 uv = mirror_uv(world_pos.xz / tex_scale);
	vec3 color = texture(tex, uv).rgb;
	ALBEDO = color * tint.rgb;
	ROUGHNESS = 0.92;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tex", tex)
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("tex_scale", tex_scale)
	return material

func _cliff_texture_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled, diffuse_burley, vertex_lighting;

uniform sampler2D tex : repeat_disable, filter_linear_mipmap;
uniform float tex_scale = 5.0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

vec2 mirror_uv(vec2 uv) {
	return abs(fract((uv + 1.0) * 0.5) * 2.0 - 1.0);
}

void fragment() {
	vec3 n = abs(world_normal) + vec3(0.001);
	n /= (n.x + n.y + n.z);
	vec2 uv_x = mirror_uv(world_pos.zy / tex_scale);
	vec2 uv_y = mirror_uv(world_pos.xz / tex_scale);
	vec2 uv_z = mirror_uv(world_pos.xy / tex_scale);
	vec3 cx = texture(tex, uv_x).rgb;
	vec3 cy = texture(tex, uv_y).rgb;
	vec3 cz = texture(tex, uv_z).rgb;
	vec3 color = cx * n.x + cy * n.y + cz * n.z;
	ALBEDO = color * COLOR.rgb * vec3(1.08, 0.97, 0.86);
	ROUGHNESS = 0.95;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("tex", ROCK_TEX)
	return material

func _water_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode specular_disabled, diffuse_burley;

uniform vec4 base : source_color = vec4(0.065, 0.33, 0.36, 1.0);
uniform vec4 glint : source_color = vec4(0.16, 0.52, 0.52, 1.0);
uniform vec4 deep : source_color = vec4(0.045, 0.24, 0.28, 1.0);

void fragment() {
	vec2 world = UV * 90.0;
	float slow = TIME * 0.7;
	float band_a = sin(world.x * 1.9 + slow + sin(world.y * 1.3 - slow * 0.7) * 1.8);
	float band_b = sin(world.y * 2.3 - slow * 0.8 + sin(world.x * 1.1 + slow * 0.5) * 1.5);
	float wave = band_a * band_b;
	float glint_mask = smoothstep(0.86, 0.99, wave);
	vec3 color = mix(base.rgb, glint.rgb, glint_mask * 0.6);
	ALBEDO = color;
	ROUGHNESS = 0.85;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _terrain_present(tile: Vector2i) -> bool:
	return battle.legal(tile) or tile in battle.rocks

func _solid_tiles() -> Array:
	var tiles: Array = []
	for x in 9:
		for y in 9:
			var tile := Vector2i(x, y)
			if battle.legal(tile) or tile in battle.rocks:
				tiles.append(tile)
	return tiles

func _build_sand_ring() -> void:
	var sand_mat := _ground_material(SAND_TEX, Color(0.86, 0.76, 0.62), 3.4)
	var skirt := MeshInstance3D.new()
	skirt.name = "SandSkirt"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var width := 1.35
	var drop := 0.72
	var rows := 5
	for tile: Vector2i in _solid_tiles():
		if battle.height_at(Vector2(tile)) > 0.0:
			continue
		var center := world_position(Vector2(tile))
		var top := center.y + 0.062
		for edge in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var neighbor: Vector2i = tile + edge
			if battle.legal(neighbor) and battle.height_at(Vector2(neighbor)) <= 0.0:
				continue
			var outward := Vector2(edge)
			var along := Vector2(-edge.y, edge.x)
			var grid: Array = []
			for r in range(rows + 1):
				var t := float(r) / float(rows)
				var row: Array = []
				for side in [-1.0, 1.0]:
					var spread := 1.0 + t * 0.22
					var wobble := (_erosion_noise(Vector2(tile.x * 7 + side * 3 + edge.x * 5, tile.y * 11 + edge.y * 7)) - 0.5) * 0.22 * t
					var lateral: Vector2 = along * side * TILE_M * 0.5 * spread
					var out_off: Vector2 = outward * (TILE_M * 0.5 + width * t + wobble)
					var p := Vector3(center.x + lateral.x + out_off.x, top - drop * t * t, center.z + lateral.y + out_off.y)
					row.append(p)
				grid.append(row)
			for r in range(rows):
				var a: Vector3 = grid[r][0]
				var b: Vector3 = grid[r][1]
				var c: Vector3 = grid[r + 1][0]
				var d: Vector3 = grid[r + 1][1]
				st.add_vertex(a)
				st.add_vertex(c)
				st.add_vertex(b)
				st.add_vertex(b)
				st.add_vertex(c)
				st.add_vertex(d)
	st.generate_normals()
	skirt.mesh = st.commit()
	skirt.material_override = sand_mat
	add_child(skirt)

func _build_shore_foam() -> void:
	for x in Battle.SIZE:
		for y in Battle.SIZE:
			var tile := Vector2i(x, y)
			if not _terrain_present(tile):
				continue
			for edge_value in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var edge: Vector2i = edge_value
				if _terrain_present(tile + edge):
					continue
				var center := world_position(Vector2(tile))
				var jitter := (fposmod(float(tile.x * 11 + tile.y * 17 + edge.x * 5 + edge.y * 7), 7.0) - 3.0) * 0.12
				var length := 0.52 + fposmod(float(tile.x * 5 + tile.y * 3), 5.0) * 0.08
				if edge.x != 0:
					_box(self, Vector3(center.x + float(edge.x) * 1.10, WATER_Y + 0.025, center.z + jitter), Vector3(0.11, 0.016, length), Color(0.72, 0.88, 0.84, 0.38))
				else:
					_box(self, Vector3(center.x + jitter, WATER_Y + 0.025, center.z + float(edge.y) * 1.10), Vector3(length, 0.016, 0.11), Color(0.72, 0.88, 0.84, 0.38))

func _build_terrain() -> void:
	var terrain := Node3D.new()
	terrain.name = "Terrain"
	add_child(terrain)
	for x in Battle.SIZE:
		for y in Battle.SIZE:
			var tile := Vector2i(x, y)
			if not battle.legal(tile) and not tile in battle.rocks:
				continue
			var top := battle.height_at(Vector2(tile)) * ELEVATION_M
			var center_x := (float(x) - 4.0) * TILE_M
			var center_z := (float(y) - 4.0) * TILE_M
			_textured_top(terrain, tile, Vector3(center_x, top - 0.10, center_z))
	_build_cliffs(terrain)
	_build_boulders(terrain)

func _erosion_noise(p: Vector2) -> float:
	return sin(p.x * 2.17 + p.y * 1.71) * 0.5 + sin(p.x * 4.93 - p.y * 3.77) * 0.3 + sin(p.x * 9.31 + p.y * 7.13) * 0.2

func _cliff_material() -> ShaderMaterial:
	return _cliff_texture_material()

func _build_cliffs(parent: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in Battle.SIZE:
		for y in Battle.SIZE:
			var tile := Vector2i(x, y)
			if not _terrain_present(tile):
				continue
			var height := battle.height_at(Vector2(tile))
			for edge_value in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var edge: Vector2i = edge_value
				var neighbor := tile + edge
				var exposed := true
				var floor_y := CLIFF_BOTTOM - 0.45
				if _terrain_present(neighbor):
					var neighbor_height := battle.height_at(Vector2(neighbor))
					if neighbor_height >= height:
						exposed = false
					else:
						floor_y = neighbor_height * ELEVATION_M - 0.30
				if exposed:
					_emit_cliff_wall(surface, tile, edge, height * ELEVATION_M - 0.02, floor_y)
	surface.generate_normals()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Cliffs"
	mesh_instance.mesh = surface.commit()
	mesh_instance.material_override = _cliff_material()
	parent.add_child(mesh_instance)

func _emit_cliff_wall(surface: SurfaceTool, tile: Vector2i, edge: Vector2i, top_y: float, floor_y: float) -> void:
	var center_x := (float(tile.x) - 4.0) * TILE_M
	var center_z := (float(tile.y) - 4.0) * TILE_M
	var outward := Vector2(float(edge.x), float(edge.y))
	var along := Vector2(-outward.y, outward.x)
	var edge_center := Vector2(center_x, center_z) + outward * (TILE_M * 0.5)
	var drop := top_y - floor_y
	var flare := clampf(drop * 0.42, 0.34, 1.15)
	var horizontal_segments := 6
	var vertical_segments := 4
	var half := TILE_M * 0.5 + 0.16
	var rows: Array = []
	for v in vertical_segments + 1:
		var t := float(v) / float(vertical_segments)
		var row: Array = []
		for h in horizontal_segments + 1:
			var u := float(h) / float(horizontal_segments)
			var lateral := (u - 0.5) * 2.0 * half
			var base := edge_center + along * lateral
			var push := flare * pow(t, 1.3)
			var rough := _erosion_noise(base * 1.9) * 0.34 + _erosion_noise(base * 0.6) * 0.30
			var pos := Vector3(base.x + outward.x * push, lerpf(top_y, floor_y, pow(t, 1.12)), base.y + outward.y * push)
			if v > 0:
				pos.x += outward.x * rough * minf(t * 1.6, 1.0)
				pos.z += outward.y * rough * minf(t * 1.6, 1.0)
				pos.x += along.x * rough * 0.35 * t
				pos.z += along.y * rough * 0.35 * t
				pos.y += _erosion_noise(base * 3.1) * 0.10 * t
			row.append(pos)
		rows.append(row)
	var top_color := Color(1.04, 1.0, 0.96)
	var bottom_color := Color(0.66, 0.62, 0.58)
	for v in vertical_segments:
		var t := (float(v) + 0.5) / float(vertical_segments)
		var face_color := top_color.lerp(bottom_color, t)
		var tint := _erosion_noise(Vector2(float(tile.x * 3 + v), float(tile.y * 5))) * 0.09
		face_color = face_color.lightened(tint) if tint > 0.0 else face_color.darkened(-tint)
		for h in horizontal_segments:
			var a: Vector3 = rows[v][h]
			var b: Vector3 = rows[v][h + 1]
			var c: Vector3 = rows[v + 1][h]
			var d: Vector3 = rows[v + 1][h + 1]
			surface.set_color(face_color)
			surface.add_vertex(a)
			surface.set_color(face_color)
			surface.add_vertex(c)
			surface.set_color(face_color)
			surface.add_vertex(b)
			surface.set_color(face_color)
			surface.add_vertex(b)
			surface.set_color(face_color)
			surface.add_vertex(c)
			surface.set_color(face_color)
			surface.add_vertex(d)

func _build_boulders(parent: Node3D) -> void:
	var placed := 0
	for x in Battle.SIZE:
		for y in Battle.SIZE:
			var tile := Vector2i(x, y)
			if not _terrain_present(tile):
				continue
			for edge_value in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var edge: Vector2i = edge_value
				if _terrain_present(tile + edge):
					continue
				if battle.height_at(Vector2(tile)) > 0.5:
					continue
				var seed := tile.x * 71 + tile.y * 131 + edge.x * 17 + edge.y * 29
				var roll := fposmod(sin(float(seed)) * 43758.5453, 1.0)
				if roll < 0.42:
					continue
				var center_x := (float(tile.x) - 4.0) * TILE_M
				var center_z := (float(tile.y) - 4.0) * TILE_M
				var lateral := (fposmod(sin(float(seed) * 1.7) * 43758.5453, 1.0) - 0.5) * 1.5
				var radius := 0.34 + roll * 0.35
				var pos := Vector3(center_x + float(edge.x) * (1.15 + roll * 0.5), WATER_Y + radius * 0.18, center_z + float(edge.y) * (1.15 + roll * 0.5))
				if edge.x == 0:
					pos.x += lateral
				else:
					pos.z += lateral
				_emit_boulder(parent, pos, radius, seed)
				placed += 1

func _emit_boulder(parent: Node3D, pos: Vector3, radius: float, seed: int) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _boulder_mesh(radius, seed)
	mesh_instance.position = pos
	mesh_instance.rotation.y = float(seed % 31) * 0.2
	var tint := fposmod(sin(float(seed) * 2.3) * 43758.5453, 1.0) * 0.2
	mesh_instance.material_override = _ground_material(ROCK_TEX, Color(1.05 - tint, 1.0 - tint, 0.94 - tint), 1.4)
	parent.add_child(mesh_instance)

func _boulder_mesh(radius: float, seed: int) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lat_segments := 5
	var lon_segments := 8
	var grid: Array = []
	for la in lat_segments + 1:
		var phi := PI * float(la) / float(lat_segments)
		var row: Array = []
		for lo in lon_segments:
			var theta := TAU * float(lo) / float(lon_segments)
			var dir := Vector3(sin(phi) * cos(theta), cos(phi), sin(phi) * sin(theta))
			var n := sin(dir.x * 5.1 + float(seed)) * 0.4 + sin(dir.y * 4.3 + dir.z * 3.7 + float(seed) * 0.7) * 0.6
			var r := radius * (1.0 + n * 0.26)
			var flat := 0.72 + sin(float(seed)) * 0.08
			row.append(Vector3(dir.x * r, dir.y * r * flat, dir.z * r))
		grid.append(row)
	for la in lat_segments:
		for lo in lon_segments:
			var lo2 := (lo + 1) % lon_segments
			var a: Vector3 = grid[la][lo]
			var b: Vector3 = grid[la][lo2]
			var c: Vector3 = grid[la + 1][lo]
			var d: Vector3 = grid[la + 1][lo2]
			if la > 0:
				surface.add_vertex(a)
				surface.add_vertex(c)
				surface.add_vertex(b)
			if la < lat_segments - 1:
				surface.add_vertex(b)
				surface.add_vertex(c)
				surface.add_vertex(d)
	surface.generate_normals()
	return surface.commit()

func _textured_top(parent: Node3D, tile: Vector2i, center: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(TILE_M, 0.20, TILE_M)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = center
	var tint := _tile_top_color(tile)
	var height := battle.height_at(Vector2(tile))
	if tile in battle.rocks:
		node.material_override = _ground_material(GRAVEL_TEX, tint, 3.2)
	elif PAVED_TILES.has(tile):
		node.material_override = _ground_material(PAVING_TEX, tint, 4.5)
	else:
		var scale := 3.6 + height * 0.3
		node.material_override = _ground_material(GRASS_TEX, tint, scale)
	parent.add_child(node)

func _tile_top_color(tile: Vector2i) -> Color:
	var base := GRASS_LOW
	if tile in battle.rocks:
		base = GRAVEL
	elif PAVED_TILES.has(tile):
		base = PAVING if (tile.x + tile.y) % 2 == 0 else PAVING_LIGHT
	else:
		var height := battle.height_at(Vector2(tile))
		if height >= 2.0:
			base = GRASS_HIGH
		elif height >= 1.0:
			base = GRASS_MID
	return _tinted(base, tile, 0.16)

func _track_points() -> Array[Vector3]:
	var logical := [Vector2(7.20, 7.20), Vector2(6.65, 6.65), Vector2(5.75, 6.72), Vector2(4.75, 6.78), Vector2(4.0, 6.45), Vector2(4.0, 1.65)]
	var terraces := [0.0, 0.16, 0.38, 0.68, 1.0, 1.0]
	var points: Array[Vector3] = []
	for i in logical.size():
		var p: Vector2 = logical[i]
		var terrace: float = terraces[i]
		var point := Vector3((p.x - 4.0) * TILE_M, terrace * ELEVATION_M + 0.18, (p.y - 4.0) * TILE_M)
		points.append(point)
	return points

func _build_tracks() -> void:
	var tracks := Node3D.new()
	tracks.name = "Tracks"
	add_child(tracks)
	var points := _track_points()
	for i in range(points.size() - 1):
		_track_segment(tracks, points[i], points[i + 1])
	var end := points[points.size() - 1]
	var direction := (points[points.size() - 1] - points[points.size() - 2]).normalized()
	var side := Vector3(-direction.z, 0.0, direction.x).normalized()
	_beam_between(tracks, end - side * 0.68, end + side * 0.68, 0.16, 0.16, STEEL)
	_beam_between(tracks, end - side * 0.48, end - side * 0.48 + direction * 0.62 + Vector3(0.0, 0.48, 0.0), 0.13, 0.13, STEEL)
	_beam_between(tracks, end + side * 0.48, end + side * 0.48 + direction * 0.62 + Vector3(0.0, 0.48, 0.0), 0.13, 0.13, STEEL)
	_box(tracks, end + Vector3(0.0, 0.18, 0.0), Vector3(1.05, 0.14, 0.16), STEEL)
	_box(tracks, end + Vector3(0.0, 0.27, 0.0), Vector3(0.72, 0.055, 0.17), RED)

func _track_segment(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var direction := (b - a).normalized()
	var flat := Vector3(direction.x, 0.0, direction.z).normalized()
	var side := Vector3(-flat.z, 0.0, flat.x)
	var rise := absf(b.y - a.y)
	var bed_height := minf(0.22, 0.055 + rise * 0.12)
	var bed_width := 1.38 + rise * 0.10
	_beam_between(parent, a - Vector3(0.0, 0.08 + bed_height * 0.35, 0.0), b - Vector3(0.0, 0.08 + bed_height * 0.35, 0.0), bed_width, bed_height, GRAVEL)
	_beam_between(parent, a + side * 0.39, b + side * 0.39, 0.09, 0.09, STEEL)
	_beam_between(parent, a - side * 0.39, b - side * 0.39, 0.09, 0.09, STEEL)
	var length := a.distance_to(b)
	var count := maxi(1, int(length / 0.56))
	for i in range(count + 1):
		var center := a.lerp(b, float(i) / float(count)) - Vector3(0.0, 0.055, 0.0)
		_beam_between(parent, center - side * 0.58, center + side * 0.58, 0.17, 0.065, WOOD)

func _build_gate() -> void:
	var root := Node3D.new()
	root.name = "VioletCrossing"
	root.position = world_position(Vector2(Battle.GATE)) + Vector3(0.0, 0.03, 0.0)
	root.rotation.y = -PI * 0.25
	add_child(root)
	_box(root, Vector3(0.0, 0.09, 0.0), Vector3(2.4, 0.18, 3.9), LIMESTONE.darkened(0.10))
	_box(root, Vector3(-0.18, 0.27, 0.0), Vector3(1.9, 0.18, 3.45), LIMESTONE)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(0.0, 1.55, side * 1.22), Vector3(1.05, 2.95, 0.66), LIMESTONE)
		_box(root, Vector3(-0.08, 1.55, side * 1.22), Vector3(0.72, 2.55, 0.43), LIMESTONE_LIGHT)
		_box(root, Vector3(0.0, 3.08, side * 1.22), Vector3(1.20, 0.24, 0.80), LIMESTONE.darkened(0.04))
	_box(root, Vector3(0.0, 3.18, 0.0), Vector3(1.24, 0.74, 3.10), LIMESTONE)
	_box(root, Vector3(-0.08, 3.64, 0.0), Vector3(1.02, 0.22, 3.30), LIMESTONE_LIGHT)
	_box(root, Vector3(-0.12, 2.98, 0.0), Vector3(0.16, 0.26, 0.72), TEAL_DARK)
	for side_value in [-1.0, 1.0]:
		var side: float = side_value
		_box(root, Vector3(0.55, 1.02, side * 1.22), Vector3(0.045, 0.08, 0.42), LIMESTONE_LIGHT)
		_box(root, Vector3(0.55, 1.82, side * 1.22), Vector3(0.045, 0.08, 0.42), LIMESTONE_LIGHT)
		_box(root, Vector3(0.55, 2.34, side * 1.22), Vector3(0.045, 0.26, 0.08), TEAL_DARK)
	_cylinder(root, Vector3(0.64, 3.20, 0.0), 0.17, 0.045, TEAL, Vector3(0.0, 0.0, PI * 0.5), 20)
	_cylinder(root, Vector3(0.67, 3.20, 0.0), 0.08, 0.035, VIOLET_GLOW, Vector3(0.0, 0.0, PI * 0.5), 16, 0.65)
	_box(root, Vector3(-0.76, 0.055, 0.0), Vector3(1.55, 0.018, 1.72), Color(0.62, 0.28, 0.95, 0.28), Vector3.ZERO, 0.35)
	gate_open_material = StandardMaterial3D.new()
	gate_open_material.albedo_color = VIOLET
	gate_open_material.roughness = 0.35
	gate_open_material.emission_enabled = true
	gate_open_material.emission = VIOLET_GLOW
	gate_open_material.emission_energy_multiplier = 1.45
	gate_closed_material = StandardMaterial3D.new()
	gate_closed_material.albedo_color = Color(0.12, 0.12, 0.18)
	gate_closed_material.roughness = 0.95
	var threshold_mesh := BoxMesh.new()
	threshold_mesh.size = Vector3(0.10, 2.50, 1.76)
	gate_threshold = MeshInstance3D.new()
	gate_threshold.mesh = threshold_mesh
	gate_threshold.position = Vector3(-0.46, 1.43, 0.0)
	gate_threshold.material_override = gate_open_material
	root.add_child(gate_threshold)
	gate_light = OmniLight3D.new()
	gate_light.light_color = VIOLET_GLOW
	gate_light.light_energy = 1.25
	gate_light.omni_range = 5.5
	gate_light.position = Vector3(-0.45, 1.3, 0.0)
	root.add_child(gate_light)

func _build_train() -> void:
	var train := Node3D.new()
	train.name = "AbandonedTrain"
	add_child(train)
	var roof_grey := Color(0.40, 0.36, 0.32)
	var underbody := Color(0.10, 0.10, 0.11)
	for logical_y in [2, 3, 4, 5, 6]:
		var base := world_position(Vector2(4, logical_y))
		var car := Node3D.new()
		car.position = base
		train.add_child(car)
		_box(car, Vector3(0.0, 0.34, 0.0), Vector3(0.92, 0.22, 1.86), underbody)
		for axle in [-0.58, 0.58]:
			_box(car, Vector3(0.0, 0.26, axle), Vector3(0.98, 0.20, 0.44), STEEL.darkened(0.25))
			for side in [-1.0, 1.0]:
				for wheel in [-0.13, 0.13]:
					_cylinder(car, Vector3(side * 0.49, 0.22, axle + wheel), 0.12, 0.08, STEEL.darkened(0.1), Vector3(0.0, 0.0, PI * 0.5), 12)
		_box(car, Vector3(0.0, 0.80, 0.0), Vector3(1.20, 0.86, 1.98), MUSTARD)
		_box(car, Vector3(0.0, 1.25, 0.0), Vector3(1.10, 0.16, 1.94), roof_grey)
		_box(car, Vector3(0.0, 1.35, 0.0), Vector3(0.86, 0.08, 1.80), roof_grey.lightened(0.1))
		for vent_z in [-0.52, 0.18, 0.66]:
			_box(car, Vector3(0.0, 1.42, vent_z), Vector3(0.30, 0.045, 0.22), roof_grey.darkened(0.15))
		_box(car, Vector3(-0.28, 1.44, -0.10), Vector3(0.22, 0.05, 0.30), roof_grey.darkened(0.05))
		for side in [-1.0, 1.0]:
			_box(car, Vector3(side * 0.614, 0.58, 0.0), Vector3(0.025, 0.11, 1.76), CREAM_STRIPE)
			for window_z in [-0.72, -0.36, 0.12, 0.60]:
				_box(car, Vector3(side * 0.612, 0.92, window_z), Vector3(0.025, 0.28, 0.26), WINDOW)
				_box(car, Vector3(side * 0.610, 0.92, window_z), Vector3(0.022, 0.34, 0.32), CREAM_STRIPE.darkened(0.28))
			_box(car, Vector3(side * 0.612, 0.86, -0.12), Vector3(0.025, 0.62, 0.30), MUSTARD.darkened(0.09))
			_box(car, Vector3(side * 0.616, 0.86, -0.12), Vector3(0.012, 0.58, 0.02), MUSTARD.darkened(0.3))
			_box(car, Vector3(side * 0.612, 0.92, -0.12), Vector3(0.026, 0.22, 0.20), WINDOW)
		var nose_z := 0.0
		if logical_y == 2:
			nose_z = -1.0
		elif logical_y == 6:
			nose_z = 1.0
		if nose_z != 0.0:
			_box(car, Vector3(0.0, 0.62, nose_z * 0.995), Vector3(1.10, 0.42, 0.10), MUSTARD.darkened(0.04))
			_box(car, Vector3(0.0, 0.98, nose_z * 1.02), Vector3(1.02, 0.34, 0.06), WINDOW, Vector3(nose_z * -0.42, 0.0, 0.0))
			_cylinder(car, Vector3(-0.32, 0.54, nose_z * 1.06), 0.055, 0.05, CREAM_STRIPE, Vector3(PI * 0.5, 0.0, 0.0), 12)
			_cylinder(car, Vector3(0.32, 0.54, nose_z * 1.06), 0.055, 0.05, CREAM_STRIPE, Vector3(PI * 0.5, 0.0, 0.0), 12)
		else:
			_box(car, Vector3(0.0, 0.68, -0.985), Vector3(0.68, 0.26, 0.06), WINDOW)
			_box(car, Vector3(0.0, 0.68, 0.985), Vector3(0.68, 0.26, 0.06), WINDOW)

func _build_footbridge() -> void:
	var bridge := Node3D.new()
	bridge.name = "Footbridge"
	add_child(bridge)
	var ground := world_position(Vector2(4, 4)).y
	var deck_y := ground + 1.52
	_box(bridge, Vector3(0.0, deck_y, 0.0), Vector3(3.25, 0.14, 0.86), LIMESTONE.darkened(0.06))
	for side_value in [-1.0, 1.0]:
		var side: float = side_value
		for i in 7:
			var x := side * (1.58 + float(i) * 0.40)
			var y := deck_y - 0.08 - float(i) * 0.22
			_box(bridge, Vector3(x, y, 0.0), Vector3(0.43, 0.12, 0.86), LIMESTONE)
		var outer_x := side * 4.0
		var inner_x := side * 1.42
		for z_value in [-0.48, 0.48]:
			var z: float = z_value
			_beam_between(bridge, Vector3(outer_x, ground + 0.55, z), Vector3(inner_x, deck_y + 0.48, z), 0.045, 0.045, STEEL)
			for step in 4:
				var t := float(step) / 3.0
				var x := lerpf(outer_x, inner_x, t)
				var y := lerpf(ground + 0.18, deck_y + 0.34, t)
				_cylinder(bridge, Vector3(x, y, z), 0.025, 0.46, STEEL, Vector3.ZERO, 8)
	for z_value in [-0.48, 0.48]:
		var z: float = z_value
		_beam_between(bridge, Vector3(-1.42, deck_y + 0.48, z), Vector3(1.42, deck_y + 0.48, z), 0.045, 0.045, STEEL)

func _build_station() -> void:
	var root := Node3D.new()
	root.name = "StationCheckpoint"
	root.position = world_position(Vector2(Battle.STATION)) + Vector3(0.0, 0.04, 0.0)
	root.rotation.y = -PI * 0.25
	add_child(root)
	_box(root, Vector3(-0.22, 0.42, 0.0), Vector3(1.28, 0.78, 0.98), LIMESTONE_LIGHT)
	_box(root, Vector3(0.58, 0.34, 0.52), Vector3(0.72, 0.62, 0.72), LIMESTONE)
	_box(root, Vector3(-0.56, 0.91, 0.0), Vector3(0.82, 0.13, 1.16), TEAL, Vector3(0.0, 0.0, 0.30))
	_box(root, Vector3(-0.02, 0.91, 0.0), Vector3(0.82, 0.13, 1.16), TEAL_DARK, Vector3(0.0, 0.0, -0.30))
	_box(root, Vector3(0.44, 0.72, 0.52), Vector3(0.52, 0.11, 0.88), TEAL, Vector3(0.0, 0.0, 0.24))
	_box(root, Vector3(0.73, 0.72, 0.52), Vector3(0.52, 0.11, 0.88), TEAL_DARK, Vector3(0.0, 0.0, -0.24))
	_box(root, Vector3(-0.48, 0.43, -0.51), Vector3(0.28, 0.30, 0.035), WINDOW)
	_box(root, Vector3(0.12, 0.43, -0.51), Vector3(0.24, 0.30, 0.035), WINDOW)
	_box(root, Vector3(-0.18, 0.30, 0.51), Vector3(0.28, 0.52, 0.035), WOOD)
	_cylinder(root, Vector3(-0.72, 1.28, -0.25), 0.022, 1.05, STEEL, Vector3.ZERO, 8)
	_sphere(root, Vector3(-0.72, 1.84, -0.25), 0.055, RED, Vector3.ONE, 0.7)
	_cylinder(root, Vector3(0.88, 0.70, -0.34), 0.018, 1.05, STEEL, Vector3.ZERO, 8)
	station_flag_mesh = _box(root, Vector3(1.02, 1.10, -0.34), Vector3(0.30, 0.17, 0.025), RED)
	_cylinder(root, Vector3(-0.95, 0.57, 0.48), 0.016, 0.82, STEEL, Vector3.ZERO, 8)
	_box(root, Vector3(-0.82, 0.89, 0.48), Vector3(0.25, 0.13, 0.022), CREAM_STRIPE)
	var torus := TorusMesh.new()
	torus.inner_radius = 0.66
	torus.outer_radius = 0.78
	torus.rings = 10
	torus.ring_segments = 36
	station_ring = MeshInstance3D.new()
	station_ring.mesh = torus
	station_ring.position = Vector3(0.0, 0.05, 0.0)
	station_ring.material_override = _material(AMBER, 0.35)
	root.add_child(station_ring)

func _build_platform_props() -> void:
	_shelter(Vector2(3.15, 3.25), 0.0)
	_shelter(Vector2(4.95, 5.35), 0.0)
	_bench(Vector2(3.25, 5.25), PI * 0.5)
	_bench(Vector2(4.75, 2.75), PI * 0.5)
	_bench(Vector2(6.25, 6.25), -PI * 0.25)
	_lamp(Vector2(3.15, 2.15))
	_lamp(Vector2(5.15, 5.95))
	_lamp(Vector2(6.35, 5.35))
	_clock(Vector2(3.30, 4.50))
	_sign(Vector2(3.1, 4.35), "PLATFORM")
	_sign(Vector2(5.1, 3.15), "SIDING")
	_crates(Vector2(3.45, 2.55))
	_crates(Vector2(5.65, 4.45))
	_crates(Vector2(2.65, 4.85))
	_barrels(Vector2(4.35, 2.35))
	_barrels(Vector2(3.05, 5.65))
	_scatter_stones()


func _crates(logical: Vector2) -> void:
	var root := Node3D.new()
	root.position = world_position(logical)
	root.rotation.y = fposmod(logical.x * 13.7 + logical.y * 7.1, TAU)
	add_child(root)
	_box(root, Vector3(0.0, 0.14, 0.0), Vector3(0.30, 0.28, 0.30), WOOD.lightened(0.12))
	_box(root, Vector3(0.20, 0.11, 0.14), Vector3(0.24, 0.22, 0.24), WOOD.lightened(0.04))
	_box(root, Vector3(0.02, 0.35, 0.02), Vector3(0.22, 0.20, 0.22), WOOD.lightened(0.20))

func _barrels(logical: Vector2) -> void:
	var root := Node3D.new()
	root.position = world_position(logical)
	add_child(root)
	_cylinder(root, Vector3(0.0, 0.19, 0.0), 0.13, 0.38, WOOD.darkened(0.05), Vector3.ZERO, 12)
	_cylinder(root, Vector3(0.24, 0.16, 0.08), 0.11, 0.32, WOOD.lightened(0.06), Vector3.ZERO, 12)

func _scatter_stones() -> void:
	var seed := 0
	for x in 9:
		for y in 9:
			var tile := Vector2i(x, y)
			if not battle.legal(tile) or PAVED_TILES.has(tile) or tile in battle.rocks:
				continue
			var roll := fposmod(sin(float(x * 31 + y * 57)) * 43758.5453, 1.0)
			if roll > 0.30:
				continue
			seed += 1
			var jx := (fposmod(float(seed) * 0.613, 1.0) - 0.5) * 1.2
			var jz := (fposmod(float(seed) * 0.377, 1.0) - 0.5) * 1.2
			var base := world_position(Vector2(tile))
			base.x += jx
			base.z += jz
			base.y += 0.05
			var s := 0.07 + fposmod(float(seed) * 0.491, 1.0) * 0.09
			_sphere(self, base, s, Color(0.62, 0.58, 0.52), Vector3(1.25, 0.6, 1.0))

func _shelter(logical: Vector2, angle: float) -> void:
	var root := Node3D.new()
	root.position = world_position(logical)
	root.rotation.y = angle
	add_child(root)
	for x in [-0.62, 0.62]:
		for z in [-0.62, 0.62]:
			_cylinder(root, Vector3(x, 0.48, z), 0.028, 0.96, STEEL, Vector3.ZERO, 8)
	for i in 5:
		var x := -0.56 + float(i) * 0.28
		var arch := 0.94 + (1.0 - absf(float(i) - 2.0) / 2.0) * 0.28
		var tilt := (float(i) - 2.0) * -0.28
		_box(root, Vector3(x, arch, 0.0), Vector3(0.30, 0.06, 1.55), LIMESTONE_LIGHT, Vector3(0.0, 0.0, tilt))
	_box(root, Vector3(0.0, 1.02, 0.0), Vector3(1.08, 0.035, 1.48), TEAL_DARK)
	_box(root, Vector3(0.0, 0.38, 0.0), Vector3(1.05, 0.08, 0.34), WOOD)
	_box(root, Vector3(0.0, 0.58, 0.16), Vector3(1.05, 0.30, 0.06), WOOD)

func _bench(logical: Vector2, angle: float) -> void:
	var root := Node3D.new()
	root.position = world_position(logical)
	root.rotation.y = angle
	add_child(root)
	_box(root, Vector3(0.0, 0.23, 0.0), Vector3(0.86, 0.075, 0.25), WOOD)
	_box(root, Vector3(0.0, 0.40, 0.12), Vector3(0.86, 0.25, 0.055), WOOD)
	for x in [-0.31, 0.31]:
		_box(root, Vector3(x, 0.11, 0.0), Vector3(0.055, 0.22, 0.18), STEEL)

func _lamp(logical: Vector2) -> void:
	var root := Node3D.new()
	root.position = world_position(logical)
	add_child(root)
	_cylinder(root, Vector3(0.0, 0.58, 0.0), 0.025, 1.16, STEEL, Vector3.ZERO, 10)
	_sphere(root, Vector3(0.0, 1.20, 0.0), 0.09, Color(1.0, 0.72, 0.35), Vector3(1.0, 1.15, 1.0), 0.9)
	_cylinder(root, Vector3(0.0, 1.30, 0.0), 0.11, 0.035, STEEL, Vector3.ZERO, 12)

func _clock(logical: Vector2) -> void:
	var root := Node3D.new()
	root.position = world_position(logical)
	root.rotation.y = -PI * 0.25
	add_child(root)
	_cylinder(root, Vector3(0.0, 0.56, 0.0), 0.025, 1.12, STEEL, Vector3.ZERO, 10)
	_cylinder(root, Vector3(0.0, 1.22, -0.02), 0.23, 0.04, LIMESTONE_LIGHT, Vector3(PI * 0.5, 0.0, 0.0), 24)
	_cylinder(root, Vector3(0.0, 1.22, 0.0), 0.25, 0.028, STEEL, Vector3(PI * 0.5, 0.0, 0.0), 24)
	_box(root, Vector3(0.0, 1.25, -0.052), Vector3(0.022, 0.14, 0.012), STEEL, Vector3(0.0, 0.0, -0.25))
	_box(root, Vector3(0.045, 1.20, -0.053), Vector3(0.11, 0.018, 0.012), STEEL, Vector3(0.0, 0.0, 0.25))

func _sign(logical: Vector2, label: String) -> void:
	var root := Node3D.new()
	root.name = label
	root.position = world_position(logical)
	root.rotation.y = -PI * 0.25
	add_child(root)
	_cylinder(root, Vector3(0.0, 0.55, 0.0), 0.022, 1.10, STEEL, Vector3.ZERO, 8)
	_box(root, Vector3(0.0, 0.95, 0.0), Vector3(0.64, 0.22, 0.035), TEAL_DARK)
	_box(root, Vector3(0.0, 0.95, -0.021), Vector3(0.54, 0.12, 0.012), CREAM_STRIPE)

func _build_vegetation() -> void:
	for p in TREES:
		_tree(p)
	for p in TUFTS:
		_grass_tuft(p)
	for p in FLOWERS_AT:
		_flower(p)
	for p in [Vector2(0.2, 5.8), Vector2(5.7, 0.5), Vector2(7.4, 4.0), Vector2(3.0, 7.4)]:
		var base := world_position(p)
		_sphere(self, base + Vector3(0.0, 0.10, 0.0), 0.28, CLIFF_DARK, Vector3(1.3, 0.55, 0.9))

func _tree(logical: Vector2) -> void:
	var height := 2.35 + fposmod(logical.x * 7.3 + logical.y * 3.1, 1.0) * 0.5
	var width := height * 1.277
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(width, height)
	quad.mesh = mesh
	var base := world_position(logical)
	quad.position = base + Vector3(0.0, height * 0.5 - 0.06, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_texture = TREE_TEX
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.45
	material.roughness = 0.9
	material.metallic = 0.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.88, 0.90, 0.84)
	quad.material_override = material
	quad.scale.x = -1.0 if fposmod(logical.x * 5.1 + logical.y * 9.7, 1.0) < 0.5 else 1.0
	add_child(quad)
	tree_billboards.append(quad)

func _grass_tuft(logical: Vector2) -> void:
	var base := world_position(logical)
	for i in 3:
		var offset := Vector3(-0.07 + float(i) * 0.07, 0.07, fposmod(logical.x + float(i) * 0.11, 0.08) - 0.04)
		_cone(self, base + offset, 0.035, 0.15 + float(i) * 0.025, LEAF_LIGHT.darkened(0.08), Vector3(0.0, 0.0, -0.18 + float(i) * 0.16))

func _flower(logical: Vector2) -> void:
	var base := world_position(logical)
	_cylinder(self, base + Vector3(0.0, 0.045, 0.0), 0.008, 0.09, LEAF, Vector3.ZERO, 6)
	_sphere(self, base + Vector3(0.0, 0.10, 0.0), 0.028, FLOWER, Vector3(1.0, 0.55, 1.0))

func _build_dynamic_markers() -> void:
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.72
	ring_mesh.outer_radius = 0.88
	ring_mesh.rings = 8
	ring_mesh.ring_segments = 40
	selection_ring = MeshInstance3D.new()
	selection_ring.mesh = ring_mesh
	var selection_material := _material(AMBER, 0.75).duplicate() as StandardMaterial3D
	selection_material.no_depth_test = true
	selection_ring.material_override = selection_material
	selection_ring.visible = false
	add_child(selection_ring)
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = 0.80
	disc_mesh.bottom_radius = 0.80
	disc_mesh.height = 0.018
	disc_mesh.radial_segments = 32
	selection_disc = MeshInstance3D.new()
	selection_disc.mesh = disc_mesh
	selection_disc.material_override = _material(Color(1.0, 0.68, 0.16, 0.42), 0.35)
	selection_disc.visible = false
	add_child(selection_disc)
	cursor_root = Node3D.new()
	cursor_root.name = "TileCursor"
	add_child(cursor_root)
	var fill_color := Color(1.0, 0.68, 0.16, 0.18)
	_box(cursor_root, Vector3(0.0, 0.0, 0.0), Vector3(2.02, 0.025, 2.02), fill_color)
	_box(cursor_root, Vector3(0.0, 0.018, -1.0), Vector3(2.04, 0.035, 0.055), AMBER, Vector3.ZERO, 0.35)
	_box(cursor_root, Vector3(0.0, 0.018, 1.0), Vector3(2.04, 0.035, 0.055), AMBER, Vector3.ZERO, 0.35)
	_box(cursor_root, Vector3(-1.0, 0.018, 0.0), Vector3(0.055, 0.035, 2.04), AMBER, Vector3.ZERO, 0.35)
	_box(cursor_root, Vector3(1.0, 0.018, 0.0), Vector3(0.055, 0.035, 2.04), AMBER, Vector3.ZERO, 0.35)
	cursor_root.visible = false
	for i in MAX_ROUTE_BEADS:
		var bead := _sphere(self, Vector3.ZERO, 0.07, AMBER, Vector3.ONE, 0.35)
		bead.visible = false
		route_beads.append(bead)
	for i in 3:
		var flag := Node3D.new()
		flag.visible = false
		add_child(flag)
		_cylinder(flag, Vector3(0.0, 0.24, 0.0), 0.018, 0.48, STEEL, Vector3.ZERO, 8)
		_box(flag, Vector3(0.12, 0.39, 0.0), Vector3(0.24, 0.14, 0.025), AMBER)
		route_flags.append(flag)
	for i in 6:
		var marker := _sphere(self, Vector3.ZERO, 0.13, RED, Vector3(1.0, 1.35, 1.0), 1.2)
		marker.visible = false
		warning_markers.append(marker)

func _update_camera_transform() -> void:
	if camera == null:
		return
	var focus := Vector3(pan_offset.x, CAM_FOCUS_Y, pan_offset.y)
	var horizontal := CAM_DIST * cos(CAM_PITCH)
	var offset := Vector3(sin(cam_yaw) * horizontal, CAM_DIST * sin(CAM_PITCH), cos(cam_yaw) * horizontal)
	camera.size = zoom
	camera.look_at_from_position(focus + offset, focus, Vector3.UP)

func _ground_under(point: Vector2) -> Vector3:
	var origin := camera.project_ray_origin(point)
	var normal := camera.project_ray_normal(point)
	if absf(normal.y) < 0.001:
		return origin
	var t := (CAM_FOCUS_Y - origin.y) / normal.y
	return origin + normal * t

func _zoom_at(point: Vector2, factor: float) -> void:
	var before := _ground_under(point)
	zoom_target = clampf(zoom_target * factor, ZOOM_MIN, ZOOM_MAX)
	zoom = zoom_target
	_update_camera_transform()
	var after := _ground_under(point)
	pan_offset.x += before.x - after.x
	pan_offset.y += before.z - after.z
	pan_target = pan_offset
	_clamp_pan()
	_update_camera_transform()

func _clamp_pan() -> void:
	pan_target.x = clampf(pan_target.x, -PAN_LIMIT, PAN_LIMIT)
	pan_target.y = clampf(pan_target.y, -PAN_LIMIT, PAN_LIMIT)

func _camera_input(delta: float) -> void:
	var pan_input := Input.get_axis(&"cam_pan_left", &"cam_pan_right")
	var pan_vertical := Input.get_axis(&"cam_pan_up", &"cam_pan_down")
	if absf(pan_input) > 0.01 or absf(pan_vertical) > 0.01:
		var forward := Vector2(sin(cam_yaw + PI), cos(cam_yaw + PI))
		var right := Vector2(sin(cam_yaw + PI * 0.5), cos(cam_yaw + PI * 0.5))
		pan_target += (right * pan_input + forward * pan_vertical) * PAN_RATE * delta * (zoom / 18.0)
		_clamp_pan()
	var pad_rotate := Input.get_axis(&"cam_rotate_left", &"cam_rotate_right")
	if absf(pad_rotate) > 0.01:
		cam_yaw_target += pad_rotate * ROTATE_PAD_RATE * delta
	var zoom_in := Input.get_action_strength(&"cam_zoom_in")
	var zoom_out := Input.get_action_strength(&"cam_zoom_out")
	if zoom_in > 0.01 or zoom_out > 0.01:
		zoom_target = clampf(zoom_target * (1.0 + (zoom_out - zoom_in) * ZOOM_KEY_RATE * delta), ZOOM_MIN, ZOOM_MAX)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at(event.position, 1.0 / ZOOM_WHEEL)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(event.position, ZOOM_WHEEL)
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			drag_panning = event.pressed
			if drag_panning:
				drag_ground = _ground_under(event.position)
	elif event is InputEventMouseMotion and drag_panning:
		var ground := _ground_under(event.position)
		pan_target.x += drag_ground.x - ground.x
		pan_target.y += drag_ground.z - ground.z
		_clamp_pan()
		pan_offset = pan_target
		_update_camera_transform()
		drag_ground = _ground_under(event.position)

func _process(delta: float) -> void:
	visual_time += delta
	_camera_input(delta)
	var ease := 1.0 - exp(-delta * 9.0)
	cam_yaw = lerp_angle(cam_yaw, cam_yaw_target, ease)
	zoom = lerpf(zoom, zoom_target, ease)
	pan_offset = pan_offset.lerp(pan_target, ease)
	_update_camera_transform()
	for tree in tree_billboards:
		tree.rotation.y = cam_yaw
	_update_gate_state()
	_update_station_state()
	_update_squads()
	_update_selection()
	_update_cursor_highlight()
	_update_routes()
	_update_warnings()

func _update_gate_state() -> void:
	if battle.crossing_open:
		gate_threshold.material_override = gate_open_material
		gate_open_material.emission_energy_multiplier = 1.45 + sin(visual_time * 2.6) * 0.18
		gate_light.visible = true
		gate_light.light_energy = 0.82 + sin(visual_time * 2.6) * 0.12
	else:
		gate_threshold.material_override = gate_closed_material
		gate_light.visible = false

func _update_station_state() -> void:
	var color := TEAL if battle.capture >= Battle.CAPTURE else RED
	station_flag_mesh.material_override = _material(color)
	station_ring.visible = battle.phase != Battle.Phase.WON and battle.phase != Battle.Phase.LOST

func _update_squads() -> void:
	for i in battle.allies.size():
		_update_squad_view(battle.allies[i], i, true)
	for i in battle.enemies.size():
		_update_squad_view(battle.enemies[i], i, false)

func _update_squad_view(squad: Battle.Squad, index: int, friendly: bool) -> void:
	var view = squad_views.get(squad)
	if view == null:
		view = TravelerSquad.new()
		view.setup(squad.role, friendly)
		add_child(view)
		squad_views[squad] = view
	view.update_squad(squad, _squad_world_center(squad, index, friendly), visual_time)

func _squad_world_center(squad: Battle.Squad, index: int, friendly: bool) -> Vector3:
	var center := surface_position(squad.pos)
	var team := battle.allies if friendly else battle.enemies
	for i in team.size():
		if i == index or not team[i].alive():
			continue
		var overlap := 1.0 - smoothstep(0.0, 0.45, squad.pos.distance_to(team[i].pos))
		center += Vector3(0.28 if i < index else -0.28, 0.0, -0.28 if i < index else 0.28) * overlap
	return center

func _squad_center(squad: Battle.Squad, index: int, friendly: bool) -> Vector2:
	var center := screen_position(squad.pos)
	var team := battle.allies if friendly else battle.enemies
	for i in team.size():
		if i == index or not team[i].alive():
			continue
		var overlap := 1.0 - smoothstep(0.0, 0.45, squad.pos.distance_to(team[i].pos))
		center.x += (18.0 if i < index else -18.0) * overlap
	return center

func _update_selection() -> void:
	if selected < 0 or selected >= battle.allies.size() or not battle.allies[selected].alive():
		selection_ring.visible = false
		selection_disc.visible = false
		return
	var squad: Battle.Squad = battle.allies[selected]
	var center := _squad_world_center(squad, selected, true) + Vector3(0.0, 0.045, 0.0)
	selection_ring.visible = true
	selection_disc.visible = true
	selection_ring.position = center
	selection_disc.position = center - Vector3(0.0, 0.018, 0.0)
	selection_ring.scale = Vector3.ONE * (1.0 + sin(visual_time * 4.0) * 0.025)

func _update_cursor_highlight() -> void:
	var target := Vector2i(-1, -1)
	if cursor_visible:
		target = cursor
	elif selected >= 0 and battle.legal(hover_tile):
		target = hover_tile
	if target.x < 0 or target.x >= Battle.SIZE or target.y < 0 or target.y >= Battle.SIZE:
		cursor_root.visible = false
		return
	cursor_root.visible = true
	cursor_root.position = world_position(Vector2(target)) + Vector3(0.0, 0.035, 0.0)

func _update_routes() -> void:
	var used := 0
	for i in battle.allies.size():
		var squad: Battle.Squad = battle.allies[i]
		var flag := route_flags[i]
		if squad.alive() and not squad.route.is_empty():
			var data: Dictionary = Battle.STATS[squad.role]
			var color: Color = data.color.lightened(0.15)
			used = _place_route_beads(squad.pos, squad.route, color, used)
			flag.visible = true
			flag.position = surface_position(Vector2(squad.route.back())) + Vector3(0.0, 0.04, 0.0)
			for child in flag.get_children():
				if child is MeshInstance3D and child.position.y > 0.3:
					child.material_override = _material(data.color)
		else:
			flag.visible = false
	if selected >= 0 and selected < battle.allies.size() and battle.allies[selected].alive():
		var target := cursor if cursor_visible else hover_tile
		if battle.legal(target):
			var squad: Battle.Squad = battle.allies[selected]
			var route := battle.find_route(squad.pos, target)
			used = _place_route_beads(squad.pos, route, Color(0.94, 0.88, 0.69), used)
	for i in range(used, route_beads.size()):
		route_beads[i].visible = false

func _place_route_beads(start: Vector2, route: Array[Vector2i], color: Color, used: int) -> int:
	var last := start
	for tile in route:
		var next := Vector2(tile)
		var distance := last.distance_to(next)
		var steps := maxi(2, int(distance * 5.0))
		for n in steps:
			if used >= route_beads.size():
				return used
			var logical := last.lerp(next, float(n) / float(steps - 1))
			var bead := route_beads[used]
			bead.visible = true
			bead.position = surface_position(logical) + Vector3(0.0, 0.13, 0.0)
			bead.material_override = _material(color, 0.32)
			used += 1
		last = next
	return used

func _update_warnings() -> void:
	for i in warning_markers.size():
		var marker := warning_markers[i]
		if i >= battle.warnings.size():
			marker.visible = false
			continue
		var warning: Dictionary = battle.warnings[i]
		marker.visible = true
		marker.position = world_position(warning.pos) + Vector3(0.0, 1.0 + sin(visual_time * 7.0) * 0.10, 0.0)
		marker.scale = Vector3(1.0, 1.35, 1.0) * (1.0 + sin(visual_time * 8.0) * 0.12)
