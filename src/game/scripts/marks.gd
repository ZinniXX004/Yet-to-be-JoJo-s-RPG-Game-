extends RefCounted
## How each skill looks: one pattern per skill, built from flat polygons that arrive one after another.
## Fixed per skill, so a redraw does not make it flicker. A place that turns light and dark more than three
## times a second can cause a seizure, so nothing here spins fast or passes the same spot often.

const Palette := preload("res://scripts/palette.gd")

const GEM := [Vector2(1, 0), Vector2(0.45, 0.42), Vector2(-0.45, 0.42), Vector2(-1, 0), Vector2(-0.45, -0.42), Vector2(0.45, -0.42)]
const SHEET := [Vector2(1, 0.7), Vector2(-1, 0.7), Vector2(-1, -0.7), Vector2(0.55, -0.7), Vector2(1, -0.25)]
const NEEDLE := [Vector2(1, 0), Vector2(-1, 0.045), Vector2(-0.8, 0), Vector2(-1, -0.045)]
const BLADE := [
	Vector2(1, 0), Vector2(0.2, 0.1), Vector2(0.0, 0.1), Vector2(0.0, 0.24), Vector2(-0.1, 0.24), Vector2(-0.1, 0.07), Vector2(-0.6, 0.07),
	Vector2(-0.6, -0.07), Vector2(-0.1, -0.07), Vector2(-0.1, -0.24), Vector2(0.0, -0.24), Vector2(0.0, -0.1), Vector2(0.2, -0.1),
]
const FIST := [
	Vector2(-1.0, -0.3), Vector2(-0.88, -0.62), Vector2(-0.62, -0.66), Vector2(-0.5, -0.5), Vector2(-0.36, -0.74), Vector2(-0.12, -0.76),
	Vector2(0.0, -0.56), Vector2(0.12, -0.76), Vector2(0.38, -0.74), Vector2(0.5, -0.5), Vector2(0.64, -0.66), Vector2(0.9, -0.58),
	Vector2(1.0, -0.26), Vector2(0.94, 0.36), Vector2(0.7, 0.64), Vector2(-0.56, 0.68), Vector2(-0.92, 0.42),
]
const FINGERS := [
	[Vector2(-0.5, -0.5), Vector2(-0.46, 0.08)], [Vector2(0.0, -0.56), Vector2(0.0, 0.08)], [Vector2(0.5, -0.5), Vector2(0.46, 0.06)],
	[Vector2(-0.86, 0.12), Vector2(0.42, 0.1), Vector2(0.56, 0.28), Vector2(0.36, 0.46), Vector2(-0.5, 0.44)],
]

# What a Stand throws past itself: the shape, how many, how large, and how far apart they fly.
const THROWN := {
	"skill.emerald_splash": [GEM, 20, 74.0, 0.8],
	"skill.riposte": [NEEDLE, 9, 420.0, 0.35],
	"skill.blade_volley": [BLADE, 9, 190.0, 0.6],
	"skill.flurry_cut": [SHEET, 12, 72.0, 0.9],
}
# How often the sound of a skill comes back while its pattern runs. Once for a skill that is not here.
const BEATS := {
	"skill.rush_barrage": 16, "skill.emerald_splash": 11, "skill.blade_volley": 9, "skill.riposte": 9, "skill.wither_hex": 7,
	"skill.flurry_cut": 6, "skill.crimson_rage": 4, "skill.emerald_snare": 3,
}
# The last piece of a pattern sets out at this share of the time.
const LAST_START := 0.7


