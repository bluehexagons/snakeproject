extends Node

enum Cue { PICKUP, SWIFT_PICKUP, BODY_TAP, ROCK_TAP, SHATTER, WARNING, LOSS, UI, BREEZE, WIND }

const IMPACT_VOICES = 3
const CUE_VOICES = 5
const VOICE_GAIN = 0.145
const IMPACT_GAIN = 0.05
const WIND_GAIN := 0.023
const MIN_IMPACT_IMPULSE = 0.72
const CONTACT_COOLDOWN_FRAMES = 9
const PICKUP_SCALE = [0, 2, 4, 7, 9, 12, 9, 7, 4, 2]
# Both impact instruments are tuned to A. Heavier contacts strike lower
# notes of the same D major pentatonic scale as the pickups.
const IMPACT_STEPS = [5, 2, 0, -3, -5, -7]

var muted := false
var can_autoplay := not OS.has_feature("web")
var _settings_path: String
var _clips: Dictionary[Cue, AudioStreamWAV]
var _impact_voices: Array[AudioStreamPlayer] = []
var _cue_voices: Array[AudioStreamPlayer] = []
var _wind := AudioStreamPlayer.new()
var _wind_fade: Tween
var _wind_gain := WIND_GAIN
var _focused := true
var _quitting := false
var _alert := AudioStreamPlayer.new()
var _last_shatter_frame := -1
var _recent_impacts: Dictionary[String, int]
var _prune_at_frame: int = 0
var _last_pickup_frame: int = -1
var _pending_impact_strength: float = 0.0
var _pending_impact_cue: Cue = Cue.BODY_TAP
var _random = RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_settings_path = GameState.save_file_path.get_base_dir().path_join("sound.cfg")
	var settings := ConfigFile.new()
	if settings.load(_settings_path) == OK:
		muted = settings.get_value("sound", "muted", false) == true
	_random.randomize()
	# Cache PCM clips so impacts only need to schedule a voice during play.
	_clips = _make_clips()
	_impact_voices = _make_voices(IMPACT_VOICES)
	_cue_voices = _make_voices(CUE_VOICES)
	add_child(_alert)
	_wind.stream = GlassWind.render()
	add_child(_wind)
	_start_wind()
	set_process_input(not can_autoplay)

func _input(event: InputEvent) -> void:
	# A suspended Web Audio context can queue an entire idle phrase and
	# then release all its notes at once on the first user gesture.
	if event.is_pressed():
		can_autoplay = true
		set_process_input(false)
		_start_wind()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		stop_all()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
		if is_node_ready():
			_start_wind()

func _start_wind() -> void:
	if _quitting or muted or not can_autoplay or not _focused or _wind.playing:
		return
	_wind.volume_db = -80.0
	_wind.play()
	_fade_wind(1.6)

func soften_wind(soft: bool) -> void:
	_wind_gain = WIND_GAIN * (0.36 if soft else 1.0)
	if _wind.playing:
		_fade_wind(0.45 if soft else 0.95)

func _fade_wind(seconds: float) -> void:
	if _wind_fade:
		_wind_fade.kill()
	_wind_fade = create_tween().set_ignore_time_scale(true)
	_wind_fade.set_trans(Tween.TRANS_SINE)
	_wind_fade.tween_property(_wind, "volume_linear", _wind_gain, seconds)

func _make_voices(count: int) -> Array[AudioStreamPlayer]:
	var voices: Array[AudioStreamPlayer] = []
	for index in count:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	return voices

func stop_all() -> void:
	_pending_impact_strength = 0.0
	if _wind_fade:
		_wind_fade.kill()
	_wind.stop()
	_alert.stop()
	for voice in _impact_voices + _cue_voices:
		voice.stop()

