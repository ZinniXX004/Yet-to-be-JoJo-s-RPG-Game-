extends Control
## The settings panel. It opens over any screen and stops the game until it closes.
## While open it takes every key and click, so the screen below keeps its focus.

signal leave_requested

const Palette := preload("res://scripts/palette.gd")
const Sound := preload("res://scripts/sound.gd")
const Moment := preload("res://scripts/moment.gd")

# A key, its label and its choices. A volume has none and goes from 0 to 10.
const ROWS := [
	["sound", "Sound", ["Off", "On"]],
	["music", "Music", []],
	["effects", "Effects", []],
	["contrast", "Contrast", ["Normal", "High"]],
	["motion", "Motion", ["As the system", "Full", "Reduced"]],
	["speed", "Battle speed", ["Normal", "Fast"]],
	["full_screen", "Full screen", ["Off", "On"]],
]
# Some phones let no page fill the screen, and there that row would do nothing.
const CAN_FILL := "document.fullscreenEnabled || document.webkitFullscreenEnabled || false"
const DEFAULTS := {"sound": 1, "music": 10, "effects": 10, "contrast": 0, "motion": 0, "speed": 0, "full_screen": 0}
const FULL := 10
const FAST := 1.6
# Ink becomes black and paper white; every accent moves with them, away from ink. The last hundredth
# brings ink on Diavolo's red to 7:1.
const HIGH_CONTRAST := "shader_type canvas_item;
uniform sampler2D below : hint_screen_texture, filter_nearest;
uniform vec3 ink;
uniform vec3 paper;
void fragment() { COLOR.rgb = (texture(below, SCREEN_UV).rgb - ink) / (paper - ink) * 1.01; }"

const LEFT := 790.0
const RIGHT := 1262.0
const CHOICES_LEFT := 985.0
const CELL := 21.0
const CLOSE := Rect2(1146, 22, 134, 52)
const SLIDE_SECONDS := 0.15

# The keyboard run has a file of its own, so it never changes the player's.
static var file := "user://settings.cfg"

var sound: Sound
# Only then is there a battle to leave.
var in_battle := false

var _rows := ROWS
var _values := DEFAULTS.duplicate()
var _row := 0
var _dragged := -1
var _slide := 1.0
# A lower canvas has all rows too, closer together.
var _step: float:
	get: return (size.y - 144.0) / 9.0
var _row_height: float:
	get: return minf(_step - 5.0, 52.0)
var _contrast: CanvasLayer


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 1
	hide()
	if OS.has_feature("web") and not JavaScriptBridge.eval(CAN_FILL):
		_rows = ROWS.slice(0, -1)
	_values["full_screen"] = int(Palette.by_finger)
	_make_contrast()
	_load()
	_apply()
	# A browser may only fill the screen right after a key or a click.
	if _values["full_screen"] and not OS.has_feature("web"):
		_fill_screen(true)
	# A browser leaves full screen by itself when Esc is pressed.
	get_window().size_changed.connect(queue_redraw)


func open() -> void:
	if visible:
		return
	get_tree().paused = true
	_row = 0
	show()
	if Moment.is_calm():
		return
	create_tween().tween_method(func(at): _slide = at; queue_redraw(), 0.0, 1.0, SLIDE_SECONDS)


func close() -> void:
	hide()
	get_tree().paused = false


## The bars of a browser take a third of a phone's height. Called by a tap, because only then a page may do this.
func fill_phone() -> void:
	if Palette.by_finger and _rows.size() == ROWS.size() and _values["full_screen"]:
		_fill_screen(true)


## The way in for a mouse or a finger. It takes no focus, so the arrow keys pass it by.
func make_button(top: float) -> Button:
	var button := Palette.corner_button(top)
	button.focus_mode = Control.FOCUS_NONE
	button.add_to_group("settings_buttons")
	button.pressed.connect(open)
	button.text = _button_text()
	return button


func _button_text() -> String:
	return Palette.with_key("Settings" if _values["sound"] else "Sound off, settings", "S")


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(file) != OK:
		return
	for row in _rows:
		var most: int = FULL if row[2].is_empty() else row[2].size() - 1
		_values[row[0]] = clampi(int(config.get_value("settings", row[0], _values[row[0]])), 0, most)


