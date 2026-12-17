extends RefCounted

enum Phase { READY, ASSAULT, HOLD, WON, LOST }

const SIZE := 9
const GATE := Vector2i(7, 7)
const STATION := Vector2i(1, 1)
const DEADLINE := 240.0
const CAPTURE := 10.0
const HOLD_TIME := 120.0
const RESERVES_AT := 45.0
const FIGURES := 6
const ENGAGE_OVERRIDE := 0.8
const RANGED_REACH := 2.0
const WAVE_MARKS := [5.0, 42.0, 82.0]
const STATS := {
	"Guards": {"hp": 150.0, "speed": 1.7, "range": 1.1, "damage": 15.0, "cooldown": 0.75, "color": Color(0.16, 0.55, 0.52), "sign": "circle"},
	"Rangers": {"hp": 100.0, "speed": 1.5, "range": 3.0, "damage": 12.0, "cooldown": 0.9, "color": Color(0.83, 0.57, 0.25), "sign": "diamond"},
	"Heavy": {"hp": 220.0, "speed": 1.05, "range": 1.1, "damage": 20.0, "cooldown": 1.0, "color": Color(0.25, 0.35, 0.57), "sign": "square"},
	"Wardens": {"hp": 105.0, "speed": 1.25, "range": 1.05, "damage": 5.0, "cooldown": 0.95, "color": Color(0.72, 0.18, 0.22), "sign": "triangle"},
}

class Squad:
	extends RefCounted
	var role := ""
	var pos := Vector2.ZERO
	var hp := 1.0
	var max_hp := 1.0
	var route: Array[Vector2i] = []
	var cooldown := 0.0
	var hit_flash := 0.0
	var attack_flash := 0.0
	var override_timer := 0.0
	var post := Vector2.ZERO
	var patrol: Array[Vector2i] = []
	var patrol_index := 0
	var guard := false
	var last_decision_tile := Vector2i(-1, -1)

	func alive() -> bool:
		return hp > 0.0

	func strength() -> int:
		return int(ceil(hp / max_hp * float(FIGURES)))

var phase := Phase.READY
var planning := false
var elapsed := 0.0
var capture := 0.0
var held := 0.0
var reinforced := false
var replacements := 0
var allies: Array[Squad] = []
var enemies: Array[Squad] = []
var warnings: Array[Dictionary] = []
var crossing_open := true
var reserves_checked := false
var flank_sent := false
var wave_telegraphed := [false, false, false]
var wave_spawned := [false, false, false]
var passable := {}
var rocks: Array[Vector2i] = []
var navigation := AStar2D.new()
var obstacles: Array[AABB] = []

func _init() -> void:
	_make_mask()
	_make_squads()

func _make_mask() -> void:
	var clipped := [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1),
		Vector2i(8, 0), Vector2i(7, 0), Vector2i(8, 1),
		Vector2i(0, 8), Vector2i(0, 7), Vector2i(1, 8),
		Vector2i(8, 8), Vector2i(8, 7), Vector2i(7, 8),
	]
	rocks = [Vector2i(4, 2), Vector2i(4, 3), Vector2i(4, 5), Vector2i(4, 6)]
	for x in SIZE:
		for y in SIZE:
			var tile := Vector2i(x, y)
			passable[tile] = not tile in clipped and not tile in rocks
			if not passable[tile]:
				obstacles.append(AABB(Vector3(x - 0.5, y - 0.5, -1), Vector3(1, 1, 2)).grow(0.001))
	for tile: Vector2i in passable:
		if legal(tile):
			_connect_point(_tile_id(tile), Vector2(tile))