func quit_game(exit_code: int = 0) -> void:
	if _quitting:
		return
	_quitting = true
	get_tree().paused = true
	stop_all()
	# The mixer releases stopped WAVs asynchronously. A slow render frame
	# can consume a scene timer in one tick, so wait in real time.
	var deadline := Time.get_ticks_msec() + 120
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	get_tree().quit(exit_code)

func set_muted(value: bool) -> void:
	muted = value
	if muted:
		stop_all()
	else:
		_start_wind()
	var settings := ConfigFile.new()
	settings.set_value("sound", "muted", muted)
	if settings.save(_settings_path) != OK:
		push_warning("Unable to save sound preference")

func play(cue: Cue, gain: float = 1.0, semitones: int = 0) -> void:
	if _quitting or muted or not _focused or gain <= 0.0:
		return
	var impact := cue == Cue.BODY_TAP or cue == Cue.ROCK_TAP
	var voice: AudioStreamPlayer
	if cue == Cue.LOSS or cue == Cue.WARNING:
		# A chain of segments hitting the rail should ring once, even if
		# pickups and shatters have filled every other channel.
		if cue == Cue.WARNING and _alert.playing and _alert.volume_linear >= gain * VOICE_GAIN - 0.001:
			return
		voice = _alert
	else:
		if cue == Cue.SHATTER:
			var frame := Engine.get_physics_frames()
			if frame == _last_shatter_frame:
				return
			_last_shatter_frame = frame
		voice = _available_voice(_impact_voices if impact else _cue_voices, impact)
		if not voice:
			return

	voice.stream = _clips[cue]
	voice.volume_linear = clampf(gain, 0.0, 1.0) * (IMPACT_GAIN if impact else VOICE_GAIN)
	voice.pitch_scale = pow(2.0, semitones / 12.0)
	if impact:
		voice.pitch_scale *= _random.randf_range(0.995, 1.005)
	voice.play()

func _available_voice(voices: Array[AudioStreamPlayer], impact: bool) -> AudioStreamPlayer:
	for voice in voices:
		if not voice.playing:
			return voice
	if impact:
		return null
	# Reclaim a fading tail before cutting into a fresh attack.
	var oldest := voices[0]
	for voice in voices:
		if voice.get_playback_position() > oldest.get_playback_position():
			oldest = voice
	return oldest

func pickup(total_eaten: int, points: int) -> void:
	var frame := Engine.get_physics_frames()
	if frame == _last_pickup_frame:
		return
	_last_pickup_frame = frame
	var semitones: int = PICKUP_SCALE[posmod(total_eaten - 1, PICKUP_SCALE.size())]
	# Add a softer fifth when speed earns at least double the base score.
	play(Cue.SWIFT_PICKUP if points >= 20 else Cue.PICKUP, 0.88, semitones)

func queue_impact(body: Node, other: Node, impulse: float) -> void:
	if _quitting or muted or not _focused:
		return
	var barrier := other.is_in_group("barrier")
	var dynamic := other.is_in_group("physics_object")
	var minimum := MIN_IMPACT_IMPULSE if dynamic or barrier else 1.50
	if impulse <= minimum:
		return
	var frame := Engine.get_physics_frames()
	var a := body.get_instance_id()
	var b := other.get_instance_id()
	var pair := "%d/%d" % [mini(a, b), maxi(a, b)]
	if frame < _recent_impacts.get(pair, 0):
		return
	_recent_impacts[pair] = frame + CONTACT_COOLDOWN_FRAMES

	var intensity := smoothstep(minimum, 5.0, impulse)
	var strength := lerpf(0.13, 0.94, sqrt(intensity))
	if not dynamic and not barrier:
		strength *= 0.56
	# Both bodies report the same contact. Keep one cue per pair and favor the
	# loudest new hit when several contacts arrive in the same render frame.
	if strength > _pending_impact_strength:
		_pending_impact_strength = strength
		var hard_surface := barrier or body.is_in_group("rock") or other.is_in_group("rock")
		_pending_impact_cue = Cue.ROCK_TAP if hard_surface else Cue.BODY_TAP

