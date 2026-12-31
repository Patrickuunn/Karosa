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
static var _spatial_pool: Array[AudioStreamPlayer3D] = []


static func setup(root: Node) -> void:
	_root = root
	_player_pool.clear()
	_spatial_pool.clear()
	_loops.clear()
	_music_player = null
	_music_track = ""
	_holds.clear()
	_cue_player = null
	_cue_wanted = ""
	# Make the short cue tracks ahead of time, in the background.
	for track: String in ["transition", "cutscene"]:
		_prepare(track)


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
		"rain": 2.0, "wind": 3.0, "thunder": 2.8, "splash": 0.25, "hiss": 1.0, "horn_old": 0.9, "torotot": 0.8, "pop": 0.18,
		"talk0": 1.4, "talk1": 1.6, "talk2": 1.2, "talk3": 1.5, "excuse": 1.0, "scream": 1.3, "sting": 1.6, "laugh": 2.0, "screech": 1.1}.get(sound, 0.2)
	if sound.begins_with("talk"):
		return _wav(_babble(int(sound.substr(4)), length))
	if sound == "excuse":
		return _wav(_excuse_me())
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
			"torotot":
				# A paper party horn: a buzzy reed that wobbles and rises.
				var reed := 330.0 * (1.0 + 0.25 * u) * (1.0 + 0.03 * sin(TAU * 7.0 * t))
				var buzz := fmod(reed * t, 1.0) * 2.0 - 1.0
				var env := minf(1.0, t * 30.0) * minf(1.0, (1.0 - u) * 5.0)
				v = (buzz * 0.18 + (1.0 if sin(TAU * reed * 2.0 * t) > 0.0 else -1.0) * 0.05) * env
			"horn_old":
				# A tired jeepney air horn: low and a little out of tune.
				var wobble := 1.0 + 0.01 * sin(TAU * 6.0 * t)
				var saw_a := fmod(220.0 * wobble * t, 1.0) * 2.0 - 1.0
				var saw_b := fmod(262.0 * wobble * t, 1.0) * 2.0 - 1.0
				v = (saw_a + saw_b) * 0.16 * minf(u * 15.0, 1.0) * minf((1.0 - u) * 8.0, 1.0)
			"scream":
				# A shrill rising shriek with a ragged edge.
				var pitch := 700.0 + 500.0 * minf(u * 3.0, 1.0) + 60.0 * sin(TAU * 11.0 * t)
				var noise := rng.randf_range(-1, 1)
				smooth = lerpf(smooth, noise, 0.5)
				v = (_formant(t, pitch, 900.0, 2600.0) * 0.7 + (noise - smooth) * 0.35) * minf(u * 20.0, 1.0) * (1.0 - u) * 0.9
			"sting":
				# A horror-movie hit: a loud dissonant cluster that rings out.
				var hit := exp(-u * 3.0)
				for f: float in [55.0, 58.3, 110.0, 155.6, 233.1, 466.2, 659.3]:
					v += sin(TAU * f * t + f) * 0.11
				smooth = lerpf(smooth, rng.randf_range(-1, 1), 0.3)
				v = v * hit + smooth * exp(-u * 18.0) * 0.6
			"laugh":
				# A deep, slow "HOH... HOH... HOH".
				var beat := fmod(t, 0.4) / 0.4
				var on := 1.0 if beat < 0.55 else 0.0
				v = _formant(t, 85.0 - 15.0 * u, 500.0, 850.0) * on * sin(PI * minf(beat / 0.55, 1.0)) * (1.0 - u * 0.6) * 0.9
			"screech":
				var pitch := 1800.0 - 900.0 * u + 200.0 * sin(TAU * 7.0 * t)
				v = (sin(TAU * pitch * t) * 0.4 + rng.randf_range(-0.3, 0.3)) * minf(u * 10.0, 1.0) * (1.0 - u)
			"pop":
				v = rng.randf_range(-1, 1) * exp(-u * 18.0) * 0.8 + sin(TAU * 70.0 * t) * exp(-u * 10.0) * 0.5
		out[i] = v
	return _wav(out)


