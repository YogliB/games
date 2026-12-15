extends Node2D

const Battle = preload("res://src/battle.gd")

const INK := Color(0.055, 0.09, 0.18)
const PAPER := Color(0.91, 0.86, 0.71)
const CREAM := Color(0.78, 0.76, 0.65)
const VIOLET := Color(0.62, 0.32, 0.95)
const SKY := Color(0.22, 0.25, 0.49)
const WATER := Color(0.12, 0.29, 0.48)
const CORAL := Color(0.91, 0.47, 0.42)
const TEAL_DARK := Color(0.08, 0.31, 0.32)
const GRASS_LOW := Color(0.20, 0.49, 0.43)
const GRASS_MID := Color(0.25, 0.57, 0.45)
const GRASS_HIGH := Color(0.34, 0.62, 0.47)
const SLATE := Color(0.29, 0.34, 0.45)
const SLATE_LIGHT := Color(0.48, 0.53, 0.64)
const TILE_W := 67.0
const TILE_H := 27.0
const LIFT := 18.0
const PINES := [Vector2(0.7, 3.0), Vector2(1.4, 4.3), Vector2(3.6, 1.2), Vector2(5.7, 2.0), Vector2(6.8, 4.8), Vector2(2.2, 6.4)]
const FLOWERS := [Vector2(1.8, 2.5), Vector2(2.8, 3.2), Vector2(4.2, 2.5), Vector2(5.2, 5.5), Vector2(6.2, 6.5), Vector2(1.3, 5.2)]
const TUFTS := [Vector2(1.2, 2.1), Vector2(1.7, 3.1), Vector2(2.3, 3.8), Vector2(2.6, 1.5), Vector2(3.1, 1.7), Vector2(3.5, 4.7), Vector2(3.7, 5.7), Vector2(4.2, 6.5), Vector2(4.7, 2.2), Vector2(5.1, 3.5), Vector2(5.6, 6.2), Vector2(6.1, 5.1), Vector2(6.4, 3.4), Vector2(6.8, 2.4), Vector2(6.9, 6.8), Vector2(2.0, 6.8), Vector2(1.1, 5.8), Vector2(0.9, 4.5)]
const PAVERS := [Vector2i(7, 7), Vector2i(6, 7), Vector2i(6, 6), Vector2i(5, 6), Vector2i(5, 5), Vector2i(3, 5), Vector2i(2, 5), Vector2i(2, 4), Vector2i(2, 3), Vector2i(2, 2), Vector2i(5, 4), Vector2i(5, 3), Vector2i(4, 2), Vector2i(3, 2), Vector2i(2, 2)]

var battle: Battle
var selected := -1
var cursor := Vector2i(6, 6)
var hover_tile := Vector2i(-1, -1)
var cursor_visible := false

func project(p: Vector2) -> Vector2:
	var row := p.x + p.y
	var low := floorf(row)
	var lift := lerpf(battle.height_at(Vector2(low, 0)), battle.height_at(Vector2(low + 1.0, 0)), row - low)
	return Vector2(640.0 + (p.x - p.y) * TILE_W, 178.0 + row * TILE_H - lift * LIFT)

func tile_at(point: Vector2) -> Vector2i:
	var gate_center := project(Vector2(Battle.GATE))
	if absf(point.x - gate_center.x) <= 56.0 and point.y >= gate_center.y - 122.0 and point.y <= gate_center.y + 38.0:
		return Battle.GATE
	var station_center := project(Vector2(Battle.STATION))
	if point.x >= station_center.x - 72.0 and point.x <= station_center.x + 58.0 and point.y >= station_center.y - 118.0 and point.y <= station_center.y + 38.0:
		return Battle.STATION
	var best := Vector2i(-1, -1)
	var best_score := 99.0
	for x in Battle.SIZE:
		for y in Battle.SIZE:
			var tile := Vector2i(x, y)
			if not battle.legal(tile):
				continue
			var center := project(Vector2(tile))
			var score := absf(point.x - center.x) / TILE_W + absf(point.y - center.y) / TILE_H
			if score < 1.05 and score < best_score:
				best = tile
				best_score = score
	return best