func _change(key: String, value: int) -> void:
	_values[key] = value
	if key == "full_screen":
		_fill_screen(value == 1)
	_apply()
	sound.play("choose")
	var config := ConfigFile.new()
	for name in _values:
		config.set_value("settings", name, _values[name])
	config.save(file)


func _apply() -> void:
	sound.set_volumes(_values["sound"] == 1, _values["music"] / float(FULL), _values["effects"] / float(FULL))
	_contrast.visible = _values["contrast"] == 1
	Moment.motion = _values["motion"]
	Engine.time_scale = FAST if _values["speed"] else 1.0
	get_tree().set_group("settings_buttons", "text", _button_text())
	queue_redraw()


func _fill_screen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func _make_contrast() -> void:
	_contrast = CanvasLayer.new()
	_contrast.layer = 1
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_contrast.add_child(copy)
	var screen := ColorRect.new()
	screen.set_anchors_preset(PRESET_FULL_RECT)
	screen.mouse_filter = MOUSE_FILTER_IGNORE
	var high := ShaderMaterial.new()
	high.shader = Shader.new()
	high.shader.code = HIGH_CONTRAST
	high.set_shader_parameter("ink", Vector3(Palette.INK.r, Palette.INK.g, Palette.INK.b))
	high.set_shader_parameter("paper", Vector3(Palette.PAPER.r, Palette.PAPER.g, Palette.PAPER.b))
	screen.material = high
	_contrast.add_child(screen)
	add_child(_contrast)


func _input(event: InputEvent) -> void:
	var key: Key = event.keycode if event is InputEventKey and event.pressed and not event.echo else KEY_NONE
	if key == KEY_M:
		_change("sound", 1 - int(_values["sound"]))
	elif key == KEY_S and not visible:
		open()
	elif not visible:
		return
	elif key == KEY_S or event.is_action_pressed("ui_cancel"):
		close()
	elif event is InputEventMouse:
		_on_mouse(event)
	elif event.is_action_pressed("ui_down", true):
		_go_to(_row + 1)
	elif event.is_action_pressed("ui_up", true):
		_go_to(_row - 1)
	elif event.is_action_pressed("ui_right", true):
		_turn(1)
	elif event.is_action_pressed("ui_left", true):
		_turn(-1)
	elif event.is_action_pressed("ui_accept"):
		_confirm()
	get_viewport().set_input_as_handled()


func _go_to(row: int) -> void:
	row = clampi(row, 0, _row_count() - 1)
	if row != _row:
		_row = row
		sound.play("move")
		queue_redraw()


func _turn(by: int) -> void:
	if _row == _rows.size():
		return
	var choices: Array = _rows[_row][2]
	var value := clampi(_value(_row) + by, 0, FULL if choices.is_empty() else choices.size() - 1)
	if value != _value(_row):
		_change(_rows[_row][0], value)


func _confirm() -> void:
	if _row == _rows.size():
		close()
		leave_requested.emit()
	elif _rows[_row][2]:
		_change(_rows[_row][0], (_value(_row) + 1) % _rows[_row][2].size())


func _on_mouse(event: InputEventMouse) -> void:
	var at: Vector2 = make_input_local(event).position
	var pressed: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_dragged = -1
	if _dragged >= 0:
		_set_volume(_dragged, at.x)
		return
	# A tap arrives a second time as a touch, which must not reach what lies below the panel.
	if pressed and (CLOSE.has_point(at) or at.x < _left(at.y)):
		close.call_deferred()
		return
	var row := floori((at.y - _row_top(0)) / _step)
	if row < 0 or row >= _row_count() or at.x < _left(at.y):
		return
	var chosen := row == _row
	_go_to(row)
	if not pressed:
		return
	if row == _rows.size():
		# A finger has to tap twice, so nobody leaves by a slip.
		if chosen:
			_confirm.call_deferred()
	elif _rows[row][2].is_empty():
		if at.x > CHOICES_LEFT - CELL:
			_dragged = row
			_set_volume(row, at.x)
	else:
		for choice in _rows[row][2].size():
			if _choice(row, choice).has_point(at) and choice != _value(row):
				_change(_rows[row][0], choice)


