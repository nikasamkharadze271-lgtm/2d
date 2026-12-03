extends RefCounted
class_name GameSettings

const SETTINGS_PATH := "user://settings.cfg"
const SECTION_AUDIO := "audio"
const SECTION_VIDEO := "video"
const SECTION_GAMEPLAY := "gameplay"

var master_volume := 0.85
var music_volume := 0.65
var fullscreen := false
var reduce_motion := false


func load_settings() -> void:
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)
	if error != OK:
		save_settings()
		apply_settings()
		return

	master_volume = clampf(config.get_value(SECTION_AUDIO, "master_volume", master_volume), 0.0, 1.0)
	music_volume = clampf(config.get_value(SECTION_AUDIO, "music_volume", music_volume), 0.0, 1.0)
	fullscreen = bool(config.get_value(SECTION_VIDEO, "fullscreen", fullscreen))
	reduce_motion = bool(config.get_value(SECTION_GAMEPLAY, "reduce_motion", reduce_motion))
	apply_settings()


func save_settings() -> void:
	# Automated test runs (--bot) must never write the player's real files.
	if OS.get_cmdline_user_args().has("--bot"):
		apply_settings()
		return
	var config := ConfigFile.new()
	config.set_value(SECTION_AUDIO, "master_volume", master_volume)
	config.set_value(SECTION_AUDIO, "music_volume", music_volume)
	config.set_value(SECTION_VIDEO, "fullscreen", fullscreen)
	config.set_value(SECTION_GAMEPLAY, "reduce_motion", reduce_motion)
	config.save(SETTINGS_PATH)
	apply_settings()


func apply_settings() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	# Mobile builds are always fullscreen; only touch the window mode on desktop and only when it changes
	# (this runs on every slider tick while dragging).
	if OS.has_feature("mobile") or OS.has_feature("web"):
		return
	var wanted := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	var current := DisplayServer.window_get_mode()
	var is_fullscreen := current == DisplayServer.WINDOW_MODE_FULLSCREEN or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_fullscreen:
		DisplayServer.window_set_mode(wanted)


func _set_bus_volume(bus_name: String, linear_volume: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return

	AudioServer.set_bus_volume_db(bus_index, linear_to_db(max(linear_volume, 0.001)))
	AudioServer.set_bus_mute(bus_index, linear_volume <= 0.001)
