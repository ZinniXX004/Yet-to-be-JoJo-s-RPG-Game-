extends Node
## Every sound in the game. A child of the title screen, which outlives each battle.
## Not an autoload: one that preloads audio fails the first import of a fresh checkout.

enum Mode { ON, MUSIC_OFF, OFF }

const MODE_NAMES := ["Sound on (M)", "Music off (M)", "Sound off (M)"]
const SETTINGS := "user://settings.cfg"

const BOSS := preload("res://audio/boss_theme.ogg")
const HEAT := preload("res://audio/heat_theme.ogg")
const SPACE := preload("res://audio/space_theme.ogg")
# Any encounter not listed here gets HEAT.
const THEMES := {
	"matchup.dio_boss": BOSS,
	"matchup.diavolo_boss": BOSS,
	"matchup.weaver_gambit": SPACE,
	"matchup.bell_race": SPACE,
}
# Linear volume: quiet under a list or a result, louder in a battle.
const QUIET := 0.08
const LOUD := 0.16
const RISE_SECONDS := 3.0

const HITS := [preload("res://audio/hit_1.ogg"), preload("res://audio/hit_2.ogg"), preload("res://audio/hit_3.ogg")]
const BLADE := preload("res://audio/blade.ogg")
# Sound: its streams, one picked at random, its volume in decibels and its pitch.
# An event or a skill that is not here is silent on purpose, see docs/DESIGN.md.
const EFFECTS := {
	"damaged": [HITS, -4.0],
	"critical": [[preload("res://audio/critical.ogg")], -1.0],
	"status_damaged": [[preload("res://audio/condition_damage.ogg")], -2.0],
	"missed": [[preload("res://audio/miss.ogg")], -8.0],
	"healed": [[preload("res://audio/heal.ogg")], -10.0],
	"status_healed": [[preload("res://audio/heal.ogg")], -13.0],
	"status_applied": [[preload("res://audio/condition.ogg")], -11.0],
	"tempo_locked": [[preload("res://audio/freeze.ogg")], -6.0],
	"downed": [[preload("res://audio/downed.ogg")], -2.0],
	"move": [[preload("res://audio/move.ogg")], -3.0],
	"choose": [[preload("res://audio/choose.ogg")], -10.0],
	"skill.rush_barrage": [HITS, -4.0],
	"skill.concussive_slam": [[preload("res://audio/slam.ogg")], -2.0],
	"skill.crimson_rage": [[BLADE], -7.0, 0.7],
	"skill.riposte": [[BLADE], -8.0, 1.3],
	"skill.blade_volley": [[BLADE], -7.0],
	"skill.flurry_cut": [[preload("res://audio/paper.ogg")], -5.0],
	"skill.emerald_splash": [[preload("res://audio/stone.ogg")], -7.0],
	"skill.emerald_snare": [[preload("res://audio/cord.ogg")], -11.0],
	"skill.restore": [[preload("res://audio/mend.ogg")], -5.0],
	"skill.rage_focus": [[preload("res://audio/flame.ogg")], -6.0],
	"skill.sun_flare": [[preload("res://audio/flame.ogg")], -3.0, 0.8],
	"skill.blood_drain": [[preload("res://audio/drain.ogg")], -5.0],
	"skill.wither_hex": [[preload("res://audio/thread.ogg")], -4.0, 0.7],
	"skill.grave_toll": [[preload("res://audio/toll.ogg")], -3.0],
	"time_slows": [[preload("res://audio/time_slows.ogg")], -4.0],
	"time_stops": [[preload("res://audio/time_stops.ogg")], -4.0],
	"skill.erase_time": [[preload("res://audio/time_breaks.ogg")], -2.0],
}
# The speed of the music while somebody is frozen. Silence would sound like a fault: a player can take a
# minute over the turns that one stop gives.
const DRAG := 0.5
# How far the music is ahead when a stretch of time has been erased.
const ERASED_SECONDS := 6.0

var mode: Mode = Mode.ON

# Quitting while a sound plays makes Godot report leaks, and a headless run fails on any warning.
var _silent := DisplayServer.get_name() == "headless"
var _players: Dictionary = {}
var _heard: Dictionary = {}
var _music := AudioStreamPlayer.new()
var _rise: Tween
var _wind: Tween
var _slowed := false
var _focused: Control


