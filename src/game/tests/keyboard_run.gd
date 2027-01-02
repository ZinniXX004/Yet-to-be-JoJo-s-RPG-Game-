extends SceneTree
## Plays the game with simulated keys: the main menu, the settings, and every encounter from the
## list to its result and back. Then one battle with taps alone, on a screen as wide as a phone's.
## tools/godot_smoke.py runs it.
##
## It never sets focus itself, because a menu that opens without a focused item
## is the defect it looks for.

const Settings := preload("res://scripts/settings.gd")
const Palette := preload("res://scripts/palette.gd")
const BattleView := preload("res://scripts/battle_view.gd")
const MAX_KEYS_PER_BATTLE := 3000
# Points on the way of a pattern or a moment, where a shape that cannot be filled would be an error.
const WAY := [0.0, 0.1, 0.3, 0.5, 0.7, 0.9]

var _title: Control
var _failed := false
var _restore_checked := false


func _initialize() -> void:
	Settings.file = "user://keyboard_run.cfg"
	BattleView.last_battle = "user://keyboard_run.json"
	if FileAccess.file_exists(Settings.file):
		DirAccess.remove_absolute(Settings.file)
	_title = load("res://scenes/title.tscn").instantiate()
	root.add_child(_title)
	_run()


func _run() -> void:
	await _frames(2)
	var count: int = _title._matchups.size()
	_check(count > 0, "the title lists no encounters")
	_check_letters()
	await _check_front()
	await _check_settings()
	await _check_leaving()
	for index in count:
		if _failed:
			break
		await _play_from_list(index)
	_check(_restore_checked, "Josuke never had a turn")
	await _play_by_touch()
	if not _failed:
		print("[keyboard] played %d encounters" % count)
	quit(1 if _failed else 0)


# The display face was cut down to Latin letters, and a browser has no other font to take one from.
func _check_letters() -> void:
	for file in DirAccess.get_files_at("res://data"):
		for letter in FileAccess.get_file_as_string("res://data/" + file):
			_check(letter == "\n" or Palette.DISPLAY.has_char(letter.unicode_at(0)), "%s: the display face has no '%s'" % [file, letter])


# From the start to the first command it takes Enter twice, so a new player is not held up.
func _check_front() -> void:
	_check(_focused_text() == "Play", "the main menu opens without Play in focus")
	await _press(KEY_DOWN)
	await _press(KEY_ENTER)
	_check(_title._settings.visible, "Settings in the main menu opens nothing")
	await _press(KEY_ESCAPE)
	_check(_focused_text() == "Settings", "the settings lose the place in the main menu")
	await _press(KEY_UP)
	await _press(KEY_ENTER)
	await _press(KEY_ENTER)
	_check(_focused_text() == "Strike", "Enter twice does not lead to a command")


# In a battle: every setting with keys, then with the mouse. What is set is found again after a restart.
func _check_settings() -> void:
	var settings: Control = _title._settings
	var bus := AudioServer.get_bus_index("Music")
	var loud := AudioServer.get_bus_volume_linear(bus)
	await _press(KEY_M)
	_check(AudioServer.is_bus_mute(0), "M does not turn the sound off")
	await _press(KEY_ESCAPE)
	_check(settings.visible and paused, "Esc in a battle does not open the settings")
	for row in settings.ROWS:
		# Up to the end and one step back. A headless window never fills the screen, so there is no way back.
		for i in 11:
			await _press(KEY_RIGHT)
		await _press(KEY_LEFT)
		await _press(KEY_DOWN)
	_check(settings._row == settings.ROWS.size(), "Leave the battle is not in reach")
	var wanted := {"sound": 0, "music": 9, "effects": 9, "contrast": 0, "motion": 1, "speed": 0, "full_screen": 1}
	_check(settings._values == wanted, "the arrow keys set %s" % settings._values)
	for i in 4:
		await _press(KEY_UP)
	await _press(KEY_ENTER)
	_check(settings._contrast.visible, "Enter does not change a choice")
	for row in settings.ROWS.size():
		# A volume to 30%, or the last choice.
		var choices: Array = settings.ROWS[row][2]
		var x: float = 1040.0 if choices.is_empty() else settings._choice(row, choices.size() - 1).get_center().x
		await _click(Vector2(x, settings._row_top(row) + 20.0))
	wanted = {"sound": 1, "music": 3, "effects": 3, "contrast": 1, "motion": 2, "speed": 1, "full_screen": 1}
	_check(settings._values == wanted, "the mouse sets %s" % settings._values)
	_check(settings._contrast.visible and settings.Moment.is_calm() and Engine.time_scale > 1.0, "a setting has no effect")
	_check(AudioServer.get_bus_volume_linear(bus) < loud / 5.0 and not AudioServer.is_bus_mute(0), "a volume has no effect")
	var later := Settings.new()
	later._load()
	_check(later._values == wanted, "after a restart the settings are %s" % later._values)
	later.free()
	for row in settings.ROWS:
		settings._change(row[0], settings.DEFAULTS[row[0]])
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(bus), loud), "the music does not come back")
	await _click(Vector2(200, 300))
	_check(not settings.visible and not paused, "a click beside the settings does not close them")
	_check(_focused_text() == "Strike", "the settings lose the place in the battle")