## A voice: harmonics of `pitch` shaped by two formants (the vowel).
static func _formant(t: float, pitch: float, f1: float, f2: float) -> float:
	var voice := 0.0
	for h in range(1, 12):
		var f := pitch * h
		var gain := exp(-pow((f - f1) / 200.0, 2.0)) + 0.6 * exp(-pow((f - f2) / 280.0, 2.0)) + 0.04
		voice += sin(TAU * f * t + h) * gain / h
	return voice


const VOWELS := [[750.0, 1200.0], [500.0, 1800.0], [300.0, 2250.0], [480.0, 850.0], [330.0, 900.0]]


## Far-off chatter: made-up syllables with a natural rise and fall, never
## words, at a different pitch for each of the four voices.
static func _babble(voice: int, length: float) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + voice
	var base: float = [125.0, 210.0, 160.0, 240.0][voice % 4]
	var out := PackedFloat32Array()
	out.resize(int(RATE * length))
	var t0 := 0.05
	while t0 < length - 0.2:
		var dur := rng.randf_range(0.09, 0.17)
		var vowel: Array = VOWELS[rng.randi() % VOWELS.size()]
		var bend := rng.randf_range(-0.12, 0.12)
		var start := int(t0 * RATE)
		for i in int(dur * RATE):
			var t := float(i) / RATE
			var u := t / dur
			var pitch := base * (1.0 + bend * u) * (1.0 + 0.1 * sin(t0 * 2.0))
			if start + i < out.size():
				out[start + i] += _formant(t0 + t, pitch, vowel[0], vowel[1]) * sin(PI * u) * 0.35
		t0 += dur + (rng.randf_range(0.18, 0.35) if rng.randf() < 0.2 else rng.randf_range(0.01, 0.05))
	return out


## "Excuse me po!", said quickly.
static func _excuse_me() -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var out := PackedFloat32Array()
	out.resize(int(RATE * 1.0))
	# [start, length, kind, f1 from, f2 from, f1 to, f2 to]: kind 0 voiced,
	# 1 hiss (s), 2 click (k/p), 3 buzz (z), 4 hum (m).
	var parts := [
		[0.02, 0.11, 0, 550.0, 1750.0, 520.0, 1800.0],
		[0.13, 0.03, 2, 0.0, 0.0, 0.0, 0.0],
		[0.16, 0.09, 1, 0.0, 0.0, 0.0, 0.0],
		[0.25, 0.03, 2, 0.0, 0.0, 0.0, 0.0],
		[0.28, 0.15, 0, 300.0, 2200.0, 330.0, 900.0],
		[0.43, 0.06, 3, 0.0, 0.0, 0.0, 0.0],
		[0.49, 0.06, 4, 250.0, 1000.0, 250.0, 1000.0],
		[0.55, 0.14, 0, 280.0, 2300.0, 290.0, 2250.0],
		[0.74, 0.03, 2, 0.0, 0.0, 0.0, 0.0],
		[0.77, 0.17, 0, 470.0, 850.0, 450.0, 800.0],
	]
	var smooth := 0.0
	for part: Array in parts:
		var start := int(part[0] * RATE)
		var n := int(part[1] * RATE)
		for i in n:
			var t := float(start + i) / RATE
			var u := float(i) / n
			var pitch := 215.0 * (1.08 - 0.15 * t)
			var v := 0.0
			match int(part[2]):
				0:
					v = _formant(t, pitch, lerpf(part[3], part[5], u), lerpf(part[4], part[6], u)) * sin(PI * minf(u * 1.6, 1.0)) * 0.5
				1:
					var noise := rng.randf_range(-1, 1)
					smooth = lerpf(smooth, noise, 0.7)
					v = (noise - smooth) * 0.25 * sin(PI * u)
				2:
					v = rng.randf_range(-1, 1) * exp(-u * 8.0) * 0.3
				3:
					v = (_formant(t, pitch, 250.0, 1600.0) * 0.25 + rng.randf_range(-0.12, 0.12)) * sin(PI * u)
				4:
					v = _formant(t, pitch, 250.0, 1000.0) * 0.25 * sin(PI * u)
			if start + i < out.size():
				out[start + i] += v
	return out


