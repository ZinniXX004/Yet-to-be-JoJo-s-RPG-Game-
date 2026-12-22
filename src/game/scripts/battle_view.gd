extends Control
## Presentation-only battle driver.
##
## Hard rules:
##  1. Never compute an outcome; only read events and animate them.
##  2. Never duplicate a core formula. Numbers must come from an event or
##     the state snapshot (e.g. the turn order sorts by the already-computed
##     `tempo` field the same way Battle::ready_actor does; it does not
##     recompute effective speed, which lives behind Combatant::spd).
##  3. Never assume an action succeeded; check `ok` and surface `error`.
##
## The UI below is built procedurally instead of being authored in
## battle_view.tscn, which only owns the root Control and this script. The
## fighters' panels are drawn (see _draw_stage), the menus are real buttons.
## The look follows docs/DESIGN.md; coordinates are for the project's fixed
## 1280 x 720 canvas.
##
## Data note: content lives in the repo-level /data directory and is copied
## into res://data by tools/sync_data.*; do not fork the JSON by hand.
##
## Number note: GDScript's JSON has no integer type, so parsed numbers arrive
## as floats; the Rust bridge normalizes them back to integers at the
## boundary. Do not re-round them here.
##
## Event note: every case below reads fields by *name*, never by position, so
## a new field on an existing event cannot break this script. A new event
## *kind* can: unrecognised kinds fall to the catch-all, dump raw JSON into
## the log and push a warning. When rpg-core gains a variant, it needs a case
## here; the headless smoke test fails on that warning until it has one.
##
## title.gd starts this scene and sets `chosen_encounter`. When that is empty
## the command line decides, everything after `--` on the Godot command line:
##   --encounter=<id>  an encounter from data/matchups.json (default
##                     matchup.dio_boss), so the screen plays the same fights
##                     the balance harness measures instead of a roster
##                     hard-coded here, which had drifted from every one of them
##   --seed=<n>        replay one battle exactly; default is the clock
##   --autoplay        the AI plays the party too
##   --quit-on-end     exit when the battle ends: 0 for any outcome, 1 if the
##                     battle could not be set up or advanced
## tools/godot_smoke.py combines all four to play every encounter in CI.
##
## What the screen shows, and where each number comes from (#18):
##   - Numbers landing on a fighter's panel: one per damaged, healed,
##     status_damaged, status_healed, missed and status_resisted event, with
##     the event's own amount. Nothing is summed, rounded or predicted here, so
##     every number on screen is a number in the log.
##   - Conditions on each panel: the state snapshot's `statuses`, with
##     `remaining` (turns of that combatant's own left), plus "frozen" while
##     `tempo_lock` is above zero.
##   - The turn order: who acts, then everyone else by `tempo`, in the order
##     Battle::ready_actor breaks ties (higher tempo first, then the lower
##     index). It is the order now, not a forecast: a slow fighter ahead can
##     still be overtaken. Downed combatants stay in it, marked down.

signal again_requested(encounter_id: String)
signal list_requested(encounter_id: String)

const Palette := preload("res://scripts/palette.gd")

enum Menu { NONE, COMMAND, TARGET, END }

const DATA_DIR := "res://data"
const DEFAULT_ENCOUNTER := "matchup.dio_boss"
# Seeds reach Rust through GDScript's JSON, whose numbers are doubles; above
# 2^53 a seed would change on the way and the battle would not replay.
const MAX_SEED := 9007199254740992

# Command::Attack and Command::Guard always resolve to these ids in
# rpg-core regardless of a combatant's skill list (see resolve.rs). Every
# combatant's skills also include both; this only decides which button
# they appear under.
const BASIC_ATTACK_ID := "skill.strike"
const GUARD_ID := "skill.guard_stance"

# Statuses whose potency is meaningless (stun is on/off; data/skills.json
# always sets its potency to 0).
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
	"all_allies": "All allies",
}

