extends Control
## Presentation only. Never compute an outcome: read events and animate them.
## Never copy a core formula: every number comes from an event or the state snapshot.
## Never assume an action succeeded: check `ok` and show `error`.
##
## The look follows docs/DESIGN.md. Places are for a canvas 720 high; on a lower one the stage gives way.
## Parsed numbers arrive as floats; the bridge turns them into integers, so do not round them here.
## A new event kind needs a case below. The smoke test fails on the warning until it has one.
## The turn order is the core's forecast, as if everyone took a full turn.
## title.gd sets `chosen_encounter`. When it is empty the command line decides, see
## docs/DEVELOPMENT.md section 3.1.

signal again_requested(encounter_id: String, replay: String)
signal list_requested(encounter_id: String)

const Palette := preload("res://scripts/palette.gd")
const Sound := preload("res://scripts/sound.gd")
const Settings := preload("res://scripts/settings.gd")
const Art := preload("res://scripts/art.gd")
const Marks := preload("res://scripts/marks.gd")
const Moment := preload("res://scripts/moment.gd")

enum Menu { NONE, COMMAND, TARGET, END }

const DATA_DIR := "res://data"
const DEFAULT_ENCOUNTER := "matchup.dio_boss"
# Seeds reach Rust as JSON doubles; above 2^53 one would change on the way and not replay.
const MAX_SEED := 9007199254740992

# The ids Command::Attack and Command::Guard always resolve to, see resolve.rs.
# Every combatant has both; this only decides which button they appear under.
const BASIC_ATTACK_ID := "skill.strike"
const GUARD_ID := "skill.guard_stance"

# Statuses that are only on or off, so their potency means nothing.
const BINARY_STATUSES := ["stun"]

const STATUS_NAMES := {
	"atk_up": "attack up",
	"def_up": "defence up",
	"spd_up": "speed up",
	"atk_down": "attack down",
	"def_down": "defence down",
	"spd_down": "speed down",
	"bleed": "bleeding",
	"regen": "regeneration",
	"stun": "stun",
}
const TARGET_NAMES := {
	"self_only": "Self",
	"one_enemy": "One foe",
	"all_enemies": "All foes",
	"one_ally": "One ally",
	"other_ally": "Another ally",
	"all_allies": "All allies",
}

const EVENT_DELAY_SECONDS := 0.45
const FLOAT_SECONDS := 1.1
const LANDING_SECONDS := 0.12
const FREEZES := ["tempo_locked", "tempo_lock_resisted"]
const PATTERN_SECONDS := 0.4
const BAR_SECONDS := 0.4
# Pixels towards the other side, and the seconds to get there. The blow lands when the next event is shown.
const LUNGE := [[-16.0, 0.26], [70.0, 0.16], [0.0, 0.3]]
const FLINCH := [[-22.0, 0.05], [8.0, 0.1], [0.0, 0.2]]
const SMALL_FLOAT_SIZE := 32
const FLOAT_TILT := deg_to_rad(-7.0)

const STAGE_LEFT := 16.0
const STAGE_RIGHT := 1264.0
const GUTTER := 12.0
const PARTY_REST_WIDTH := 196.0
const FOE_REST_WIDTH := 234.0
# Of the width the two large panels share, so the acting one is always larger.
const ACTING_SHARE := 0.515
# Panels shorter than this have no room for a figure.
const TALL_PANEL := 200.0
# And those shorter than this have none for a line of their own for the SP.
const SHORT_PANEL := 100.0

const MENU_TOP := 470.0
const MENU_BOTTOM := 704.0
const TURN_PANEL := [Vector2(16, MENU_TOP), Vector2(300, MENU_TOP), Vector2(265, MENU_BOTTOM), Vector2(16, MENU_BOTTOM)]
const COMMAND_PANEL := [Vector2(306, MENU_TOP), Vector2(1264, MENU_TOP), Vector2(1264, MENU_BOTTOM), Vector2(271, MENU_BOTTOM)]
const DETAIL_LEFT := 752.0

# More than fit beside the caption, whoever is in them.
const TURNS_AHEAD := 14

# How much the canvas lacks, see palette.gd.
var _missing: float:
	get: return Palette.HEIGHT - size.y
var _stage_top: float:
	get: return 74.0 - _missing / 8.0
var _stage_bottom: float:
	get: return 452.0 - _missing

# The keyboard run has a file of its own, so it never replaces the player's last battle.
static var last_battle := "user://last_battle.json"

var chosen_encounter: String = ""
# A recorded battle to show: its text, or the path of its file. A browser has no file to name.
var replay: String = ""
var sound: Sound
var settings: Settings

var _menu: Menu = Menu.NONE
var _session: RefCounted = null
# A digest of every event the core sent, so two platforms can be compared by one line.
var _digest := ""
# What the party did so far. With the encounter and the seed that is the whole battle.
var _commands: Array = []
var _recorded: Dictionary = {}
var _version: String = ""
var _awaiting_actor: int = -1
var _finished: bool = false
var _skills_by_id: Dictionary = {}
var _event_queue: Array = []
var _animating: bool = false

var _encounter_id: String = DEFAULT_ENCOUNTER
var _seed: int = -1
var _autoplay: bool = false
var _quit_on_end: bool = false
var _event_delay: float = EVENT_DELAY_SECONDS
var _party: Array = []
var _foes: Array = []

# The latest state snapshot, refreshed once the events that led to it are shown.
var _fighters: Array = []
var _order: Array = []
var _stands: Dictionary = {}
var _caption: String = ""
var _tip: String = ""

# Who is in colour, and the large panel of each side.
var _actor: int = -1
var _target: int = -1
var _tagged: Array = []
# Whom the freeze in focus would pass by.
var _immune: Array = []
var _lead: Dictionary = {"party": -1, "foe": -1}
var _last_foe: int = -1
var _panels: Dictionary = {}

# The skill in use, how far its pattern has come on each panel it reached, and whether the one who acts has
# their Stand behind them.
var _skill: String = ""
var _marked: Dictionary = {}
var _stand_shown: bool = false
# How far each figure is from its place, in pixels towards the other side.
var _moved: Dictionary = {}

var _float_stack: Dictionary = {}
var _art := Art.new()

var _stage: Control
var _negative: Control
var _float_layer: Control
var _moment := Moment.new()
var _heading: Label
var _last_event: Label
var _log: RichTextLabel
var _command_box: VBoxContainer
var _detail: VBoxContainer
var _detail_name: Label
var _detail_text: Label
var _detail_facts: Label
var _detail_warning: Label
var _hint: Label
var _settings_button: Button


