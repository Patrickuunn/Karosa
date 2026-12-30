class_name Sfx
extends Node
## Sound effects and music synthesised in code, so the prototype needs no
## audio files. Replace any entry with an Audacity export later:
## `_streams["saw"] = load("res://assets/audio/saw.wav")`.

const RATE := 22050

static var _streams := {}
static var _player_pool: Array[AudioStreamPlayer] = []
static var _loops := {}
static var _root: Node


static func setup(root: Node) -> void:
	_root = root
	_player_pool.clear()
	_loops.clear()


static func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if _root == null or not is_instance_valid(_root):
		return
	var player: AudioStreamPlayer = null
	for p in _player_pool:
		if is_instance_valid(p) and not p.playing:
			player = p
			break
	if player == null:
		if _player_pool.size() >= 12:
			return
		player = AudioStreamPlayer.new()
		_root.add_child(player)
		_player_pool.append(player)
	player.stream = stream(sound)
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


## Starts or stops a looping sound, such as the saw while E is held.
static func loop(sound: String, on: bool, volume_db := 0.0) -> void:
	if _root == null or not is_instance_valid(_root):
		return
	if on and not _loops.has(sound):
		var player := AudioStreamPlayer.new()
		var s: AudioStreamWAV = stream(sound).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = floori(s.data.size() / 2.0)
		player.stream = s
		player.volume_db = volume_db
		_root.add_child(player)
		player.play()
		_loops[sound] = player
	elif not on and _loops.has(sound):
		if is_instance_valid(_loops[sound]):
			_loops[sound].queue_free()
		_loops.erase(sound)


static func set_loop_volume(sound: String, volume_db: float) -> void:
	if _loops.has(sound) and is_instance_valid(_loops[sound]):
		_loops[sound].volume_db = volume_db


static func stream(sound: String) -> AudioStreamWAV:
	if not _streams.has(sound):
		_streams[sound] = _make(sound)
	return _streams[sound]


static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	return s


