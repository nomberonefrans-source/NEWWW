class_name Foley
extends Node
## Short, non-musical procedural effects. Build once per application, never in the physics loop.

const RATE := 24000
const VOICES := 14
var clips := {}
var music: AudioStreamPlayer
var current: GameSession
var _battle_until := 0
var _track_level := -21.0
var _duck := 0.0
var pool: Array[AudioStreamPlayer] = []
var _next := 0
var _charge_ticks := 0
var _pending: Array[int] = []

func _ready() -> void:
	for i in range(VOICES):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		pool.append(voice)
	# Resonant metal, scrape, air valve and soft impacts use different noise mixtures.
	_metal(&"line_l", 648, 0.16, 0.25, -0.35)
	_metal(&"line_r", 648, 0.16, 0.25, 0.35)
	_metal(&"bead1", 817, 0.21, 0.085)
	_metal(&"bead2", 1173, 0.19, 0.079)
	_metal(&"bead3", 1610, 0.25, 0.067)
	_metal(&"bead4", 1851, 0.16, 0.062)
	_metal(&"parry", 1494, 0.22, 0.29)
	_metal(&"click", 2041, 0.043, 0.35)
	_metal(&"knock", 461, 0.25, 0.29, -0.18)
	_metal(&"reply", 314, 0.29, 0.2, 0.29)
	_metal(&"servo", 142, 0.49, 0.39)
	_metal(&"fire", 114, 0.18, 0.7)
	_metal(&"hit", 375, 0.12, 0.54)
	_metal(&"step", 83, 0.12, 0.49)
	_metal(&"warning", 1052, 0.38, 0.26)
	_air(&"bellows", 0.32, 0.57, 0.009)
	_metal(&"lancet", 184, 0.38, 0.38)
	_air(&"brine", 0.22, 0.14, 0.072)
	_metal(&"choir", 88, 0.51, 0.55)
	_metal(&"breaker", 311, 0.28, 0.58)
	_air(&"crash", 0.39, 0.31, 0.021)
	_metal(&"hook", 537, 0.14, 0.58)
	_air(&"dash", 0.28, 0.18, 0.14)
	_air(&"snap", 0.39, 0.44, 0.01)
	_air(&"project", 0.21, 0.21, 0.055)
	music = AudioStreamPlayer.new()
	music.name = "Floodgate"
	music.stream = preload("res://audio/floodgate.ogg")
	music.bus = &"Music"
	music.volume_db = _track_level
	add_child(music)
	if AudioServer.get_driver_name() != "Dummy" or not Engine.get_write_movie_path().is_empty():
		music.play()

