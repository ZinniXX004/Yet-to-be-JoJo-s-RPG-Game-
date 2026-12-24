extends RefCounted
## How each skill looks when it lands: one pattern per skill, built from flat polygons.
## Fixed per skill, so a redraw does not make it flicker.

const Palette := preload("res://scripts/palette.gd")

const GEM := [Vector2(1, 0), Vector2(0.45, 0.42), Vector2(-0.45, 0.42), Vector2(-1, 0), Vector2(-0.45, -0.42), Vector2(0.45, -0.42)]
const SHEET := [Vector2(1, 0.7), Vector2(-1, 0.7), Vector2(-1, -0.7), Vector2(0.55, -0.7), Vector2(1, -0.25)]
const BLADE := [
	Vector2(1, 0), Vector2(0.2, 0.1), Vector2(0.0, 0.1), Vector2(0.0, 0.24), Vector2(-0.1, 0.24), Vector2(-0.1, 0.07), Vector2(-0.6, 0.07),
	Vector2(-0.6, -0.07), Vector2(-0.1, -0.07), Vector2(-0.1, -0.24), Vector2(0.0, -0.24), Vector2(0.0, -0.1), Vector2(0.2, -0.1),
]


## Fills `shape` with the pattern of `skill`, in `ink` with edges in `edge`. False if it has none.
static func draw(canvas: CanvasItem, skill: String, shape: PackedVector2Array, ink: Color, edge: Color) -> bool:
	var box := Rect2(shape[0], Vector2.ZERO)
	for point in shape:
		box = box.expand(point)
	var random := RandomNumberGenerator.new()
	random.seed = skill.hash()
	var centre := box.get_center()
	var unit := box.size.y / 100.0
	var add := func(points: PackedVector2Array, color := ink) -> void:
		for piece in Geometry2D.intersect_polygons(shape, points):
			# What the edge of the panel leaves can be too thin to fill, and Godot calls that an error.
			if not Geometry2D.triangulate_polygon(piece).is_empty():
				Palette.fill(canvas, piece, color)
				Palette.outline(canvas, piece, edge, 2.0)
	match skill:
		"critical":
			for ray in 40:
				var turn := TAU * (ray + random.randf_range(-0.3, 0.3)) / 40.0
				var tip := centre + Vector2.from_angle(turn) * random.randf_range(34.0, 60.0) * unit
				add.call(_wedge(tip, centre + Vector2.from_angle(turn) * 150.0 * unit, random.randf_range(3.0, 9.0) * unit))
		"skill.rush_barrage":
			# Blow upon blow, too many to count.
			for at in _scatter(box, 24.0 * unit, random):
				var size := random.randf_range(9.0, 20.0) * unit
				add.call(_star(at, size, size * 0.45, 9, random))
		"skill.tempo_halt":
			# The rings of a dial that has stopped.
			for ring in 6:
				for part in 12:
					var turn := TAU * (part + ring * 0.5) / 12.0
					add.call(_arc(centre, (18.0 + ring * 13.0) * unit, 4.0 * unit, turn, turn + TAU / 16.0))
		"skill.time_stop":
			# Wide rays that meet behind the Stand.
			for ray in 16:
				var turn := TAU * ray / 16.0
				add.call(PackedVector2Array([
					centre + Vector2.from_angle(turn) * 14.0 * unit,
					centre + Vector2.from_angle(turn - 0.1) * 400.0 * unit,
					centre + Vector2.from_angle(turn + 0.1) * 400.0 * unit,
				]))
			for part in 12:
				var turn := TAU * part / 12.0
				add.call(_arc(centre, 46.0 * unit, 5.0 * unit, turn + 0.04, turn + TAU / 12.0 - 0.04), edge)
		"skill.restore":
			# Splinters on their way back into one piece: closed in the middle, still apart outside.
			var knots: Array = []
			for ring in 7:
				var row := PackedVector2Array()
				for part in 11:
					var turn := TAU * (part + random.randf_range(-0.3, 0.3)) / 11.0
					row.append(centre + Vector2.from_angle(turn) * (ring + random.randf_range(-0.3, 0.3)) * 21.0 * unit)
				knots.append(row)
			for ring in 6:
				for part in 11:
					var next := (part + 1) % 11
					var cell := PackedVector2Array([knots[ring][part], knots[ring + 1][part], knots[ring + 1][next], knots[ring][next]])
					var middle := (cell[0] + cell[1] + cell[2] + cell[3]) / 4.0
					for corner in 4:
						cell[corner] = middle.lerp(cell[corner], 0.95 - ring * 0.1)
					add.call(cell)
		"skill.concussive_slam":
			add.call(_star(centre, 62.0 * unit, 30.0 * unit, 15, random))
			for crack in 9:
				var turn := TAU * crack / 9.0 + random.randf_range(-0.2, 0.2)
				var bend := centre + Vector2.from_angle(turn) * 74.0 * unit
				add.call(_wedge(centre + Vector2.from_angle(turn + 0.5) * 130.0 * unit, bend, 3.0 * unit))
				add.call(_wedge(bend, centre + Vector2.from_angle(turn) * 50.0 * unit, 5.0 * unit))
		"skill.emerald_splash":
			# Cut stones, all flying the same way.
			for at in _scatter(box, 25.0 * unit, random):
				add.call(_cut(at, GEM, random.randf_range(6.0, 15.0) * unit, -0.45))
		"skill.emerald_snare":
			# Cords that wind across the whole panel.
			for cord in 7:
				var line := PackedVector2Array()
				var phase := random.randf() * TAU
				for step in 41:
					var x := box.position.x + box.size.x * step / 40.0
					line.append(Vector2(x, box.position.y + box.size.y * (cord + 0.5) / 7.0 + sin(step * 0.42 + phase) * 11.0 * unit))
				add.call(_ribbon(line, 1.7 * unit))
		"skill.riposte":
			for thrust in 9:
				var y := box.position.y + box.size.y * (thrust + random.randf_range(0.2, 0.8)) / 9.0
				var tip := Vector2(box.position.x + box.size.x * random.randf_range(0.55, 1.0), y)
				add.call(_wedge(tip, Vector2(box.position.x - 40.0, y + 9.0 * unit), 2.4 * unit))
		"skill.rage_focus":
			for flame in 26:
				var x := box.position.x + box.size.x * (flame + random.randf()) / 26.0
				var top := box.end.y - box.size.y * random.randf_range(0.25, 0.95)
				add.call(PackedVector2Array([Vector2(x - 3.4 * unit, box.end.y), Vector2(x + 2.0 * unit, top), Vector2(x + 3.4 * unit, box.end.y)]))
		"skill.blade_volley":
			for at in _scatter(box, 36.0 * unit, random):
				add.call(_cut(at, BLADE, random.randf_range(20.0, 30.0) * unit, 0.55 + random.randf_range(-0.12, 0.12)))
		"skill.blood_drain":
			for stream in 11:
				var turn := TAU * stream / 11.0
				var line := PackedVector2Array()
				for step in 13:
					line.append(centre + Vector2.from_angle(turn + step * 0.13) * (6.0 + step * 9.0) * unit)
				add.call(_ribbon(line, 5.0 * unit, true))
		"skill.sun_flare":
			for ray in 18:
				var turn := TAU * ray / 18.0
				var line := PackedVector2Array()
				for step in 9:
					line.append(centre + Vector2.from_angle(turn + sin(step * 0.9) * 0.1) * (100.0 - step * 9.0 + (12.0 if ray % 2 else 0.0)) * unit)
				add.call(_ribbon(line, 5.0 * unit, true))
			add.call(_blob(centre, 34.0 * unit, 24, 0.0))
		"skill.flurry_cut":
			# Loose sheets, and the two cuts that go through them.
			for at in _scatter(box, 27.0 * unit, random):
				add.call(_cut(at, SHEET, random.randf_range(9.0, 14.0) * unit, random.randf() * TAU))
			for cut in 2:
				var way := Vector2(1.0, -0.5 if cut == 0 else 0.5)
				add.call(PackedVector2Array([
					centre - way * 140.0 * unit, centre + Vector2(0, -6.0 * unit), centre + way * 140.0 * unit, centre + Vector2(0, 6.0 * unit),
				]), edge)
		"skill.wither_hex":
			for thread in 21:
				var x := box.position.x + box.size.x * (thread + 0.5) / 21.0
				var end := box.position.y + box.size.y * random.randf_range(0.35, 1.05)
				add.call(PackedVector2Array([Vector2(x - 0.8 * unit, box.position.y), Vector2(x + 0.8 * unit, box.position.y), Vector2(x + 0.8 * unit, end), Vector2(x - 0.8 * unit, end)]))
				add.call(_blob(Vector2(x, end), 2.6 * unit, 8, 0.0))
				add.call(_blob(Vector2(x, lerpf(box.position.y, end, 0.6)), 1.7 * unit, 8, 0.0))
		"skill.grave_toll":
			# Sound that rolls out from one point above.
			var from := Vector2(centre.x, box.position.y)
			for wave in 7:
				add.call(_arc(from, (16.0 + wave * 17.0) * unit, (9.0 - wave) * unit, 0.0, PI, 40))
		"skill.erase_time":
			# Strips of the moment that are simply missing.
			for strip in 9:
				if strip % 2 == 0:
					continue
				var top := box.position.y + box.size.y * strip / 9.0
				var side := random.randf_range(0.0, 0.35) * box.size.x
				add.call(PackedVector2Array([
					Vector2(box.position.x + side, top), Vector2(box.end.x, top),
					Vector2(box.end.x - side * 0.6, top + 9.0 * unit), Vector2(box.position.x, top + 9.0 * unit),
				]))
		"skill.crimson_rage":
			for claw in 4:
				var shift := Vector2((claw - 1.5) * 34.0 * unit, 0)
				add.call(PackedVector2Array([
					centre + shift + Vector2(46.0, -70.0) * unit, centre + shift + Vector2(9.0, -4.0) * unit,
					centre + shift + Vector2(-46.0, 70.0) * unit, centre + shift + Vector2(-3.0, -8.0) * unit,
				]))
		_:
			return false
	return true