## Fills `shape` with the pattern of `skill`, in `ink` with edges in `edge`. False if it has none.
## `progress` runs from 0 to 1, where the pattern is complete and stays as it is.
static func draw(canvas: CanvasItem, skill: String, shape: PackedVector2Array, ink: Color, edge: Color, progress := 1.0) -> bool:
	var box := _bounds(shape)
	var random := RandomNumberGenerator.new()
	random.seed = skill.hash()
	var centre := box.get_center()
	var unit := box.size.y / 100.0
	var add := func(points: PackedVector2Array, color := ink) -> void: _add(canvas, shape, points, color, edge, 2.0)
	match skill:
		"critical":
			for ray in 40:
				var way := Vector2.from_angle(TAU * (ray + random.randf_range(-0.3, 0.3)) / 40.0) * unit
				var reach := lerpf(150.0, random.randf_range(34.0, 60.0), _part(progress, 0.0, 0.2))
				add.call(_wedge(centre + way * reach, centre + way * 150.0, random.randf_range(3.0, 9.0) * unit))
		"skill.strike":
			add.call(_star(centre, 46.0 * unit * _pop(progress, 0.0, 0.6), 11, 0.37, random))
		"skill.guard_stance":
			# Two plates that close.
			for side in [-1.0, 1.0]:
				var near := centre + Vector2(side * box.size.x * lerpf(0.55, 0.012, _part(progress, 0.0, 0.7)), 0)
				var far := centre + Vector2(side * box.size.x, 0)
				var lean := Vector2(4.0, -30.0) * unit
				add.call(PackedVector2Array([near + lean, far + lean, far - lean, near - lean]))
		"skill.rush_barrage":
			# Blow upon blow, too many to count.
			var spots := _blows(box, unit, random)
			for i in spots.size():
				add.call(_star(spots[i], random.randf_range(9.0, 20.0) * unit * _pop(progress, float(i) / spots.size(), 0.12), 9, 0.45, random))
		"skill.tempo_halt":
			# The rings of a dial that turns until it stops.
			var swing := (1.0 - _part(progress, 0.0, 0.85)) * 0.9
			for ring in 6:
				var width := 4.0 * unit * _part(progress, ring / 6.0, 0.4)
				for part in 12:
					var turn := TAU * (part + ring * 0.5) / 12.0 + (swing if ring % 2 else -swing)
					add.call(_arc(centre, (18.0 + ring * 13.0) * unit, width, turn, turn + TAU / 16.0))
		"skill.time_stop":
			# Wide rays that meet behind the Stand.
			var reach := lerpf(14.0, 400.0, _part(progress, 0.0, 0.6))
			for ray in 16:
				var turn := TAU * ray / 16.0
				add.call(PackedVector2Array([
					centre + Vector2.from_angle(turn) * 14.0 * unit,
					centre + Vector2.from_angle(turn - 0.1) * reach * unit,
					centre + Vector2.from_angle(turn + 0.1) * reach * unit,
				]))
			for part in 12:
				var turn := TAU * part / 12.0
				add.call(_arc(centre, 46.0 * unit * _part(progress, 0.0, 0.5), 5.0 * unit, turn + 0.04, turn + TAU / 12.0 - 0.04), edge)
		"skill.restore":
			# Splinters on their way back into one piece: closed in the middle, still apart outside.
			var home := _part(progress, 0.0, 0.9)
			var cells := splinters(centre, 21.0 * unit, random)
			for i in cells.size():
				var ring := i / 11
				var middle: Vector2 = (cells[i][0] + cells[i][1] + cells[i][2] + cells[i][3]) / 4.0
				var from := centre + (middle - centre) * lerpf(1.9, 1.0, home)
				var size := lerpf(0.35, 0.95 - ring * 0.1, home)
				var spin := (1.0 - home) * (1.8 if ring % 2 else -1.8)
				add.call(PackedVector2Array(Array(cells[i]).map(func(corner): return from + ((corner - middle) * size).rotated(spin))))
		"skill.concussive_slam":
			add.call(_star(centre, 62.0 * unit * _pop(progress, 0.0, 0.35), 15, 0.48, random))
			var open := _part(progress, 0.3, 0.4)
			for crack in 9:
				var turn := TAU * crack / 9.0 + random.randf_range(-0.2, 0.2)
				var root := centre + Vector2.from_angle(turn) * 50.0 * unit
				var bend := centre + Vector2.from_angle(turn) * 74.0 * unit
				add.call(_wedge(bend.lerp(centre + Vector2.from_angle(turn + 0.5) * 130.0 * unit, open), bend, 3.0 * unit))
				add.call(_wedge(root.lerp(bend, open), root, 5.0 * unit))
		"skill.emerald_splash":
			# Cut stones, all flying the same way.
			for spot in _scatter(box, 25.0 * unit, random):
				var from: Vector2 = spot - Vector2.from_angle(-0.45) * box.size.x * 1.2
				add.call(_cut(from.lerp(spot, _part(progress, _shuffled(spot))), GEM, random.randf_range(6.0, 15.0) * unit, -0.45))
		"skill.emerald_snare":
			# Cords that wind across the whole panel.
			for cord in 7:
				var phase := random.randf() * TAU
				var pull := _part(progress, cord / 6.0)
				var line := PackedVector2Array()
				for step in ceili(41 * pull):
					var wave := sin(step * 0.42 + phase + (1.0 - pull) * 5.0) * 11.0 * unit
					line.append(box.position + Vector2(box.size.x * step / 40.0, box.size.y * (cord + 0.5) / 7.0 + wave))
				add.call(_ribbon(line, 1.7 * unit))
		"skill.riposte":
			for thrust in 9:
				var y := box.position.y + box.size.y * (thrust + random.randf_range(0.2, 0.8)) / 9.0
				var tip := Vector2(box.position.x + box.size.x * random.randf_range(0.55, 1.0), y)
				var base := Vector2(box.position.x - 40.0, y + 9.0 * unit)
				add.call(_wedge(base.lerp(tip, _part(progress, (thrust * 4 % 9) / 8.0, 0.15)), base, 2.4 * unit))
		"skill.rage_focus":
			for flame in 26:
				var x := box.position.x + box.size.x * (flame + random.randf()) / 26.0
				var height := box.size.y * random.randf_range(0.25, 0.95) * _pop(progress, (flame * 7 % 26) / 25.0, 0.5)
				add.call(PackedVector2Array([Vector2(x - 3.4 * unit, box.end.y), Vector2(x + 2.0 * unit, box.end.y - height), Vector2(x + 3.4 * unit, box.end.y)]))
		"skill.blade_volley":
			for spot in _scatter(box, 36.0 * unit, random):
				var size := random.randf_range(20.0, 30.0) * unit
				var turn := PI - 0.55 + random.randf_range(-0.12, 0.12)
				var from: Vector2 = spot - Vector2.from_angle(turn) * box.size.x * 1.3
				add.call(_cut(from.lerp(spot, _part(progress, _shuffled(spot), 0.2)), BLADE, size, turn))
		"skill.blood_drain":
			for stream in 11:
				var turn := TAU * stream / 11.0 - (1.0 - progress) * 0.6
				var line := PackedVector2Array()
				for step in 13:
					line.append(centre + Vector2.from_angle(turn + step * 0.13) * (6.0 + step * 9.0) * unit)
				add.call(_ribbon(line.slice(12 - ceili(12 * _part(progress, 0.0, 0.8))), 5.0 * unit, true))
		"skill.sun_flare":
			var out := _part(progress, 0.2, 0.5)
			for ray in 18:
				var line := PackedVector2Array()
				for step in 9:
					var turn := TAU * ray / 18.0 + sin(step * 0.9 + (1.0 - progress) * 4.0) * 0.1
					var reach := 100.0 - step * 9.0 + (12.0 if ray % 2 else 0.0)
					line.append(centre + Vector2.from_angle(turn) * lerpf(28.0 - step * 0.5, reach, out) * unit)
				add.call(_ribbon(line, 5.0 * unit, true))
			add.call(_blob(centre, 34.0 * unit * _pop(progress, 0.0, 0.4), 24))
		"skill.flurry_cut":
			# Loose sheets, and the two cuts that go through them.
			var loose := _part(progress, 0.0, 0.8)
			for spot in _scatter(box, 27.0 * unit, random):
				var size := random.randf_range(9.0, 14.0) * unit
				add.call(_cut(centre.lerp(spot, loose), SHEET, size * loose, random.randf() * TAU + (1.0 - loose) * 2.0))
			for cut in 2:
				var way := Vector2(140.0, -70.0 if cut == 0 else 70.0) * unit
				var long := _part(progress, 0.5 + 0.5 * cut, 0.2)
				var middle := (centre - way).lerp(centre, long)
				var width := Vector2(0, 6.0 * unit * long)
				add.call(PackedVector2Array([centre - way, middle - width, (centre - way).lerp(centre + way, long), middle + width]), edge)
		"skill.wither_hex":
			for thread in 21:
				var x := box.position.x + box.size.x * (thread + 0.5) / 21.0
				var down := _part(progress, (thread * 8 % 21) / 20.0, 0.5)
				var end := box.position.y + box.size.y * random.randf_range(0.35, 1.05) * down
				if down > 0.0:
					var half := Vector2(0.8 * unit, 0)
					var top := Vector2(x, box.position.y)
					add.call(PackedVector2Array([top - half, top + half, Vector2(x, end) + half, Vector2(x, end) - half]))
					add.call(_blob(Vector2(x, end), 2.6 * unit, 8))
					add.call(_blob(Vector2(x, lerpf(box.position.y, end, 0.6)), 1.7 * unit, 8))
		"skill.grave_toll":
			# Sound that rolls out from one point above.
			for wave in 7:
				var reach := (16.0 + wave * 17.0) * unit * _part(progress, (6 - wave) / 6.0, 0.6)
				add.call(_arc(Vector2(centre.x, box.position.y), reach, (9.0 - wave) * unit, 0.0, PI, 40))
		"skill.erase_time":
			# Strips of the moment that are simply missing.
			for strip: int in [1, 3, 5, 7]:
				var top := box.position.y + box.size.y * strip / 9.0
				var side := random.randf_range(0.0, 0.35) * box.size.x
				var gone := _part(progress, strip / 7.0, 0.25)
				add.call(PackedVector2Array([
					Vector2(box.position.x + side, top), Vector2(lerpf(box.position.x + side, box.end.x, gone), top),
					Vector2(lerpf(box.position.x, box.end.x - side * 0.6, gone), top + 9.0 * unit), Vector2(box.position.x, top + 9.0 * unit),
				]))
		"skill.crimson_rage":
			for claw in 4:
				var shift := centre + Vector2((claw - 1.5) * 34.0 * unit, 0)
				var start := shift + Vector2(46.0, -70.0) * unit
				var rip := _part(progress, claw / 3.0, 0.2)
				add.call(PackedVector2Array([
					start, start.lerp(shift + Vector2(9.0, -4.0) * unit, rip),
					start.lerp(shift + Vector2(-46.0, 70.0) * unit, rip), start.lerp(shift + Vector2(-3.0, -8.0) * unit, rip),
				]))
		_:
			return false
	return true