func _metal(key: StringName, rate: float, seconds: float, grit: float, pan := 0.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(rate)
	var length := ceili(RATE * seconds)
	var samples := PackedByteArray()
	samples.resize(length * 4)
	for i in range(length):
		var t := float(i) / RATE
		var x := t / seconds
		var phase := t * rate * TAU
		var ring := sin(phase) * 0.42 + sin(phase * 2.432) * 0.25 + sin(phase * 3.708) * 0.14
		var noise := rng.randf_range(-1, 1)
		var value := ring * (1 - grit) * exp(-5.2 * x) + noise * grit * exp(-19 * x)
		value *= minf(1, t * 1900) * (1 - x)
		samples.encode_s16(i * 4, roundi(29000 * value * (1.0 - maxf(pan, 0))))
		samples.encode_s16(i * 4 + 2, roundi(29000 * value * (1.0 + minf(pan, 0))))
	_store(key, samples, true)

func _air(key: StringName, seconds: float, width: float, attack: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1700
	var length := ceili(RATE * seconds)
	var samples := PackedByteArray()
	samples.resize(length * 2)
	var noise := 0.0
	for i in range(length):
		var x := float(i) / length
		var amp := minf(1.0, x / attack) * exp(-5 * x)
		noise = lerpf(noise, rng.randf_range(-1.0, 1.0), width * (1.0 - 0.7 * x))
		var value := (noise + 0.4 * sin(5.4 * sqrt(x) * TAU)) * amp
		samples.encode_s16(i * 2, roundi(24800 * value))
	_store(key, samples, false)

func _store(key: StringName, bytes: PackedByteArray, stereo: bool) -> void:
	var sound := AudioStreamWAV.new()
	sound.mix_rate = RATE
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.stereo = stereo
	sound.data = bytes
	clips[key] = sound

func play(key: StringName, bus: StringName = &"Machinery", level := -7.0) -> void:
	# A simulated run can complete hundreds of ticks before the dummy mixer advances.
	if AudioServer.get_driver_name() == "Dummy" and Engine.get_write_movie_path().is_empty():
		return
	var voice := pool[_next]
	_next = (_next + 1) % pool.size()
	voice.stream = clips[key]
	voice.volume_db = level
	voice.bus = bus
	voice.play()

func attach(game: GameSession) -> void:
	current = game
	_battle_until = 0
	for voice in pool:
		voice.stop()
	_pending.clear()
	_charge_ticks = 0
	game.cue.connect(_cue)
	game.field.cable_created.connect(_line)
	game.field.charge_changed.connect(_charge)
	game.field.snapped.connect(_snap)
	game.field.empty_click.connect(_click)
	game.weapon.fired.connect(_fire)
	game.weapon.marked.connect(_mark)
	game.weapon.switched.connect(_switch)
	game.suit.hurt.connect(_hurt)
	game.palm.deflected.connect(_parry)

func advance(tick: int, walking: bool, speech := false) -> void:
	var fighting := not current.enemies.is_empty()
	if fighting:
		_battle_until = tick + 180
	var goal := -9.0 if tick < _battle_until else -21.0
	if current.stage == "FREE":
		goal = minf(goal, -12.0)
	if current.stage == "L03C" or current.meter.multiplier >= 2.0:
		goal = -7.0
	_track_level = move_toward(_track_level, goal, 0.5 if goal > _track_level else 0.11)
	_duck = move_toward(_duck, -5.0 if speech else 0.0, 1.0 if speech else 0.24)
	music.volume_db = _track_level + _duck
	if tick in [1, 15, 29] and current.stage in ["L01A", "L02A"]:
		play(&"knock", &"Machinery", -6)
	elif tick == 71 and current.stage == "L01A":
		play(&"reply", &"Machinery", -4)
	if not _pending.is_empty() and tick >= _charge_ticks:
		play(StringName("bead%d" % _pending.pop_front()), &"Weapon", -4)
		_charge_ticks = tick + 3
	if walking and tick % 17 == 0:
		play(&"step", &"Ambience", -14)

func _cue(event: StringName, _at: Vector3) -> void:
	match event:
		&"knock", &"reply": play(event, &"Machinery", -4)
		&"project": play(&"project", &"Machinery", -6)
		&"hook": play(&"hook", &"Weapon", -2)
		&"slam", &"weight", &"wreck", &"resonate": play(&"crash", &"Machinery", -3)
		&"supply", &"note", &"reveal", &"engage": play(&"bead3", &"UI", -4)
		&"launch": play(&"dash", &"Machinery", -4)
		&"dash": play(&"dash", &"Weapon", -5)
		&"lock", &"brake", &"override", &"clear": play(&"servo", &"Machinery", -4)
		&"pickup": play(&"line_r", &"UI")
		&"land": play(&"step", &"Ambience")
		&"port", &"windup": play(&"warning", &"Threat", -3)
		&"hit": play(&"hit", &"Weapon", -5)
		&"reject": play(&"click", &"UI", -4)

func _line(id: int, _a: Vector3, _b: Vector3, _end: int) -> void:
	play(&"line_l" if id % 2 else &"line_r", &"Weapon", -6)

func _charge(_id: int, count: int, _training: bool) -> void:
	_pending.append(count)

func _fire(_at: Vector3, _normal: Vector3) -> void:
	var id := current.weapon.slot
	var keys := [&"click", &"fire", &"bellows", &"lancet", &"brine", &"choir", &"breaker"]
	play(keys[id], &"Weapon", -2)
	if id == 2 or id == 5:
		play(&"fire", &"Weapon", -4)

func _switch(_weapon: int) -> void:
	play(&"hook", &"Weapon", -12)

func _hurt(_amount: int) -> void:
	play(&"hit", &"Threat", -1)

func _mark(_at: Vector3) -> void:
	play(&"line_l", &"Weapon")

func _snap() -> void:
	play(&"snap", &"Weapon", -3)

func _click() -> void:
	play(&"click", &"UI", -15)

func _parry(_training: bool) -> void:
	play(&"parry", &"Weapon", -3)