func _ready() -> void:
	_build_ui()
	# Nobody watches a headless run, so a pause per event would only slow CI.
	if DisplayServer.get_name() == "headless":
		_event_delay = 0.0
	if not chosen_encounter.is_empty():
		_encounter_id = chosen_encounter
	elif not _parse_args():
		return
	if replay and not _read_replay():
		return

	if not ClassDB.class_exists("BattleSession"):
		_fail("GDExtension not loaded. Build rpg-bridge and copy the library into res://bin/ (docs/DEVELOPMENT.md, section 3).")
		return

	_session = ClassDB.instantiate("BattleSession")
	var stands: Variant = _load_content("stands.json")
	var skills: Variant = _load_content("skills.json")
	var combatants: Variant = _load_content("combatants.json")
	var matchups: Variant = _load_content("matchups.json")
	if stands == null or skills == null or combatants == null or matchups == null:
		return

	for skill in skills:
		if skill is Dictionary and skill.has("id"):
			_skills_by_id[skill["id"]] = skill
	for stand in stands:
		if stand is Dictionary and stand.has("id"):
			_stands[stand["id"]] = stand

	var encounter: Dictionary = _find_encounter(matchups, _encounter_id)
	if encounter.is_empty():
		return
	_tip = String(encounter.get("tip", ""))
	_party = encounter.get("party", [])
	_foes = encounter.get("foes", [])

	if _seed < 0:
		_seed = int(Time.get_unix_time_from_system())

	var config := {
		"seed": _seed,
		"stands": stands,
		"skills": skills,
		"combatants": combatants,
		"party": _party,
		"foes": _foes,
	}

	var created: Dictionary = _call_bridge("create", [JSON.stringify(config)])
	if not created.get("ok", false):
		_fail("battle creation failed: %s" % created.get("error", "unknown"))
		return
	_version = created["version"]

	sound.play_theme(_encounter_id, Sound.LOUD)
	_refresh()
	var encounter_name := String(encounter.get("name", _encounter_id))
	# "Full party vs Diavolo" leaves "Diavolo": the party is on screen already.
	var against := encounter_name.get_slice(" vs ", encounter_name.get_slice_count(" vs ") - 1)
	_caption = "%s%s, seed %d" % ["Replay: " if replay else "", against.left(1).to_upper() + against.substr(1), _seed]
	_log_line("%s, seed %d." % [encounter_name, _seed])
	_log_line("%s vs %s." % [_team_names("party"), _team_names("foe")])
	await _advance()


func _parse_args() -> bool:
	var seed_text := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--encounter="):
			_encounter_id = arg.trim_prefix("--encounter=")
		elif arg.begins_with("--seed="):
			seed_text = arg.trim_prefix("--seed=")
		elif arg.begins_with("--replay="):
			replay = arg.trim_prefix("--replay=")
		elif arg == "--autoplay":
			_autoplay = true
		elif arg == "--quit-on-end":
			_quit_on_end = true
		else:
			push_warning("ignoring unknown argument '%s'" % arg)

	# Checked after the loop, so --quit-on-end is known whatever the order of the arguments.
	if not seed_text.is_empty():
		if not seed_text.is_valid_int() or seed_text.to_int() < 0 or seed_text.to_int() >= MAX_SEED:
			_fail("--seed must be a whole number from 0 to 2^53 - 1, got '%s'" % seed_text)
			return false
		_seed = seed_text.to_int()
	return true


func _read_replay() -> bool:
	var battle: Variant = JSON.parse_string(replay if replay.begins_with("{") else FileAccess.get_file_as_string(replay))
	if not battle is Dictionary or not battle.get("commands") is Array or not battle.get("seed") is float:
		_fail("not a recorded battle: %s" % replay.left(200))
		return false
	_recorded = battle
	_encounter_id = str(battle.get("encounter"))
	_seed = clampi(int(battle["seed"]), 0, MAX_SEED - 1)
	return true


# The battle so far. The same commands on the same rules give the same events.
func _record() -> String:
	var record := {"version": _version, "encounter": _encounter_id, "seed": _seed, "commands": _commands}
	if _finished:
		record["digest"] = _digest.left(16)
	return JSON.stringify(record)


# After every command, so a battle that breaks off can be reported too. On a page nobody could reach the file.
func _save_record() -> void:
	if replay or _autoplay or OS.has_feature("web"):
		return
	var file := FileAccess.open(last_battle, FileAccess.WRITE)
	if file != null:
		file.store_string(_record())


func _load_content(file_name: String) -> Variant:
	var path := "%s/%s" % [DATA_DIR, file_name]
	if not FileAccess.file_exists(path):
		_fail("%s is missing. src/game/data/ is not in git; run tools/sync_data.ps1 or tools/sync_data.sh from the repository root." % path)
		return null
	var parsed: Variant = _load_json(path)
	if not parsed is Array:
		_fail("%s did not parse as a JSON array." % path)
		return null
	return parsed


func _find_encounter(matchups: Array, id: String) -> Dictionary:
	var known: Array = []
	for matchup in matchups:
		if not matchup is Dictionary:
			continue
		var matchup_id := String(matchup.get("id", ""))
		if matchup_id == id:
			return matchup
		known.append(matchup_id)
	_fail("unknown encounter '%s'. Known: %s" % [id, ", ".join(known)])
	return {}


func _fail(message: String) -> void:
	push_error(message)
	if _log != null:
		_heading.text = "Something went wrong"
		_log_line(message)
	_show_end_menu(false)
	if _quit_on_end:
		get_tree().quit(1)


func _finish(outcome: String) -> void:
	# tools/godot_smoke.py requires this line, so a battle that never ended cannot pass.
	print("[battle] finished encounter=%s seed=%d outcome=%s digest=%s" % [_encounter_id, _seed, outcome, _digest.left(16)])
	if _quit_on_end:
		get_tree().quit(0)


func _advance() -> void:
	while not _finished:
		var result: Dictionary = _call_bridge("advance", [])
		if not result.get("ok", false):
			_fail("advance failed: %s" % result.get("error", "unknown"))
			return

		var events: Array = result.get("events", [])
		await _animate(events)
		# Without events nothing has changed, and a new snapshot would stop the bars that still slide.
		if events:
			_refresh()

		var phase: Dictionary = result.get("phase", {})
		if phase.get("phase", "") == "finished":
			_finished = true
			_save_record()
			if _recorded.get("digest", _digest.left(16)) != _digest.left(16):
				_fail_replay()
				return
			await _show_result(String(phase.get("outcome", "unknown")))
			_finish(String(phase.get("outcome", "unknown")))
			return

		var actor: int = int(phase.get("actor", -1))
		if _is_party_member(actor) and not _autoplay:
			_awaiting_actor = actor
			var commands: Array = _recorded.get("commands", [])
			if _commands.size() < commands.size() and await _carry_out(commands[_commands.size()]):
				continue
			if _recorded.has("digest"):
				_fail_replay()
				return
			# The end of a battle that broke off. From here it can be played on.
			_show_command_menu(actor)
			return

		var ai_result: Dictionary = _call_bridge("step_with_ai", [])
		if not ai_result.get("ok", false):
			_fail("step_with_ai failed: %s" % ai_result.get("error", "unknown"))
			return
		await _animate(ai_result.get("events", []))
		_refresh()


func _fail_replay() -> void:
	_fail("This battle was recorded with version %s and goes another way in %s." % [_recorded.get("version", "?"), _version])


func submit_attack(target: int) -> void:
	_submit({"kind": "attack", "target": target})


func submit_skill(skill_id: String, target: int) -> void:
	_submit({"kind": "skill", "skill": skill_id, "target": target})


func submit_guard() -> void:
	_submit({"kind": "guard"})


func _submit(command: Dictionary) -> void:
	if _awaiting_actor < 0:
		return
	if await _carry_out(command):
		await _advance()
	else:
		_show_command_menu(_awaiting_actor)