static func _make(sound: String) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sound)
	var out := PackedFloat32Array()
	var length: float = {"pickup": 0.18, "error": 0.35, "saw": 0.5, "drill": 0.6, "brush": 0.6, "thud": 0.35,
		"screw": 0.12, "horn": 0.7, "cheer": 2.5, "crickets": 2.0, "step": 0.08, "wipeout": 1.0,
		"fanfare": 2.4, "drum": 0.2, "music": 16.0, "click": 0.05, "murmur": 3.0, "cash": 0.5, "aww": 0.7, "whistle": 1.2, "crash": 0.6, "rattle": 0.25,
		"rain": 2.0, "wind": 3.0, "thunder": 2.8, "splash": 0.25, "hiss": 1.0, "horn_old": 0.9, "pop": 0.18}.get(sound, 0.2)
	out.resize(int(RATE * length))
	var smooth := 0.0
	var slow := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var u := t / length
		var v := 0.0
		match sound:
			"pickup":
				v = sin(TAU * (600.0 + 900.0 * u) * t) * (1.0 - u) * 0.5
			"click":
				v = sin(TAU * 1200.0 * t) * (1.0 - u) * 0.4
			"error":
				v = (1.0 if sin(TAU * 140.0 * t) > 0.0 else -1.0) * 0.25 * (1.0 if fmod(t, 0.17) < 0.12 else 0.0)
			"saw":
				var stroke := absf(sin(TAU * 2.0 * t))
				smooth = lerpf(smooth, rng.randf_range(-1, 1), 0.35)
				v = smooth * stroke * 0.6 + sin(TAU * 1800.0 * t) * stroke * 0.05
			"drill":
				v = (sin(TAU * 420.0 * t) + 0.5 * sin(TAU * 840.0 * t + sin(TAU * 31.0 * t))) * 0.22 + rng.randf_range(-0.05, 0.05)
			"brush":
				smooth = lerpf(smooth, rng.randf_range(-1, 1), 0.12)
				v = smooth * (0.5 + 0.5 * sin(TAU * 3.0 * t)) * 0.5
			"thud":
				v = sin(TAU * (90.0 - 50.0 * u) * t) * exp(-u * 6.0) * 0.9 + rng.randf_range(-0.2, 0.2) * exp(-u * 20.0)
			"screw":
				v = rng.randf_range(-1, 1) * exp(-u * 12.0) * 0.5 + sin(TAU * 2400.0 * t) * exp(-u * 30.0) * 0.3
			"horn":
				v = ((1.0 if sin(TAU * 370.0 * t) > 0.0 else -1.0) + (1.0 if sin(TAU * 466.0 * t) > 0.0 else -1.0)) * 0.12 * minf(1.0, (1.0 - u) * 6.0)
			"cheer":
				smooth = lerpf(smooth, rng.randf_range(-1, 1), 0.25)
				var swell := sin(PI * u)
				v = (smooth + sin(TAU * (500.0 + 120.0 * sin(t * 9.0)) * t) * 0.08) * swell * 0.55
			"crickets":
				var chirp := 1.0 if fmod(t, 0.5) < 0.15 and fmod(t * 30.0, 1.0) < 0.5 else 0.0
				v = sin(TAU * 4200.0 * t) * chirp * 0.12
			"step":
				smooth = lerpf(smooth, rng.randf_range(-1, 1), 0.2)
				v = smooth * (1.0 - u) * 0.4
			"wipeout":
				v = rng.randf_range(-1, 1) * exp(-u * 3.0) * 0.6 + sin(TAU * (200.0 - 150.0 * u) * t) * 0.4 * (1.0 - u)
			"drum":
				v = sin(TAU * (120.0 - 60.0 * u) * t) * exp(-u * 5.0) * 0.8
			"fanfare":
				var notes := [523.25, 659.25, 783.99, 1046.5]
				var n := mini(int(u * 6.0), 3)
				var env: float = exp(-fmod(u * 6.0, 1.0) * 1.5) if n < 3 else (1.0 - u) * 2.0
				v = (sin(TAU * notes[n] * t) + 0.3 * sin(TAU * notes[n] * 2.0 * t)) * 0.3 * env
			"music":
				v = _music_sample(t, rng)
			"murmur":
				# Distant, muffled talking: filtered noise shaped into soft
				# syllables, with no beeping tones.
				var noise := rng.randf_range(-1, 1)
				smooth = lerpf(smooth, noise, 0.08)
				var syll := 0.0
				for voice in 3:
					var rate := 2.6 + voice * 0.7
					var phase := fmod(t * rate + voice * 0.41, 1.0)
					var talking := sin(t * (0.9 + voice * 0.31) + voice * 2.0) > 0.0
					syll += (sin(phase * PI) ** 2) * (1.0 if talking else 0.0)
				v = smooth * syll * 0.55 * sin(PI * u)
			"cash":
				v = (sin(TAU * 1568.0 * t) + sin(TAU * 2093.0 * t) * 0.7) * exp(-u * 5.0) * 0.35 * (1.0 if u > 0.15 or u < 0.08 else 0.0)
			"aww":
				# A voice saying "aww": the pitch falls while the vowel moves
				# from "ah" to "oo".
				var pitch := 290.0 - 110.0 * u
				var f1 := lerpf(800.0, 320.0, u)
				var f2 := lerpf(1250.0, 800.0, u)
				var voice := 0.0
				for h in range(1, 14):
					var f := pitch * h
					var gain := exp(-pow((f - f1) / 220.0, 2.0)) + 0.6 * exp(-pow((f - f2) / 300.0, 2.0)) + 0.05
					voice += sin(TAU * f * t + h) * gain / h
				v = voice * minf(u * 12.0, 1.0) * (1.0 - u) * 0.5
			"whistle":
				var trill := 1.0 + 0.04 * sin(TAU * 28.0 * t)
				v = sin(TAU * 2900.0 * trill * t) * (0.35 if fmod(t, 0.5) < 0.38 else 0.0) * (1.0 - u * 0.5)
			"crash":
				smooth = lerpf(smooth, rng.randf_range(-1, 1), 0.6)
				v = smooth * exp(-u * 4.0) * 0.8 + sin(TAU * 70.0 * t) * exp(-u * 8.0) * 0.6
			"rattle":
				v = rng.randf_range(-1, 1) * (0.6 if fmod(t, 0.04) < 0.015 else 0.1) * (1.0 - u) * 0.5
			"rain":
				# Steady hiss of rain with the odd big drop.
				var noise := rng.randf_range(-1, 1)
				smooth = lerpf(smooth, noise, 0.5)
				v = (noise - smooth) * 0.35 + smooth * 0.15
				if rng.randf() < 0.0015:
					slow = 1.0
				slow *= 0.995
				v += sin(TAU * 900.0 * t) * slow * 0.08
			"wind":
				smooth = lerpf(smooth, rng.randf_range(-1, 1), 0.04)
				slow = lerpf(slow, smooth, 0.05)
				v = slow * (0.6 + 0.4 * sin(TAU * u)) * 2.2
			"thunder":
				smooth = lerpf(smooth, rng.randf_range(-1, 1), 0.08 if u > 0.04 else 0.6)
				slow = lerpf(slow, smooth, 0.1)
				var roll := 0.6 + 0.4 * sin(t * 9.0) * sin(t * 2.3)
				v = (slow * 2.5 * roll + smooth * 0.3) * exp(-u * 2.2) * minf(u * 40.0, 1.0)
			"splash":
				var noise := rng.randf_range(-1, 1)
				smooth = lerpf(smooth, noise, 0.3)
				v = (noise - smooth) * 0.5 * exp(-u * 6.0) * minf(u * 30.0, 1.0)
			"hiss":
				var noise := rng.randf_range(-1, 1)
				smooth = lerpf(smooth, noise, 0.6)
				v = (noise - smooth) * 0.45 * minf(u * 8.0, 1.0) * minf((1.0 - u) * 6.0, 1.0)
			"horn_old":
				# A tired jeepney air horn: low and a little out of tune.
				var wobble := 1.0 + 0.01 * sin(TAU * 6.0 * t)
				var saw_a := fmod(220.0 * wobble * t, 1.0) * 2.0 - 1.0
				var saw_b := fmod(262.0 * wobble * t, 1.0) * 2.0 - 1.0
				v = (saw_a + saw_b) * 0.16 * minf(u * 15.0, 1.0) * minf((1.0 - u) * 8.0, 1.0)
			"pop":
				v = rng.randf_range(-1, 1) * exp(-u * 18.0) * 0.8 + sin(TAU * 70.0 * t) * exp(-u * 10.0) * 0.5
		out[i] = v
	return _wav(out)