func _set_volume(row: int, x: float) -> void:
	var value := clampi(ceili((x - CHOICES_LEFT) / CELL), 0, FULL)
	if value != _value(row):
		_change(_rows[row][0], value)


func _row_count() -> int:
	return _rows.size() + int(in_battle)


# What the window shows is the truth, because the system and the browser change it too.
func _value(row: int) -> int:
	if _rows[row][0] == "full_screen":
		return int(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	return _values[_rows[row][0]]


func _left(y: float) -> float:
	return LEFT - y * Palette.LEAN


func _row_top(row: int) -> float:
	return 100.0 - (Palette.HEIGHT - size.y) / 10.0 + row * _step


# As tall as its row, so a finger can hit it.
func _choice(row: int, choice: int) -> Rect2:
	var x := CHOICES_LEFT - 7.0
	for before in choice:
		x += _choice_width(row, before) + 8.0
	return Rect2(x, _row_top(row), _choice_width(row, choice), _row_height)


func _choice_width(row: int, choice: int) -> float:
	return Palette.NUMBERS.get_string_size(_rows[row][2][choice], HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 14.0


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.INK, 0.72))
	draw_set_transform(Vector2((1.0 - _slide) * 600.0, 0))
	Palette.fill(self, PackedVector2Array([Vector2(LEFT, 0), Vector2(size.x, 0), size, Vector2(_left(size.y), size.y)]), Palette.PAPER)
	_text(Palette.DISPLAY, 40, Vector2(812, 62), "Settings")
	_text(Palette.STRONG, 17, Vector2(CLOSE.position.x, 54), Palette.with_key("Close", "Esc"))
	for row in _row_count():
		_draw_row(row)
	if Palette.by_finger:
		return
	for line in [["Up and Down choose, Left and Right change it.", 68.0], ["M turns the sound off and on anywhere.", 38.0]]:
		_text(Palette.TEXT, 19, Vector2(_left(size.y - line[1]) + 28.0, size.y - line[1]), line[0])


func _draw_row(row: int) -> void:
	var top := _row_top(row)
	var bottom := top + _row_height
	var middle := (top + bottom) / 2.0
	var focused := row == _row
	var ink := Palette.PAPER if focused else Palette.INK
	if focused:
		Palette.fill(self, PackedVector2Array([
			Vector2(_left(top) + 14.0, top), Vector2(RIGHT, top), Vector2(RIGHT, bottom), Vector2(_left(bottom) + 14.0, bottom),
		]), Palette.INK)
	var label: String = "Leave the battle" if row == _rows.size() else _rows[row][1]
	_text(Palette.NUMBERS if focused else Palette.STRONG, 24, Vector2(_left(top) + 30.0, middle + 9.0), label, ink)
	if row == _rows.size():
		return
	if _rows[row][2].is_empty():
		for cell in FULL:
			var at := Vector2(CHOICES_LEFT + cell * CELL, middle - 11.0)
			var shape := PackedVector2Array([at + Vector2(3, 0), at + Vector2(18, 0), at + Vector2(15, 22), at + Vector2(0, 22)])
			if cell < _value(row):
				Palette.fill(self, shape, ink)
			else:
				Palette.outline(self, shape, ink, 1.5)
		_text(Palette.NUMBERS, 21, Vector2(1206, middle + 8.0), "%d%%" % (_value(row) * 10), ink)
		return
	for choice in _rows[row][2].size():
		var chosen: bool = choice == _value(row)
		var place := Rect2(_choice(row, choice).position.x, middle - 16.0, _choice_width(row, choice), 32.0)
		if chosen:
			draw_rect(place, ink)
		var color := ink if not chosen else (Palette.INK if focused else Palette.PAPER)
		_text(Palette.NUMBERS if chosen else Palette.TEXT, 19, Vector2(place.position.x + 7.0, middle + 7.0), _rows[row][2][choice], color)


func _text(font: Font, font_size: int, at: Vector2, text: String, color := Palette.INK) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