# Whether the core accepted it. If not, the turn is still open.
func _carry_out(command: Variant) -> bool:
	_open_menu(Menu.NONE)
	var result: Dictionary = _call_bridge("submit", [JSON.stringify(command)])
	if not result.get("ok", false):
		_log_line("Rejected: %s" % result.get("error", "unknown"))
		return false
	_commands.append(command)
	_save_record()
	await _animate(result.get("events", []))
	_refresh()
	_awaiting_actor = -1
	return true


func _show_command_menu(actor: int) -> void:
	if actor < 0 or actor >= _fighters.size():
		return
	var fighter: Dictionary = _fighters[actor]
	_open_menu(Menu.COMMAND)

	_add_skill_row(actor, BASIC_ATTACK_ID, "", func():
		_begin_target_selection(actor, "one_enemy", func(target: int): submit_attack(target))
	)
	for skill_id in fighter.get("skills", []):
		if skill_id != BASIC_ATTACK_ID and skill_id != GUARD_ID and _skills_by_id.has(skill_id):
			_add_skill_row(actor, skill_id, "", func(): _use_skill(actor, skill_id))
	_add_skill_row(actor, GUARD_ID, "Guard", func(): submit_guard())
	_add_row("Wait", "free", func(): _submit({"kind": "wait"}), func():
		_show_detail("Wait", "Passes the turn, and the next one comes sooner.", "Self, free")
		_stand_shown = false
		_aim(actor, -1)
	)
	_focus_row(0)


func _add_skill_row(actor: int, skill_id: String, label: String, on_pressed: Callable) -> void:
	var def: Dictionary = _skills_by_id.get(skill_id, {})
	var title := String(def.get("name", skill_id)) if label.is_empty() else label
	var cost := int(def.get("sp_cost", 0))
	var sp := int(_fighters[actor].get("sp", 0))
	var price := "%d SP" % cost if cost > 0 else "free"
	var kind := String(def.get("target", "one_enemy"))
	var facts: String = TARGET_NAMES.get(kind, kind)
	var alone := kind == "other_ally" and _living("party").size() < 2
	var freezes: Array = def.get("effects", []).filter(func(effect): return effect.get("kind") == "tempo_lock")
	var immune: Array = _living("foe").filter(func(index): return _fighters[index].get("owed_turn", false)) if freezes else []
	var held := _living("foe").filter(func(index): return not immune.has(index))
	var warning := ""
	if immune:
		facts = "%s only" % " and ".join(held.map(_name)) if held else "Nobody"
		price = "%s, %s" % [facts, price]
		warning = "%s must act first, and a stunned turn does not count" % (_name(immune[0]) if immune.size() == 1 else "They")
	if alone:
		facts += ", nobody else is standing"
	elif cost <= 0:
		facts += ", free"
	elif sp >= cost:
		facts += ", %d SP, leaves %d" % [cost, sp - cost]
	else:
		facts += ", %d SP, needs %d more" % [cost, cost - sp]
	# A skill that cannot be used still takes focus, so its text can be read.
	var row := _add_row(title, price, on_pressed, func():
		_show_detail(title, String(def.get("description", "")), facts, warning)
		_stand_shown = _stand_of(actor).get("skills", []).has(skill_id)
		_aim_command(actor, kind, held, immune)
	)
	row.disabled = sp < cost or alone or (held.is_empty() and freezes.size() == def.get("effects", []).size())


# Colours the fighter a command would be aimed at first, before one is chosen.
func _aim_command(actor: int, kind: String, foes: Array, immune: Array) -> void:
	match kind:
		"one_enemy", "all_enemies":
			var first: int = _last_foe if foes.has(_last_foe) else (foes[0] if not foes.is_empty() else -1)
			_aim(actor, first, foes if kind == "all_enemies" else [first], immune)
		"all_allies":
			_aim(actor, -1, _living("party"))
		_:
			_aim(actor, -1)


func _use_skill(actor: int, skill_id: String) -> void:
	var def: Dictionary = _skills_by_id.get(skill_id, {})
	var target_kind: String = String(def.get("target", "one_enemy"))
	match target_kind:
		"self_only", "all_enemies", "all_allies":
			submit_skill(skill_id, actor)
		"one_ally", "other_ally":
			_begin_target_selection(actor, target_kind, func(target: int): submit_skill(skill_id, target))
		_:
			_begin_target_selection(actor, "one_enemy", func(target: int): submit_skill(skill_id, target))


func _begin_target_selection(actor: int, kind: String, on_pick: Callable) -> void:
	var targets := _living("foe" if kind == "one_enemy" else "party")
	if kind == "other_ally":
		targets.erase(actor)
	var first := maxi(targets.find(_target), 0)
	_open_menu(Menu.TARGET)
	for index in targets:
		_add_row(_name(index), "", func(): on_pick.call(index), func():
			if kind == "one_enemy":
				_last_foe = index
			_aim(actor, index)
		)
	_add_row("Cancel", "", func(): _show_command_menu(actor), func(): pass)
	_focus_row(first)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	match _menu:
		Menu.TARGET:
			get_viewport().set_input_as_handled()
			_show_command_menu(_awaiting_actor)
		Menu.END:
			get_viewport().set_input_as_handled()
			list_requested.emit(_encounter_id)


func _show_end_menu(can_repeat: bool) -> void:
	_open_menu(Menu.END)
	if can_repeat:
		_add_row("Fight again", "", func(): again_requested.emit(_encounter_id, ""), func(): pass)
		if _commands:
			_add_row("Watch it again", "", func(): again_requested.emit(_encounter_id, _record()), func(): pass)
	_add_row("Back to the list", "", func(): list_requested.emit(_encounter_id), func(): pass)
	_focus_row(0)


# Empties the command area for `menu`. While events play the log has the area to itself.
func _open_menu(menu: Menu) -> void:
	_menu = menu
	for row in _command_box.get_children():
		_command_box.remove_child(row)
		row.queue_free()
	var choosing := menu == Menu.COMMAND or menu == Menu.TARGET
	_detail.visible = choosing
	_log.visible = not choosing
	# While events play it takes no touch. The slightest drag would stop it from following the last line.
	_log.mouse_filter = MOUSE_FILTER_IGNORE if menu == Menu.NONE else MOUSE_FILTER_STOP
	_log.position.x = 334.0 if menu == Menu.NONE else DETAIL_LEFT
	# Whole lines of 22 pixels, so the oldest visible one is not cut in half.
	_log.size = Vector2(1240.0 - _log.position.x, 198.0 if menu == Menu.NONE else 154.0)
	_hint.visible = menu != Menu.NONE
	_settings_button.visible = _hint.visible
	_hint.text = "Arrows choose, Enter confirms" + ("" if menu == Menu.COMMAND else ", Esc goes back")
	if Palette.by_finger:
		_hint.text = "Tap once to look, twice to use"