## Plays a sound from a spot in the world, quieter with distance.
static func play_at(sound: String, at: Vector3, volume_db := 0.0, pitch := 1.0) -> void:
	if _root == null or not is_instance_valid(_root) or not _root.is_inside_tree():
		return
	var player: AudioStreamPlayer3D = null
	for p in _spatial_pool:
		if is_instance_valid(p) and not p.playing:
			player = p
			break
	if player == null:
		if _spatial_pool.size() >= 8:
			return
		player = AudioStreamPlayer3D.new()
		player.unit_size = 4.0
		player.max_distance = 30.0
		_root.add_child(player)
		_spatial_pool.append(player)
	player.global_position = at
	player.stream = stream(sound)
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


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


# --- Background music ---
# Two original loops made in code. "day": a rondalla-style tune with a
# strummed guitar, a tremolo bandurria melody, bass and light percussion.
# "night": the same mood slowed down, with soft arpeggios, a flute and a gong.

const MUSIC_VERSION := 1
const CHORDS := {
	"G": [55, 59, 62, 67], "D": [50, 57, 62, 66], "Em": [52, 59, 64, 67], "C": [48, 55, 60, 64],
	"Am": [45, 52, 57, 60], "B7": [47, 54, 59, 63],
}
const DAY_CHORDS := ["G", "D", "Em", "C", "G", "C", "D", "G", "Em", "C", "G", "D", "C", "D", "G", "G"]
## Four quarter notes per bar (MIDI numbers, -1 is a rest).
const DAY_TUNE := [[71, 74, 79, 76], [74, 69, 66, 69], [71, 67, 71, 74], [76, 72, 67, 72],
	[71, 74, 79, 81], [79, 76, 72, 76], [74, 78, 81, 78], [79, 74, 79, -1],
	[76, 79, 76, 71], [72, 76, 79, 76], [74, 71, 67, 71], [69, 74, 78, 74],
	[76, 72, 76, 79], [78, 74, 69, 74], [71, 67, 71, 74], [79, -1, -1, -1]]
const NIGHT_CHORDS := ["Em", "C", "G", "D", "Em", "C", "Am", "B7", "Em", "C", "G", "D", "C", "D", "Em", "Em"]
## Two half notes per bar.
const NIGHT_TUNE := [[71, 67], [72, 76], [74, 71], [69, 66], [71, 74], [76, 72], [72, 69], [71, -1],
	[79, 76], [76, 72], [74, 79], [78, 74], [76, 72], [74, 78], [76, -1], [-1, -1]]

## A second player for short cues over the music: the black-screen day
## cards ("transition") and the derby and race intros ("cutscene").
static var _cue_player: AudioStreamPlayer
## The cue asked for while it was still being made (it starts when ready).
static var _cue_wanted := ""
static var _cue_offset := 0.0

## Tests turn music off so they run fast.
static var music_enabled := true
static var _music_player: AudioStreamPlayer
static var _music_track := ""
static var _rendering := {}
## Reasons the music is silenced right now ("pause", "fade" ...).
static var _holds := {}


## Plays a background track on repeat, fading out the old one. The first
## time, the track is made on a background thread and saved to disk.
static func music(track: String) -> void:
	if not music_enabled or _root == null or not is_instance_valid(_root) or track == _music_track:
		return
	_music_track = track
	var key := "music_" + track
	if _streams.has(key):
		_start_music(track)
		return
	var cached := "user://music_%s_v%d.res" % [track, MUSIC_VERSION]
	if ResourceLoader.exists(cached):
		var loaded: Resource = load(cached)
		if loaded is AudioStreamWAV:
			_streams[key] = loaded
			_start_music(track)
			return
	if _rendering.has(track):
		return
	_rendering[track] = true
	WorkerThreadPool.add_task(func() -> void:
		var made := render_music(track)
		_music_ready.call_deferred(track, made))


## Renders (or loads) a track without playing it.
static func _prepare(track: String) -> void:
	if not music_enabled or _streams.has("music_" + track) or _rendering.has(track):
		return
	var cached := "user://music_%s_v%d.res" % [track, MUSIC_VERSION]
	if ResourceLoader.exists(cached):
		var loaded: Resource = load(cached)
		if loaded is AudioStreamWAV:
			_streams["music_" + track] = loaded
			return
	_rendering[track] = true
	WorkerThreadPool.add_task(func() -> void:
		var made := render_music(track)
		_music_ready.call_deferred(track, made))