# While a blow is on its way and in the middle of a scene, where the battle waits for a timer or a tween.
func _check_leaving() -> void:
	for kind in ["damaged", "downed"]:
		var battle: Control = _title._battle
		battle._event_delay = 0.2
		battle._animate([{"kind": kind, "actor": 0, "target": 0, "amount": 1}])
		await _frames(2)
		await _press(KEY_S)
		await create_timer(0.4).timeout
		_check(battle._animating, "the battle goes on under the settings")
		if kind == "damaged":
			for i in _title._settings.ROWS.size():
				await _press(KEY_DOWN)
			await _press(KEY_ENTER)
		else:
			var leave := Vector2(800, _title._settings._row_top(_title._settings.ROWS.size()) + 20.0)
			await _click(leave)
			_check(_title._battle != null, "one tap leaves the battle")
			await _click(leave)
		_check(_title._battle == null and _title._menu.visible and not paused, "no way out of a running battle")
		await create_timer(0.4).timeout
		if kind == "damaged":
			await _press(KEY_ENTER)
	for way in [_press.bind(KEY_ESCAPE), _click.bind(Vector2(1000, 672))]:
		await way.call()
		_check(_title._front.visible and _focused_text() == "Play", "no way from the list to the main menu")
		await _press(KEY_ENTER)


func _play_from_list(index: int) -> void:
	var id := String(_title._matchups[index]["id"])
	# The list reopens on the previous fight, so one step down reaches the next.
	if index > 0:
		await _press(KEY_DOWN)
	_check(_title._selected == index, "%s: Down did not select it" % id)
	var row: Button = _title._list.get_child(index)
	for state in [["normal", "font_focus_color"], ["hover", "font_hover_color"]]:
		_check(row.get_theme_stylebox(state[0]).bg_color != row.get_theme_color(state[1]), "%s: its name cannot be read" % id)
	_check(_title._description_label.text == _title._matchups[index]["description"], "%s: its description is not shown" % id)
	await _press(KEY_ENTER)
	_check(_title._battle != null and _title._battle._encounter_id == id, "%s: Enter did not start it" % id)
	if _failed:
		return

	await _check_target_cancel(id)
	await _check_second_freeze(id)
	await _check_moments(id)
	await _finish_battle(id)
	if index == 0 and not _failed:
		var first: Control = _title._battle
		await _press(KEY_ENTER)
		_check(_title._battle != first and _title._battle._encounter_id == id, "%s: Fight again did not restart it" % id)
		await _watch_battle(id)
	if not _failed:
		await _check_replay(id)
	if _failed:
		return

	# Both ways back are used: Esc, and the second button.
	if index % 2 == 0:
		# Twice in one frame, because a key can bounce.
		_send(KEY_ESCAPE, true)
		await _press(KEY_ESCAPE)
	else:
		await _press(KEY_DOWN)
		await _press(KEY_DOWN)
		await _press(KEY_ENTER)
	_check(_title._battle == null and _title._menu.visible, "%s: no way back to the list" % id)
	_check(_title._selected == index, "%s: the list lost its place" % id)


