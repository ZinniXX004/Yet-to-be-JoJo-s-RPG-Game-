extends Control
## The main menu, and the list of every encounter in data/matchups.json. Runs the chosen battle and
## returns to the list after it.
## Any argument after `--` skips both for the first battle, see docs/DEVELOPMENT.md section 3.1.

const Palette := preload("res://scripts/palette.gd")
const Sound := preload("res://scripts/sound.gd")
const Settings := preload("res://scripts/settings.gd")
const Art := preload("res://scripts/art.gd")
const Marks := preload("res://scripts/marks.gd")
const BATTLE_SCENE := preload("res://scenes/battle_view.tscn")
const DATA_DIR := "res://data"

const LEFT := 16.0
const RIGHT := 1264.0
# Where the list begins. Every gutter leans the same, as docs/DESIGN.md asks, so one place at this height gives
# all of it.
const TOP := 96.0

var _front: Control
var _front_rows: VBoxContainer
var _game_name: Label
var _menu: Control
var _list: VBoxContainer
var _party_label: Label
var _foe_label: Label
var _description_label: Label
var _hint: Label
var _battle: Control = null
var _sound := Sound.new()
var _settings := Settings.new()
var _art := Art.new()

var _matchups: Array = []
var _names: Dictionary = {}
var _selected: int = 0


func _ready() -> void:
	Palette.fit_canvas(get_window())
	get_window().size_changed.connect(Palette.fit_canvas.bind(get_window()))
	add_child(_sound)
	_settings.sound = _sound
	add_child(_settings)
	_settings.leave_requested.connect(func(): _on_list_requested(_battle._encounter_id))
	_build_front()
	_build_menu()
	_load_encounters()
	resized.connect(_lay_out)
	_lay_out()
	if OS.get_cmdline_user_args().is_empty():
		_show_front()
	else:
		_start_battle("")


func _load_encounters() -> void:
	var matchups: Variant = _load_array("matchups.json")
	var combatants: Variant = _load_array("combatants.json")
	if matchups == null or combatants == null:
		return
	for combatant in combatants:
		_names[combatant.get("id", "")] = String(combatant.get("name", "?"))
	_matchups = matchups
	for index in _matchups.size():
		_add_row(index)


func _load_array(file_name: String) -> Variant:
	var path := "%s/%s" % [DATA_DIR, file_name]
	var parsed: Variant = null
	if FileAccess.file_exists(path):
		parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Array:
		return parsed
	var message := "%s is missing or is not a JSON array. Run tools/sync_data.ps1 or tools/sync_data.sh from the repository root." % path
	push_error(message)
	var label := _make_label(Palette.TEXT, 17)
	label.text = message
	_list.add_child(label)
	return null


func _add_row(index: int) -> void:
	var matchup: Dictionary = _matchups[index]
	var row := _make_row(_list, String(matchup.get("name", matchup.get("id", "?"))))
	row.focus_entered.connect(_select.bind(index))
	Palette.look_first(row)
	row.pressed.connect(func(): _start_battle(String(matchup.get("id", ""))))


func _make_row(rows: VBoxContainer, label: String) -> Button:
	var row := Button.new()
	row.text = label
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.custom_minimum_size.y = 68
	Palette.paint_row(row, false)
	row.focus_entered.connect(Palette.paint_row.bind(row, true))
	row.focus_exited.connect(Palette.paint_row.bind(row, false))
	row.mouse_entered.connect(row.grab_focus)
	row.pressed.connect(_sound.play.bind("choose"))
	rows.add_child(row)
	return row


func _select(index: int) -> void:
	_selected = index
	_party_label.text = _roster(_matchups[index].get("party", []))
	_foe_label.text = _roster(_matchups[index].get("foes", []))
	_description_label.text = String(_matchups[index].get("description", ""))
	_sound.play_theme(String(_matchups[index].get("id", "")), Sound.QUIET)
	_menu.queue_redraw()


func _roster(ids: Array) -> String:
	return "\n".join(ids.map(func(id): return _names.get(id, id)))


func _show_front() -> void:
	_menu.hide()
	_front.show()
	_sound.play_theme("", Sound.QUIET)
	_front_rows.get_child(0).grab_focus()