func ally_at_point(point: Vector2) -> int:
	var banner_hit := -1
	var body_hit := -1
	var body_distance := INF
	for i in battle.allies.size():
		if not battle.allies[i].alive():
			continue
		var center := _squad_center(battle.allies[i], i, true)
		if Rect2(center + Vector2(-31, -49), Vector2(27, 20)).has_point(point):
			banner_hit = i
		var dx := absf(point.x - center.x)
		var dy := point.y - center.y
		if dx <= 28.0 and dy >= -20.0 and dy <= 28.0 and center.distance_to(point) < body_distance:
			body_hit = i
			body_distance = center.distance_to(point)
	return banner_hit if banner_hit >= 0 else body_hit

func ally_at_tile(tile: Vector2i) -> int:
	for i in battle.allies.size():
		if battle.allies[i].alive() and Vector2i(roundi(battle.allies[i].pos.x), roundi(battle.allies[i].pos.y)) == tile:
			return i
	return -1

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	_draw_sky()
	_draw_terrain()
	_draw_paths_and_details()
	_draw_station()
	_draw_gate()
	_draw_warnings()
	_draw_units()
	_draw_preview()
	_draw_cursor()

func _draw_sky() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(1280, 720)), SKY)
	draw_rect(Rect2(0, 176, 1280, 42), Color(0.35, 0.35, 0.57))
	draw_rect(Rect2(0, 218, 1280, 38), Color(0.49, 0.39, 0.57))
	draw_rect(Rect2(0, 256, 1280, 36), Color(0.62, 0.43, 0.49))
	for cloud in [
		[Vector2(92, 83), Vector2(178, 76), Vector2(256, 84), Vector2(173, 92)],
		[Vector2(710, 111), Vector2(812, 104), Vector2(906, 113), Vector2(802, 121)],
		[Vector2(884, 55), Vector2(966, 49), Vector2(1040, 57), Vector2(958, 64)],
		[Vector2(1015, 136), Vector2(1092, 131), Vector2(1168, 139), Vector2(1088, 146)],
	]:
		draw_colored_polygon(cloud, Color(0.88, 0.46, 0.43, 0.72))
		draw_polyline(cloud + [cloud[0]], Color(0.35, 0.24, 0.38, 0.45), 1.2)
	draw_circle(Vector2(805, 65), 24.0, PAPER)
	draw_circle(Vector2(814, 59), 23.0, SKY)
	draw_circle(Vector2(1140, 177), 28.0, Color(0.94, 0.53, 0.31))
	var back_ridge := [Vector2(0, 292), Vector2(0, 247), Vector2(82, 218), Vector2(155, 238), Vector2(245, 174), Vector2(352, 251), Vector2(455, 205), Vector2(548, 258), Vector2(650, 214), Vector2(760, 262), Vector2(860, 190), Vector2(958, 248), Vector2(1058, 215), Vector2(1168, 251), Vector2(1280, 225), Vector2(1280, 292)]
	draw_colored_polygon(back_ridge, Color(0.18, 0.25, 0.44))
	draw_polyline(back_ridge, Color(0.09, 0.13, 0.27), 1.7)
	for facet in [
		[Vector2(245, 174), Vector2(284, 224), Vector2(226, 238)],
		[Vector2(860, 190), Vector2(905, 239), Vector2(836, 247)],
		[Vector2(1058, 215), Vector2(1102, 246), Vector2(1030, 252)],
	]:
		draw_colored_polygon(facet, Color(0.28, 0.32, 0.50))
	var front_ridge := [Vector2(0, 302), Vector2(0, 270), Vector2(122, 194), Vector2(255, 292), Vector2(365, 232), Vector2(514, 302), Vector2(652, 246), Vector2(795, 302), Vector2(930, 226), Vector2(1085, 302), Vector2(1212, 238), Vector2(1280, 270), Vector2(1280, 302)]
	draw_colored_polygon(front_ridge, Color(0.12, 0.19, 0.37))
	draw_polyline(front_ridge, INK, 1.8)
	for facet in [
		[Vector2(122, 194), Vector2(169, 259), Vector2(91, 269)],
		[Vector2(930, 226), Vector2(981, 285), Vector2(895, 291)],
		[Vector2(1212, 238), Vector2(1252, 270), Vector2(1175, 286)],
	]:
		draw_colored_polygon(facet, Color(0.20, 0.27, 0.44))
	draw_rect(Rect2(0, 292, 1280, 428), Color(0.15, 0.25, 0.45))
	for i in 5:
		var y := 330.0 + i * 48.0
		draw_rect(Rect2(0, y, 1280, 26), Color(0.10 + i * 0.012, 0.24 + i * 0.015, 0.43 + i * 0.01))
	for i in 5:
		var width := 34.0 + i * 21.0
		draw_line(Vector2(1140 - width, 318 + i * 27), Vector2(1140 + width, 318 + i * 27), Color(0.95, 0.50, 0.31, 0.24), 3.0)

