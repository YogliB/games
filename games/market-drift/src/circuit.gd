extends RefCounted

const ROAD := 5.9
const LAPS := 3
const TOP_SPEED := 27.0
const STEP := 1.0 / 120.0
const PAINT := ["ffd351", "ef755b", "56c1b4", "a88deb", "e99458", "b8d389"]
const LANDMARKS := [Vector2(416,509), Vector2(610,476), Vector2(711,536), Vector2(809,496), Vector2(868,383), Vector2(1001,344), Vector2(1029,219), Vector2(910,119), Vector2(742,110), Vector2(580,160), Vector2(418,107), Vector2(301,145), Vector2(260,255), Vector2(134,301), Vector2(117,432), Vector2(232,517)]

class Car:
	var id: int
	var distance: float
	var side: float
	var slip := 0.0
	var speed := 0.0
	var yaw := 0.0
	var charge := 0.0
	var boost := 0.0
	var wall := 0.0
	var drifting := false
	var place := 0

	func _init(index: int, start: float, lane: float) -> void:
		id = index
		distance = start
		side = lane

var points := PackedVector3Array()
var cumulative := PackedFloat32Array()
var length := 0.0
var cars: Array[Car] = []
var player: Car
var elapsed := 0.0
var drift_seconds := 0.0
var boosts := 0
var wall_hits := 0
var finishing := 0

func _init() -> void:
	var count := LANDMARKS.size()
	for index in count:
		var a: Vector2 = LANDMARKS[index]
		var b: Vector2 = LANDMARKS[(index + 1) % count]
		var before: Vector2 = LANDMARKS[posmod(index - 1, count)]
		var after: Vector2 = LANDMARKS[(index + 2) % count]
		for j in 22:
			var p := a.cubic_interpolate(b, before, after, j / 22.0) / 8.0
			points.append(Vector3(p.x, elevation(p.x, p.y), p.y))
	for i in points.size():
		cumulative.append(length)
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		length += Vector2(a.x - b.x, a.z - b.z).length()
	reset()

static func elevation(x: float, z: float) -> float:
	return 5.9 + sin((x - 3.0) * 0.038) * 2.3 + cos(z * 0.075) * 1.45

func reset() -> void:
	elapsed = 0.0
	drift_seconds = 0.0
	boosts = 0
	wall_hits = 0
	finishing = 0
	player = Car.new(0, -16.0, 2.6)
	cars.assign([player, Car.new(1, -3.2, -2.65), Car.new(2, -3.2, 2.65), Car.new(3, -7.5, -2.65), Car.new(4, -7.5, 2.65), Car.new(5, -11.8, -2.65)])

func center(progress: float) -> Vector3:
	var meter := fposmod(progress, length)
	var idx := clampi(cumulative.bsearch(meter, false) - 1, 0, points.size() - 1)
	var next := (idx + 1) % points.size()
	var end := length if next == 0 else cumulative[next]
	return points[idx].lerp(points[next], (meter - cumulative[idx]) / (end - cumulative[idx]))

func direction(progress: float) -> Vector3:
	var d := center(progress + 1.15) - center(progress - 1.15)
	return Vector3(d.x, 0, d.z).normalized()

func point(progress: float, offset: float = 0.0) -> Vector3:
	var along := direction(progress)
	return center(progress) + Vector3(-along.z, 0, along.x) * offset

func bend(progress: float) -> float:
	var before := direction(progress - 1.0)
	var after := direction(progress + 6.0)
	return -before.signed_angle_to(after, Vector3.UP)

func lap() -> int:
	return clampi(1 + floori(player.distance / length), 1, LAPS)

func position() -> int:
	if player.place > 0:
		return player.place
	var rank := 1
	for car in cars:
		if car != player and (car.place > 0 or car.distance > player.distance):
			rank += 1
	return rank

func pilot() -> Vector4:
	var turn := bend(player.distance)
	var drift := player.boost == 0 and player.charge < 0.62 and (player.drifting or (absf(turn) > 0.30 and absf(player.side) < 3.2))
	return Vector4(1, 0, clampf(turn * 0.6 - player.side * 0.19 - player.slip * 0.10, -1, 1), float(drift))

func advance(drive: Vector4, dt: float = STEP) -> void:
	if player.place > 0:
		return
	elapsed += dt
	var finish := length * LAPS
	var arrivals := []
	for car in cars:
		if car.place > 0:
			continue
		var before := car.distance
		if car == player:
			_drive_player(drive, dt)
		else:
			_drive_rival(car, dt)
		if car.distance >= finish:
			arrivals.append([car, (finish - before) / (car.distance - before)])
	arrivals.sort_custom(func(a, b): return a[1] < b[1])
	for result in arrivals:
		finishing += 1
		result[0].place = finishing

func _drive_player(input: Vector4, dt: float) -> void:
	var car := player
	var was_drifting := car.drifting
	car.wall = maxf(0, car.wall - dt)
	car.boost = maxf(0, car.boost - dt)
	car.drifting = input.w > 0 and car.speed > 8.2 and (absf(input.z) > 0.16 or absf(car.slip) > 1.6)
	if car.drifting:
		car.charge = minf(1, car.charge + dt * 1.18)
		drift_seconds += dt
	elif was_drifting:
		if input.w == 0 and car.charge >= 0.37 and car.wall == 0:
			car.boost = 0.45 + car.charge * 0.65
			boosts += 1
		car.charge = 0
	var acceleration := input.x * 15.0 - input.y * 28.0 - 2.4 - car.speed * 0.17
	var cap := TOP_SPEED
	if car.drifting:
		acceleration -= 2.8
	if car.boost > 0:
		acceleration += 9.0
		cap += 6.1
	car.speed = clampf(car.speed + acceleration * dt, 0, cap)
	var pace := car.speed / TOP_SPEED
	var sideways := (input.z * (24.5 if car.drifting else 16.8) - bend(car.distance) * 10.9 * pace) * pace
	car.slip = lerpf(car.slip, sideways, minf(1, dt * (2.7 if car.drifting else 8.5)))
	car.side += car.slip * dt
	var edge := ROAD - 1.10
	if absf(car.side) > edge:
		if car.wall == 0:
			car.speed *= 0.79
			wall_hits += 1
		car.speed = minf(car.speed, 19.1)
		car.wall = 0.22
		car.side = clampf(car.side, -edge, edge)
		car.slip = 0
		car.charge = 0
		car.boost = 0
	var drift_yaw := input.z * 0.48 if car.drifting else 0.0
	car.yaw = lerpf(car.yaw, clampf(car.slip * 0.055 + drift_yaw, -0.79, 0.79), minf(1, dt * 8.5))
	car.distance += car.speed * dt

func _drive_rival(car: Car, dt: float) -> void:
	var turn := bend(car.distance)
	var target := 21.6 + car.id * 0.92 - absf(turn) * 4.3 + sin(elapsed * 0.68 + car.id) * 2.4
	car.speed = minf(target, car.speed + (9.5 + 0.3 * car.id) * dt)
	var lane := sin(car.distance / 21.0 + car.id * 1.2) * 2.1 + (car.id - 3) * 0.59
	car.side = lerpf(car.side, lane, minf(1.0, dt * 1.65))
	car.yaw = turn * 0.14
	car.distance += car.speed * dt

func result() -> Dictionary:
	return {"elapsed": snappedf(elapsed, 0.01), "lap": lap(), "position": position(), "kmh": roundi(player.speed * 3.6), "finished": player.place > 0, "drifting": player.drifting, "boosts": boosts, "drift_seconds": snappedf(drift_seconds, 0.01), "wall_hits": wall_hits}
