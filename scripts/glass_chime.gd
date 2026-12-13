extends RefCounted
class_name GlassChime

# Render the room into each strike so Web sample playback and native streams
# have the same tails. No oscillators or effect buffers run during gameplay.
const RATE := 24000
const D5 := 587.3295

var frames := PackedVector2Array()

func _init(seconds: float) -> void:
	frames.resize(roundi(seconds * RATE))

# Offsets are in semitones from D5. Pan ranges from -1 (left) to 1 (right).
func strike(note: int, onset: float = 0.0, gain: float = 1.0, pan: float = 0.0,
		ring: float = 1.1, brightness: float = 1.0) -> GlassChime:
	var start := roundi(onset * RATE)
	var count := mini(roundi(ring * RATE), frames.size() - start)
	var hz := D5 * pow(2.0, note / 12.0)
	var step := TAU * hz / RATE
	var level := Vector2(sqrt(1.0 - pan), sqrt(1.0 + pan)) * gain
	var attack := minf(0.0055, ring * 0.015)
	var decay := 4.3 / ring
	# Two nearly coincident modes shimmer as they drift in and out of phase.
	# The high, nonharmonic modes disappear well before the clear lower tone.
	for i in count:
		var t := float(i) / RATE
		var phase := i * step
		var body := 0.64 * sin(phase) + 0.36 * sin(phase * 1.0031)
		var bloom := 0.26 * sin(phase * 2.002) * exp(-t * decay * 0.6)
		var warmth := 0.22 * sin(phase * 0.5) * smoothstep(0.0, 0.046, t)
		var rim := 0.36 * sin(phase * 2.714) * exp(-t * 9.0)
		var edge := 0.17 * sin(phase * 4.832) * exp(-t * 37.0)
		var envelope := smoothstep(0.0, attack, t) * exp(-t * decay)
		envelope *= smoothstep(0.0, 0.04 * RATE, count - i)
		var value := (body + warmth + bloom + brightness * (rim + edge)) * envelope
		frames[start + i] += level * value
	return self

func render(wet: float = 1.0) -> AudioStreamWAV:
	var pcm := PackedByteArray()
	pcm.resize(frames.size() * 4)
	# Unequal early reflections feed a quieter, cross-coupled pair of
	# echoes. Low-pass each return so the room recedes behind the attack.
	var early_l := roundi(0.043 * RATE)
	var early_r := roundi(0.071 * RATE)
	var late_l := roundi(0.243 * RATE)
	var late_r := roundi(0.319 * RATE)
	var return_tone := Vector2.ZERO
	# Two short all-pass diffusers soften the discrete repetitions. Their
	# delay lengths are coprime to avoid a repeating metallic flutter.
	var first := PackedVector2Array()
	var second := PackedVector2Array()
	first.resize(443)
	second.resize(797)
	for i in frames.size():
		var dry := frames[i]
		var echo := Vector2.ZERO
		if i >= early_l:
			echo.x += frames[i - early_l].y * 0.22
		if i >= early_r:
			echo.y += frames[i - early_r].x * 0.20
		if i >= late_l:
			echo.x += frames[i - late_l].y * 0.43
		if i >= late_r:
			echo.y += frames[i - late_r].x * 0.41
		return_tone = return_tone.lerp(echo, 0.49)
		var a := i % first.size()
		var b := i % second.size()
		var diffuse := first[a] - return_tone * 0.62
		first[a] = return_tone + diffuse * 0.62
		var room := second[b] - diffuse * 0.67
		second[b] = diffuse + room * 0.67
		# Let a little of the first bounce through the diffuse tail.
		var sample := dry + (room + return_tone * 0.24) * wet
		frames[i] = sample
		var fade := smoothstep(0.0, 0.086 * RATE, frames.size() - i)
		pcm.encode_s16(i * 4, roundi(tanh(sample.x * 0.74) * fade * 32767.0))
		pcm.encode_s16(i * 4 + 2, roundi(tanh(sample.y * 0.74) * fade * 32767.0))

	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.stereo = true
	clip.mix_rate = RATE
	clip.data = pcm
	return clip
