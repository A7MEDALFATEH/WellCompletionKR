extends Node

var effects_volume := 0.55
var ambience_volume := 0.16
var narration_volume := 0.60

var _ambience_player: AudioStreamPlayer
var _effect_player: AudioStreamPlayer
var _narrator: AudioStreamPlayer
var _effects := {}


func _ready() -> void:
	_effect_player = AudioStreamPlayer.new()
	_effect_player.max_polyphony = 3
	add_child(_effect_player)
	_ambience_player = AudioStreamPlayer.new()
	add_child(_ambience_player)
	_narrator = AudioStreamPlayer.new()
	_narrator.volume_linear = narration_volume
	add_child(_narrator)
	if DisplayServer.get_name() != "headless":
		_ambience_player.stream = _wave(8.0, Vector2(41, 82), true)
		_ambience_player.volume_linear = ambience_volume
		_ambience_player.play()


func effect(kind: String) -> void:
	if DisplayServer.get_name() == "headless" or effects_volume <= 0.001:
		return
	if not _effects.has(kind):
		match kind:
			"confirm":
				_effects[kind] = _wave(0.26, Vector2(380, 550))
			"warning":
				_effects[kind] = _wave(0.21, Vector2(220, 158))
			"mechanical":
				_effects[kind] = _wave(0.23, Vector2(122, 242))
			"flow":
				_effects[kind] = _wave(0.38, Vector2(105, 151))
			_:
				_effects[kind] = _wave(0.085, Vector2(290, 395))
	_effect_player.stream = _effects[kind]
	_effect_player.volume_linear = effects_volume
	_effect_player.play()


func narrate(stream: AudioStream, paused: bool) -> void:
	_narrator.stop()
	if DisplayServer.get_name() == "headless" or stream == null:
		return
	_narrator.stream = stream
	_narrator.play()
	_narrator.stream_paused = paused


func pause_narration(paused: bool) -> void:
	_narrator.stream_paused = paused


func update_volumes(effects: float, ambience: float, narration: float) -> void:
	effects_volume = effects
	ambience_volume = ambience
	narration_volume = narration
	if is_instance_valid(_narrator):
		_narrator.volume_linear = narration
	if is_instance_valid(_ambience_player):
		_ambience_player.volume_linear = ambience


func stop_all() -> void:
	for player in [_effect_player, _ambience_player, _narrator]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_effects.clear()


func _wave(seconds: float, tones: Vector2, loop := false) -> AudioStreamWAV:
	const RATE := 22050
	var frames := roundi(seconds * RATE)
	var samples := PackedByteArray()
	samples.resize(frames * 2)
	for frame in frames:
		var time := float(frame) / RATE
		var balance := 0.75 + 0.25 * cos(TAU * time / seconds)
		var envelope := balance if loop else minf(time * 150, 1.0) * pow(1.0 - time / seconds, 2.8)
		var value := sin(TAU * time * tones.x) * 0.56 + sin(TAU * time * tones.y) * 0.32
		var gain := 0.025 if loop else 0.095
		samples.encode_s16(frame * 2, roundi(value * envelope * gain * 32767.0))
	var output := AudioStreamWAV.new()
	output.format = AudioStreamWAV.FORMAT_16_BITS
	output.mix_rate = RATE
	output.data = samples
	if loop:
		output.loop_mode = AudioStreamWAV.LOOP_FORWARD
		output.loop_end = frames
	return output