func _make_squads() -> void:
	allies = [
		_make_squad("Guards", Vector2i(7, 6)),
		_make_squad("Rangers", Vector2i(7, 7)),
		_make_squad("Heavy", Vector2i(6, 7)),
	]
	var patrol_a := _make_squad("Wardens", Vector2i(3, 2))
	patrol_a.patrol = [Vector2i(3, 2), Vector2i(5, 2), Vector2i(5, 5), Vector2i(3, 5)]
	var patrol_b := _make_squad("Wardens", Vector2i(2, 5))
	patrol_b.patrol = [Vector2i(2, 5), Vector2i(5, 5), Vector2i(5, 2), Vector2i(2, 2)]
	var defender_a := _make_squad("Wardens", Vector2i(2, 1))
	defender_a.guard = true
	defender_a.post = Vector2(2, 1)
	var defender_b := _make_squad("Wardens", Vector2i(1, 2))
	defender_b.guard = true
	defender_b.post = Vector2(1, 2)
	enemies = [patrol_a, patrol_b, defender_a, defender_b]

func _make_squad(role: String, tile: Vector2i) -> Squad:
	var squad := Squad.new()
	var data: Dictionary = STATS[role]
	squad.role = role
	squad.pos = Vector2(tile)
	squad.post = squad.pos
	squad.max_hp = data.hp
	squad.hp = squad.max_hp
	return squad

func legal(tile: Vector2i) -> bool:
	return passable.get(tile, false)

func height_at(p: Vector2) -> float:
	if p.x + p.y <= 5.0:
		return 2.0
	if p.x + p.y <= 10.0:
		return 1.0
	return 0.0

func order(index: int, tile: Vector2i) -> bool:
	if phase == Phase.WON or phase == Phase.LOST:
		return false
	if index < 0 or index >= allies.size():
		return false
	var squad := allies[index]
	if not squad.alive() or not legal(tile):
		return false
	var path := find_route(squad.pos, tile)
	if path.is_empty() and squad.pos != Vector2(tile):
		return false
	squad.route = path
	if not path.is_empty():
		squad.override_timer = ENGAGE_OVERRIDE
	if phase == Phase.READY:
		phase = Phase.ASSAULT
		elapsed = 0.0
	return true

func _clear_path(a: Vector2, b: Vector2) -> bool:
	var from := Vector3(a.x, a.y, 0)
	var to := Vector3(b.x, b.y, 0)
	for box in obstacles:
		if box.intersects_segment(from, to) != null:
			return false
	return true

func _connect_point(id: int, pos: Vector2) -> void:
	navigation.add_point(id, pos)
	for other in navigation.get_point_ids():
		if other != id and _clear_path(pos, navigation.get_point_position(other)):
			navigation.connect_points(id, other)

func _tile_id(tile: Vector2i) -> int:
	return tile.y * SIZE + tile.x

func find_route(origin: Vector2, goal: Vector2i) -> Array[Vector2i]:
	var route: Array[Vector2i] = []
	if not legal(goal) or origin == Vector2(goal):
		return route
	if _clear_path(origin, Vector2(goal)):
		route.append(goal)
		return route
	var tile := Vector2i(origin.round())
	var temporary := origin != Vector2(tile)
	var start := SIZE * SIZE if temporary else _tile_id(tile)
	if temporary:
		_connect_point(start, origin)
	var path := navigation.get_point_path(start, _tile_id(goal))
	if temporary:
		navigation.remove_point(start)
	for i in range(1, path.size()):
		route.append(Vector2i(path[i]))
	return route

func tick(dt: float) -> void:
	if planning or phase == Phase.READY or phase == Phase.WON or phase == Phase.LOST:
		return
	elapsed += dt
	crossing_open = elapsed < RESERVES_AT
	_prune_warnings()
	_update_events()
	for squad in allies:
		_tick_squad(squad, enemies, dt)
	for squad in enemies:
		_enemy_orders(squad)
		_tick_squad(squad, allies, dt)
	_update_objectives(dt)
	if _living(allies).is_empty():
		phase = Phase.LOST
	elif elapsed >= DEADLINE:
		phase = Phase.LOST

func _living(list: Array[Squad]) -> Array[Squad]:
	var result: Array[Squad] = []
	for squad in list:
		if squad.alive():
			result.append(squad)
	return result