static func _wedge(tip: Vector2, base: Vector2, width: float) -> PackedVector2Array:
	var side := (base - tip).orthogonal().normalized() * width
	return PackedVector2Array([tip, base - side, base + side])


static func _blob(at: Vector2, radius: float, corners: int, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in corners:
		points.append(at + Vector2.from_angle(turn + TAU * i / corners) * radius)
	return points


static func _star(at: Vector2, outer: float, inner: float, tips: int, random: RandomNumberGenerator) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in tips * 2:
		var radius := inner if i % 2 else outer * random.randf_range(0.75, 1.15)
		points.append(at + Vector2.from_angle(TAU * i / (tips * 2)) * radius)
	return points


static func _arc(at: Vector2, radius: float, width: float, from: float, to: float, steps := 6) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in steps + 1:
		points.append(at + Vector2.from_angle(lerpf(from, to, float(i) / steps)) * (radius + width))
	for i in range(steps, -1, -1):
		points.append(at + Vector2.from_angle(lerpf(from, to, float(i) / steps)) * radius)
	return points


static func _cut(at: Vector2, corners: Array, size: float, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for corner in corners:
		points.append(at + (corner * size).rotated(turn))
	return points


# One point near the middle of every square of a grid: random, with no hole and no heap.
static func _scatter(box: Rect2, step: float, random: RandomNumberGenerator) -> Array:
	var points: Array = []
	for row in ceili(box.size.y / step):
		for column in ceili(box.size.x / step):
			points.append(box.position + Vector2(column + random.randf_range(0.1, 0.9), row + random.randf_range(0.1, 0.9)) * step)
	return points


static func _ribbon(line: PackedVector2Array, width: float, pointed := false) -> PackedVector2Array:
	var there := PackedVector2Array()
	var back := PackedVector2Array()
	for i in line.size():
		var way := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var side := way.orthogonal().normalized() * width * (float(i + 1) / line.size() if pointed else 1.0)
		there.append(line[i] + side)
		back.append(line[i] - side)
	back.reverse()
	return there + back
