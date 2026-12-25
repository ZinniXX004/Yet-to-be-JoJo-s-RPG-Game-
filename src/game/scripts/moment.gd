extends Control
## The moments a battle stops for: a Stand at work, a critical hit, a fighter going down, the result.
## Each covers the panels, runs once and ends as a still picture. Enter or a click ends it early.

const Palette := preload("res://scripts/palette.gd")
const Art := preload("res://scripts/art.gd")
const Marks := preload("res://scripts/marks.gd")
const Sound := preload("res://scripts/sound.gd")

# The panels and the menu of battle_view.gd together.
const LEFT := 16.0
const RIGHT := 1264.0
const TOP := 74.0
const BOTTOM := 704.0
const GUTTER := 12.0
const USER_WIDTH := 330.0

const STAND_SECONDS := 1.2
# The same skill of the same Stand, later in the battle.
const AGAIN_SECONDS := 0.7
const CRITICAL_SECONDS := 1.2
const DOWN_SECONDS := 1.8
const RESULT_SECONDS := 2.4
const TILT := deg_to_rad(-7.0)
# Blows that come faster are heard as one buzz.
const BEATS_PER_SECOND := 14.0

var art: Art
var sound: Sound

var _seen: Array = []
var _paint: Callable
var _wait: Tween
# How far the moment has come, from 0 to 1, and what is still to be heard: pairs of a time and a call.
var _at := 1.0
var _cues: Array = []


## The system's "reduce motion" setting. Only Windows and macOS answer it.
static func is_calm() -> bool:
	return DisplayServer.accessibility_should_reduce_animation() == 1


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	texture_repeat = TEXTURE_REPEAT_ENABLED
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hide()


func _draw() -> void:
	draw_rect(Rect2(0, TOP - 6.0, 1280, 720), Palette.INK)
	_paint.call()