func _check_target_cancel(id: String) -> void:
	var strike: Dictionary = _title._battle._skills_by_id["skill.strike"]
	_check(_title._battle._detail_text.text == strike["description"], "%s: Strike shows no description" % id)
	await _press(KEY_ENTER)
	_check(not _focused_text() in ["", "Strike"], "%s: Strike opened no target menu" % id)
	await _press(KEY_ESCAPE)
	_check(_focused_text() == "Strike", "%s: Esc did not return to the commands" % id)


# Before it is used, Tempo Halt says whom it passes by. With nobody left to hold, it cannot be used.
func _check_second_freeze(id: String) -> void:
	var battle: Control = _title._battle
	var foes: Array = battle._living("foe")
	for count in range(1, foes.size() + 1):
		battle._fighters[foes[count - 1]]["owed_turn"] = true
		battle._show_command_menu(0)
		var row: Button = battle._command_box.get_children().filter(func(row): return row.text == "Tempo Halt")[0]
		row.grab_focus()
		await _frames(1)
		var all := count == foes.size()
		_check(row.disabled == all, "%s: Tempo Halt is %s with %d of %d to hold" % [id, "off" if row.disabled else "on", foes.size() - count, foes.size()])
		_check(row.get_child(0).text.begins_with("Nobody" if all else battle._name(foes[count])), "%s: its row does not say whom it holds" % id)
		_check(battle._role(foes[0]) == "Must act first" and battle._detail_warning.visible, "%s: nothing says who must act first" % id)
	battle._refresh()
	battle._show_command_menu(battle._awaiting_actor)
	_check(not battle._detail_warning.visible and battle._role(foes[0]) == "Target", "%s: the warning stays" % id)
	await _frames(1)


# A battle nobody watches skips these, so each is drawn here at several points of its way and ended with a key.
func _check_moments(id: String) -> void:
	var battle: Control = _title._battle
	var moment: Control = battle._moment
	var first: Dictionary = battle._fighters[0]
	for index in battle._fighters.size():
		var fighter: Dictionary = battle._fighters[index]
		for skill in fighter["skills"]:
			# The pattern in every kind of panel, then the scene.
			battle._use(skill, true)
			battle._aim(index, 0)
			for at in WAY:
				for panel in battle._fighters.size():
					battle._marked[panel] = at
					# A bar on its way to nothing, far thinner than a pixel.
					battle._fighters[panel]["bar"] = 10.0 ** (-1.0 - 4.0 * at)
				battle._stage.queue_redraw()
				await _frames(1)
			moment.stand(fighter, "Stand", skill, "Two Words", first)
			await _end_moment(id)
		moment.critical(fighter, first, 100)
		await _end_moment(id)
		moment.down(fighter)
		await _end_moment(id)
	moment.result("Victory!", battle._fighters)
	await _end_moment(id)
	# The freeze ran out while the clock moved to this turn, and the last snapshot does not know it yet.
	battle._fighters[-1]["tempo_lock"] = 1
	battle._render_event({"kind": "turn_started", "actor": battle._awaiting_actor})
	# As after the blow of a foe: the bar has to slide on while the next command is chosen.
	battle._fighters[0]["hp"] += 1
	battle._refresh()
	_check(not _title._sound._slowed, "%s: the music stays slow after a stop" % id)
	# As for a player who leaves while time is erased.
	_title._sound.break_time()
	_title._sound.let_time_run()
	_check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "%s: the music stays silent" % id)
	battle._advance()
	_check(battle._fighters[0].has("bar"), "%s: a bar jumps instead of sliding" % id)
	# A stop freezes everyone in one instant, so only the last of them is waited for.
	battle._event_queue = [{"kind": "tempo_locked"}]
	var waiting := [true]
	(func(): await battle._linger({"kind": "tempo_locked"}); waiting[0] = false).call()
	battle._event_queue = []
	_check(not waiting[0], "%s: fighters freeze one after another" % id)
	await _frames(1)


func _end_moment(id: String) -> void:
	var moment: Control = _title._battle._moment
	_check(moment._at < 1.0 or moment.is_calm(), "%s: a moment starts with its last picture" % id)
	# What comes with the first sound is at its smallest right after it.
	var start: float = moment._cues[0][0] if moment._cues else 0.0
	for at in WAY + [start + 0.0001, start + 0.00025, start + 0.0005]:
		moment._step(at)
		await _frames(1)
	_check(moment.visible, "%s: a moment is not shown" % id)
	await _press(KEY_ENTER)
	_check(not moment.visible, "%s: Enter does not end a moment" % id)


