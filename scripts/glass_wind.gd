extends RefCounted
class_name GlassWind

# Bake a stereo draft once. The low sample rate is sufficient for the soft
# filtered air and keeps the loop small enough for the browser sample player.
const RATE := 12000
const FRAMES := RATE * 16
const OVERLAP := RATE

static func render(taper_ends: bool = OS.has_feature("web")) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 0xAB1E
	var air := Vector2.ZERO
	var low := Vector2.ZERO
	var rumble := Vector2.ZERO
	var hollow := Vector2.ZERO
	var velocity := Vector2.ZERO
	# Web's sample player schedules the next pass after the ended event.
	# Ease into a lull so a delayed restart never cuts across a waveform.
	var overlap := 0 if taper_ends else OVERLAP
	var start := PackedVector2Array()
	start.resize(overlap)
	var pcm := PackedByteArray()
	pcm.resize(FRAMES * 4)
	for i in FRAMES + overlap:
		var phase := TAU * i / FRAMES
		var swell := 0.61 + 0.21 * sin(phase * 3.0) + 0.13 * sin(phase * 5.0 + 0.7)
		var noise := Vector2(rng.randf(), rng.randf()) - Vector2(0.5, 0.5)
		air = air.lerp(noise, 0.23 + 0.18 * swell)
		low = low.lerp(air, 0.12)
		rumble = rumble.lerp(low, 0.042)
		# A pair of lightly resonating air columns tuned to D3 and A3.
		var step := Vector2(146.83, 220.0) * (TAU / RATE)
		velocity += step * (low - hollow - velocity * 0.085)
		hollow += step * velocity
		var wind := (low - rumble) * (0.8 + swell) + air * swell * 0.28
		wind += hollow * (0.15 + 0.12 * sin(phase * 2.0 - 0.8))
		wind += Vector2(wind.y, wind.x) * 0.32
		if i < overlap:
			start[i] = wind
			continue
		if taper_ends:
			wind *= smoothstep(0.0, RATE * 0.85, mini(i, FRAMES - 1 - i))
		elif i >= FRAMES:
			# Fold the filter warm-up under the last second for continuous native playback.
			var angle := smoothstep(0.0, OVERLAP, i - FRAMES) * PI * 0.5
			wind = wind * cos(angle) + start[i - FRAMES] * sin(angle)
		var offset := (i - overlap) * 4
		pcm.encode_s16(offset, roundi(clampf(wind.x * 1.5, -1.0, 1.0) * 32767.0))
		pcm.encode_s16(offset + 2, roundi(clampf(wind.y * 1.5, -1.0, 1.0) * 32767.0))

	var loop := AudioStreamWAV.new()
	loop.format = AudioStreamWAV.FORMAT_16_BITS
	loop.stereo = true
	loop.mix_rate = RATE
	loop.data = pcm
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = FRAMES
	return loop
