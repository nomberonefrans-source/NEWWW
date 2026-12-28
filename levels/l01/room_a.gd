class_name RoomA
extends Node3D
## L01 A, coordinates in the atlas are (x, d, h) -> (x, h, -d).

const CHANNEL := &"L01_A_BRAKE"
const DEPTH := 40.0
const WIDTH := 18.0
const STAIR_X := -6.0
const DIP := 1.1

@onready var geometry: StaticBody3D = $StaticGeometry
@onready var lock: StaticBody3D = $Gates/Lock
@onready var gate: StaticBody3D = $Gates/BrakeGate
@onready var exit_gate: StaticBody3D = $Gates/Exit
@onready var rivet: Area3D = $DynamicGeometry/Rivet
@onready var brake: Area3D = $DynamicGeometry/Brake
@onready var panel: Area3D = $DynamicGeometry/Override
@onready var projector: Marker3D = $DynamicGeometry/Projector
@onready var pickup: Marker3D = $DynamicGeometry/W1
@onready var lane: Marker3D = $DynamicGeometry/Lane
@onready var spawn: Marker3D = $Checkpoints/HeroSpawn
@onready var landing: Marker3D = $Checkpoints/Landing
@onready var actors: Node3D = $Actors
@onready var fx: Node3D = $CombatFX
@onready var ports: Node3D = $Ports

var passed_lock := false
var manual_enabled := false
var volleys := 0
var misses := 0
var volley_at := -1
var last_safe: Marker3D
var _launched := 0
var _ids := {}

func _ready() -> void:
	last_safe = spawn
	for folder in [$Checkpoints, $Gates, $DynamicGeometry, $Ports]:
		for point in folder.get_children():
			assert(not _ids.has(point.name), "Duplicate L01 A marker: " + str(point.name))
			_ids[point.name] = point
	_solid("Glass", Vector3(0, -0.25, -3), Vector3(WIDTH, 0.5, 6))
	_solid("Floor", Vector3(0, -0.25, -25), Vector3(WIDTH, 0.5, 30))
	_solid("Ceiling", Vector3(0, 10.25, -20), Vector3(WIDTH, 0.5, DEPTH))
	_solid("South", Vector3(0, 5, 0.25), Vector3(WIDTH, 10, 0.5))
	for side in [-1, 1]:
		_solid("Side", Vector3(side * 9.25, 2, -20), Vector3(0.5, 16, DEPTH))
		_solid("Hall", Vector3(side * 3.25, 2.5, -43), Vector3(0.5, 5, 6))
		for door in [lock, gate, exit_gate]:
			_solid("Jamb", Vector3(side * 5.5, 2, door.position.z), Vector3(7, 4, 0.5))
	for door in [lock, gate, exit_gate]:
		_solid("Lintel", Vector3(0, 7, door.position.z), Vector3(WIDTH, 6, 0.5))
	# The visible treads use the same two planes as the walkable ramps.
	for side in [-1, 1]:
		var slope: float = atan2(DIP, 2.0) * side
		var basis := Basis(Vector3.RIGHT, slope)
		var centre := Vector3(STAIR_X, -DIP * 0.5, -8.0 - side) - basis.y * 0.1
		_solid("Stair", centre, Vector3(3, 0.2, Vector2(2, DIP).length()), basis)
	_solid("EndFloor", Vector3(0, -0.25, -43), Vector3(6, 0.5, 6))
	_solid("EndRoof", Vector3(0, 5.25, -43), Vector3(6, 0.5, 6))
	_solid("EndWall", Vector3(0, 2.5, -46.25), Vector3(6, 5, 0.5))

func _solid(label: String, centre: Vector3, size: Vector3, basis_ := Basis.IDENTITY) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var volume := CollisionShape3D.new()
	volume.shape = shape
	volume.name = label
	volume.transform = Transform3D(basis_, centre)
	geometry.add_child(volume, true)

func open_door(door: StaticBody3D) -> void:
	door.collision_layer = 0
	door.visible = false

func break_rivet() -> void:
	rivet.collision_layer = 0
	rivet.visible = false
	open_door(lock)

func update_position(player: PlayerMotor) -> void:
	if player.grounded:
		if player.global_position.z <= -10.8:
			last_safe = landing
		elif player.global_position.z >= -5.2:
			last_safe = spawn
	if not passed_lock and not lock.visible and player.global_position.z <= -18:
		passed_lock = true
		lock.collision_layer = Layers.WORLD
		lock.visible = true

func project(tick: int, world: ProjectileWorld, rules: Ruleset) -> bool:
	if not passed_lock:
		return false
	if volley_at < 0:
		volley_at = tick + rules.warning_ticks
	var elapsed := tick - volley_at
	if elapsed >= rules.repeat_ticks:
		misses += 1
		volley_at += rules.repeat_ticks
		_launched = 0
		elapsed = tick - volley_at
	manual_enabled = misses >= rules.manual_after
	if _launched < 3 and elapsed == rules.ring_spacing * _launched:
		world.spawn(Shot.Kind.RING, projector.global_position, Vector3.BACK * rules.ring_speed, tick, CHANNEL)
		if _launched == 0:
			volleys += 1
		_launched += 1
		return true
	return false

func panel_in_reach(player: PlayerMotor, query: QueryWorld, reach: float) -> bool:
	var eye := player.camera.global_position
	var target := eye - player.camera.global_basis.z * reach
	return query.ray(eye, target, Layers.USE | Layers.WORLD).get("collider") == panel