func _tick_squad(squad: Squad, foes: Array[Squad], dt: float) -> void:
	if not squad.alive():
		return
	squad.cooldown = maxf(0.0, squad.cooldown - dt)
	squad.hit_flash = maxf(0.0, squad.hit_flash - dt)
	squad.attack_flash = maxf(0.0, squad.attack_flash - dt)
	squad.override_timer = maxf(0.0, squad.override_timer - dt)
	var target := _nearest_foe(squad, foes)
	if target != null and squad.override_timer <= 0.0:
		if squad.cooldown <= 0.0:
			var data: Dictionary = STATS[squad.role]
			target.hp = maxf(0.0, target.hp - data.damage)
			target.hit_flash = 0.24
			squad.attack_flash = 0.18
			squad.cooldown = data.cooldown
		return
	_move_along_route(squad, dt)

func _nearest_foe(squad: Squad, foes: Array[Squad]) -> Squad:
	var data: Dictionary = STATS[squad.role]
	var best: Squad = null
	var best_distance := INF
	for foe in foes:
		if not foe.alive():
			continue
		var reach: float = data.range
		if height_at(squad.pos) > height_at(foe.pos):
			reach += 0.65
		var distance := squad.pos.distance_to(foe.pos)
		if distance <= reach and distance < best_distance:
			if reach >= RANGED_REACH and not _clear_path(squad.pos, foe.pos):
				continue
			best = foe
			best_distance = distance
	return best

func _move_along_route(squad: Squad, dt: float) -> void:
	if squad.route.is_empty():
		return
	var data: Dictionary = STATS[squad.role]
	var remaining: float = data.speed * dt
	while remaining > 0.0 and not squad.route.is_empty():
		var target := Vector2(squad.route[0])
		var delta := target - squad.pos
		var distance := delta.length()
		if distance <= remaining:
			squad.pos = target
			squad.route.pop_front()
			remaining -= distance
		else:
			squad.pos += delta / distance * remaining
			remaining = 0.0

func _enemy_orders(squad: Squad) -> void:
	if not squad.alive():
		return
	var start := Vector2i(squad.pos.round())
	if not squad.route.is_empty() and start == squad.last_decision_tile:
		return
	squad.last_decision_tile = start
	var nearest: Squad = null
	var nearest_distance := INF
	for ally in allies:
		if not ally.alive():
			continue
		var distance := squad.pos.distance_to(ally.pos)
		if distance < nearest_distance:
			nearest = ally
			nearest_distance = distance
	if nearest != null and nearest_distance < 3.2:
		var goal := Vector2i(nearest.pos.round())
		if nearest_distance > 1.05 and (squad.route.is_empty() or squad.route.back() != goal):
			squad.route = find_route(squad.pos, goal)
	elif squad.guard and start != Vector2i(squad.post) and squad.route.is_empty():
		squad.route = find_route(squad.pos, Vector2i(squad.post))
	elif not squad.patrol.is_empty() and squad.route.is_empty():
		squad.patrol_index = (squad.patrol_index + 1) % squad.patrol.size()
		squad.route = find_route(squad.pos, squad.patrol[squad.patrol_index])

func _update_events() -> void:
	if not flank_sent and elapsed >= 15.0:
		flank_sent = true
		warnings.append({"kind": "flank", "pos": Vector2(0, 6), "text": "Warden flanking patrol sighted at the west shelf", "until": elapsed + 5.0})
		var flank := _make_squad("Wardens", Vector2i(0, 6))
		flank.guard = true
		flank.post = Vector2(GATE)
		flank.route = find_route(flank.pos, GATE)
		enemies.append(flank)
	if not reserves_checked and elapsed >= RESERVES_AT:
		reserves_checked = true
		var friendly := false
		var contested := false
		for squad in allies:
			if squad.alive() and squad.pos.distance_to(Vector2(GATE)) <= 1.1:
				friendly = true
		for squad in enemies:
			if squad.alive() and squad.pos.distance_to(Vector2(GATE)) <= 1.1:
				contested = true
		if friendly and not contested:
			reinforced = true
			for squad in allies:
				if squad.alive():
					replacements += FIGURES - squad.strength()
					squad.hp = squad.max_hp
			warnings.append({"kind": "reserves", "pos": Vector2(GATE), "text": "Reserves crossed before the gate closed", "until": elapsed + 4.0})
		else:
			warnings.append({"kind": "closed", "pos": Vector2(GATE), "text": "Gate closed. No reserves crossed.", "until": elapsed + 4.0})
	for i in WAVE_MARKS.size():
		var mark: float = WAVE_MARKS[i]
		if phase == Phase.ASSAULT or phase == Phase.HOLD:
			if not wave_telegraphed[i] and held >= mark - 3.0:
				wave_telegraphed[i] = true
				var spawn := _wave_spawn(i)
				warnings.append({"kind": "wave", "wave": i, "pos": Vector2(spawn), "text": "Counterattack massing on the " + ["west", "south", "east"][i] + " approach", "until": elapsed + 3.2})
			if not wave_spawned[i] and held >= mark:
				wave_spawned[i] = true
				_spawn_wave(i)