## What leaves the Stand at `from` and passes in front of it. Gone when the pattern is complete.
## `forward` is 1 for a Stand that faces right and -1 for one that faces left.
static func draw_front(canvas: CanvasItem, skill: String, shape: PackedVector2Array, from: Vector2, forward: float, progress: float) -> void:
	var box := _bounds(shape)
	var random := RandomNumberGenerator.new()
	random.seed = skill.hash()
	var add := func(points: PackedVector2Array) -> void: _add(canvas, shape, points, Palette.PAPER, Palette.INK, 5.0)
	# A fist and the streak behind it. The streak leaves the shoulder alone, where every arm would pass.
	var fist := func(spot: Vector2, size: float, flown: float) -> void:
		var start := (from + Vector2(165.0 if spot.x > from.x else -165.0, -20.0)).lerp(spot, 0.45)
		var at := start.lerp(spot, flown)
		var side := (at - start).orthogonal().normalized() * size
		add.call(PackedVector2Array([start - side * 0.35, start + side * 0.35, at + side * 0.7, at - side * 0.7]))
		var turn := wrapf((at - from).angle() + PI / 2.0, -PI, PI) * 0.35
		add.call(_cut(at, FIST, size, turn))
		for line in FINGERS:
			for piece in Geometry2D.intersect_polyline_with_polygon(_cut(at, line, size, turn), shape):
				canvas.draw_polyline(piece, Palette.INK, 4.0, true)
	match skill:
		"skill.rush_barrage":
			var spots := _blows(box, box.size.y / 100.0, random)
			for i in range(0, spots.size(), 4):
				var life := (progress - LAST_START * i / spots.size() + 0.05) / 0.13
				if life > 0.0 and life < 1.0:
					fist.call(spots[i], random.randf_range(64.0, 86.0), ease(minf(life / 0.4, 1.0), 0.5))
		"skill.concussive_slam":
			if progress > 0.0 and progress < 0.75:
				fist.call(from + Vector2(forward * 190.0, 40.0), 190.0, ease(minf(progress / 0.09, 1.0), 0.5))
		"skill.crimson_rage":
			for claw in 4:
				var life := _life(progress, claw / 3.0, 0.2)
				var start := from + Vector2((claw - 1.5) * 150.0 - forward * 250.0, -340.0)
				var way := Vector2(forward * 480.0, 720.0)
				var head := start + way * ease(life, 0.5)
				var tail := start + way * life ** 3
				var side := way.orthogonal().normalized() * 26.0
				add.call(PackedVector2Array([tail, (tail + head) / 2.0 + side, head, (tail + head) / 2.0 - side * 0.4]))
	var thrown: Array = THROWN.get(skill, [])
	for i in (thrown[1] if thrown else 0):
		var lane := fposmod(i * 0.618, 1.0) * 2.0 - 1.0
		var way := Vector2.from_angle(lane * thrown[3]) * Vector2(forward, 1.0)
		var size: float = thrown[2] * random.randf_range(0.7, 1.2)
		var life := _life(progress, float(i) / (thrown[1] - 1), 0.24)
		if life > 0.0 and life < 1.0:
			add.call(_cut(from + Vector2(0, lane * 170.0) + way * (120.0 + 1000.0 * life), thrown[0], size * lerpf(0.5, 1.4, life), way.angle()))