func _ready() -> void:
	_make_buses()
	for id in EFFECTS:
		var pool := AudioStreamRandomizer.new()
		for stream in EFFECTS[id][0]:
			pool.add_stream(-1, stream)
		var player := AudioStreamPlayer.new()
		player.stream = pool
		player.volume_db = EFFECTS[id][1]
		player.pitch_scale = EFFECTS[id][2] if EFFECTS[id].size() > 2 else 1.0
		if id.begins_with("skill."):
			# Many blows in a row are not all the same blow.
			pool.random_pitch = 1.12
		player.max_polyphony = 6
		# Steps through a menu come too fast for the music to dip at each one.
		player.bus = "Master" if id == "move" else "Effects"
		add_child(player)
		_players[id] = player
	_music.bus = "Music"
	add_child(_music)
	if not _silent:
		var settings := ConfigFile.new()
		if settings.load(SETTINGS) == OK:
			mode = clampi(int(settings.get_value("sound", "mode", Mode.ON)), Mode.ON, Mode.OFF) as Mode
	_apply_mode()
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


# The music dips by 6 to 9 dB while an effect plays. Without this its guitars cover the hits.
func _make_buses() -> void:
	for bus in ["Music", "Effects"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var dip := AudioEffectCompressor.new()
	dip.sidechain = "Effects"
	dip.threshold = -40.0
	dip.ratio = 1.15
	dip.attack_us = 2000.0
	dip.release_ms = 250.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Music"), dip)
	# The blows of a barrage overlap, and with a critical hit on top they would go past full scale.
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	# A browser plays samples without bus effects, so lower volumes stand in for the dip and the limiter.
	# Streams would have both, but they stutter whenever a frame takes too long.
	if OS.has_feature("web"):
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), -6.0)
		AudioServer.set_bus_volume_db(0, -3.0)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		next_mode()


func event_shown(event: Dictionary) -> void:
	var kind := String(event.get("kind", ""))
	play("critical" if kind == "damaged" and event.get("crit", false) else kind)


# The same sound twice in one frame is only louder, as when a stop freezes four fighters at once.
func play(id: String) -> void:
	var frame := Engine.get_process_frames()
	if _players.has(id) and not _silent and _heard.get(id) != frame:
		_heard[id] = frame
		_players[id].play()


## The music winds down like a tape until it stands still.
func stop_time() -> void:
	play("time_slows")
	_wind_music(0.02, 0.7)
	_wind.tween_property(_music, "stream_paused", true, 0.0)


## It drags for as long as somebody is frozen, and then runs again.
func let_time_drag() -> void:
	_music.stream_paused = false
	_wind_music(DRAG, 0.6)


func let_time_run() -> void:
	if _slowed:
		_music.stream_paused = false
		_wind_music(1.0, 0.6)


## Nothing but the break itself is heard until `mend_time`, and then the music has moved on.
func break_time() -> void:
	_music.stream_paused = true
	play("skill.erase_time")


func mend_time() -> void:
	_players["skill.erase_time"].stop()
	_music.stream_paused = false
	if _music.playing:
		_music.seek(fposmod(_music.get_playback_position() + ERASED_SECONDS, _music.stream.get_length()))


func _wind_music(speed: float, seconds: float) -> void:
	_slowed = speed < 1.0
	if _wind != null:
		_wind.kill()
	_wind = create_tween()
	_wind.tween_property(_music, "pitch_scale", speed, seconds)


# A new theme starts from silence, so moving fast through the list is quiet.
func play_theme(encounter_id: String, volume: float) -> void:
	var theme: AudioStream = THEMES.get(encounter_id, HEAT)
	if _music.stream != theme:
		_music.stream = theme
		_music.volume_linear = 0.0
		if not _silent:
			_music.play()
	let_time_run()
	if _rise != null:
		_rise.kill()
	_rise = create_tween()
	_rise.tween_property(_music, "volume_linear", volume, RISE_SECONDS)


func next_mode() -> void:
	mode = (mode + 1) % Mode.size() as Mode
	_apply_mode()
	get_tree().set_group("sound_buttons", "text", MODE_NAMES[mode])
	if _silent:
		return
	var settings := ConfigFile.new()
	settings.set_value("sound", "mode", mode)
	settings.save(SETTINGS)


## The mouse's way to the M key. It takes no focus, so the arrow keys pass it by.
func make_button() -> Button:
	var button := Button.new()
	button.text = MODE_NAMES[mode]
	button.focus_mode = Control.FOCUS_NONE
	button.add_to_group("sound_buttons")
	button.pressed.connect(next_mode)
	return button


func _apply_mode() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), mode != Mode.ON)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), mode == Mode.OFF)


# Only a step inside one menu is a move; a menu that opens focuses its first row by itself.
func _on_focus_changed(control: Control) -> void:
	if is_instance_valid(_focused) and _focused.get_parent() == control.get_parent():
		play("move")
	_focused = control
