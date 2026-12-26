extends SceneTree
## Plays the game with simulated keys only: every encounter from the title
## screen to its result and back. tools/godot_smoke.py runs it.
##
## It never sets focus itself, because a menu that opens without a focused item
## is the defect it looks for.

const MAX_KEYS_PER_BATTLE := 3000
# Points on the way of a pattern or a moment, where a shape that cannot be filled would be an error.
const WAY := [0.0, 0.1, 0.3, 0.5, 0.7, 0.9]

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
	await _check_moments(id)
	await _finish_battle(id)
	if index == 0 and not _failed:
		var first: Control = _title._battle
		await _press(KEY_ENTER)
		_check(_title._battle != first and _title._battle._encounter_id == id, "%s: Fight again did not restart it" % id)
		await _watch_battle(id)
	if _failed:
		return

	# Both ways back are used: Esc, and the second button.
	if index % 2 == 0:
		# Twice in one frame, because a key can bounce.
		_send(KEY_ESCAPE, true)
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