func _tile_points(tile: Vector2i) -> Array[Vector2]:
	var c := project(Vector2(tile))
	return [c + Vector2(0, -TILE_H), c + Vector2(TILE_W, 0), c + Vector2(0, TILE_H), c + Vector2(-TILE_W, 0)]

func _draw_terrain() -> void:
	for sum in range(0, Battle.SIZE * 2 - 1):
		for x in Battle.SIZE:
			var y := sum - x
			if y < 0 or y >= Battle.SIZE:
				continue
			var tile := Vector2i(x, y)
			if not battle.legal(tile):
				if tile in battle.rocks:
					_draw_tile(tile)
				continue
			_draw_tile(tile)

func _draw_tile(tile: Vector2i) -> void:
	var points := _tile_points(tile)
	var h := battle.height_at(Vector2(tile))
	var fill := GRASS_LOW
	if tile in battle.rocks:
		fill = Color(0.18, 0.24, 0.32)
	elif h >= 2.0:
		fill = GRASS_HIGH
	elif h >= 1.0:
		fill = GRASS_MID
	var east_tile := tile + Vector2i(1, 0)
	var south_tile := tile + Vector2i(0, 1)
	var east_h := battle.height_at(Vector2(east_tile)) if battle.legal(east_tile) else 0.0
	var south_h := battle.height_at(Vector2(south_tile)) if battle.legal(south_tile) else 0.0
	var east_drop := (h - east_h) * LIFT
	var south_drop := (h - south_h) * LIFT
	if not battle.legal(east_tile):
		east_drop = h * LIFT + 12.0
	if not battle.legal(south_tile):
		south_drop = h * LIFT + 12.0
	if east_drop > 0.0:
		draw_colored_polygon([points[1], points[2], points[2] + Vector2(0, east_drop), points[1] + Vector2(0, east_drop)], Color(0.15, 0.25, 0.33))
		draw_polyline([points[1], points[2], points[2] + Vector2(0, east_drop), points[1] + Vector2(0, east_drop)], INK, 1.0)
	if south_drop > 0.0:
		draw_colored_polygon([points[2], points[3], points[3] + Vector2(0, south_drop), points[2] + Vector2(0, south_drop)], Color(0.20, 0.31, 0.38))
		draw_polyline([points[2], points[3], points[3] + Vector2(0, south_drop), points[2] + Vector2(0, south_drop)], INK, 1.0)
	draw_colored_polygon(points, fill)
	draw_polyline(points + [points[0]], INK, 1.25)
	if tile in battle.rocks:
		_draw_rock(project(Vector2(tile)))