func _finish_battle(id: String) -> void:
	var keys := 0
	while not _failed and not _title._battle._finished:
		_check(_focused_text() != "", "%s: a menu opened with nothing focused" % id)
		_check(keys < MAX_KEYS_PER_BATTLE, "%s: no result after %d keys" % [id, keys])
		if not _restore_checked and _acting_id() == "pc.josuke":
			await _check_restore_menu()
		await _press(KEY_ENTER)
		keys += 1
		var battle: Control = _title._battle
		if battle._commands and not battle.replay:
			_check(FileAccess.get_file_as_string(BattleView.last_battle) == battle._record(), "%s: the saved battle lags behind" % id)
	_check(_focused_text() == "Fight again", "%s: the result has no focused button" % id)
	if _title._battle._heading.text == "Defeat.":
		var tip := String(_title._matchups[_title._selected]["tip"])
		_check(_title._battle._last_event.text == tip, "%s: the tip is not shown after a defeat" % id)


# A battle at a player's pace: each Stand, critical hit and fall stops it, so does the result, and Enter goes on.
func _watch_battle(id: String) -> void:
	var battle: Control = _title._battle
	battle._event_delay = 0.01
	var shown: Array = []
	battle._moment.visibility_changed.connect(func(): shown.append(battle._moment.visible))
	var keys := 0
	await _press(KEY_DOWN)
	_check(_focused_text() == "Rush Barrage", "%s: Down did not reach Rush Barrage" % id)
	while not _failed and _focused_text() != "Fight again":
		_check(keys < MAX_KEYS_PER_BATTLE, "%s: no result after %d keys" % [id, keys])
		await _press(KEY_ENTER)
		keys += 1
	var told: String = battle._log.get_parsed_text()
	var due := 1 + told.count("uses Rush Barrage!") + told.count("Critical hit!") + told.count("is downed!")
	_check(shown.count(true) == due, "%s: %d moments where %d were due" % [id, shown.count(true), due])


# The battle just fought, once from the result and once from its file.
func _check_replay(id: String) -> void:
	var fought: String = _title._battle._digest
	var saved := FileAccess.get_file_as_string(BattleView.last_battle)
	await _press(KEY_DOWN)
	_check(_focused_text() == "Watch it again", "%s: the result offers no replay" % id)
	await _press(KEY_ENTER)
	_check(_title._battle._finished and _title._battle._digest == fought, "%s: the replay goes another way" % id)
	_check(FileAccess.get_file_as_string(BattleView.last_battle) == saved, "%s: a replay replaces the last battle" % id)
	_title._on_again_requested(id, BattleView.last_battle)
	await _frames(2)
	_check(_title._battle._finished and _title._battle._digest == fought, "%s: the saved battle goes another way" % id)
	# Without its end it can be played on.
	var record: Dictionary = JSON.parse_string(saved)
	record.erase("digest")
	record["commands"].pop_back()
	_title._on_again_requested(id, JSON.stringify(record))
	await _frames(2)
	_check(_focused_text() == "Strike" and not _title._battle._finished, "%s: a battle that broke off cannot be played on" % id)
	await _finish_battle(id)