## A marching-band style fiesta loop: bass drum, snare, bells on a
## pentatonic tune (in the spirit of kulintang gongs) and a lyre line.
static func _music_sample(t: float, rng: RandomNumberGenerator) -> float:
	var beat := 60.0 / 118.0
	var b := fmod(t, beat) / beat
	var bar := int(t / (beat * 4.0)) % 4
	var beat_in_bar := int(t / beat) % 4
	var v := 0.0
	# Bass drum on 1 and 3, snare on 2 and 4.
	if beat_in_bar % 2 == 0:
		v += sin(TAU * (80.0 - 40.0 * b) * b * beat) * exp(-b * 8.0) * 0.55
	else:
		v += rng.randf_range(-1, 1) * exp(-b * 10.0) * 0.22
	# Gong melody on eighth notes.
	var tune := [0, 2, 4, 2, 5, 4, 2, 0, 0, 2, 4, 5, 7, 5, 4, 2, 4, 5, 7, 9, 7, 5, 4, 2, 0, 2, 4, 2, 0, -3, 0, 0]
	var eighth := int(t / (beat / 2.0)) % tune.size()
	var e := fmod(t, beat / 2.0) / (beat / 2.0)
	var semis := [0, 2, 4, 7, 9]
	var step: int = tune[eighth]
	var octave := floori(step / 5.0)
	var freq := 392.0 * pow(2.0, (semis[posmod(step, 5)] + 12 * octave) / 12.0)
	v += (sin(TAU * freq * t) + 0.4 * sin(TAU * freq * 2.76 * t) * exp(-e * 6.0)) * exp(-e * 3.0) * 0.18
	# Bass line.
	var roots := [196.0, 220.0, 174.61, 196.0]
	v += sin(TAU * roots[bar] / 2.0 * t) * 0.12 * (1.0 - b * 0.5)
	return v