func _add_row(label: String, cost: String, on_pressed: Callable, on_focus: Callable) -> Button:
	var row := Button.new()
	row.text = label
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# On the lowest canvas this is 24 CSS pixels in a browser that leaves a phone 340 of them.
	row.custom_minimum_size = Vector2(0, 41)
	var cost_label := Label.new()
	cost_label.text = cost
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cost_label.offset_right = -13
	row.add_child(cost_label)
	row.pressed.connect(sound.play.bind("choose"))
	row.pressed.connect(on_pressed)
	row.mouse_entered.connect(row.grab_focus)
	Palette.look_first(row)
	row.focus_exited.connect(_paint_row.bind(row, cost_label, false))
	row.focus_entered.connect(func():
		_paint_row(row, cost_label, true)
		on_focus.call()
	)
	_paint_row(row, cost_label, false)
	_command_box.add_child(row)
	return row


func _paint_row(row: Button, cost_label: Label, focused: bool) -> void:
	Palette.paint_row(row, focused, Palette.LEAN, 20)
	var color := Palette.PAPER if focused else Palette.INK
	# Any lighter, and high contrast could not bring it to 7:1.
	row.add_theme_color_override("font_disabled_color", Color(color, 0.66))
	Palette.style(cost_label, Palette.NUMBERS, 21, color)


func _focus_row(index: int) -> void:
	_command_box.get_child(index).grab_focus()


func _show_detail(title: String, description: String, facts: String, warning := "") -> void:
	_detail_name.text = title
	_detail_text.text = description
	_detail_facts.text = facts
	_detail_warning.text = warning
	_detail_warning.visible = warning != ""


func _animate(events: Array) -> void:
	for event in events:
		_event_queue.append(event)
	if _animating:
		return
	_animating = true
	while not _event_queue.is_empty():
		var event: Dictionary = _event_queue.pop_front()
		_render_event(event)
		if _event_delay > 0.0:
			await _linger(event)
	_animating = false


# How long an event stays. What nobody may miss gets the screen to itself, see moment.gd.
func _linger(event: Dictionary) -> void:
	var kind := String(event.get("kind", ""))
	# A freeze takes everyone in the same instant, together with the blow that may come with it.
	if kind in FREEZES and _event_queue and _event_queue[0]["kind"] in FREEZES + ["damaged"]:
		return
	if kind == "damaged" and event.get("crit", false):
		await _moment.critical(_fighters[int(event["actor"])], _fighters[int(event["target"])], int(event["amount"]))
	elif kind == "downed":
		await _moment.down(_fighters[int(event["target"])])
	elif kind != "sp_consumed":
		# Not while the settings are open.
		await get_tree().create_timer(_event_delay, false).timeout
	if kind == "action_used" and _stand_shown:
		var actor := int(event["actor"])
		var aimed := _event_queue.filter(func(later): return later.has("target"))
		var target: Dictionary = _fighters[int(aimed[0]["target"])] if aimed else {}
		await _moment.stand(_fighters[actor], String(_stand_of(actor)["name"]), _skill, String(event["name"]), target)


func _render_event(event: Dictionary) -> void:
	var kind: String = String(event.get("kind", ""))
	sound.event_shown(event)
	# A condition ticking or fading is not something the actor aimed at anyone.
	if event.has("target") and not kind in ["status_damaged", "status_healed", "status_expired", "downed"]:
		# Of all those a freeze takes at once, the first stays in colour.
		if kind in FREEZES and _marked:
			_aim(_actor, _target, _tagged + [int(event["target"])])
		else:
			_aim(_actor, int(event["target"]))
		if not kind in ["missed", "status_resisted", "tempo_lock_resisted"]:
			_mark(int(event["target"]))
	match kind:
		"battle_started":
			pass
		"turn_started":
			_fighters[int(event["actor"])]["tempo_lock"] = 0
			_use("", false)
			_aim(int(event["actor"]), -1)
			# The heading says the same, so the last event stays as the caption.
			_heading.text = "%s’s turn" % _name(event.get("actor"))
			_log_line("%s's turn." % _name(event.get("actor")), false)
		"turn_skipped":
			var reason := String(event.get("reason", ""))
			var owed := " No new freeze before a real turn." if _fighters[int(event["actor"])].get("owed_turn", false) else ""
			_log_line("%s's turn is skipped (%s).%s" % [_name(event.get("actor")), STATUS_NAMES.get(reason, reason), owed])
		"action_used":
			_log_line("%s uses %s!" % [_name(event.get("actor")), event.get("name", "?")])
			_use(String(event["skill"]), _stand_of(int(event["actor"])).get("skills", []).has(event["skill"]))
			# A Stand does this in its own scene. Without one the fighter moves, and the skill sounds here.
			if not _stand_shown:
				sound.play(_skill)
				if _skills_by_id.get(_skill, {}).get("target") in ["one_enemy", "all_enemies"]:
					_move(int(event["actor"]), LUNGE)
		"waited":
			_log_line("%s waits." % _name(event.get("actor")))
		"sp_consumed":
			_log_line("  (%d SP spent)" % int(event.get("amount", 0)))
		"missed":
			# Nobody else dodges or resists while frozen, so whoever does can stop time too.
			var told := "%s's attack misses %s, who moves in stopped time." if _is_frozen(int(event["target"])) else "%s's attack misses %s."
			_log_line(told % [_name(event.get("actor")), _name(event.get("target"))])
			_spawn_float(int(event.get("target", -1)), "miss", 40)
		"damaged":
			var element: String = String(event.get("element", "physical"))
			var suffix: String = " (%s)" % element if element != "physical" else ""
			var crit: String = " Critical hit!" if event.get("crit", false) else ""
			_log_line("%s hits %s for %d damage%s.%s" % [
				_name(event.get("actor")), _name(event.get("target")),
				int(event.get("amount", 0)), suffix, crit,
			])
			_spawn_float(int(event.get("target", -1)), "%d%s" % [int(event.get("amount", 0)), "!" if event.get("crit", false) else ""], 76)
			_move(int(event.get("target", -1)), FLINCH)
		"status_damaged":
			_log_line("%s takes %d damage from %s." % [
				_name(event.get("target")), int(event.get("amount", 0)),
				_status_name(String(event.get("status", ""))),
			])
			_spawn_float(int(event.get("target", -1)), "%d %s" % [
				int(event.get("amount", 0)), _status_name(String(event.get("status", ""))),
			], 30)
		"healed":
			# A drain's self-heal and a heal cast on someone else read as different actions.
			var healer: int = int(event.get("actor", -1))
			var healed: int = int(event.get("target", -1))
			if healer == healed:
				_log_line("%s recovers %d HP." % [_name(healed), int(event.get("amount", 0))])
			else:
				_log_line("%s restores %d HP to %s." % [
					_name(healer), int(event.get("amount", 0)), _name(healed),
				])
			_spawn_float(healed, "+%d" % int(event.get("amount", 0)), 76)
		"status_healed":
			# Recovery with no actor, so the condition is named instead.
			_log_line("%s recovers %d HP from %s." % [
				_name(event.get("target")), int(event.get("amount", 0)),
				_status_name(String(event.get("status", ""))),
			])
			_spawn_float(int(event.get("target", -1)), "+%d %s" % [
				int(event.get("amount", 0)), _status_name(String(event.get("status", ""))),
			], 30)
		"status_applied":
			var status: String = String(event.get("status", ""))
			if BINARY_STATUSES.has(status):
				_log_line("%s is hit by %s!" % [_name(event.get("target")), _status_name(status)])
			else:
				_log_line("%s gains %s (%d) for %d turns." % [
					_name(event.get("target")), _status_name(status),
					int(event.get("potency", 0)), int(event.get("duration", 0)),
				])
		"status_resisted":
			var how := "%s moves in stopped time and resists %s." if _is_frozen(int(event["target"])) else "%s resists %s."
			_log_line(how % [_name(event.get("target")), _status_name(String(event.get("status", "")))])
			_spawn_float(int(event.get("target", -1)), "resist", 40)
		"status_expired":
			_log_line("%s's %s fades." % [_name(event.get("target")), _status_name(String(event.get("status", "")))])
		"tempo_locked":
			_log_line("%s is frozen for %d ticks." % [_name(event.get("target")), int(event.get("ticks", 0))])
			# Not left to the next snapshot, so the panel turns together with the log.
			_fighters[int(event["target"])]["tempo_lock"] = event.get("ticks", 0)
		"tempo_lock_resisted":
			_log_line("%s cannot be frozen again before their next turn." % _name(event.get("target")))
			_spawn_float(int(event.get("target", -1)), "no effect", 40)
		"downed":
			_log_line("%s is downed!" % _name(event.get("target")))
		"battle_ended":
			pass
		_:
			push_warning("unhandled event kind '%s': battle_view.gd needs a case for it" % kind)
			_log_line(JSON.stringify(event))