func _input(event: InputEvent) -> void:
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if visible and (clicked or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		_wait.custom_step(60.0)


## The user steps back into shadow, and the Stand comes forward with the pattern and the sound of its skill.
func stand(user: Dictionary, stand_name: String, skill_id: String, skill_name: String) -> void:
	var again := _seen.has([stand_name, skill_id])
	_seen.append([stand_name, skill_id])
	var seconds := AGAIN_SECONDS if again else STAND_SECONDS
	var beats := mini(Marks.BEATS.get(skill_id, 1), int(seconds * BEATS_PER_SECOND))
	for i in beats:
		_cues.append([_run_at(Marks.LAST_START * i / beats), sound.play.bind(skill_id)])
	await _hold(seconds, func(): _paint_stand(_at, user, stand_name, skill_id, skill_name))


# When in a Stand's scene its pattern has come to `progress`. It starts late and leaves time to look at the end.
func _run_at(progress: float) -> float:
	return 0.08 + progress * 0.84


func _paint_stand(at: float, user: Dictionary, stand_name: String, skill_id: String, skill_name: String) -> void:
	var party := String(user["team"]) == "party"
	var line := LEFT + USER_WIDTH if party else RIGHT - USER_WIDTH + 90.0
	var user_shape := _panel(LEFT, line) if party else _panel(line, RIGHT)
	var stand_shape := _panel(line + GUTTER, RIGHT) if party else _panel(LEFT, line - GUTTER)
	var accent := Palette.accent(user["id"])
	var progress := clampf(inverse_lerp(_run_at(0.0), _run_at(1.0), at), 0.0, 1.0)
	# It comes out of its user's side.
	var forward := 1.0 if party else -1.0
	var feet := _feet(stand_shape) + Vector2(-340.0 * forward, 90.0) * (1.0 - _landed(at, 0.0, 0.22))
	Palette.fill(self, user_shape, Palette.PAPER)
	art.tone(self, user_shape, 0.35)
	art.fighter(self, user_shape, user["id"], _feet(user_shape), 400.0)
	Palette.fill(self, stand_shape, accent)
	Marks.draw(self, skill_id, stand_shape, Palette.INK, accent, progress)
	art.stand(self, stand_shape, String(user["stand"]), feet + Vector2(0, 40), 640.0, true)
	Marks.draw_front(self, skill_id, stand_shape, feet + Vector2(0, -370), forward, progress)
	_box(stand_name, stand_shape[0] + Vector2(4 if party else 16, 18))
	_shout(skill_name.split(" "), Vector2(stand_shape[3].x + 60.0, BOTTOM - 56.0), 92, _landed(at, 0.1, 0.1))


func critical(attacker: Dictionary, target: Dictionary, amount: int) -> void:
	await _hold(CRITICAL_SECONDS, func():
		var shape := _panel(LEFT, RIGHT)
		var accent := Palette.accent(attacker["id"])
		Palette.fill(self, shape, accent)
		Marks.draw(self, "critical", shape, Palette.INK, accent, _at)
		_box("%s hits %s" % [attacker["name"], target["name"]], shape[0] + Vector2(16, 18))
		_shout(["Critical hit!"], Vector2(120, 350), 112, _landed(_at, 0.0, 0.1))
		_shout([str(amount)], Vector2(560, 610), 240, _landed(_at, 0.12, 0.1))
	)


## The panel of the one who fell breaks in two, and the halves drift apart.
func down(fighter: Dictionary) -> void:
	await _hold(DOWN_SECONDS, func():
		var whole := _panel(LEFT + 120.0, RIGHT - 60.0)
		var apart := _landed(_at, 0.08, 0.2) + 0.35 * _at
		for half in [[whole[0], whole[1], Vector2(whole[1].x - 20.0, 300), Vector2(whole[3].x + 60.0, 500), Vector2(-20, -6)],
				[Vector2(whole[1].x - 20.0, 300), whole[2], whole[3], Vector2(whole[3].x + 60.0, 500), Vector2(20, 20)]]:
			var move: Vector2 = half.pop_back() * apart
			var shape := PackedVector2Array(half.map(func(point): return point + move))
			Palette.fill(self, shape, Palette.accent(fighter["id"]))
			art.fighter(self, shape, fighter["id"], Vector2(820, BOTTOM) + move, 560.0)
		_shout([fighter["name"], "is down"], Vector2(110, 560), 112, _landed(_at, 0.12, 0.08))
	)


## Everyone who still stands on the winning side, each in their own colour. A draw has no winners.
func result(text: String, winners: Array) -> void:
	await _hold(RESULT_SECONDS, func():
		var width := (RIGHT - LEFT + GUTTER) / maxi(winners.size(), 1)
		for i in winners.size():
			var shape := _panel(LEFT + i * width, RIGHT if i == winners.size() - 1 else LEFT + (i + 1) * width - GUTTER)
			# The panels slide in by turns from below and from above, along their own lean.
			var way := Vector2(-Palette.LEAN, 1.0) * (BOTTOM - TOP) * (1.0 if i % 2 else -1.0) * (1.0 - _landed(_at, i * 0.05, 0.12))
			for corner in 4:
				shape[corner] += way
			var alive := int(winners[i].get("hp", 0)) > 0
			Palette.fill(self, shape, Palette.accent(winners[i]["id"]) if alive else Palette.PAPER)
			if alive:
				art.fighter(self, shape, winners[i]["id"], _feet(shape) + Vector2(0, way.y), 480.0)
			else:
				art.tone(self, shape, 0.35)
		_shout([text], Vector2(150, 600), 190 if winners else 150, _landed(_at, 0.3, 0.06))
	)


func _hold(seconds: float, paint: Callable) -> void:
	_paint = paint
	show()
	_wait = create_tween()
	_wait.tween_method(_step, 0.0, 1.0, seconds)
	await _wait.finished
	_cues.clear()
	hide()


func _step(at: float) -> void:
	_at = 1.0 if is_calm() else at
	queue_redraw()
	# Whoever ends a moment early does not get the rest of its sounds at once.
	while at < 1.0 and not _cues.is_empty() and _cues[0][0] <= at:
		_cues.pop_front()[1].call()


# From 0 to 1: how much of a piece is there that sets out at `start` and needs `share` of the moment.
func _landed(at: float, start: float, share: float) -> float:
	return ease(clampf((at - start) / share, 0.0, 1.0), 0.3)


# Upright at the two sides of the screen, with the lean of every gutter in between.
func _panel(left: float, right: float) -> PackedVector2Array:
	var edge := func(x: float) -> float:
		return x if x <= LEFT or x >= RIGHT else x - (BOTTOM - TOP) * Palette.LEAN
	return PackedVector2Array([Vector2(left, TOP), Vector2(right, TOP), Vector2(edge.call(right), BOTTOM), Vector2(edge.call(left), BOTTOM)])


func _feet(shape: PackedVector2Array) -> Vector2:
	return Vector2((shape[0].x + shape[1].x + shape[2].x + shape[3].x) / 4.0, BOTTOM)


func _box(text: String, at: Vector2) -> void:
	var width := Palette.STRONG.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	draw_rect(Rect2(at, Vector2(width + 28.0, 38)), Palette.INK)
	draw_string(Palette.STRONG, at + Vector2(14, 27), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Palette.PAPER)


# Large and tilted, like a number that lands. `at` is the left end of the last line.
func _shout(lines: Array, at: Vector2, font_size: int, landed: float) -> void:
	if landed <= 0.0:
		return
	# Only a little too large before it lands: letters that sweep over the picture make it flicker.
	draw_set_transform(at, TILT, Vector2.ONE * lerpf(1.15, 1.0, landed))
	for i in lines.size():
		var where := Vector2(i * font_size * 0.28, (i - lines.size() + 1) * font_size)
		draw_string_outline(Palette.DISPLAY, where, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, font_size / 4, Palette.INK)
		draw_string(Palette.DISPLAY, where, lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Palette.PAPER)
	draw_set_transform(Vector2.ZERO)
