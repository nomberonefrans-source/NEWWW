extends Node3D
## T01. The engine supplies physics steps. --fixed-fps changes render cadence.

@export var rules: Ruleset
@onready var player: PlayerMotor = $Player
var tick := 0
var start: Vector3
var start_frame: int

func _ready() -> void:
	player.setup(rules)

func _physics_process(dt: float) -> void:
	if tick == 30:
		start = player.global_position
		start_frame = Engine.get_process_frames()
	var command := CommandFrame.new(tick)
	command.move = Vector2.UP
	player.step(command, dt)
	tick += 1
	if tick == 330:
		var metres := start.distance_to(player.global_position)
		var frames := Engine.get_process_frames() - start_frame
		print("T01 | 300 ticks | %d frames | %.5f m" % [frames, metres])
		get_tree().quit(0 if absf(metres - 50.0) <= 0.1 else 1)