func _use(skill_id: String, by_stand: bool) -> void:
	_skill = skill_id
	_stand_shown = by_stand
	_marked.clear()
	_stage.queue_redraw()


# Calls `step` with 0 to 1 over some seconds and redraws the panels each time. Nobody sees a headless run,
# and some players ask for no motion, so then it is only called with 1.
func _run(seconds: float, step: Callable) -> void:
	if _event_delay <= 0.0 or Moment.is_calm():
		step.call(1.0)
		return
	step.call(0.0)
	create_tween().tween_method(func(at): step.call(at); _stage.queue_redraw(), 0.0, 1.0, seconds)


func _mark(index: int) -> void:
	var skill := _skill
	_run(PATTERN_SECONDS, func(at):
		if _skill == skill:
			_marked[index] = at
	)


func _move(index: int, path: Array) -> void:
	if _event_delay <= 0.0 or Moment.is_calm():
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	var from := 0.0
	for step in path:
		tween.tween_method(func(way): _moved[index] = way; _stage.queue_redraw(), from, step[0], step[1])
		from = step[0]


func _refresh() -> void:
	var before := _fighters
	_fighters = _state().get("combatants", [])
	if not range(_fighters.size()).any(_is_frozen):
		sound.let_time_run()
	for index in before.size():
		var fighter: Dictionary = _fighters[index]
		var was := float(before[index]["hp"])
		if was != float(fighter["hp"]):
			_run(BAR_SECONDS, func(at): fighter["bar"] = lerpf(was, fighter["hp"], ease(at, 0.4)))
	_order = _call_bridge("turn_order", [TURNS_AHEAD]).get("order", []).map(func(index): return int(index))
	_lay_out()


# Colours at most two fighters: who acts and who is aimed at.
# `tagged` lists everyone the action reaches.
func _aim(actor: int, target: int, tagged: Array = [target], immune := []) -> void:
	if target == actor:
		target = -1
	if actor >= 0:
		_lead[_team(actor)] = actor
	# While one action hits several fighters the panels stay where they are.
	if target >= 0 and (_target < 0 or _menu != Menu.NONE) and (actor < 0 or _team(target) != _team(actor)):
		_lead[_team(target)] = target
	_actor = actor
	_target = target
	_tagged = tagged.filter(func(index): return index >= 0)
	_immune = immune
	_lay_out()


# One large panel per side, the rest of the side in a narrow column.
# `left` and `right` are where the edges meet the stage's top.
func _lay_out() -> void:
	_panels.clear()
	for team in _lead:
		var members := _members(team)
		if not members.has(_lead[team]) and not members.is_empty():
			_lead[team] = members[0]
	var party := _members("party").filter(func(index): return index != _lead["party"])
	var foes := _members("foe").filter(func(index): return index != _lead["foe"])
	var party_rest := 0.0 if party.is_empty() else PARTY_REST_WIDTH + GUTTER
	var foe_rest := 0.0 if foes.is_empty() else FOE_REST_WIDTH + GUTTER
	var foe_acts := _actor >= 0 and _team(_actor) == "foe"
	var shared := STAGE_RIGHT - STAGE_LEFT - GUTTER - party_rest - foe_rest
	# The outer edge is upright and the inner one leans, hence half the lean.
	var party_width := shared * (1.0 - ACTING_SHARE if foe_acts else ACTING_SHARE) + _lean(_stage_bottom) / 2.0

	var x := STAGE_LEFT
	_add_column([_lead["party"]], x, x + party_width)
	x += party_width + GUTTER
	_add_column(party, x, x + PARTY_REST_WIDTH)
	x += party_rest
	# The foes keep their places, so aiming at the other one moves nobody.
	if not foes.is_empty() and foes[0] < _lead["foe"]:
		_add_column(foes, x, x + FOE_REST_WIDTH)
		_add_column([_lead["foe"]], x + foe_rest, STAGE_RIGHT)
	else:
		_add_column([_lead["foe"]], x, STAGE_RIGHT - foe_rest)
		_add_column(foes, STAGE_RIGHT - FOE_REST_WIDTH, STAGE_RIGHT)

	for label in _float_layer.get_children():
		_place_float(label)
	_stage.queue_redraw()
	_negative.queue_redraw()


func _add_column(members: Array, left: float, right: float) -> void:
	var height := (_stage_bottom - _stage_top - GUTTER * (members.size() - 1)) / maxi(members.size(), 1)
	for slot in members.size():
		if members[slot] < 0:
			continue
		var top := _stage_top + slot * (height + GUTTER)
		_panels[members[slot]] = {"left": left, "right": right, "top": top, "bottom": top + height}


func _lean(y: float) -> float:
	return (y - _stage_top) * Palette.LEAN


# Where a panel edge is at height y. The stage's own two sides are upright.
func _edge(x: float, y: float) -> float:
	return x if x <= STAGE_LEFT or x >= STAGE_RIGHT else x - _lean(y)


func _shape(left: float, right: float, top: float, bottom: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(_edge(left, top), top), Vector2(_edge(right, top), top),
		Vector2(_edge(right, bottom), bottom), Vector2(_edge(left, bottom), bottom),
	])


func _draw_stage() -> void:
	_stage.draw_rect(Rect2(Vector2.ZERO, _stage.size), Palette.INK)
	var turn_color := Palette.PAPER if _actor < 0 else Palette.accent(String(_fighters[_actor].get("id", "")))
	var up := Transform2D(0.0, Vector2(0, -_missing))
	Palette.fill(_stage, up * PackedVector2Array(TURN_PANEL), turn_color)
	Palette.fill(_stage, up * PackedVector2Array(COMMAND_PANEL), Palette.PAPER)
	_draw_turn_order()
	for index in _panels:
		_draw_fighter(index, _panels[index])


