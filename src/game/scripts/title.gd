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

# For the project's fixed 1280 x 720 canvas. Every gutter leans the same, as docs/DESIGN.md asks.
const HERO_PANEL := [Vector2(700, 16), Vector2(996, 16), Vector2(894, 704), Vector2(598, 704)]
const RIVAL_PANEL := [Vector2(1008, 16), Vector2(1264, 16), Vector2(1264, 704), Vector2(906, 704)]
const LIST_PANEL := [Vector2(16, 96), Vector2(716, 96), Vector2(626, 704), Vector2(16, 704)]
const PARTY_PANEL := [Vector2(732, 96), Vector2(1000, 96), Vector2(940, 500), Vector2(672, 500)]
const FOE_PANEL := [Vector2(1016, 96), Vector2(1264, 96), Vector2(1264, 500), Vector2(956, 500)]
const DESCRIPTION_PANEL := [Vector2(670, 516), Vector2(1264, 516), Vector2(1264, 624), Vector2(654, 624)]
const HINT_PANEL := [Vector2(652, 640), Vector2(1264, 640), Vector2(1264, 704), Vector2(642, 704)]

var _front: Control
var _front_rows: VBoxContainer
var _menu: Control
var _list: VBoxContainer
var _party_label: Label
var _foe_label: Label
var _description_label: Label
var _battle: Control = null
var _sound := Sound.new()
var _settings := Settings.new()
var _art := Art.new()

var _matchups: Array = []
var _names: Dictionary = {}
var _selected: int = 0


func _ready() -> void:
	add_child(_sound)
	_settings.sound = _sound
	add_child(_settings)
	_settings.leave_requested.connect(func(): _on_list_requested(_battle._encounter_id))
	_build_front()
	_build_menu()
	_load_encounters()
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
	row.custom_minimum_size = Vector2(0, 68)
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
func _start_battle(encounter_id: String) -> void:
	_menu.hide()
	_battle = BATTLE_SCENE.instantiate()
	_battle.chosen_encounter = encounter_id
	_battle.sound = _sound
	_battle.settings = _settings
	_settings.in_battle = true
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


func _build_front() -> void:
	_front = _make_screen(_draw_front)
	var game_name := _place_label(_front, Rect2(32, 40, 620, 190), Palette.DISPLAY, 82, Palette.PAPER)
	# Breaks after "Yet-to-be", so the name stands in two lines.
	game_name.text = String(ProjectSettings.get_setting("application/config/name")).replace(" JoJo", "\nJoJo")
	_front_rows = VBoxContainer.new()
	_front_rows.position = Vector2(32, 296)
	_front_rows.size = Vector2(480, 0)
	_front_rows.add_theme_constant_override("separation", 14)
	_front.add_child(_front_rows)
	_make_row(_front_rows, "Play").pressed.connect(_show_menu)
	_make_row(_front_rows, "Settings").pressed.connect(_settings.open)
	if not OS.has_feature("web"):
		_make_row(_front_rows, "Quit").pressed.connect(get_tree().quit)
	var note := _place_label(_front, Rect2(32, 640, 400, 50), Palette.TEXT, 17, Palette.PAPER)
	note.text = "An unofficial, non-commercial fan project, not affiliated with Hirohiko Araki or Shueisha."


func _draw_front() -> void:
	_front.draw_rect(Rect2(Vector2.ZERO, _front.size), Palette.INK)
	var bottom := _front_rows.position.y + _front_rows.size.y + 16.0
	_draw_panel(_front, [Vector2(16, 280), Vector2(580, 280), Vector2(580 - (bottom - 280) * Palette.LEAN, bottom), Vector2(16, bottom)], Palette.PAPER)
	# The two who can stop time, each with the pattern of their own stop.
	for side in [["pc.jotaro", "skill.tempo_halt", HERO_PANEL], ["npc.dio", "skill.time_stop", RIVAL_PANEL]]:
		var shape := PackedVector2Array(side[2])
		var accent := Palette.accent(side[0])
		Palette.fill(_front, shape, accent)
		Marks.draw(_front, side[1], shape, Palette.INK, accent, 1.0)
		_art.fighter(_front, shape, side[0], Vector2((shape[2].x + shape[3].x) / 2.0 + 24.0, 860), 560.0)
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
	var hint := _place_label(_menu, Rect2(668, 640, 400, 64), Palette.TEXT, 17)
	hint.text = "Arrows choose, Enter starts the fight"
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_menu.add_child(_settings.make_button(656.0))
	var back := Palette.corner_button(656.0)
	# Between the hint and the settings, whose text is longer while the sound is off.
	back.position.x = 940.0
	back.size.x = 120.0
	back.text = "Main menu (Esc)"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_show_front)
	_menu.add_child(back)


func _draw_menu() -> void:
	_menu.draw_rect(Rect2(Vector2.ZERO, _menu.size), Palette.INK)
	_draw_panel(_menu, LIST_PANEL, Palette.PAPER)
	_draw_panel(_menu, HINT_PANEL, Palette.PAPER)
	_draw_panel(_menu, DESCRIPTION_PANEL, Palette.PAPER)
	if _selected < _matchups.size():
		_draw_panel(_menu, PARTY_PANEL, _lead_accent("party"))
		_draw_panel(_menu, FOE_PANEL, _lead_accent("foes"))


func _make_screen(draw_screen: Callable) -> Control:
	var screen := Control.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	screen.draw.connect(draw_screen)
	screen.hide()
	add_child(screen)
	return screen


func _draw_panel(screen: Control, points: Array, color: Color) -> void:
	Palette.fill(screen, PackedVector2Array(points), color)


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