func _draw_rock(c: Vector2) -> void:
	var shadow := [c + Vector2(-38, 7), c + Vector2(-8, 25), c + Vector2(36, 8), c + Vector2(18, -4)]
	draw_colored_polygon(shadow, Color(0.06, 0.12, 0.18, 0.35))
	var body := [c + Vector2(-35, 2), c + Vector2(-18, -28), c + Vector2(12, -34), c + Vector2(36, -8), c + Vector2(21, 17), c + Vector2(-16, 20)]
	draw_colored_polygon(body, SLATE)
	draw_colored_polygon([body[1], body[2], body[3], c + Vector2(3, -4)], SLATE_LIGHT)
	draw_polyline(body + [body[0]], INK, 2.0)

func _draw_paths_and_details() -> void:
	for tile in PAVERS:
		if not battle.legal(tile):
			continue
		var c := project(Vector2(tile))
		var paver := [c + Vector2(0, -14), c + Vector2(34, 0), c + Vector2(0, 14), c + Vector2(-34, 0)]
		draw_colored_polygon(paver, Color(0.43, 0.47, 0.53, 0.72))
		draw_polyline(paver + [paver[0]], Color(0.12, 0.16, 0.25, 0.65), 1.0)
	for p in FLOWERS:
		_draw_flower(project(p))
	for p in TUFTS:
		_draw_grass_tuft(project(p))
	for p in PINES:
		_draw_pine(project(p))
	_draw_railings()

func _draw_grass_tuft(c: Vector2) -> void:
	for blade in [Vector2(-5, 2), Vector2(-2, 0), Vector2(2, 1), Vector2(5, 2)]:
		draw_line(c + blade, c + blade + Vector2(blade.x * 0.25, -9.0 - absf(blade.x)), Color(0.08, 0.35, 0.32), 2.0)

func _draw_flower(c: Vector2) -> void:
	draw_line(c, c + Vector2(0, -7), TEAL_DARK, 1.0)
	for a in 5:
		var petal := c + Vector2(cos(a * TAU / 5.0) * 3.0, sin(a * TAU / 5.0) * 3.0 - 8.0)
		draw_circle(petal, 2.0, PAPER)
	draw_circle(c + Vector2(0, -8), 1.6, Color(0.96, 0.68, 0.25))

func _draw_pine(c: Vector2) -> void:
	draw_line(c + Vector2(0, 6), c + Vector2(0, -18), INK, 4.0)
	for i in 3:
		var yy := -8.0 - i * 13.0
		var width := 24.0 - i * 5.0
		var tri := [c + Vector2(-width, yy + 11), c + Vector2(0, yy - 10), c + Vector2(width, yy + 11)]
		draw_colored_polygon(tri, Color(0.07, 0.28, 0.29))
		draw_polyline(tri + [tri[0]], INK, 1.5)

func _draw_railings() -> void:
	for tile in [Vector2i(0, 3), Vector2i(0, 4), Vector2i(1, 5), Vector2i(6, 2), Vector2i(7, 3)]:
		if not battle.legal(tile):
			continue
		var c := project(Vector2(tile))
		for n in 3:
			var x := -30.0 + n * 28.0
			draw_line(c + Vector2(x, -3), c + Vector2(x, -28), INK, 3.0)
		draw_line(c + Vector2(-35, -24), c + Vector2(38, -24), Color(0.32, 0.22, 0.16), 4.0)

