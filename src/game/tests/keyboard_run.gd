extends SceneTree
## Plays the game with simulated keys only: every encounter from the title
## screen to its result and back. tools/godot_smoke.py runs it.
##
## It never sets focus itself, because a menu that opens without a focused item
## is the defect it looks for.

const MAX_KEYS_PER_BATTLE := 3000

var _title: Control
var _failed := false
var _restore_checked := false


func _initialize() -> void:
	_title = load("res://scenes/title.tscn").instantiate()
	root.add_child(_title)
	_run()


func _run() -> void:
	await _frames(2)
	var count: int = _title._matchups.size()
	_check(count > 0, "the title lists no encounters")
	await _check_sound_key()
	for index in count:
		if _failed:
			break
		await _play_from_list(index)
	_check(_restore_checked, "Josuke never had a turn")
	if not _failed:
		print("[keyboard] played %d encounters" % count)
	quit(1 if _failed else 0)


func _check_sound_key() -> void:
	var button: Button = get_first_node_in_group("sound_buttons")
	var seen: Array = [button.text]
	for i in 3:
		await _press(KEY_M)
		seen.append(button.text)
	_check(seen[0] != seen[1] and seen[1] != seen[2] and seen[2] != seen[0], "M does not change the sound")
	_check(seen[0] == seen[3], "three presses of M do not return to the first sound setting")


func _play_from_list(index: int) -> void:
	var id := String(_title._matchups[index]["id"])
	# The list reopens on the previous fight, so one step down reaches the next.
	if index > 0:
		await _press(KEY_DOWN)
	_check(_title._selected == index, "%s: Down did not select it" % id)
	_check(_title._description_label.text == _title._matchups[index]["description"], "%s: its description is not shown" % id)
	await _press(KEY_ENTER)
	_check(_title._battle != null and _title._battle._encounter_id == id, "%s: Enter did not start it" % id)
	if _failed:
		return

	await _check_target_cancel(id)
	await _finish_battle(id)
	if index == 0 and not _failed:
		var first: Control = _title._battle
		await _press(KEY_ENTER)
		_check(_title._battle != first and _title._battle._encounter_id == id, "%s: Fight again did not restart it" % id)
		await _finish_battle(id)
	if _failed:
		return

	# Both ways back are used: Esc, and the second button.
	if index % 2 == 0:
		await _press(KEY_ESCAPE)
	else:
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


func _finish_battle(id: String) -> void:
	var keys := 0
	while not _failed and not _title._battle._finished:
		_check(_focused_text() != "", "%s: a menu opened with nothing focused" % id)
		_check(keys < MAX_KEYS_PER_BATTLE, "%s: no result after %d keys" % [id, keys])
		if not _restore_checked and _acting_id() == "pc.josuke":
			await _check_restore_menu()
		await _press(KEY_ENTER)
		keys += 1
	_check(_focused_text() == "Fight again", "%s: the result has no focused button" % id)
	if _title._battle._heading.text == "Defeat.":
		var tip := String(_title._matchups[_title._selected]["tip"])
		_check(_title._battle._last_event.text == tip, "%s: the tip is not shown after a defeat" % id)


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
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(1)
	await _frames(1)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _check(passed: bool, message: String) -> void:
	if not passed and not _failed:
		_failed = true
		push_error("[keyboard] %s" % message)
