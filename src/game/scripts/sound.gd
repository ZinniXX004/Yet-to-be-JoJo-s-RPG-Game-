extends Node
## Every sound in the game. A child of the title screen, which outlives each battle.
## Not an autoload: one that preloads audio fails the first import of a fresh checkout.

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

# Quitting while a sound plays makes Godot report leaks, and a headless run fails on any warning.
var _silent := DisplayServer.get_name() == "headless"
var _heard: Dictionary = {}
var _played := 0
var _break: AudioStreamPlayer
var _music := AudioStreamPlayer.new()
var _rise: Tween
var _wind: Tween
var _slowed := false
var _music_most := 1.0
var _focused: Control


func _ready() -> void:
	# The music plays on under the settings, so a volume can be heard while it changes.
	process_mode = PROCESS_MODE_ALWAYS
	_make_buses()
	_music.bus = "Music"
	add_child(_music)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


# The music dips by 6 to 9 dB while an effect plays. Without this its guitars cover the hits.
func _make_buses() -> void:
	# Not with `add_bus`: in a browser it mixes up their order, and the effects then turn the music down too.
	AudioServer.bus_count = 4
	for i in 3:
		AudioServer.set_bus_name(i + 1, ["Music", "Effects", "Menu"][i])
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
	# Streams would have both, but they break up whenever a frame takes longer than 43 ms.
	if OS.has_feature("web"):
		_music_most = db_to_linear(-6.0)
		AudioServer.set_bus_volume_db(0, -3.0)


## Both volumes go from 0 to 1. With this exponent a sound at 0.5 seems half as loud.
func set_volumes(on: bool, music: float, effects: float) -> void:
	AudioServer.set_bus_mute(0, not on)
	AudioServer.set_bus_volume_linear(AudioServer.get_bus_index("Music"), _music_most * pow(music, 1.66))
	for bus in ["Effects", "Menu"]:
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), pow(effects, 1.66))


func event_shown(event: Dictionary) -> void:
	var kind := String(event.get("kind", ""))
	play("critical" if kind == "damaged" and event.get("crit", false) else kind)


# The same sound twice in one frame is only louder, as when a stop freezes four fighters at once.
func play(id: String) -> void:
	var frame := Engine.get_process_frames()
	if _silent or not EFFECTS.has(id) or _heard.get(id) == frame:
		return
	_heard[id] = frame
	_played += 1
	var sound: Array = EFFECTS[id]
	# Not an AudioStreamRandomizer: a browser plays that as a stream.
	var player := AudioStreamPlayer.new()
	player.stream = sound[0][_played % sound[0].size()]
	player.volume_db = sound[1]
	player.pitch_scale = sound[2] if sound.size() > 2 else 1.0
	if id.begins_with("skill."):
		# Many blows in a row are not all the same blow.
		player.pitch_scale *= randf_range(1.0 / 1.12, 1.12)
	# Steps through a menu come too fast for the music to dip at each one.
	player.bus = "Menu" if id == "move" else "Effects"
	player.finished.connect(player.queue_free)
	add_child(player)
	player.play()
	if id == "skill.erase_time":
		_break = player


## The music winds down like a tape until nothing is left of it.
func stop_time() -> void:
	play("time_slows")
	_wind_music(0.02, 0.7)
	_wind.tween_callback(_hush.bind(true))


## It drags for as long as somebody is frozen, and then runs again.
func let_time_drag() -> void:
	_hush(false)
	_wind_music(DRAG, 0.6)


func let_time_run() -> void:
	# Whoever leaves a battle while time is erased is not there to mend it.
	_end_break()
	if _slowed:
		_wind_music(1.0, 0.6)


## Nothing but the break itself is heard until `mend_time`, and then the music has moved on.
func break_time() -> void:
	_hush(true)
	play("skill.erase_time")


func mend_time() -> void:
	_end_break()
	# In a browser the time the break took is jump enough, because a seek makes a new copy of the theme there.
	if _music.playing and not OS.has_feature("web"):
		_music.seek(fposmod(_music.get_playback_position() + ERASED_SECONDS, _music.stream.get_length()))


func _end_break() -> void:
	if is_instance_valid(_break):
		_break.queue_free()
	_hush(false)


# The music plays on unheard. A pause would cost a browser a new copy of the theme at its end, about 40 MB.
func _hush(on: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), on)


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


# Only a step inside one menu is a move; a menu that opens focuses its first row by itself.
func _on_focus_changed(control: Control) -> void:
	if is_instance_valid(_focused) and _focused.get_parent() == control.get_parent():
		play("move")
	_focused = control