func _process(_delta: float) -> void:
	if _pending_impact_strength > 0.0:
		var step := roundi(_pending_impact_strength * (IMPACT_STEPS.size() - 1))
		play(_pending_impact_cue, _pending_impact_strength, IMPACT_STEPS[step])
		_pending_impact_strength = 0.0

	var frame := Engine.get_physics_frames()
	if frame >= _prune_at_frame:
		for pair in _recent_impacts.keys():
			if _recent_impacts[pair] <= frame:
				_recent_impacts.erase(pair)
		_prune_at_frame = frame + 60

func _make_clips() -> Dictionary[Cue, AudioStreamWAV]:
	# Independent onsets give each phrase a little swing. The pickup's
	# answering octave stays in key as the whole clip moves up the scale.
	return {
		Cue.PICKUP: GlassChime.new(1.95)
			.strike(0, 0.0, 0.95, -0.21)
			.strike(12, 0.108, 0.40, 0.50, 0.76, 0.78).render(1.06),
		Cue.SWIFT_PICKUP: GlassChime.new(2.16)
			.strike(0, 0.0, 0.91, -0.21)
			.strike(7, 0.068, 0.32, 0.56, 0.68, 0.64)
			.strike(12, 0.15, 0.42, 0.28, 0.96, 0.79).render(1.10),
		Cue.BODY_TAP: GlassChime.new(0.62)
			.strike(7, 0.0, 0.86, -0.16, 0.24, 1.32).render(0.54),
		Cue.ROCK_TAP: GlassChime.new(0.73)
			.strike(-5, 0.0, 0.86, 0.18, 0.33, 0.64)
			.strike(-17, 0.005, 0.39, 0.0, 0.13, 0.21).render(0.51),
		Cue.SHATTER: GlassChime.new(2.16)
			.strike(-12, 0.0, 0.91, -0.1, 0.70, 1.62)
			.strike(7, 0.018, 0.61, 0.4, 0.56, 1.4)
			.strike(14, 0.064, 0.39, -0.65, 0.43)
			.strike(4, 0.129, 0.43, 0.57, 0.81)
			.strike(12, 0.221, 0.30, -0.12, 0.85)
			.strike(19, 0.318, 0.19, -0.51, 0.36, 1.48)
			.strike(9, 0.476, 0.16, 0.59, 0.58).render(),
		Cue.WARNING: GlassChime.new(1.03)
			.strike(4, 0.0, 0.94, 0.0, 0.18, 1.34)
			.strike(4, 0.109, 0.84, 0.0, 0.17, 1.34)
			.strike(2, 0.278, 1.0, 0.0, 0.52).render(0.43),
		Cue.LOSS: GlassChime.new(3.22)
			.strike(2, 0.0, 0.67, 0.33, 1.06, 0.70)
			.strike(-3, 0.183, 0.70, -0.42, 1.05, 0.69)
			.strike(-5, 0.419, 0.65, 0.28, 1.42, 0.62)
			.strike(-12, 0.733, 0.80, -0.1, 1.93, 0.44).render(),
		Cue.UI: GlassChime.new(0.95)
			.strike(0, 0.0, 0.80, 0.0, 0.38, 0.71).render(0.72),
		Cue.WIND: GlassChime.new(2.75)
			.strike(0, 0.0, 0.8, -0.18, 1.73, 0.72).render(1.12),
		Cue.BREEZE: GlassChime.new(3.58)
			.strike(-5, 0.0, 0.73, -0.57, 1.58, 0.64)
			.strike(2, 0.172, 0.51, -0.21, 1.29, 0.78)
			.strike(7, 0.283, 0.43, 0.48, 1.09, 0.77)
			.strike(12, 0.527, 0.40, 0.62, 1.36, 0.67)
			.strike(4, 0.957, 0.42, -0.31, 1.59, 0.72).render(1.12),
	}