const EVENT_DELAY_SECONDS := 0.45
const FLOAT_SECONDS := 1.1
const LANDING_SECONDS := 0.12
const SMALL_FLOAT_SIZE := 32
const FLOAT_TILT := deg_to_rad(-7.0)

const STAGE_LEFT := 16.0
const STAGE_RIGHT := 1264.0
const STAGE_TOP := 74.0
const STAGE_BOTTOM := 452.0
const GUTTER := 12.0
const PARTY_REST_WIDTH := 196.0
const FOE_REST_WIDTH := 234.0
# Of the width the two large panels share, so the acting one is always larger.
const ACTING_SHARE := 0.515
# Panels shorter than this have no room for a figure.
const TALL_PANEL := 200.0

const MENU_TOP := 470.0
const MENU_BOTTOM := 704.0
const TURN_PANEL := [Vector2(16, MENU_TOP), Vector2(300, MENU_TOP), Vector2(265, MENU_BOTTOM), Vector2(16, MENU_BOTTOM)]
const COMMAND_PANEL := [Vector2(306, MENU_TOP), Vector2(1264, MENU_TOP), Vector2(1264, MENU_BOTTOM), Vector2(271, MENU_BOTTOM)]
const DETAIL_LEFT := 752.0

const FIGURE_DIR := "res://art/figures"
# The plain stand-in: a bust one unit tall, centred on x = 0.
const STAND_IN := [
	Vector2(-0.07, 0), Vector2(0.07, 0), Vector2(0.125, 0.07), Vector2(0.12, 0.2), Vector2(0.06, 0.28),
	Vector2(0.065, 0.34), Vector2(0.3, 0.42), Vector2(0.38, 0.55), Vector2(0.42, 1),
	Vector2(-0.42, 1), Vector2(-0.38, 0.55), Vector2(-0.3, 0.42), Vector2(-0.065, 0.34),
	Vector2(-0.06, 0.28), Vector2(-0.12, 0.2), Vector2(-0.125, 0.07),
]
const TONE_SPACING := 9.0

var chosen_encounter: String = ""

var _menu: Menu = Menu.NONE
var _session: RefCounted = null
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
var _stand_names: Dictionary = {}
var _caption: String = ""

# Who is in colour, and the large panel of each side.
var _actor: int = -1
var _target: int = -1
var _tagged: Array = []
var _lead: Dictionary = {"party": -1, "foe": -1}
var _last_foe: int = -1
var _panels: Dictionary = {}

var _float_stack: Dictionary = {}
var _figures: Dictionary = {}
var _tone: ImageTexture

var _stage: Control
var _float_layer: Control
var _heading: Label
var _last_event: Label
var _log: RichTextLabel
var _command_box: VBoxContainer
var _detail: VBoxContainer
var _detail_name: Label
var _detail_text: Label
var _detail_facts: Label
var _hint: Label


func _ready() -> void:
	_build_ui()
	# Nobody watches a headless run, so a pause per event would only slow CI.
	if DisplayServer.get_name() == "headless":
		_event_delay = 0.0
	if not chosen_encounter.is_empty():
		_encounter_id = chosen_encounter
	elif not _parse_args():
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
			_stand_names[stand["id"]] = String(stand.get("name", ""))

	var encounter: Dictionary = _find_encounter(matchups, _encounter_id)
	if encounter.is_empty():
		return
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

	_refresh()
	var encounter_name := String(encounter.get("name", _encounter_id))
	# "Full party vs Diavolo" leaves "Diavolo": the party is on screen already.
	var against := encounter_name.get_slice(" vs ", encounter_name.get_slice_count(" vs ") - 1)
	_caption = "%s, seed %d" % [against.left(1).to_upper() + against.substr(1), _seed]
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
		elif arg == "--autoplay":
			_autoplay = true
		elif arg == "--quit-on-end":
			_quit_on_end = true
		else:
			push_warning("ignoring unknown argument '%s'" % arg)

	# Validated after the loop, so --quit-on-end is known however the
	# arguments were ordered and a bad seed exits instead of hanging.
	if not seed_text.is_empty():
		if not seed_text.is_valid_int() or seed_text.to_int() < 0 or seed_text.to_int() >= MAX_SEED:
			_fail("--seed must be a whole number from 0 to 2^53 - 1, got '%s'" % seed_text)
			return false
		_seed = seed_text.to_int()
	return true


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
	# One machine-readable line per battle. tools/godot_smoke.py requires it,
	# so a battle that silently never ended cannot pass for one that did.
	print("[battle] finished encounter=%s seed=%d outcome=%s" % [_encounter_id, _seed, outcome])
	if _quit_on_end:
		get_tree().quit(0)