func _draw_station() -> void:
	var c := project(Vector2(Battle.STATION))
	draw_ellipse(c + Vector2(18, 27), 86.0, 23.0, Color(0.04, 0.09, 0.14, 0.34))
	var wall := [c + Vector2(-54, -12), c + Vector2(35, -12), c + Vector2(45, 31), c + Vector2(-45, 34)]
	draw_colored_polygon(wall, CREAM)
	var side := [c + Vector2(35, -12), c + Vector2(51, -2), c + Vector2(45, 31), c + Vector2(35, 29)]
	draw_colored_polygon(side, Color(0.55, 0.55, 0.49))
	draw_polyline(wall + [wall[0]], INK, 2.2)
	draw_polyline(side + [side[0]], INK, 1.7)
	var roof := [c + Vector2(-69, -12), c + Vector2(-12, -67), c + Vector2(49, -18), c + Vector2(37, -4)]
	draw_colored_polygon(roof, Color(0.08, 0.43, 0.43))
	var roof_side := [c + Vector2(49, -18), c + Vector2(62, -8), c + Vector2(45, 4), c + Vector2(37, -4)]
	draw_colored_polygon(roof_side, Color(0.05, 0.28, 0.30))
	draw_polyline(roof + [roof[0]], INK, 2.4)
	draw_polyline(roof_side + [roof_side[0]], INK, 1.8)
	for seam in [-39, -8, 20]:
		draw_line(c + Vector2(seam, -20), c + Vector2(seam + 26, -45), Color(0.05, 0.29, 0.31), 1.3)
	for x in [-43, 29]:
		draw_line(c + Vector2(x, -11), c + Vector2(x + 4, 32), Color(0.35, 0.25, 0.18), 3.0)
	for x in [-34, 13]:
		draw_rect(Rect2(c + Vector2(x, 0), Vector2(15, 19)), Color(0.96, 0.57, 0.22))
		draw_rect(Rect2(c + Vector2(x, 0), Vector2(15, 19)), INK, false, 1.4)
	draw_rect(Rect2(c + Vector2(-9, 3), Vector2(16, 29)), Color(0.24, 0.20, 0.20))
	draw_rect(Rect2(c + Vector2(-9, 3), Vector2(16, 29)), INK, false, 1.4)
	draw_line(c + Vector2(-11, -67), c + Vector2(-11, -103), INK, 3.0)
	var pennant_color := Color(0.72, 0.18, 0.22) if battle.capture < Battle.CAPTURE else Color(0.10, 0.48, 0.48)
	draw_colored_polygon([c + Vector2(-11, -102), c + Vector2(30, -93), c + Vector2(-11, -83)], pennant_color)
	draw_polyline([c + Vector2(-11, -102), c + Vector2(30, -93), c + Vector2(-11, -83), c + Vector2(-11, -102)], INK, 1.2)
	draw_arc(c + Vector2(42, 18), 17.0, 0, TAU, 32, Color(0.95, 0.67, 0.18), 3.0)
	draw_circle(c + Vector2(42, 18), 4.0, Color(0.95, 0.67, 0.18))

func _draw_gate() -> void:
	var c := project(Vector2(Battle.GATE))
	draw_ellipse(c + Vector2(8, 26), 88.0, 23.0, Color(0.04, 0.09, 0.14, 0.34))
	for i in 4:
		var step := Rect2(c + Vector2(-58 - i * 8, 18 + i * 8), Vector2(116 + i * 16, 8))
		draw_rect(step, Color(0.45, 0.48, 0.54))
		draw_rect(step, INK, false, 1.2)
	var left := Rect2(c + Vector2(-58, -82), Vector2(25, 104))
	var right := Rect2(c + Vector2(33, -82), Vector2(25, 104))
	var top := [c + Vector2(-58, -82), c + Vector2(-38, -116), c + Vector2(38, -116), c + Vector2(58, -82), c + Vector2(33, -82), c + Vector2(22, -94), c + Vector2(-22, -94), c + Vector2(-33, -82)]
	draw_rect(left, CREAM)
	draw_rect(right, CREAM)
	draw_colored_polygon(top, CREAM)
	draw_rect(left, INK, false, 2.0)
	draw_rect(right, INK, false, 2.0)
	draw_polyline(top + [top[0]], INK, 2.0)
	draw_circle(c + Vector2(0, -105), 8.0, PAPER)
	draw_circle(c + Vector2(0, -105), 8.0, INK, false, 1.5)
	if battle.crossing_open:
		var inner := Rect2(c + Vector2(-31, -91), Vector2(62, 112))
		draw_rect(inner, VIOLET)
		for i in 3:
			var wave := PackedVector2Array()
			for n in 12:
				var yy := -88.0 + n * 9.0
				wave.append(c + Vector2(-15.0 + i * 15.0 + sin(yy * 0.09 + i + Time.get_ticks_msec() * 0.003) * 5.0, yy))
			draw_polyline(wave, Color(0.86, 0.67, 1.0, 0.55), 3.0)
	else:
		draw_rect(Rect2(c + Vector2(-31, -91), Vector2(62, 112)), Color(0.18, 0.20, 0.28))
		draw_line(c + Vector2(-31, -91), c + Vector2(31, 21), INK, 2.0)
		draw_line(c + Vector2(31, -91), c + Vector2(-31, 21), INK, 2.0)