## A plane broken into 66 pieces: six rings of eleven around `centre`, each ring `size` wide.
static func splinters(centre: Vector2, size: float, random: RandomNumberGenerator) -> Array:
	var knots: Array = []
	for ring in 7:
		var row := PackedVector2Array()
		for part in 11:
			var turn := TAU * (part + random.randf_range(-0.3, 0.3)) / 11.0
			row.append(centre + Vector2.from_angle(turn) * (ring + random.randf_range(-0.3, 0.3)) * size)
		knots.append(row)
	var cells: Array = []
	for ring in 6:
		for part in 11:
			var next := (part + 1) % 11
			cells.append(PackedVector2Array([knots[ring][part], knots[ring + 1][part], knots[ring + 1][next], knots[ring][next]]))
	return cells


# How far a piece has come that sets out at `turn` of the way to LAST_START and needs `share` of the time.
static func _life(progress: float, turn: float, share: float) -> float:
	return clampf((progress - minf(LAST_START, 1.0 - share) * turn) / share, 0.0, 1.0)


# The same, fast at first.
static func _part(progress: float, turn: float, share := 0.3) -> float:
	return ease(_life(progress, turn, share), 0.3)


# The same for a size: a little too large before it settles.
static func _pop(progress: float, turn: float, share: float) -> float:
	var left := 1.0 - _life(progress, turn, share)
	return 1.0 - 2.7 * left ** 3 + 1.7 * left ** 2