func _advance() -> void:
	while not _finished:
		var result: Dictionary = _call_bridge("advance", [])
		if not result.get("ok", false):
			_fail("advance failed: %s" % result.get("error", "unknown"))
			return

		await _animate(result.get("events", []))
		_refresh()

		var phase: Dictionary = result.get("phase", {})
		if phase.get("phase", "") == "finished":
			_finished = true
			_show_result(String(phase.get("outcome", "unknown")))
			_finish(String(phase.get("outcome", "unknown")))
			return

		var actor: int = int(phase.get("actor", -1))
		if _is_party_member(actor) and not _autoplay:
			_awaiting_actor = actor
			_show_command_menu(actor)
			return

		var ai_result: Dictionary = _call_bridge("step_with_ai", [])
		if not ai_result.get("ok", false):
			_fail("step_with_ai failed: %s" % ai_result.get("error", "unknown"))
			return
		await _animate(ai_result.get("events", []))
		_refresh()


func submit_attack(target: int) -> void:
	_submit({"kind": "attack", "target": target})


func submit_skill(skill_id: String, target: int) -> void:
	_submit({"kind": "skill", "skill": skill_id, "target": target})


func submit_guard() -> void:
	_submit({"kind": "guard"})


func _submit(command: Dictionary) -> void:
	if _awaiting_actor < 0:
		return
	var actor := _awaiting_actor
	_open_menu(Menu.NONE)

	var result: Dictionary = _call_bridge("submit", [JSON.stringify(command)])
	if not result.get("ok", false):
		_log_line("Rejected: %s" % result.get("error", "unknown"))
		_show_command_menu(actor)
		return

	await _animate(result.get("events", []))
	_refresh()
	_awaiting_actor = -1
	await _advance()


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
		_aim(actor, -1)
	)
	_focus_row(0)


func _add_skill_row(actor: int, skill_id: String, label: String, on_pressed: Callable) -> void:
	var def: Dictionary = _skills_by_id.get(skill_id, {})
	var title := String(def.get("name", skill_id)) if label.is_empty() else label
	var cost := int(def.get("sp_cost", 0))
	var sp := int(_fighters[actor].get("sp", 0))
	var kind := String(def.get("target", "one_enemy"))
	var facts: String = TARGET_NAMES.get(kind, kind)
	if cost <= 0:
		facts += ", free"
	elif sp >= cost:
		facts += ", %d SP, leaves %d" % [cost, sp - cost]
	else:
		facts += ", %d SP, needs %d more" % [cost, cost - sp]
	# A skill that costs too much still takes focus, so its text can be read.
	var row := _add_row(title, "%d SP" % cost if cost > 0 else "free", on_pressed, func():
		_show_detail(title, String(def.get("description", "")), facts)
		_aim_command(actor, kind)
	)
	row.disabled = sp < cost


# Colours the fighter a command would be aimed at first, before one is chosen.
func _aim_command(actor: int, kind: String) -> void:
	match kind:
		"one_enemy", "all_enemies":
			var foes := _living("foe")
			var first: int = _last_foe if foes.has(_last_foe) else (foes[0] if not foes.is_empty() else -1)
			_aim(actor, first, foes if kind == "all_enemies" else [first])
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
		"one_ally":
			_begin_target_selection(actor, "one_ally", func(target: int): submit_skill(skill_id, target))
		_:
			_begin_target_selection(actor, "one_enemy", func(target: int): submit_skill(skill_id, target))