func _draw_warnings() -> void:
	for warning in battle.warnings:
		var c := project(warning.pos)
		var pulse := 10.0 + sin(Time.get_ticks_msec() * 0.012) * 4.0
		draw_arc(c, pulse + 15.0, 0, TAU, 32, Color(1.0, 0.35, 0.22), 4.0)
		draw_line(c + Vector2(0, -32), c + Vector2(0, -66), Color(1.0, 0.35, 0.22), 4.0)
		draw_colored_polygon([c + Vector2(0, -80), c + Vector2(24, -61), c + Vector2(0, -48)], Color(0.86, 0.18, 0.20))

func _draw_route(last: Vector2, route: Array[Vector2i], color: Color) -> void:
	for tile in route:
		var next := Vector2(tile)
		var distance := last.distance_to(next)
		var steps := maxi(2, int(distance * 5.0))
		for n in steps:
			var p := last.lerp(next, float(n) / float(steps - 1))
			draw_circle(project(p), 4.0, INK)
			draw_circle(project(p), 2.6, color)
		last = next

func _draw_destination_marker(index: int, tile: Vector2i, color: Color) -> void:
	var c := project(Vector2(tile)) + Vector2((index - 1) * 16.0, -20.0)
	var rect := Rect2(c - Vector2(10, 9), Vector2(20, 18))
	draw_rect(rect, color)
	draw_rect(rect, INK, false, 1.5)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(6, 14), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)

func _draw_preview() -> void:
	if battle.planning or selected >= 0:
		for i in battle.allies.size():
			var planned := battle.allies[i]
			if planned.alive() and not planned.route.is_empty():
				var data: Dictionary = Battle.STATS[planned.role]
				_draw_route(planned.pos, planned.route, data.color.lightened(0.35))
				_draw_destination_marker(i, planned.route.back(), data.color)
	var target := hover_tile
	if cursor_visible:
		target = cursor
	if selected < 0 or selected >= battle.allies.size() or not battle.allies[selected].alive() or not battle.legal(target):
		return
	var points := _tile_points(target)
	draw_polyline(points + [points[0]], Color(1.0, 0.78, 0.24), 3.0)
	var squad := battle.allies[selected]
	var route := battle.find_route(squad.pos, target)
	_draw_route(squad.pos, route, PAPER)

func _draw_units() -> void:
	var units: Array = []
	for i in battle.allies.size():
		if battle.allies[i].alive():
			units.append({"squad": battle.allies[i], "friendly": true, "index": i})
	for i in battle.enemies.size():
		if battle.enemies[i].alive():
			units.append({"squad": battle.enemies[i], "friendly": false, "index": i})
	units.sort_custom(func(a, b): return a.squad.pos.x + a.squad.pos.y < b.squad.pos.x + b.squad.pos.y)
	for unit in units:
		_draw_squad(unit.squad, unit.friendly, unit.index)

func _squad_center(squad, index: int, friendly: bool) -> Vector2:
	var c := project(squad.pos)
	var team := battle.allies if friendly else battle.enemies
	for i in team.size():
		if i == index or not team[i].alive():
			continue
		var overlap := 1.0 - smoothstep(0.0, 0.45, squad.pos.distance_to(team[i].pos))
		c.x += (18.0 if i < index else -18.0) * overlap
	return c