static func _bounds(shape: PackedVector2Array) -> Rect2:
	var box := Rect2(shape[0], Vector2.ZERO)
	for point in shape:
		box = box.expand(point)
	return box


static func _add(canvas: CanvasItem, shape: PackedVector2Array, points: PackedVector2Array, color: Color, edge: Color, width: float) -> void:
	for piece in Geometry2D.intersect_polygons(shape, points):
		Palette.fill(canvas, piece, color)
		Palette.outline(canvas, piece, edge, width)


static func _wedge(tip: Vector2, base: Vector2, width: float) -> PackedVector2Array:
	var side := (base - tip).orthogonal().normalized() * width
	return PackedVector2Array([tip, base - side, base + side])


static func _blob(at: Vector2, radius: float, corners: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in corners:
		points.append(at + Vector2.from_angle(TAU * i / corners) * radius)
	return points


# `inner` is how deep it is cut between its tips, as a share of `size`.
static func _star(at: Vector2, size: float, tips: int, inner: float, random: RandomNumberGenerator) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in tips * 2:
		var radius := size * (inner if i % 2 else random.randf_range(0.75, 1.15))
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


# Where the blows of a barrage land, in the order they do.
static func _blows(box: Rect2, unit: float, random: RandomNumberGenerator) -> Array:
	var spots := _scatter(box, 24.0 * unit, random)
	spots.sort_custom(func(a, b): return _shuffled(a) < _shuffled(b))
	return spots


# A number from 0 to 1 that looks random and depends on the place alone.
static func _shuffled(spot: Vector2) -> float:
	return fposmod(spot.x * 0.0618 + spot.y * 0.0317, 1.0)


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