func _begin_target_selection(actor: int, kind: String, on_pick: Callable) -> void:
	var targets := _living("party" if kind == "one_ally" else "foe")
	var first := maxi(targets.find(_target), 0)
	_open_menu(Menu.TARGET)
	for index in targets:
		_add_row(_name(index), "", func(): on_pick.call(index), func():
			if kind != "one_ally":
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
		_add_row("Fight again", "", func(): again_requested.emit(_encounter_id), func(): pass)
	_add_row("Back to the list", "", func(): list_requested.emit(_encounter_id), func(): pass)
	_focus_row(0)


# Empties the command area for `menu`. The log has the area to itself while
# events play, and shares it with the two buttons at the end.
func _open_menu(menu: Menu) -> void:
	_menu = menu
	for row in _command_box.get_children():
		_command_box.remove_child(row)
		row.queue_free()
	var choosing := menu == Menu.COMMAND or menu == Menu.TARGET
	_detail.visible = choosing
	_log.visible = not choosing
	_log.position.x = 334.0 if menu == Menu.NONE else DETAIL_LEFT
	# Whole lines of 22 pixels, so the oldest visible one is not cut in half.
	_log.size = Vector2(1240.0 - _log.position.x, 198.0 if menu == Menu.NONE else 154.0)
	_hint.visible = menu != Menu.NONE
	_hint.text = "Up and Down choose, Enter confirms" + ("" if menu == Menu.COMMAND else ", Esc goes back")


func _add_row(label: String, cost: String, on_pressed: Callable, on_focus: Callable) -> Button:
	var row := Button.new()
	row.text = label
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.custom_minimum_size = Vector2(0, 40)
	row.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var cost_label := Label.new()
	cost_label.text = cost
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cost_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cost_label.offset_right = -13
	row.add_child(cost_label)
	row.pressed.connect(on_pressed)
	row.mouse_entered.connect(row.grab_focus)
	row.focus_exited.connect(_paint_row.bind(row, cost_label, false))
	row.focus_entered.connect(func():
		_paint_row(row, cost_label, true)
		on_focus.call()
	)
	_paint_row(row, cost_label, false)
	_command_box.add_child(row)
	return row


func _paint_row(row: Button, cost_label: Label, focused: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.INK if focused else Palette.PAPER
	box.skew = Vector2(Palette.LEAN, 0)
	box.content_margin_left = 20
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		row.add_theme_stylebox_override(state, box)
	var color := Palette.PAPER if focused else Palette.INK
	Palette.style(row, Palette.NUMBERS if focused else Palette.STRONG, 21, color)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		row.add_theme_color_override(state, color)
	row.add_theme_color_override("font_disabled_color", Color(color, 0.6))
	Palette.style(cost_label, Palette.NUMBERS, 21, color)


func _focus_row(index: int) -> void:
	_command_box.get_child(index).grab_focus()


func _show_detail(title: String, description: String, facts: String) -> void:
	_detail_name.text = title
	_detail_text.text = description
	_detail_facts.text = facts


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
			await get_tree().create_timer(_event_delay).timeout
	_animating = false


func _render_event(event: Dictionary) -> void:
	var kind: String = String(event.get("kind", ""))
	# A condition ticking or fading is not something the actor aimed at anyone.
	if event.has("target") and not kind in ["status_damaged", "status_healed", "status_expired", "downed"]:
		_aim(_actor, int(event["target"]))
	match kind:
		"battle_started":
			pass
		"turn_started":
			_aim(int(event.get("actor", -1)), -1)
			# The heading says the same, so the last event stays as the caption.
			_heading.text = "%s’s turn" % _name(event.get("actor"))
			_log_line("%s's turn." % _name(event.get("actor")), false)
		"turn_skipped":
			var reason := String(event.get("reason", ""))
			_log_line("%s's turn is skipped (%s)." % [_name(event.get("actor")), STATUS_NAMES.get(reason, reason)])
		"action_used":
			_log_line("%s uses %s!" % [_name(event.get("actor")), event.get("name", "?")])
		"waited":
			_log_line("%s waits." % _name(event.get("actor")))
		"sp_consumed":
			_log_line("  (%d SP spent)" % int(event.get("amount", 0)))
		"missed":
			_log_line("%s's attack misses %s." % [_name(event.get("actor")), _name(event.get("target"))])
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
		"status_damaged":
			_log_line("%s takes %d damage from %s." % [
				_name(event.get("target")), int(event.get("amount", 0)),
				_status_name(String(event.get("status", ""))),
			])
			_spawn_float(int(event.get("target", -1)), "%d %s" % [
				int(event.get("amount", 0)), _status_name(String(event.get("status", ""))),
			], 30)
		"healed":
			# The event now names a healer, so a drain's self-heal and a heal
			# cast on someone else can finally read as the different actions
			# they are. Before this they were the same sentence.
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
			# The mirror of status_damaged: recovery with no actor, so the
			# condition is named instead of anyone acting.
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
			_log_line("%s resists %s." % [_name(event.get("target")), _status_name(String(event.get("status", "")))])
			_spawn_float(int(event.get("target", -1)), "resist", 40)
		"status_expired":
			_log_line("%s's %s fades." % [_name(event.get("target")), _status_name(String(event.get("status", "")))])
		"tempo_locked":
			_log_line("%s's tempo is frozen for %d ticks." % [_name(event.get("target")), int(event.get("ticks", 0))])
		"downed":
			_log_line("%s is downed!" % _name(event.get("target")))
		"battle_ended":
			pass
		_:
			push_warning("unhandled event kind '%s': battle_view.gd needs a case for it" % kind)
			_log_line(JSON.stringify(event))


func _refresh() -> void:
	_fighters = _state().get("combatants", [])
	_lay_out()


# Puts at most two fighters in colour: who acts and who is aimed at. `tagged`
# lists everyone the action reaches when that is more than the one in colour.
func _aim(actor: int, target: int, tagged: Array = [target]) -> void:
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
	_lay_out()


# Gives every fighter a panel: one large panel per side, the rest of the side in
# a narrow column. `left` and `right` are where the edges meet the stage's top.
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
	var party_width := shared * (1.0 - ACTING_SHARE if foe_acts else ACTING_SHARE) + _lean(STAGE_BOTTOM) / 2.0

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


func _add_column(members: Array, left: float, right: float) -> void:
	var height := (STAGE_BOTTOM - STAGE_TOP - GUTTER * (members.size() - 1)) / maxi(members.size(), 1)
	for slot in members.size():
		if members[slot] < 0:
			continue
		var top := STAGE_TOP + slot * (height + GUTTER)
		_panels[members[slot]] = {"left": left, "right": right, "top": top, "bottom": top + height}


func _lean(y: float) -> float:
	return (y - STAGE_TOP) * Palette.LEAN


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
	Palette.fill(_stage, PackedVector2Array(TURN_PANEL), turn_color)
	Palette.fill(_stage, PackedVector2Array(COMMAND_PANEL), Palette.PAPER)
	_draw_turn_order()
	for index in _panels:
		_draw_fighter(index, _panels[index])


func _draw_turn_order() -> void:
	var by_tempo := func(a, b):
		var tempo_a := int(_fighters[a].get("tempo", 0))
		var tempo_b := int(_fighters[b].get("tempo", 0))
		return a < b if tempo_a == tempo_b else tempo_a > tempo_b
	var everyone := _living("party") + _living("foe")
	everyone.sort_custom(by_tempo)
	if everyone.has(_actor):
		everyone.erase(_actor)
		everyone.push_front(_actor)
	var x := 16.0
	for slot in everyone.size():
		var index: int = everyone[slot]
		if index == _actor:
			x += _text(Palette.DISPLAY, 26, Vector2(x, 15), _name(index), Palette.accent(String(_fighters[index].get("id", "")))) + 26
		else:
			var lead_in := "then " if slot == 1 and everyone[0] == _actor else ""
			x += _text(Palette.STRONG, 18, Vector2(x, 21), lead_in + _name(index), Palette.PAPER) + 26
	for index in _fighters.size():
		if not everyone.has(index):
			x += _text(Palette.TEXT, 18, Vector2(x, 21), "%s, down" % _name(index), Palette.PAPER) + 26
	var width := Palette.TEXT.get_string_size(_caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	_text(Palette.TEXT, 17, Vector2(STAGE_RIGHT - width, 20), _caption, Palette.PAPER)


func _draw_fighter(index: int, panel: Dictionary) -> void:
	var fighter: Dictionary = _fighters[index]
	var in_colour := index == _actor or index == _target
	var ground := Palette.accent(String(fighter.get("id", ""))) if in_colour else Palette.PAPER
	var shape := _shape(panel["left"], panel["right"], panel["top"], panel["bottom"])
	var tall: bool = panel["bottom"] - panel["top"] >= TALL_PANEL
	Palette.fill(_stage, shape, ground)
	if in_colour:
		_draw_speed_lines(shape, index, 46.0 if tall else 16.0)
	elif not tall:
		_draw_tone(_shape(panel["right"] - 90.0, panel["right"], panel["top"], panel["bottom"]), 0.45)
	if tall:
		if int(fighter.get("hp", 0)) > 0:
			_draw_figure(index, panel, shape, in_colour)
		_draw_tall_text(index, panel, ground)
	else:
		_draw_small_text(index, panel, ground)
	if in_colour:
		Palette.outline(_stage, shape, Palette.PAPER, 4.0)


func _draw_tall_text(index: int, panel: Dictionary, ground: Color) -> void:
	var fighter: Dictionary = _fighters[index]
	var acting := index == _actor
	var x: float = panel["left"] + (14.0 if panel["left"] <= STAGE_LEFT else 10.0)
	var y: float = panel["top"] + 12.0
	var name_size := 40 if acting else 30
	for word in _name(index).split(" "):
		_text(Palette.DISPLAY, name_size, Vector2(x, y), word, Palette.INK, ground)
		y += Palette.line_height(Palette.DISPLAY, name_size)
	var stand: String = _stand_names.get(fighter.get("stand"), "")
	if acting and not stand.is_empty():
		_text(Palette.STRONG, 18, Vector2(x, y + 6), stand, Palette.INK, ground)
		y += 28.0
	if _tagged.has(index):
		if _lead[_team(index)] == index:
			var right: float = _edge(panel["right"], panel["top"] + 40.0)
			_draw_tag(Vector2(right - 12.0 - _tag_width(17), panel["top"] + 12.0), 17)
		else:
			_draw_tag(Vector2(x, y + 6), 17)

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
	_text(Palette.DISPLAY, 20, Vector2(x, top + 6), _name(index), Palette.INK, ground)
	_text(Palette.NUMBERS, 17, Vector2(x, top + 30), _points(fighter, "hp"), Palette.INK, ground)
	if _team(index) == "party":
		_text(Palette.NUMBERS, 17, Vector2(x, top + 51), _points(fighter, "sp"), Palette.INK, ground)
	_text(Palette.NUMBERS, 15, Vector2(x, top + 73), _fit(_conditions(fighter, false), 168.0), Palette.INK, ground)
	_draw_hp_bar(Vector2(_edge(panel["left"], top + 98.0) + 8.0, top + 98.0), 125.0, fighter, Palette.INK, Palette.PAPER)
	if _tagged.has(index):
		_draw_tag(Vector2(_edge(panel["right"], top + 54.0) - 8.0 - _tag_width(15), top + 32.0), 15)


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


# Draws one line with its top left corner at `at` and returns its width. A
# `ground` colour behind it keeps the text readable over figures and lines.
func _text(font: Font, font_size: int, at: Vector2, text: String, color: Color, ground := Color.TRANSPARENT) -> float:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var height := Palette.line_height(font, font_size)
	if ground.a > 0.0 and width > 0.0:
		# Starts 3 pixels down, clear of the tails of the line above.
		_stage.draw_rect(Rect2(at + Vector2(-2, 3), Vector2(width + 4, height - 3)), ground)
	var baseline := (height - font.get_height(font_size)) / 2.0 + font.get_ascent(font_size)
	_stage.draw_string(font, at + Vector2(0, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
	return width


func _tag_width(font_size: int) -> float:
	return Palette.NUMBERS.get_string_size("Target", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 20.0


func _draw_tag(at: Vector2, font_size: int) -> void:
	_stage.draw_rect(Rect2(at, Vector2(_tag_width(font_size), Palette.line_height(Palette.NUMBERS, font_size) + 6)), Palette.INK)
	_text(Palette.NUMBERS, font_size, at + Vector2(10, 3), "Target", Palette.PAPER)


func _draw_hp_bar(at: Vector2, width: float, fighter: Dictionary, full: Color, empty: Color) -> void:
	const HEIGHT := 12.0
	const TILT := 10.0
	var bar := func(length: float) -> PackedVector2Array:
		return PackedVector2Array([
			at + Vector2(TILT, 0), at + Vector2(TILT + length, 0), at + Vector2(length, HEIGHT), at + Vector2(0, HEIGHT),
		])
	var share := clampf(float(fighter.get("hp", 0)) / maxf(float(fighter.get("max_hp", 1)), 1.0), 0.0, 1.0)
	Palette.fill(_stage, bar.call(width - TILT), empty)
	if share > 0.0:
		Palette.fill(_stage, bar.call((width - TILT) * share), full)
	Palette.outline(_stage, bar.call(width - TILT), full, 2.0)


func _draw_figure(index: int, panel: Dictionary, shape: PackedVector2Array, in_colour: bool) -> void:
	var texture := _figure(String(_fighters[index].get("id", "")))
	var name_height := _name(index).split(" ").size() * Palette.line_height(Palette.DISPLAY, 40 if index == _actor else 30)
	var room: float = panel["bottom"] - panel["top"]
	var height := minf(room * (0.8 if in_colour else 0.74), room - name_height - 16.0)
	var middle: float = (panel["top"] + panel["bottom"]) / 2.0
	var feet := Vector2(lerpf(_edge(panel["left"], middle), _edge(panel["right"], middle), 0.6), panel["bottom"])
	if texture != null:
		var size := Vector2(texture.get_size()) * (height / texture.get_height())
		var frame := Rect2(feet - Vector2(size.x / 2.0, size.y), size)
		var corners := PackedVector2Array([
			frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y),
		])
		for piece in Geometry2D.intersect_polygons(shape, corners):
			_draw_textured(piece, texture, frame.position, frame.size, Color.WHITE)
		return
	var figure := PackedVector2Array(STAND_IN.map(func(point): return feet + (point - Vector2(0, 1)) * height))
	for piece in Geometry2D.intersect_polygons(shape, figure):
		if in_colour:
			Palette.fill(_stage, piece, Palette.INK)
		else:
			_draw_tone(piece)
			Palette.outline(_stage, piece, Palette.INK, 3.0)


# res://art/figures/jotaro.svg for "pc.jotaro", or null until it is drawn.
func _figure(id: String) -> Texture2D:
	if not _figures.has(id):
		var path := "%s/%s.svg" % [FIGURE_DIR, id.get_slice(".", 1)]
		_figures[id] = load(path) if ResourceLoader.exists(path) else null
	return _figures[id]


func _draw_tone(shape: PackedVector2Array, strength := 1.0) -> void:
	_draw_textured(shape, _tone, Vector2.ZERO, Vector2(TONE_SPACING, TONE_SPACING), Color(Palette.INK, strength))


func _draw_textured(shape: PackedVector2Array, texture: Texture2D, origin: Vector2, size: Vector2, color: Color) -> void:
	var uvs := PackedVector2Array()
	for point in shape:
		uvs.append((point - origin) / size)
	_stage.draw_polygon(shape, PackedColorArray([color]), uvs, texture)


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
	# The text is built by the caller from one event's own fields. This
	# function only decides where it appears and when it leaves.
	if not _panels.has(target):
		return
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_outline_color", Palette.INK)
	label.add_theme_constant_override("outline_size", 16 if font_size > 40 else 10)
	label.rotation = FLOAT_TILT
	# Numbers that land on the same panel in quick succession stack upward
	# instead of overprinting each other.
	var stack: int = _float_stack.get(target, 0)
	_float_stack[target] = stack + 1
	label.set_meta("target", target)
	label.set_meta("stack", stack)
	label.set_meta("font_size", font_size)
	_float_layer.add_child(label)
	_place_float(label)

	var tween := label.create_tween()
	# The system's "reduce motion" setting: the number then simply appears.
	if DisplayServer.accessibility_should_reduce_animation() != 1:
		label.scale = Vector2(1.5, 1.5)
		tween.tween_property(label, "scale", Vector2.ONE, LANDING_SECONDS)
	tween.tween_interval(FLOAT_SECONDS)
	tween.tween_callback(_on_float_done.bind(target, label))


# Kept apart from _spawn_float because a number stays on its fighter when a new
# turn moves the panels under it.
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

	_aim(-1, -1)
	_heading.text = text
	_log_line(text, false)
	_show_end_menu(true)


func _build_ui() -> void:
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_stage.draw.connect(_draw_stage)
	add_child(_stage)
	_tone = _make_tone()

	var turn_box := _place_box(Rect2(32, 488, 216, 204), 10)
	_heading = _make_label(turn_box, Palette.DISPLAY, 26)
	_last_event = _make_label(turn_box, Palette.STRONG, 18)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(308, 487)
	scroll.size = Vector2(404, 204)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_style_scroll_bar(scroll.get_v_scroll_bar())
	add_child(scroll)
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

	_log = RichTextLabel.new()
	_log.position.y = 488
	_log.scroll_following = true
	_log.add_theme_font_override("normal_font", Palette.STRONG)
	_log.add_theme_font_size_override("normal_font_size", 18)
	_log.add_theme_color_override("default_color", Palette.INK)
	_style_scroll_bar(_log.get_v_scroll_bar())
	add_child(_log)

	_hint = Label.new()
	_hint.position = Vector2(DETAIL_LEFT, 664)
	Palette.style(_hint, Palette.TEXT, 17)
	add_child(_hint)

	# Added last so landing numbers draw above everything; it ignores the
	# mouse so it never steals a click meant for a button underneath.
	_float_layer = Control.new()
	_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_float_layer)
	_open_menu(Menu.NONE)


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
	return box


func _make_label(parent: Control, font: Font, font_size: int) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Palette.style(label, font, font_size)
	parent.add_child(label)
	return label


# One repeat of the screentone: a dot in the middle and a quarter in each corner.
func _make_tone() -> ImageTexture:
	const SIZE := 64
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var point := Vector2(x + 0.5, y + 0.5)
			var corner := Vector2(minf(point.x, SIZE - point.x), minf(point.y, SIZE - point.y))
			var distance := minf(point.distance_to(Vector2(SIZE, SIZE) / 2.0), corner.length())
			image.set_pixel(x, y, Color(1, 1, 1, clampf(SIZE * 0.19 - distance + 0.5, 0.0, 1.0)))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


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
		return parsed
	return {"ok": false, "error": "bridge returned an unparsable payload: %s" % raw}


func _state() -> Dictionary:
	var parsed: Variant = JSON.parse_string(_session.state_json())
	return parsed if parsed is Dictionary else {}


func _is_party_member(actor: int) -> bool:
	return actor >= 0 and actor < _fighters.size() and _team(actor) == "party"
