extends Node
## Procedural audio for Tongkat Kata: soft synth SFX, a gentle looping
## music track, and optional text-to-speech for reading words aloud.
## Everything is generated in code, so the game needs no audio files.

const RATE := 22050

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _stream_cache: Dictionary = {}
var _music_on := true


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -20.0
	add_child(_music_player)
	GameSettings.changed.connect(_on_settings_changed)
	_on_settings_changed()


func _on_settings_changed() -> void:
	_music_on = GameSettings.music_on
	if _music_on:
		if not _music_player.playing:
			_music_player.stream = _get_music()
			_music_player.play()
	else:
		_music_player.stop()


func set_music_on(on: bool) -> void:
	_music_on = on
	if on:
		if _music_player.stream == null:
			_music_player.stream = _get_music()
		if not _music_player.playing:
			_music_player.play()
	else:
		_music_player.stop()


# ---------------------------------------------------------------- SFX

func play_click() -> void:
	_play_sfx(_get_stream("click", func() -> AudioStreamWAV:
		return _seq_wav([880.0], 0.07, 0.35)))


func play_select() -> void:
	_play_sfx(_get_stream("select", func() -> AudioStreamWAV:
		return _seq_wav([660.0, 990.0], 0.06, 0.3)))


func play_correct() -> void:
	_play_sfx(_get_stream("correct", func() -> AudioStreamWAV:
		return _seq_wav([523.25, 659.25, 783.99, 1046.5], 0.11, 0.4)))


func play_wrong() -> void:
	_play_sfx(_get_stream("wrong", func() -> AudioStreamWAV:
		return _seq_wav([392.0, 329.63], 0.16, 0.3)))


func play_magic() -> void:
	_play_sfx(_get_stream("magic", func() -> AudioStreamWAV:
		return _sweep_wav(700.0, 1800.0, 0.35, 0.28)))


func play_win() -> void:
	_play_sfx(_get_stream("win", func() -> AudioStreamWAV:
		return _seq_wav([523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1318.5], 0.13, 0.42)))


func _play_sfx(stream: AudioStreamWAV) -> void:
	if not GameSettings.sfx_on:
		return
	for p in _sfx_players:
		if not p.playing:
			p.stream = stream
			p.play()
			return
	_sfx_players[0].stream = stream
	_sfx_players[0].play()


func _get_stream(key: String, builder: Callable) -> AudioStreamWAV:
	if _stream_cache.has(key):
		return _stream_cache[key]
	var s: AudioStreamWAV = builder.call()
	_stream_cache[key] = s
	return s


# ------------------------------------------------------- Speech (TTS)

## Speak a word aloud when an Indonesian TTS voice is available.
## Silently does nothing on platforms without one (never blocks play).
## Called dynamically: TTS availability/signature varies by platform.
func speak_word(word: String) -> void:
	if not DisplayServer.has_method("tts_speak"):
		return
	if not DisplayServer.has_method("tts_get_voices"):
		return
	var voices: Array = DisplayServer.call("tts_get_voices")
	var voice_id := ""
	for v in voices:
		if v is Dictionary:
			var d: Dictionary = v
			var lang := str(d.get("language", "")).to_lower()
			var nm := str(d.get("name", "")).to_lower()
			if lang.begins_with("id") or nm.contains("indonesia") or lang.contains("indonesia"):
				voice_id = str(d.get("id", ""))
				break
		else:
			var s := str(v).to_lower()
			if s.begins_with("id") or s.contains("indonesia"):
				voice_id = str(v)
				break
	if voice_id == "":
		return # No Indonesian voice: skip rather than mispronounce.
	if DisplayServer.has_method("tts_is_speaking") and bool(DisplayServer.call("tts_is_speaking")):
		DisplayServer.call("tts_stop")
	DisplayServer.call("tts_speak", word, voice_id)


# ------------------------------------------------------- WAV builders

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v := clampf(samples[i], -1.0, 1.0)
		var s := int(v * 32767.0)
		if s < 0:
			s += 65536
		bytes[i * 2] = s & 0xFF
		bytes[i * 2 + 1] = (s >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = bytes
	return stream


func _tone(freq: float, dur: float, vol: float, bright := 0.25) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(dur * RATE)
	for i in n:
		var t := float(i) / RATE
		var env := 1.0 - (float(i) / float(n))
		env *= env
		var s := sin(TAU * freq * t) + bright * sin(TAU * freq * 2.0 * t)
		s += 0.12 * sin(TAU * freq * 3.0 * t)
		out.append(s * vol * env / (1.0 + bright + 0.12))
	return out


func _seq_wav(freqs: Array, note_dur: float, vol: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for f in freqs:
		samples.append_array(_tone(float(f), note_dur, vol))
	# tiny gap so notes stay separate
	samples.append_array(PackedFloat32Array().duplicate())
	for i in int(0.02 * RATE):
		samples.append(0.0)
	return _wav(samples)


func _sweep_wav(f0: float, f1: float, dur: float, vol: float) -> AudioStreamWAV:
	var out := PackedFloat32Array()
	var n := int(dur * RATE)
	var phase := 0.0
	for i in n:
		var k := float(i) / float(n)
		var freq := lerpf(f0, f1, k)
		phase += TAU * freq / RATE
		var env := sin(PI * k)
		out.append(sin(phase) * vol * env)
	return _wav(out)


func _midi_freq(midi: int) -> float:
	return 440.0 * pow(2.0, (float(midi) - 69.0) / 12.0)


func _get_music() -> AudioStreamWAV:
	if _stream_cache.has("music"):
		return _stream_cache["music"]
	# Gentle pentatonic lullaby-ish loop: C major pentatonic melody over a
	# soft bass line, 16 steps of eighth notes at ~92 bpm, looped seamlessly.
	var steps := 32
	var step_dur := 60.0 / 92.0 / 2.0
	var melody := [72, -1, 76, -1, 79, -1, 76, -1, 81, -1, 79, 76, 74, -1, 72, -1,
		69, -1, 72, -1, 76, -1, 72, -1, 74, -1, 69, -1, 67, -1, -1, -1]
	var bass_notes := [48, 55, 53, 55]
	var samples := PackedFloat32Array()
	samples.resize(int(steps * step_dur * RATE))
	for s in steps:
		var start := int(s * step_dur * RATE)
		var m: int = melody[s]
		if m >= 0:
			var tone := _tone(_midi_freq(m), step_dur * 1.8, 0.32, 0.18)
			for i in tone.size():
				if start + i < samples.size():
					samples[start + i] += tone[i]
		if s % 8 == 0:
			var b := _tone(_midi_freq(bass_notes[s / 8]), step_dur * 6.0, 0.22, 0.1)
			for i in b.size():
				if start + i < samples.size():
					samples[start + i] += b[i]
	var stream := _wav(samples)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = samples.size()
	_stream_cache["music"] = stream
	return stream