func _wave_spawn(index: int) -> Vector2i:
	return [Vector2i(0, 5), Vector2i(5, 8), Vector2i(8, 3)][index]

func _spawn_wave(index: int) -> void:
	var spawns := [
		[Vector2i(0, 5)],
		[Vector2i(5, 8), Vector2i(4, 8)],
		[Vector2i(8, 3), Vector2i(8, 4), Vector2i(8, 5)],
	]
	for tile in spawns[index]:
		var squad := _make_squad("Wardens", tile)
		squad.hp += 18.0 * index
		squad.max_hp = squad.hp
		squad.guard = true
		squad.post = Vector2(STATION)
		squad.route = find_route(squad.pos, STATION)
		enemies.append(squad)

func _prune_warnings() -> void:
	for i in range(warnings.size() - 1, -1, -1):
		var warning: Dictionary = warnings[i]
		if warning.get("kind") == "wave" and not wave_spawned[warning.wave]:
			continue
		if elapsed >= warning.until:
			warnings.remove_at(i)

func _foothold_status() -> Dictionary:
	var friendly := false
	var hostile := false
	var station := Vector2(STATION)
	for squad in allies:
		if squad.alive() and squad.pos.distance_to(station) <= 1.1:
			friendly = true
	for squad in enemies:
		if squad.alive() and squad.pos.distance_to(station) <= 1.1:
			hostile = true
	return {"friendly": friendly, "hostile": hostile}

func _update_objectives(dt: float) -> void:
	var status := _foothold_status()
	var occupying: bool = status.friendly and not status.hostile
	var contested: bool = status.friendly and status.hostile
	if phase == Phase.ASSAULT:
		if occupying:
			capture = minf(CAPTURE, capture + dt)
		elif contested:
			pass
		elif status.hostile:
			capture = maxf(0.0, capture - dt * 0.5)
		else:
			capture = maxf(0.0, capture - dt * 0.25)
		if capture >= CAPTURE:
			phase = Phase.HOLD
	elif phase == Phase.HOLD:
		if occupying:
			held = minf(HOLD_TIME, held + dt)
		else:
			held = 0.0
		if held >= HOLD_TIME:
			phase = Phase.WON

func command_agent() -> void:
	if phase == Phase.READY or phase == Phase.ASSAULT or phase == Phase.HOLD:
		var rear := allies[2]
		if rear.alive() and not reserves_checked:
			if rear.pos.distance_to(Vector2(GATE)) > 0.4 and rear.route.is_empty():
				order(2, GATE)
		elif rear.alive() and reserves_checked and rear.pos.distance_to(Vector2(STATION)) > 1.0 and rear.route.is_empty():
			order(2, Vector2i(2, 1))
		var guard_target := Vector2i(1, 2)
		var ranger_target := Vector2i(2, 2)
		if allies[0].alive() and allies[0].route.is_empty() and allies[0].pos.distance_to(Vector2(guard_target)) > 0.45:
			order(0, guard_target)
		if allies[1].alive() and allies[1].route.is_empty() and allies[1].pos.distance_to(Vector2(ranger_target)) > 0.45:
			order(1, ranger_target)