## Plays a cue track over (held) music. It fades out by itself or with stop_cue.
static func cue(track: String, volume_offset := 0.0) -> void:
	if not music_enabled or _root == null or not is_instance_valid(_root) or not _root.is_inside_tree():
		return
	_cue_wanted = track
	_cue_offset = volume_offset
	if not _streams.has("music_" + track):
		_prepare(track)
		hold_music("cue", true)
		return
	if _cue_player and is_instance_valid(_cue_player):
		var old := _cue_player
		var fade := old.create_tween()
		fade.tween_property(old, "volume_db", -60.0, 0.2)
		fade.tween_callback(old.queue_free)
	# Only the cue plays: the background music waits until it's over.
	hold_music("cue", true)
	var player := AudioStreamPlayer.new()
	player.stream = _streams["music_" + track]
	player.volume_db = music_db() + volume_offset
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	_root.add_child(player)
	player.play()
	_cue_player = player


static func stop_cue(seconds := 0.8) -> void:
	_cue_wanted = ""
	hold_music("cue", false)
	if _cue_player and is_instance_valid(_cue_player):
		var old := _cue_player
		var fade := old.create_tween()
		fade.tween_property(old, "volume_db", -60.0, seconds)
		fade.tween_callback(old.queue_free)
	_cue_player = null


static func _music_ready(track: String, made: AudioStreamWAV) -> void:
	_rendering.erase(track)
	_streams["music_" + track] = made
	ResourceSaver.save(made, "user://music_%s_v%d.res" % [track, MUSIC_VERSION])
	if track == _music_track:
		_start_music(track)
	if track == _cue_wanted:
		cue(track, _cue_offset)


static func music_db() -> float:
	return linear_to_db(maxf(Settings.music_volume, 0.001)) - 8.0


static func _start_music(track: String) -> void:
	if _root == null or not is_instance_valid(_root) or not _root.is_inside_tree():
		return
	if _music_player and is_instance_valid(_music_player):
		var old := _music_player
		var fade := old.create_tween()
		fade.tween_property(old, "volume_db", -50.0, 2.0)
		fade.tween_callback(old.queue_free)
	var player := AudioStreamPlayer.new()
	player.stream = _streams["music_" + track]
	player.volume_db = -50.0
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	_root.add_child(player)
	player.play()
	_music_player = player
	if music_held():
		player.stream_paused = true
	else:
		_fade_music(player, music_db(), 2.5)


static func update_music_volume() -> void:
	if _music_player and is_instance_valid(_music_player) and not music_held():
		_music_player.volume_db = music_db()


## Silences the background music for a reason (the pause menu, a fade to
## black) and brings it back once no reason is left.
static func hold_music(reason: String, on: bool) -> void:
	var was := music_held()
	if on:
		_holds[reason] = true
	else:
		_holds.erase(reason)
	if music_held() == was or _music_player == null or not is_instance_valid(_music_player):
		return
	var player := _music_player
	if music_held():
		var fade := _fade_music(player, -60.0, 0.35)
		fade.tween_callback(func() -> void:
			if is_instance_valid(player) and music_held():
				player.stream_paused = true)
	else:
		player.stream_paused = false
		_fade_music(player, music_db(), 0.8)


static func music_held() -> bool:
	return not _holds.is_empty()


## True while a background track is audible (tests use this).
static func music_playing() -> bool:
	return _music_player != null and is_instance_valid(_music_player) and _music_player.playing and not _music_player.stream_paused


static func _fade_music(player: AudioStreamPlayer, to_db: float, seconds: float) -> Tween:
	var old: Variant = player.get_meta("fade", null)
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	var tween := player.create_tween()
	tween.tween_property(player, "volume_db", to_db, seconds)
	player.set_meta("fade", tween)
	return tween


static func stop_music() -> void:
	if _music_player and is_instance_valid(_music_player):
		_music_player.queue_free()
	_music_player = null
	_music_track = ""


