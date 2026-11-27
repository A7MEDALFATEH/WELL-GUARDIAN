class_name Preferences
extends RefCounted

const CONFIG_PATH := "user://well_guardian_settings.cfg"
const DEFAULTS := {
	"language": "en", "subtitles": true, "reduced_motion": false,
	"master": 0.85, "music": 0.45, "voice": 0.92, "sfx": 0.72,
	"quality": 1, "shadows": true, "fullscreen": false, "attract_seconds": 90,
}


static func load_settings() -> Dictionary:
	var settings := DEFAULTS.duplicate()
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return settings
	for key: String in settings:
		var value: Variant = config.get_value("preferences", key, settings[key])
		if typeof(value) == typeof(settings[key]):
			settings[key] = value
	settings.language = "ar" if settings.language == "ar" else "en"
	settings.quality = clampi(settings.quality, 0, 2)
	settings.attract_seconds = clampi(settings.attract_seconds, 0, 300)
	for key: String in ["master", "music", "voice", "sfx"]:
		settings[key] = clampf(settings[key], 0.0, 1.0)
	return settings


static func save(settings: Dictionary) -> void:
	var config := ConfigFile.new()
	for key: String in DEFAULTS:
		config.set_value("preferences", key, settings[key])
	config.save(CONFIG_PATH)
