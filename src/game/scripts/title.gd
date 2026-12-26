extends Control
## Lists every encounter in data/matchups.json, runs the chosen battle and returns here after it.
## Any argument after `--` skips the list for the first battle, see docs/DEVELOPMENT.md section 3.1.

const Palette := preload("res://scripts/palette.gd")
const Sound := preload("res://scripts/sound.gd")
const BATTLE_SCENE := preload("res://scenes/battle_view.tscn")
const DATA_DIR := "res://data"

# For the project's fixed 1280 x 720 canvas. Every gutter leans the same, as docs/DESIGN.md asks.
const LIST_PANEL := [Vector2(16, 96), Vector2(716, 96), Vector2(626, 704), Vector2(16, 704)]
const PARTY_PANEL := [Vector2(732, 96), Vector2(1000, 96), Vector2(940, 500), Vector2(672, 500)]
const FOE_PANEL := [Vector2(1016, 96), Vector2(1264, 96), Vector2(1264, 500), Vector2(956, 500)]
const DESCRIPTION_PANEL := [Vector2(670, 516), Vector2(1264, 516), Vector2(1264, 624), Vector2(654, 624)]
const HINT_PANEL := [Vector2(652, 640), Vector2(1264, 640), Vector2(1264, 704), Vector2(642, 704)]

var _menu: Control
var _list: VBoxContainer
var _party_label: Label
var _foe_label: Label
var _description_label: Label
var _battle: Control = null
var _sound := Sound.new()

var _matchups: Array = []
var _names: Dictionary = {}
var _selected: int = 0


func _ready() -> void:
	add_child(_sound)
	_build_menu()
	_load_encounters()
	if OS.get_cmdline_user_args().is_empty():
		_show_menu()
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
	var row := Button.new()
	row.text = String(matchup.get("name", matchup.get("id", "?")))
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.custom_minimum_size = Vector2(0, 68)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		row.add_theme_stylebox_override(state, _flat(Palette.PAPER))
	# Godot draws the focus box over the button, under its text.
	row.add_theme_stylebox_override("focus", _flat(Palette.INK))
	Palette.style(row, Palette.STRONG, 21)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		row.add_theme_color_override(state, Palette.INK)
	row.add_theme_color_override("font_focus_color", Palette.PAPER)
	row.focus_entered.connect(func():
		row.add_theme_font_override("font", Palette.NUMBERS)
		_select(index)
	)
	row.focus_exited.connect(func(): row.add_theme_font_override("font", Palette.STRONG))
	row.mouse_entered.connect(row.grab_focus)
	row.pressed.connect(_sound.play.bind("choose"))
	row.pressed.connect(func(): _start_battle(String(matchup.get("id", ""))))
	_list.add_child(row)


func _select(index: int) -> void:
	_selected = index
	_party_label.text = _roster(_matchups[index].get("party", []))
	_foe_label.text = _roster(_matchups[index].get("foes", []))
	_description_label.text = String(_matchups[index].get("description", ""))
	_sound.play_theme(String(_matchups[index].get("id", "")), Sound.QUIET)
	_menu.queue_redraw()


func _roster(ids: Array) -> String:
	return "\n".join(ids.map(func(id): return _names.get(id, id)))


func _show_menu() -> void:
	_menu.show()
	if _selected < _matchups.size():
		_list.get_child(_selected).grab_focus()


# An empty id means the command line chooses.
func _start_battle(encounter_id: String) -> void:
	_menu.hide()
	_battle = BATTLE_SCENE.instantiate()
	_battle.chosen_encounter = encounter_id
	_battle.sound = _sound
	_battle.again_requested.connect(_on_again_requested)
	_battle.list_requested.connect(_on_list_requested)
	add_child(_battle)


# Two keys in one frame can both ask to leave, and after the first the battle is gone.
func _on_again_requested(encounter_id: String) -> void:
	if _battle == null:
		return
	_battle.queue_free()
	_start_battle(encounter_id)


func _on_list_requested(encounter_id: String) -> void:
	if _battle == null:
		return
	_battle.queue_free()
	_battle = null
	for index in _matchups.size():
		if _matchups[index].get("id", "") == encounter_id:
			_selected = index
	_show_menu()


func _build_menu() -> void:
	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.draw.connect(_draw_menu)
	_menu.hide()
	add_child(_menu)

	var heading := _place_label(Rect2(28, 18, 1200, 42), Palette.DISPLAY, 40)
	heading.text = String(ProjectSettings.get_setting("application/config/name"))
	heading.add_theme_color_override("font_color", Palette.PAPER)

	_list = VBoxContainer.new()
	_list.position = Vector2(32, 112)
	_list.size = Vector2(590, 576)
	_list.add_theme_constant_override("separation", 14)
	_menu.add_child(_list)

	_place_label(Rect2(748, 112, 220, 24), Palette.STRONG, 18).text = "Your party"
	_party_label = _place_label(Rect2(748, 138, 220, 300), Palette.DISPLAY, 28)
	_place_label(Rect2(1032, 112, 220, 24), Palette.STRONG, 18).text = "Against"
	_foe_label = _place_label(Rect2(1032, 138, 228, 300), Palette.DISPLAY, 28)
	_description_label = _place_label(Rect2(684, 524, 560, 92), Palette.TEXT, 21)
	_description_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var hint := _place_label(Rect2(668, 640, 580, 64), Palette.TEXT, 17)
	hint.text = "Up and Down choose, Enter starts the fight"
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_menu.add_child(Palette.corner_button(_sound.make_button(), 656.0))


func _draw_menu() -> void:
	_menu.draw_rect(Rect2(Vector2.ZERO, _menu.size), Palette.INK)
	_draw_panel(LIST_PANEL, Palette.PAPER)
	_draw_panel(HINT_PANEL, Palette.PAPER)
	_draw_panel(DESCRIPTION_PANEL, Palette.PAPER)
	if _selected < _matchups.size():
		_draw_panel(PARTY_PANEL, _lead_accent("party"))
		_draw_panel(FOE_PANEL, _lead_accent("foes"))


func _draw_panel(points: Array, color: Color) -> void:
	Palette.fill(_menu, PackedVector2Array(points), color)


func _lead_accent(side: String) -> Color:
	var ids: Array = _matchups[_selected].get(side, [])
	return Palette.PAPER if ids.is_empty() else Palette.accent(String(ids[0]))


func _place_label(rect: Rect2, font: Font, font_size: int) -> Label:
	var label := _make_label(font, font_size)
	label.position = rect.position
	label.size = rect.size
	_menu.add_child(label)
	return label


func _make_label(font: Font, font_size: int) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Palette.style(label, font, font_size)
	return label


func _flat(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.content_margin_left = 14
	box.content_margin_right = 14
	return box