static func _midi(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


## A plucked string into `out`, wrapping round so the loop is seamless.
static func _pluck(out: PackedFloat32Array, at: float, freq: float, dur: float, amp: float, bright := 1.0) -> void:
	var start := int(at * RATE)
	var size := out.size()
	var decay := 6.0 / dur
	for i in int(dur * RATE):
		var t := float(i) / RATE
		var w := TAU * freq * t
		var v := sin(w) + bright * (0.5 * sin(2.0 * w) * exp(-t * 8.0) + 0.3 * sin(3.0 * w) * exp(-t * 14.0))
		out[(start + i) % size] += v * exp(-t * decay) * amp * minf(t * 400.0, 1.0)


## A soft breathy flute note with vibrato.
static func _flute(out: PackedFloat32Array, at: float, freq: float, dur: float, amp: float) -> void:
	var start := int(at * RATE)
	var size := out.size()
	for i in int(dur * RATE):
		var t := float(i) / RATE
		var env := minf(t / 0.15, 1.0) * minf((dur - t) / 0.3, 1.0)
		var w := TAU * freq * t + 0.3 * sin(TAU * 5.0 * t)
		out[(start + i) % size] += (sin(w) + 0.2 * sin(2.0 * w)) * env * amp


static func render_music(track: String) -> AudioStreamWAV:
	if track in ["transition", "cutscene", "race"]:
		return _render_cue(track)
	var night := track == "night"
	var beat := 60.0 / (72.0 if night else 104.0)
	var bars := 16
	var out := PackedFloat32Array()
	out.resize(int(bars * 4 * beat * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var chords: Array = NIGHT_CHORDS if night else DAY_CHORDS
	for bar in bars:
		var chord: Array = CHORDS[chords[bar]]
		var t0 := bar * 4 * beat
		if night:
			# Bass, a slow guitar arpeggio, a flute tune and a gong every two bars.
			_pluck(out, t0, _midi(chord[0] - 12), beat * 4.0, 0.16, 0.3)
			var pattern := [0, 1, 2, 3, 2, 1, 2, 1]
			for k in 8:
				_pluck(out, t0 + k * beat * 0.5, _midi(chord[pattern[k]]), 1.2, 0.08, 0.6)
			var tune: Array = NIGHT_TUNE[bar]
			for k in 2:
				if tune[k] >= 0:
					_flute(out, t0 + k * beat * 2.0, _midi(tune[k]), beat * 1.9, 0.06)
			if bar % 2 == 0:
				for partial: float in [1.0, 2.76, 5.4]:
					_pluck(out, t0, 98.0 * partial, 3.0, 0.05 / partial, 0.0)
		else:
			# Bass on 1 and 3, a strum on every beat, tremolo melody, percussion.
			_pluck(out, t0, _midi(chord[0] - 12), beat * 1.8, 0.22, 0.4)
			_pluck(out, t0 + beat * 2.0, _midi(chord[1] - 12), beat * 1.8, 0.18, 0.4)
			for k in 4:
				var down := k % 2 == 0
				for n in 4:
					var string := n if down else 3 - n
					_pluck(out, t0 + k * beat + n * 0.012, _midi(chord[string]), 0.45, 0.07 if down else 0.045)
				# Off-beat up-strum, lighter.
				for n in 3:
					_pluck(out, t0 + (k + 0.5) * beat + n * 0.01, _midi(chord[3 - n]), 0.3, 0.03)
			var tune: Array = DAY_TUNE[bar]
			for k in 4:
				if tune[k] < 0:
					continue
				for r in 4:
					_pluck(out, t0 + (k + r * 0.25) * beat, _midi(tune[k]), 0.14, 0.11 if r == 0 else 0.07, 1.2)
			for k in 8:
				var at := int((t0 + k * beat * 0.5) * RATE)
				for i in int(0.04 * RATE):
					out[(at + i) % out.size()] += rng.randf_range(-1, 1) * (0.06 if k % 2 else 0.03) * (1.0 - i / (0.04 * RATE))
			var drum := int(t0 * RATE)
			for i in int(0.3 * RATE):
				var t := float(i) / RATE
				out[(drum + i) % out.size()] += sin(TAU * (90.0 - 120.0 * t) * t) * exp(-t * 12.0) * 0.25
	var peak := 0.0
	for v in out:
		peak = maxf(peak, absf(v))
	var gain := 0.85 / maxf(peak, 0.001)
	for i in out.size():
		out[i] *= gain
	var made := _wav(out)
	made.loop_mode = AudioStreamWAV.LOOP_FORWARD
	made.loop_end = out.size()
	return made


## The extra tracks:
## "transition": a slow music-box and kulintang (gong) phrase for the day cards.
## "cutscene": marching drums and a bold tremolo tune for the derby and race intros.
## "race": a fast driving loop with a bass riff for the Grand Prix.
static func _render_cue(track: String) -> AudioStreamWAV:
	var bpm: float = {"transition": 84.0, "cutscene": 118.0, "race": 140.0}[track]
	var beat := 60.0 / bpm
	var bars := 4 if track == "transition" else 8
	var out := PackedFloat32Array()
	out.resize(int(bars * 4 * beat * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(track)
	var progression: Array = ["C", "Am", "G", "C"] if track == "transition" else ["Am", "C", "G", "Em", "Am", "C", "D", "B7"] if track == "cutscene" else ["Em", "C", "D", "B7", "Em", "C", "D", "Em"]
	for bar in bars:
		var chord: Array = CHORDS[progression[bar % progression.size()]]
		var t0 := bar * 4 * beat
		match track:
			"transition":
				# Music box arpeggio, two octaves up, and a soft gong on beat 1.
				for k in 8:
					_pluck(out, t0 + k * beat * 0.5, _midi(chord[[0, 2, 1, 3, 2, 1, 3, 2][k]] + 24), 1.4, 0.07, 1.6)
				for partial: float in [1.0, 2.4, 4.1]:
					_pluck(out, t0, _midi(chord[0] + 12) * partial, 2.2, 0.06 / partial, 0.0)
				_flute(out, t0 + beat, _midi(chord[3] + 12), beat * 2.5, 0.025)
			"cutscene":
				# Bass drum on every beat, snare on 2 and 4, bass and a tremolo tune.
				for k in 4:
					var at := int((t0 + k * beat) * RATE)
					for i in int(0.25 * RATE):
						var t := float(i) / RATE
						out[(at + i) % out.size()] += sin(TAU * (70.0 - 80.0 * t) * t) * exp(-t * 14.0) * 0.35
						if k % 2 == 1 and i < int(0.12 * RATE):
							out[(at + i) % out.size()] += rng.randf_range(-1, 1) * exp(-t * 30.0) * 0.18
				_pluck(out, t0, _midi(chord[0] - 12), beat * 2.0, 0.25, 0.5)
				_pluck(out, t0 + beat * 2.0, _midi(chord[0] - 12), beat * 2.0, 0.22, 0.5)
				for k in 4:
					var note: int = chord[[3, 2, 3, 1][k]] + 12
					for r in 4:
						_pluck(out, t0 + (k + r * 0.25) * beat, _midi(note), 0.13, 0.1 if r == 0 else 0.06, 1.4)
			"race":
				# Driving eighth-note bass riff, off-beat strums and hi-hats.
				for k in 8:
					_pluck(out, t0 + k * beat * 0.5, _midi(chord[0] - 12 + (7 if k % 4 == 3 else 0)), beat * 0.45, 0.22, 0.8)
					var at := int((t0 + k * beat * 0.5) * RATE)
					for i in int(0.03 * RATE):
						out[(at + i) % out.size()] += rng.randf_range(-1, 1) * 0.05 * (1.0 - i / (0.03 * RATE))
				for k in 4:
					for n in 4:
						_pluck(out, t0 + (k + 0.5) * beat + n * 0.01, _midi(chord[n]), 0.25, 0.05)
					var kick := int((t0 + k * beat) * RATE)
					for i in int(0.2 * RATE):
						var t := float(i) / RATE
						out[(kick + i) % out.size()] += sin(TAU * (80.0 - 100.0 * t) * t) * exp(-t * 16.0) * 0.3
				var tune := [chord[3] + 12, chord[2] + 12, chord[3] + 12, chord[1] + 12]
				for k in 4:
					_pluck(out, t0 + k * beat, _midi(tune[k]), beat * 0.9, 0.08, 1.2)
	var peak := 0.0
	for v in out:
		peak = maxf(peak, absf(v))
	var gain := 0.8 / maxf(peak, 0.001)
	for i in out.size():
		out[i] *= gain
	var made := _wav(out)
	made.loop_mode = AudioStreamWAV.LOOP_FORWARD
	made.loop_end = out.size()
	return made