# The one who acts, then who follows. A foe's name is on paper, so its next turn is easy to find.
func _draw_turn_order() -> void:
	var end := STAGE_RIGHT - Palette.TEXT.get_string_size(_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	_text(Palette.TEXT, 17, Vector2(end, 20), _caption, Palette.PAPER)
	var x := 16.0
	if _actor >= 0:
		x += _text(Palette.DISPLAY, 26, Vector2(x, 15), _name(_actor), Palette.accent(String(_fighters[_actor].get("id", "")))) + 20
		x += _text(Palette.TEXT, 18, Vector2(x, 21), "then", Palette.PAPER) + 14
	# While events play, the one who acts can be further along than the last snapshot.
	for index in _order.slice(_order.find(_actor) + 1):
		var width := Palette.STRONG.get_string_size(_name(index), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		if x + width + 30.0 > end:
			break
		if _team(index) == "foe":
			_stage.draw_rect(Rect2(x - 7.0, 20, width + 14.0, 26), Palette.PAPER)
		_text(Palette.STRONG, 18, Vector2(x, 21), _name(index), Palette.INK if _team(index) == "foe" else Palette.PAPER)
		x += width + 22.0


func _ground(index: int) -> Color:
	return Palette.accent(String(_fighters[index].get("id", ""))) if index == _actor or index == _target else Palette.PAPER


# The fallen keep the lock they fell with.
func _is_frozen(index: int) -> bool:
	return int(_fighters[index].get("tempo_lock", 0)) > 0 and int(_fighters[index].get("hp", 0)) > 0


# At a quarter of the HP one more blow can be the last.
func _is_low(index: int) -> bool:
	var hp := int(_fighters[index].get("hp", 0))
	return hp > 0 and hp * 4 <= int(_fighters[index].get("max_hp", 0))


func _draw_negative() -> void:
	for index in _panels:
		if _is_frozen(index):
			var panel: Dictionary = _panels[index]
			_negative.draw_colored_polygon(_shape(panel["left"], panel["right"], panel["top"], panel["bottom"]), _ground(index))


func _draw_fighter(index: int, panel: Dictionary) -> void:
	var fighter: Dictionary = _fighters[index]
	var in_colour := index == _actor or index == _target
	var ground := _ground(index)
	var shape := _shape(panel["left"], panel["right"], panel["top"], panel["bottom"])
	var tall: bool = panel["bottom"] - panel["top"] >= TALL_PANEL
	# The part of a small panel that holds no text.
	var open := shape if tall else _shape(panel["right"] - 90.0, panel["right"], panel["top"], panel["bottom"])
	# Paper stands out from the ink figure, but in negative it would be ink on ink.
	var light := in_colour and not _is_frozen(index)
	Palette.fill(_stage, shape, ground)
	var hit: bool = _marked.has(index) and Marks.draw(_stage, _skill, open, Palette.PAPER if light else Palette.INK, Palette.INK if light else ground, _marked[index])
	if in_colour and not hit:
		_draw_speed_lines(shape, index, 46.0 if tall else 16.0)
	elif not tall and not hit:
		_art.tone(_stage, open, 0.45)
	if tall:
		if int(fighter.get("hp", 0)) > 0:
			_draw_figure(index, panel, shape, in_colour, ground if hit and not light else Color.TRANSPARENT)
		_draw_tall_text(index, panel, ground)
	else:
		_draw_small_text(index, panel, ground)
	if in_colour:
		Palette.outline(_stage, shape, Palette.PAPER, 4.0)
	elif _is_frozen(index):
		# In negative this line is paper, and keeps the panel apart from the gutters.
		Palette.outline(_stage, shape, Palette.INK, 4.0)


func _draw_tall_text(index: int, panel: Dictionary, ground: Color) -> void:
	var fighter: Dictionary = _fighters[index]
	var acting := index == _actor
	var x: float = panel["left"] + (14.0 if panel["left"] <= STAGE_LEFT else 10.0)
	var y: float = panel["top"] + 12.0
	var name_size := 40 if acting else 30
	for word in _name(index).split(" "):
		_text(Palette.DISPLAY, name_size, Vector2(x, y), word, Palette.INK, ground)
		y += Palette.line_height(Palette.DISPLAY, name_size)
	var stand := String(_stand_of(index).get("name", ""))
	if acting and not stand.is_empty():
		_text(Palette.STRONG, 18, Vector2(x, y + 6), stand, Palette.INK, ground)
		y += 28.0
	var role := _role(index)
	if role:
		if _lead[_team(index)] == index:
			var right: float = _edge(panel["right"], panel["top"] + 40.0)
			_draw_tag(Vector2(right - 12.0 - _tag_width(17, role), panel["top"] + 12.0), 17, role)
		else:
			_draw_tag(Vector2(x, y + 6), 17, role)

	var facts := _conditions(fighter, true)
	if _team(index) == "party":
		facts.push_front(_points(fighter, "sp"))
	var box_width := minf(232.0, panel["right"] - panel["left"] - 28.0)
	var lines := _wrap(Palette.NUMBERS, 15, ", ".join(facts), box_width - 32.0)
	var hp_size := 21 if acting else 17
	var height := 32.0 + Palette.line_height(Palette.NUMBERS, hp_size) + lines.size() * 18.0
	var bottom: float = panel["bottom"] - 12.0
	var top := bottom - height
	var box_left: float = panel["left"] + 14.0
	var box := _shape(box_left, box_left + box_width, top, bottom)
	if panel["left"] <= STAGE_LEFT:
		box = PackedVector2Array([
			Vector2(box_left, top), Vector2(box_left + box_width, top),
			Vector2(box_left + box_width - height * Palette.LEAN, bottom), Vector2(box_left, bottom),
		])
	Palette.fill(_stage, box, Palette.INK)
	if _is_low(index):
		_draw_tag(box[0] - Vector2(0, 28), 15, "Low HP")
	x = box[0].x + 14.0 if panel["left"] <= STAGE_LEFT else box[0].x + 10.0
	y = top + 6.0
	_text(Palette.NUMBERS, hp_size, Vector2(x, y), _points(fighter, "hp"), Palette.PAPER)
	y += Palette.line_height(Palette.NUMBERS, hp_size)
	for line in lines:
		_text(Palette.NUMBERS, 15, Vector2(x, y), line, Palette.PAPER)
		y += 18.0
	_draw_hp_bar(Vector2(box[3].x + 14.0, bottom - 22.0), box_width - 40.0, fighter, Palette.PAPER, Palette.INK)


func _draw_small_text(index: int, panel: Dictionary, ground: Color) -> void:
	var fighter: Dictionary = _fighters[index]
	var top: float = panel["top"]
	var x := _edge(panel["left"], top) + 8.0
	var height: float = panel["bottom"] - top
	var short := height < SHORT_PANEL
	# The name, two lines of points, the conditions and the bar, closer together in a lower panel.
	var lines: Array = [0.0, 20.0, 20.0, 38.0, 57.0] if short else [6.0, 30.0, 51.0, 73.0, 98.0].map(func(y): return y * minf(height / 118.0, 1.0))
	var points := _points(fighter, "hp")
	if short:
		points = "%d HP" % int(fighter["hp"]) + (", %d SP" % int(fighter["sp"]) if _team(index) == "party" else "")
	_text(Palette.DISPLAY, 20, Vector2(x, top + lines[0]), _name(index), Palette.INK, ground)
	_text(Palette.NUMBERS, 17, Vector2(x, top + lines[1]), points, Palette.INK, ground)
	if _team(index) == "party" and not short:
		_text(Palette.NUMBERS, 17, Vector2(x, top + lines[2]), _points(fighter, "sp"), Palette.INK, ground)
	_text(Palette.NUMBERS, 15, Vector2(x, top + lines[3]), _fit(_conditions(fighter, false), 168.0), Palette.INK, ground)
	_draw_hp_bar(Vector2(_edge(panel["left"], top + lines[4]) + 8.0, top + lines[4]), 125.0, fighter, Palette.INK, Palette.PAPER)
	var role := _role(index)
	var first := 6.0 if short else 32.0
	if role:
		_draw_tag(Vector2(_edge(panel["right"], top + first + 22.0) - 8.0 - _tag_width(15, role), top + first), 15, role)
	if _is_low(index):
		var under: float = top + first + (26.0 if role else 0.0)
		_draw_tag(Vector2(_edge(panel["right"], under + 22.0) - 8.0 - _tag_width(15, "Low HP"), under), 15, "Low HP")


func _points(fighter: Dictionary, stat: String) -> String:
	return "%d / %d %s" % [int(fighter.get(stat, 0)), int(fighter.get("max_" + stat, 0)), stat.to_upper()]


func _conditions(fighter: Dictionary, with_units: bool) -> Array:
	if int(fighter.get("hp", 0)) <= 0:
		return ["down"]
	var found: Array = []
	for status in fighter.get("statuses", []):
		var turns := int(status.get("remaining", 0))
		var unit := "" if not with_units else (" turn" if turns == 1 else " turns")
		found.append("%s %d%s" % [_status_name(String(status.get("kind", ""))), turns, unit])
	var lock := int(fighter.get("tempo_lock", 0))
	if lock > 0:
		found.append("frozen %d%s" % [lock, "" if not with_units else (" tick" if lock == 1 else " ticks")])
	return found


# As many conditions as a small panel holds, and how many more there are.
func _fit(conditions: Array, width: float) -> String:
	for count in range(conditions.size(), 0, -1):
		var text := ", ".join(conditions.slice(0, count))
		if count < conditions.size():
			text += ", +%d" % (conditions.size() - count)
		if Palette.NUMBERS.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x <= width:
			return text
	return ""


func _wrap(font: Font, font_size: int, text: String, width: float) -> Array:
	var lines: Array = []
	for word in text.split(" ", false):
		var longer: String = word if lines.is_empty() else lines[-1] + " " + word
		if lines.is_empty() or font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
			lines.append(word)
		else:
			lines[-1] = longer
	return lines


# Draws one line with its top left corner at `at` and returns its width.
# A `ground` colour keeps it readable over figures and lines.
func _text(font: Font, font_size: int, at: Vector2, text: String, color: Color, ground := Color.TRANSPARENT) -> float:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var height := Palette.line_height(font, font_size)
	if ground.a > 0.0 and width > 0.0:
		# Starts 3 pixels down, clear of the tails of the line above.
		_stage.draw_rect(Rect2(at + Vector2(-2, 3), Vector2(width + 4, height - 3)), ground)
	var baseline := (height - font.get_height(font_size)) / 2.0 + font.get_ascent(font_size)
	_stage.draw_string(font, at + Vector2(0, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	return width


# What the command in focus, or the action on screen, is to this fighter.
func _role(index: int) -> String:
	return "Target" if _tagged.has(index) else ("Must act first" if _immune.has(index) else "")


func _tag_width(font_size: int, word: String) -> float:
	return Palette.NUMBERS.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 20.0


func _draw_tag(at: Vector2, font_size: int, word: String) -> void:
	_stage.draw_rect(Rect2(at, Vector2(_tag_width(font_size, word), Palette.line_height(Palette.NUMBERS, font_size) + 6)), Palette.INK)
	_text(Palette.NUMBERS, font_size, at + Vector2(10, 3), word, Palette.PAPER)


func _draw_hp_bar(at: Vector2, width: float, fighter: Dictionary, full: Color, empty: Color) -> void:
	const HEIGHT := 12.0
	const TILT := 10.0
	var bar := func(length: float) -> PackedVector2Array:
		return PackedVector2Array([
			at + Vector2(TILT, 0), at + Vector2(TILT + length, 0), at + Vector2(length, HEIGHT), at + Vector2(0, HEIGHT),
		])
	# The number changes at once, and the bar slides after it.
	var share := clampf(float(fighter.get("bar", fighter.get("hp", 0))) / maxf(float(fighter.get("max_hp", 1)), 1.0), 0.0, 1.0)
	Palette.fill(_stage, bar.call(width - TILT), empty)
	if share > 0.0:
		Palette.fill(_stage, bar.call((width - TILT) * share), full)
	Palette.outline(_stage, bar.call(width - TILT), full, 2.0)


func _draw_figure(index: int, panel: Dictionary, shape: PackedVector2Array, in_colour: bool, edge: Color) -> void:
	var name_height := _name(index).split(" ").size() * Palette.line_height(Palette.DISPLAY, 40 if index == _actor else 30)
	var room: float = panel["bottom"] - panel["top"]
	var height := minf(room * (0.8 if in_colour else 0.74), room - name_height - 16.0)
	var middle: float = (panel["top"] + panel["bottom"]) / 2.0
	var feet := Vector2(lerpf(_edge(panel["left"], middle), _edge(panel["right"], middle), 0.6), panel["bottom"])
	feet.x += float(_moved.get(index, 0.0)) * (1.0 if _team(index) == "party" else -1.0)
	if index == _actor and _stand_shown:
		_art.stand(_stage, shape, String(_fighters[index]["stand"]), feet + Vector2(-60, 60), room * 1.12, false)
	_art.fighter(_stage, shape, String(_fighters[index].get("id", "")), feet, height, in_colour, edge)


func _draw_speed_lines(shape: PackedVector2Array, index: int, longest: float) -> void:
	var centre := (shape[0] + shape[2]) / 2.0
	# Fixed per fighter, so a redraw does not make the lines flicker.
	var random := RandomNumberGenerator.new()
	random.seed = index
	for side in shape.size():
		var from := shape[side]
		var to := shape[(side + 1) % shape.size()]
		var along := (to - from).normalized() * 2.5
		for step in int(from.distance_to(to) / 24.0):
			var base := from.lerp(to, (step + random.randf()) * 24.0 / from.distance_to(to))
			var tip := base + (centre - base).normalized() * random.randf_range(longest * 0.25, longest)
			_stage.draw_colored_polygon(PackedVector2Array([base - along, base + along, tip]), Palette.INK)


func _spawn_float(target: int, text: String, font_size: int) -> void:
	# The caller builds the text from one event's own fields; this only places it.
	if not _panels.has(target):
		return
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_outline_color", Palette.INK)
	label.add_theme_constant_override("outline_size", 16 if font_size > 40 else 10)
	label.rotation = FLOAT_TILT
	# Numbers that land on one panel in quick succession stack upward.
	var stack: int = _float_stack.get(target, 0)
	_float_stack[target] = stack + 1
	label.set_meta("target", target)
	label.set_meta("stack", stack)
	label.set_meta("font_size", font_size)
	_float_layer.add_child(label)
	_place_float(label)

	var tween := label.create_tween()
	if not Moment.is_calm():
		label.scale = Vector2(1.5, 1.5)
		tween.tween_property(label, "scale", Vector2.ONE, LANDING_SECONDS)
	tween.tween_interval(FLOAT_SECONDS)
	tween.tween_callback(_on_float_done.bind(target, label))


# Apart from _spawn_float, because a number follows its fighter when the panels move.
func _place_float(label: Label) -> void:
	var panel: Dictionary = _panels.get(label.get_meta("target"), {})
	if panel.is_empty():
		return
	var tall: bool = panel["bottom"] - panel["top"] >= TALL_PANEL
	var font_size: int = label.get_meta("font_size")
	Palette.style(label, Palette.DISPLAY, font_size if tall else mini(font_size, SMALL_FLOAT_SIZE), Palette.PAPER)
	label.reset_size()
	label.pivot_offset = label.size / 2.0
	var y: float = lerpf(panel["top"], panel["bottom"], 0.62)
	# Beside the text of a small panel, over the chest of a figure.
	var x := lerpf(_edge(panel["left"], y), _edge(panel["right"], y), 0.62 if tall else 0.74)
	label.position = Vector2(x, y - label.size.y * 0.55 * (int(label.get_meta("stack")) % 3)) - label.size / 2.0


func _on_float_done(target: int, label: Label) -> void:
	label.queue_free()
	_float_stack[target] = max(int(_float_stack.get(target, 1)) - 1, 0)


func _show_result(outcome: String) -> void:
	var text: String
	match outcome:
		"party_wins":
			text = "Victory!"
		"party_wipes":
			text = "Defeat."
		"stalemate":
			text = "Stalemate."
		_:
			text = "Battle ended (%s)." % outcome

	_use("", false)
	_aim(-1, -1)
	sound.play_theme(_encounter_id, Sound.QUIET)
	_heading.text = text
	_log_line(text, false)
	if _event_delay > 0.0:
		var winners: Array = {"party_wins": _members("party"), "party_wipes": _members("foe")}.get(outcome, [])
		await _moment.result(text, winners.map(func(index): return _fighters[index]))
	if outcome == "party_wipes":
		_last_event.text = _tip
	_show_end_menu(true)


func _build_ui() -> void:
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stage.draw.connect(_draw_stage)
	add_child(_stage)
	_negative = Art.negative_layer()
	_negative.draw.connect(_draw_negative)
	add_child(_negative)

	var turn_box := _place_box(Rect2(32, 488, 216, 204), 10)
	_heading = _make_label(turn_box, Palette.DISPLAY, 26)
	_last_event = _make_label(turn_box, Palette.STRONG, 18)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(308, 486)
	scroll.size = Vector2(404, 206)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_style_scroll_bar(scroll.get_v_scroll_bar())
	add_child(scroll)
	Palette.tie_to_bottom(scroll)
	# The focused row leans past its own rectangle, and the scroll area clips.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	scroll.add_child(margin)
	_command_box = VBoxContainer.new()
	_command_box.add_theme_constant_override("separation", 0)
	margin.add_child(_command_box)

	_detail = _place_box(Rect2(DETAIL_LEFT, 488, 480, 168), 10)
	_detail_name = _make_label(_detail, Palette.DISPLAY, 26)
	_detail_text = _make_label(_detail, Palette.TEXT, 21)
	_detail_facts = _make_label(_detail, Palette.NUMBERS, 17)
	_detail_warning = _make_label(_detail, Palette.NUMBERS, 17, Palette.PAPER)
	var ground := StyleBoxFlat.new()
	ground.bg_color = Palette.INK
	ground.set_content_margin_all(3)
	ground.content_margin_left = 10
	ground.content_margin_right = 10
	_detail_warning.add_theme_stylebox_override("normal", ground)

	_log = RichTextLabel.new()
	_log.position.y = 488
	_log.scroll_following = true
	_log.add_theme_font_override("normal_font", Palette.STRONG)
	_log.add_theme_font_size_override("normal_font_size", 18)
	_log.add_theme_color_override("default_color", Palette.INK)
	_style_scroll_bar(_log.get_v_scroll_bar())
	add_child(_log)
	Palette.tie_to_bottom(_log)

	_hint = Label.new()
	_hint.position = Vector2(DETAIL_LEFT, 664)
	Palette.style(_hint, Palette.TEXT, 17)
	add_child(_hint)
	Palette.tie_to_bottom(_hint)
	_settings_button = settings.make_button(660.0)
	add_child(_settings_button)
	Palette.tie_to_bottom(_settings_button)

	# Late, so numbers draw above everything. It ignores the mouse, so it never takes a click.
	_float_layer = Control.new()
	_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_float_layer)
	_moment.art = _art
	_moment.sound = sound
	add_child(_moment)
	_open_menu(Menu.NONE)
	resized.connect(_lay_out)


func _style_scroll_bar(bar: ScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Palette.INK
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, grabber)


func _place_box(rect: Rect2, separation: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = rect.position
	box.size = rect.size
	box.add_theme_constant_override("separation", separation)
	add_child(box)
	Palette.tie_to_bottom(box)
	return box


func _make_label(parent: Control, font: Font, font_size: int, color := Palette.INK) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Palette.style(label, font, font_size, color)
	parent.add_child(label)
	return label


func _log_line(text: String, is_caption := true) -> void:
	_log.add_text(text + "\n")
	if is_caption:
		_last_event.text = text


func _status_name(kind: String) -> String:
	return STATUS_NAMES.get(kind, kind.capitalize().to_lower())


func _name(actor_value) -> String:
	var index: int = int(actor_value)
	if index < 0 or index >= _fighters.size():
		return "?"
	return String(_fighters[index].get("name", "?"))


func _stand_of(index: int) -> Dictionary:
	return _stands.get(_fighters[index].get("stand"), {})


func _team(index: int) -> String:
	return String(_fighters[index].get("team", ""))


func _members(team: String) -> Array:
	return range(_fighters.size()).filter(func(index): return _team(index) == team)


func _living(team: String) -> Array:
	return _members(team).filter(func(index): return int(_fighters[index].get("hp", 0)) > 0)


func _team_names(team: String) -> String:
	return ", ".join(_members(team).map(_name))


func _load_json(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("failed to open %s" % path)
		return null
	return JSON.parse_string(file.get_as_text())


func _call_bridge(method: String, args: Array) -> Dictionary:
	var raw: String = _session.callv(method, args)
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		if parsed.get("events"):
			_digest = (_digest + raw).sha256_text()
		return parsed
	return {"ok": false, "error": "bridge returned an unparsable payload: %s" % raw}


func _state() -> Dictionary:
	var parsed: Variant = JSON.parse_string(_session.state_json())
	return parsed if parsed is Dictionary else {}


func _is_party_member(actor: int) -> bool:
	return actor >= 0 and actor < _fighters.size() and _team(actor) == "party"
