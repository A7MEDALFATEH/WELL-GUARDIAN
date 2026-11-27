class_name GameAudio
extends Node

signal speaking_changed(active: bool)

const MUSIC_GAIN := 0.36
const DUCKED_MUSIC_GAIN := 0.20
const SOUND_GAIN := 0.40
const SFX_FOLDER := "res://assets/audio/sfx/"
const MUSIC_FOLDER := "res://assets/audio/music/"
const VOICE_FOLDER := "res://assets/audio/voices/"

const MUSIC_BY_STAGE := [
	"depths", "instability", "workshop", "workshop", "instability", "workshop",
	"workshop", "workshop", "first_oil", "emergency", "first_oil"
]

const STAGE_SOUNDS := {
	1: ["rock_crack", "rock_fall"],
	2: ["casing", "cement"],
	4: ["moving_water"],
	5: ["moving_sand"],
	7: ["hydraulic"],
	9: ["alarm"],
	10: ["celebration"]
}

const SUCCESS_SOUNDS := {
	3: ["perforation"],
	5: ["screen"],
	6: ["metal", "packer"],
	7: ["valve_open"],
	8: ["moving_oil"],
	9: ["valve_close", "hydraulic"]
}

var _stage := -1
var _music: Array[AudioStreamPlayer] = []
var _mix := [0.0, 0.0]
var _current_track := ""
var _music_index := 1
var _fade: Tween
var _voice: AudioStreamPlayer
var _effects: Array[AudioStreamPlayer] = []
var _gain := MUSIC_GAIN
var _is_speaking := false
var _paused := false
var _can_play := true
var _queued: Array[Dictionary] = []
var _streams: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_can_play = DisplayServer.get_name() != "headless" or AudioServer.get_driver_name() != "Dummy"
	for bus_name: String in ["Music", "Voice", "Effects"]:
		_add_bus(bus_name)
	for i in 2:
		var player := _make_player("Music", "Atmosphere%d" % (i + 1))
		player.volume_db = -80.0
		_music.append(player)
	_voice = _make_player("Voice", "Narrator")
	_voice.finished.connect(_end_voice)
	for i in 5:
		_effects.append(_make_player("Effects", "Effect%d" % (i + 1)))
	set_process(false)


func _exit_tree() -> void:
	shutdown()


func apply_settings(settings: Dictionary) -> void:
	_set_bus_gain("Master", float(settings.get("master", 1.0)))
	_set_bus_gain("Music", float(settings.get("music", 0.65)))
	_set_bus_gain("Voice", float(settings.get("voice", 0.9)))
	_set_bus_gain("Effects", float(settings.get("sfx", 0.7)))


func set_stage(index: int) -> void:
	if index < 0 or index >= MUSIC_BY_STAGE.size():
		_stage = -1
		stop_voice()
		_stop_effects()
		_set_music("depths")
		return
	if index != _stage:
		_stop_effects()
		if STAGE_SOUNDS.has(index):
			_queue_sequence(STAGE_SOUNDS[index])
	_stage = index
	_set_music(MUSIC_BY_STAGE[index])


func play_feedback(correct: bool) -> void:
	_play_effect("correct" if correct else "incorrect", 0.34)
	if correct and SUCCESS_SOUNDS.has(_stage):
		_queue_sequence(SUCCESS_SOUNDS[_stage], 0.16)
	if correct and _stage in [1, 5, 8, 9]:
		_queue_effect("achievement", 0.66, 0.22)


func say(index: int, language: String, line: String) -> void:
	stop_voice()
	if not _can_play or line.is_empty() or index < 0:
		return
	var locale := "ar" if language == "ar" else "en"
	var recording := _resource("%s%s/%02d.ogg" % [VOICE_FOLDER, locale, index + 1])
	if recording == null:
		return
	_voice.stream = recording
	_voice.play()
	_voice.stream_paused = _paused
	_speak(true)


func stop_voice() -> void:
	if _voice != null:
		_voice.stop()
	_end_voice()


func voice_duration(index: int, language: String) -> float:
	if index < 0:
		return 0.0
	var locale := "ar" if language == "ar" else "en"
	var recording := _resource("%s%s/%02d.ogg" % [VOICE_FOLDER, locale, index + 1])
	return recording.get_length() if recording else 0.0