func _draw_squad(squad, friendly: bool, index: int) -> void:
	var c := _squad_center(squad, index, friendly)
	var data: Dictionary = Battle.STATS[squad.role]
	var color: Color = data.color
	draw_ellipse(c + Vector2(0, 13), 35.0, 11.0, Color(0.03, 0.07, 0.12, 0.32))
	var alive_figures: int = squad.strength()
	var slots := [Vector2(-16, 1), Vector2(0, -3), Vector2(16, 1), Vector2(-13, 12), Vector2(3, 10), Vector2(18, 12)]
	for i in min(alive_figures, Battle.FIGURES):
		_draw_figure(c + slots[i], color, friendly)
	if squad.hit_flash > 0.0:
		draw_arc(c + Vector2(0, 3), 31.0, 0, TAU, 24, Color(1.0, 0.85, 0.55), 3.0)
	if squad.attack_flash > 0.0:
		for a in 8:
			var dir := Vector2.from_angle(a * TAU / 8.0)
			draw_line(c + dir * 20.0, c + dir * 28.0, Color(1.0, 0.74, 0.28), 2.0)
	var banner_x := -31.0 if friendly else 29.0
	draw_line(c + Vector2(banner_x, 4), c + Vector2(banner_x, -48), INK, 2.0)
	if friendly:
		draw_rect(Rect2(c + Vector2(banner_x, -49), Vector2(27, 20)), color)
		draw_rect(Rect2(c + Vector2(banner_x, -49), Vector2(27, 20)), INK, false, 1.4)
		var font := ThemeDB.fallback_font
		draw_string(font, c + Vector2(banner_x + 8, -34), str(index + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, PAPER)
	else:
		var pennant := [c + Vector2(banner_x, -49), c + Vector2(banner_x - 28, -39), c + Vector2(banner_x, -29)]
		draw_colored_polygon(pennant, color)
		draw_polyline(pennant + [pennant[0]], INK, 1.3)
	var width := 48.0
	draw_rect(Rect2(c + Vector2(-24, -61), Vector2(width, 5)), INK)
	draw_rect(Rect2(c + Vector2(-24, -61), Vector2(width * squad.hp / squad.max_hp, 5)), Color(0.55, 0.87, 0.54) if friendly else Color(0.9, 0.25, 0.24))
	if friendly and index == selected:
		draw_arc(c + Vector2(0, 7), 42.0, 0, TAU, 40, Color(1.0, 0.78, 0.22), 4.0)

func _draw_figure(c: Vector2, color: Color, friendly: bool) -> void:
	draw_line(c + Vector2(-3, 9), c + Vector2(-3, 15), INK, 2.0)
	draw_line(c + Vector2(3, 9), c + Vector2(3, 15), INK, 2.0)
	draw_rect(Rect2(c + Vector2(-5, -1), Vector2(10, 12)), color)
	draw_rect(Rect2(c + Vector2(-5, -1), Vector2(10, 12)), INK, false, 1.0)
	draw_circle(c + Vector2(0, -6), 5.0, Color(0.82, 0.68, 0.53))
	draw_arc(c + Vector2(0, -7), 6.0, PI, TAU, 12, INK, 4.0)
	if friendly:
		draw_rect(Rect2(c + Vector2(-6, 2), Vector2(4, 8)), PAPER)
	else:
		draw_line(c + Vector2(5, 0), c + Vector2(10, -9), INK, 2.0)

func _draw_cursor() -> void:
	if not cursor_visible or cursor.x < 0 or cursor.y < 0 or cursor.x >= Battle.SIZE or cursor.y >= Battle.SIZE:
		return
	var points := _tile_points(cursor)
	for i in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		draw_line(a, a.lerp(b, 0.28), Color(1.0, 0.86, 0.28), 3.0)
		draw_line(b, b.lerp(a, 0.28), Color(1.0, 0.86, 0.28), 3.0)