func _show_menu() -> void:
	_front.hide()
	_menu.show()
	if _selected < _matchups.size():
		_list.get_child(_selected).grab_focus()


# An empty id means the command line chooses.
func _start_battle(encounter_id: String, replay := "") -> void:
	_menu.hide()
	_battle = BATTLE_SCENE.instantiate()
	_battle.chosen_encounter = encounter_id
	_battle.replay = replay
	_battle.sound = _sound
	_battle.settings = _settings
	_settings.in_battle = true
	_battle.again_requested.connect(_on_again_requested)
	_battle.list_requested.connect(_on_list_requested)
	add_child(_battle)


# Two keys in one frame can both ask to leave, and after the first the battle is gone.
func _on_again_requested(encounter_id: String, replay: String) -> void:
	if _battle == null:
		return
	_battle.queue_free()
	_start_battle(encounter_id, replay)


func _on_list_requested(encounter_id: String) -> void:
	if _battle == null:
		return
	_battle.queue_free()
	_battle = null
	_settings.in_battle = false
	for index in _matchups.size():
		if _matchups[index].get("id", "") == encounter_id:
			_selected = index
	_show_menu()


# What a battle does not use itself, such as Esc while a command is chosen, arrives here.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _battle != null:
		_settings.open()
	elif _menu.visible:
		_show_front()


# What depends on the height of the canvas. Less height also moves the gutter to the right.
func _lay_out() -> void:
	var missing := Palette.HEIGHT - size.y
	var gutter := missing * Palette.LEAN
	_game_name.position.y = 40.0 - missing / 8.0
	_front_rows.position.y = 296.0 - missing / 3.0
	for row in _front_rows.get_children():
		row.custom_minimum_size.y = 68.0 - missing / 14.0
	_description_label.position = Vector2(684.0 + gutter, 524.0 - missing)
	_description_label.size = Vector2(560.0 - gutter, 92.0)
	_hint.position = Vector2(668.0 + gutter, 640.0 - missing)
	var space := 14.0 - missing / 18.0
	_list.add_theme_constant_override("separation", int(space))
	for row in _list.get_children():
		row.custom_minimum_size.y = minf((size.y - 144.0 + space) / maxi(_matchups.size(), 1) - space, 68.0)
	_list.size.y = size.y - 144.0


func _build_front() -> void:
	_front = _make_screen(_draw_front)
	_game_name = _place_label(_front, Rect2(32, 40, 620, 190), Palette.DISPLAY, 82, Palette.PAPER)
	# Breaks after "Yet-to-be", so the name stands in two lines.
	_game_name.text = String(ProjectSettings.get_setting("application/config/name")).replace(" JoJo", "\nJoJo")
	_front_rows = VBoxContainer.new()
	_front_rows.position = Vector2(32, 296)
	_front_rows.size = Vector2(480, 0)
	_front_rows.add_theme_constant_override("separation", 14)
	_front.add_child(_front_rows)
	var play := _make_row(_front_rows, "Play")
	play.pressed.connect(_settings.fill_phone)
	play.pressed.connect(_show_menu)
	_make_row(_front_rows, "Settings").pressed.connect(_settings.open)
	if not OS.has_feature("web"):
		_make_row(_front_rows, "Quit").pressed.connect(get_tree().quit)
	var note := _place_label(_front, Rect2(32, 640, 400, 50), Palette.TEXT, 17, Palette.PAPER)
	note.text = "An unofficial, non-commercial fan project, not affiliated with Hirohiko Araki or Shueisha."
	Palette.tie_to_bottom(note)


func _draw_front() -> void:
	_front.draw_rect(Rect2(Vector2.ZERO, _front.size), Palette.INK)
	var top := _front_rows.position.y - 16.0
	var bottom := _front_rows.position.y + _front_rows.size.y + 16.0
	Palette.fill(_front, _shape(LEFT, 580.0 + (top - TOP) * Palette.LEAN, top, bottom), Palette.PAPER)
	# The two who can stop time, each with the pattern of their own stop.
	for side in [["pc.jotaro", "skill.tempo_halt", 688.0, 984.0], ["npc.dio", "skill.time_stop", 996.0, RIGHT]]:
		var shape := _shape(side[2], side[3], LEFT, size.y - LEFT)
		var accent := Palette.accent(side[0])
		Palette.fill(_front, shape, accent)
		Marks.draw(_front, side[1], shape, Palette.INK, accent, 1.0)
		_art.fighter(_front, shape, side[0], Vector2((shape[2].x + shape[3].x) / 2.0 + 24.0, size.y * 1.19), size.y * 0.78)
		Palette.outline(_front, shape, Palette.PAPER, 4.0)