func pause_audio(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	if _voice != null:
		_voice.stream_paused = paused
	for player in _effects:
		player.stream_paused = paused
	for player in _music:
		player.stream_paused = paused
	if _fade and _fade.is_valid():
		if paused:
			_fade.pause()
		else:
			_fade.play()
	set_process(not paused and not _queued.is_empty())


func shutdown() -> void:
	if _fade and _fade.is_valid():
		_fade.kill()
	_fade = null
	stop_voice()
	_stop_effects()
	for player in _music:
		player.stop()
		player.stream = null
	for player in _effects:
		player.stream = null
	if _voice != null:
		_voice.stream = null
	_streams.clear()
	_current_track = ""


func _process(delta: float) -> void:
	for i in range(_queued.size() - 1, -1, -1):
		var cue := _queued[i]
		cue.remaining -= delta
		if cue.remaining <= 0.0:
			_play_effect(cue.key, cue.gain)
			_queued.remove_at(i)
	set_process(not _queued.is_empty())


func _make_player(bus_name: String, label: String) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = label
	player.bus = bus_name
	add_child(player)
	return player


func _add_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")


func _set_bus_gain(bus_name: String, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(linear, 0.0001, 1.0)))
	AudioServer.set_bus_mute(index, linear <= 0.0)


func _resource(path: String) -> AudioStream:
	if not _streams.has(path):
		if not ResourceLoader.exists(path):
			return null
		var stream := load(path) as AudioStream
		if stream == null:
			return null
		if path.begins_with(MUSIC_FOLDER) and stream is AudioStreamOggVorbis:
			stream.loop = true
		_streams[path] = stream
	return _streams[path]


func _set_music(key: String) -> void:
	if not _can_play or _current_track == key or _music.is_empty():
		return
	var stream := _resource(MUSIC_FOLDER + key + ".ogg")
	if stream == null:
		return
	if _fade and _fade.is_valid():
		_fade.kill()
	var outgoing := _music_index
	_music_index = 1 - _music_index
	_current_track = key
	_music[_music_index].stream = stream
	_mix[_music_index] = 0.0
	_update_music_volumes()
	_music[_music_index].play()
	_music[_music_index].stream_paused = _paused
	_fade = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_fade.tween_method(_set_mix.bind(outgoing), _mix[outgoing], 0.0, 0.85)
	_fade.tween_method(_set_mix.bind(_music_index), 0.0, 1.0, 0.85)
	_fade.chain().tween_callback(_music[outgoing].stop)
	_fade.finished.connect(_clear_fade)
	if _paused:
		_fade.pause()


func _clear_fade() -> void:
	_fade = null


func _set_mix(value: float, index: int) -> void:
	_mix[index] = value
	_update_music_volumes()


func _update_music_volumes() -> void:
	for i in _music.size():
		_music[i].volume_db = linear_to_db(maxf(0.0001, _mix[i] * _gain))


func _queue_sequence(keys: Array, start: float = 0.0) -> void:
	for i in keys.size():
		_queue_effect(keys[i], start + float(i) * 0.47, SOUND_GAIN)


func _queue_effect(key: String, delay: float, gain: float) -> void:
	if delay <= 0.0:
		_play_effect(key, gain)
		return
	_queued.append({"key": key, "remaining": delay, "gain": gain})
	if not _paused:
		set_process(true)


func _play_effect(key: String, gain: float) -> void:
	if not _can_play or _effects.is_empty() or _paused:
		return
	var clip := _resource(SFX_FOLDER + key + ".wav")
	if clip == null:
		return
	var player := _effects[0]
	for candidate in _effects:
		if not candidate.playing:
			player = candidate
			break
	player.stream = clip
	player.volume_db = linear_to_db(gain)
	player.play()


func _stop_cues() -> void:
	_queued.clear()
	set_process(false)


func _stop_effects() -> void:
	for player in _effects:
		player.stop()
	_stop_cues()


func _speak(active: bool) -> void:
	if active == _is_speaking:
		return
	_is_speaking = active
	_gain = DUCKED_MUSIC_GAIN if active else MUSIC_GAIN
	_update_music_volumes()
	speaking_changed.emit(active)


func _end_voice() -> void:
	_speak(false)