# A finger opens the settings, reads a command before using it, and gets from the main menu to a result.
func _play_by_touch() -> void:
	var id := String(_title._matchups[0]["id"])
	await _press(KEY_ESCAPE)
	root.size = Vector2i(2400, 1080)
	Palette.by_finger = true
	await _frames(2)
	_check(_title.size == Vector2(1280, 576), "a phone gets a canvas of %s" % _title.size)
	var play: Button = _title._front_rows.get_child(0)
	await _tap(_title._front_rows.get_child(1))
	_check(_title._settings.visible, "a tap on Settings does not open them")
	await _tap(play)
	_check(not _title._settings.visible and _title._front.visible, "a tap beside the settings goes through to Play")
	await _tap(play)
	_check(_title._menu.visible, "a tap on Play does not open the list")
	var row: Button = _title._list.get_child(0)
	await _tap(row)
	_check(_title._battle == null and _title._selected == 0, "the first tap on an encounter starts it")
	await _tap(row)
	_check(_title._battle != null and _title._battle._encounter_id == id, "two taps do not start an encounter")
	if _failed:
		return
	var battle: Control = _title._battle
	_check_room(battle)
	await _check_log(battle)
	await _check_moments(id)
	battle._show_command_menu(0)
	await _tap(battle._settings_button)
	_check(_title._settings.visible, "a tap does not open the settings")
	await _click(_title._settings.CLOSE.get_center())
	_check(not _title._settings.visible, "Close does not close the settings")
	await _tap(battle._command_box.get_child(1))
	_check(_focused_text() == "Rush Barrage" and battle._menu == battle.Menu.COMMAND, "the first tap uses a command")
	var taps := 0
	while not _failed and not battle._finished:
		_check(taps < MAX_KEYS_PER_BATTLE, "no result after %d taps" % taps)
		await _tap(battle._command_box.get_child(0))
		taps += 1


# Safari leaves a page about 340 CSS pixels on a phone held sideways, and a finger needs 24 of them.
func _check_room(battle: Control) -> void:
	for row in battle._command_box.get_children():
		_check(row.size.y * 340.0 / _title.size.y >= 24.0, "a finger cannot hit a command %d high" % row.size.y)
	for control in [battle._command_box, battle._detail, battle._hint, battle._settings_button, _title._list]:
		_check(_title.get_global_rect().encloses(control.get_global_rect()), "%s is not on the screen of a phone" % control)
	_check(battle._detail.get_global_rect().end.y <= battle._hint.get_global_rect().position.y, "the hint covers a description")
	_check("Tap" in battle._hint.text, "a phone is told about keys")


# A finger touches the log while the battle goes on, and the last line has to stay in sight.
func _check_log(battle: Control) -> void:
	Input.emulate_touch_from_mouse = true
	battle._open_menu(battle.Menu.NONE)
	var at: Vector2 = root.get_final_transform() * battle._log.get_global_rect().get_center()
	for event in [InputEventMouseButton.new(), InputEventMouseMotion.new(), InputEventMouseButton.new()]:
		for i in 20:
			battle._log_line("Jotaro waits.")
		await _frames(2)
		event.position = at
		if event is InputEventMouseMotion:
			event.relative = Vector2(0, 1)
		else:
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		Input.parse_input_event(event)
	battle._log_line("Victory!")
	battle._open_menu(battle.Menu.END)
	await _frames(2)
	var bar: VScrollBar = battle._log.get_v_scroll_bar()
	_check(bar.value + bar.page >= bar.max_value - 1.0, "the log stops %d pixels above its end" % (bar.max_value - bar.page - bar.value))
	Input.emulate_touch_from_mouse = false


# The rules refuse Restore on its user, so the menu must not offer him.
func _check_restore_menu() -> void:
	_restore_checked = true
	for i in 6:
		if _focused_text() != "Restore":
			await _press(KEY_DOWN)
	await _press(KEY_ENTER)
	var offered: Array = _title._battle._command_box.get_children().map(func(row): return row.text)
	_check(offered.size() > 1 and not offered.has("Josuke"), "Restore offers %s" % [offered])
	await _press(KEY_ESCAPE)


func _acting_id() -> String:
	var actor: int = _title._battle._awaiting_actor
	return String(_title._battle._fighters[actor]["id"]) if actor >= 0 else ""


func _focused_text() -> String:
	var focused := root.gui_get_focus_owner()
	return focused.text if focused is Button else ""


func _press(key: Key) -> void:
	for pressed in [true, false]:
		_send(key, pressed)
		await _frames(1)
	await _frames(1)


func _tap(control: Control) -> void:
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = root.get_final_transform() * control.get_global_rect().get_center()
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(1)
	await _frames(1)


func _click(at: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		# A headless window is 64 pixels wide.
		event.position = root.get_final_transform() * at
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(1)


func _send(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(passed: bool, message: String) -> void:
	if not passed and not _failed:
		_failed = true
		push_error("[keyboard] %s" % message)