func _build_menu() -> void:
	_menu = _make_screen(_draw_menu)
	_place_label(_menu, Rect2(28, 18, 1200, 42), Palette.DISPLAY, 40, Palette.PAPER).text = "Choose a battle"

	_list = VBoxContainer.new()
	_list.position = Vector2(32, 112)
	_list.size = Vector2(590, 576)
	_list.add_theme_constant_override("separation", 14)
	_menu.add_child(_list)

	_place_label(_menu, Rect2(748, 112, 220, 24), Palette.STRONG, 18).text = "Your party"
	_party_label = _place_label(_menu, Rect2(748, 138, 220, 300), Palette.DISPLAY, 28)
	_place_label(_menu, Rect2(1032, 112, 220, 24), Palette.STRONG, 18).text = "Against"
	_foe_label = _place_label(_menu, Rect2(1032, 138, 228, 300), Palette.DISPLAY, 28)
	_description_label = _place_label(_menu, Rect2(684, 524, 560, 92), Palette.TEXT, 21)
	_description_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint = _place_label(_menu, Rect2(668, 640, 400, 64), Palette.TEXT, 17)
	_hint.text = "Tap once to look, twice to fight" if Palette.by_finger else "Arrows choose, Enter starts the fight"
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var settings_button := _settings.make_button(656.0)
	_menu.add_child(settings_button)
	Palette.tie_to_bottom(settings_button)
	var back := Palette.corner_button(656.0)
	# Between the hint and the settings, whose text is longer while the sound is off.
	back.position.x = 940.0
	back.size.x = 120.0
	back.text = Palette.with_key("Main menu", "Esc")
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_show_front)
	_menu.add_child(back)
	Palette.tie_to_bottom(back)


func _draw_menu() -> void:
	_menu.draw_rect(Rect2(Vector2.ZERO, _menu.size), Palette.INK)
	Palette.fill(_menu, _shape(LEFT, 716.0, TOP, size.y - 16.0), Palette.PAPER)
	Palette.fill(_menu, _shape(732.0, RIGHT, size.y - 80.0, size.y - 16.0), Palette.PAPER)
	Palette.fill(_menu, _shape(732.0, RIGHT, size.y - 204.0, size.y - 96.0), Palette.PAPER)
	if _selected < _matchups.size():
		Palette.fill(_menu, _shape(732.0, 1000.0, TOP, size.y - 220.0), _lead_accent("party"))
		Palette.fill(_menu, _shape(1016.0, RIGHT, TOP, size.y - 220.0), _lead_accent("foes"))


func _make_screen(draw_screen: Callable) -> Control:
	var screen := Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	screen.draw.connect(draw_screen)
	screen.hide()
	add_child(screen)
	return screen


# A panel from one height to another. Its sides are where they would be at the top of the list, and the outer ones
# are upright.
func _shape(left: float, right: float, top: float, bottom: float) -> PackedVector2Array:
	var edge := func(x: float, y: float) -> Vector2:
		return Vector2(x if x <= LEFT or x >= RIGHT else x - (y - TOP) * Palette.LEAN, y)
	return PackedVector2Array([edge.call(left, top), edge.call(right, top), edge.call(right, bottom), edge.call(left, bottom)])


func _lead_accent(side: String) -> Color:
	var ids: Array = _matchups[_selected].get(side, [])
	return Palette.PAPER if ids.is_empty() else Palette.accent(String(ids[0]))


func _place_label(screen: Control, rect: Rect2, font: Font, font_size: int, color := Palette.INK) -> Label:
	var label := _make_label(font, font_size, color)
	label.position = rect.position
	label.size = rect.size
	screen.add_child(label)
	return label


func _make_label(font: Font, font_size: int, color := Palette.INK) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Palette.style(label, font, font_size, color)
	return label
