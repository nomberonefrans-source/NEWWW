class_name Ruleset
extends Resource
## Один снимок на попытку. Все интервалы в тактах, расстояния в метрах.

@export var revision := 1

@export_group("Input")
@export var mouse_degrees := Vector2(0.09, 0.09)
@export var stick_degrees := Vector2(320, 230)
@export var stick_curve := 1.7
@export var stick_deadzone := 0.16
@export var invert_x := false
@export var invert_y := false
@export var pitch_limit := 86.0
@export_range(80.0, 120.0) var horizontal_fov := 104.0
@export var restart_hold := 27

@export_group("Motor")
@export var radius := 0.36
@export var height := 1.8
@export var eye := 1.62
@export var top_speed := 10.0
@export var speed_limit := 30.0
@export var acceleration := 68.0
@export var braking := 54.0
@export var air_control := 23.0
@export var max_slope := 46.0
@export var jump_speed := 11.2
@export var gravity := 27.0
@export var coyote_ticks := 6
@export var jump_buffer := 7
@export var wall_probe := 0.24
@export var wall_limit := 2
@export var wall_speed := 9.0
@export var wall_jump_speed := 10.0
@export var wall_alignment := 0.94
@export var slide_height := 1.05
@export var slide_eye := 0.91
@export var slide_speed := 13.0
@export var slide_loss := 5.0
@export var slide_ticks := 66
@export var stand_ticks := 21
@export var slam_clearance := 1.5
@export var slam_speed := 31.0
@export var slam_radius := 3.5
@export var slam_damage := 30
@export var slam_lift := 6.0
@export var rebound_ticks := 8
@export var rebound_speed := 13.0

@export_group("Dash")
@export var dash_ticks := 8
@export var dash_step := 0.8
@export var dash_stock := 2
@export var dash_recharge := 54
@export var dash_shield := 5
@export var exit_speed := 13.0

@export_group("Cable")
@export var line_height := 1.0
@export var low_line_height := 0.75
@export var min_line := 1.2
@export var line_life := 168
@export var line_limit := 2
@export var capacity := 3
@export var catch_radius := 0.32
@export var trip_damage := 18
@export var slow_factor := 0.65
@export var slow_ticks := 33
@export var snap_buffer := 6
@export var reach := 80.0
@export var burst_radius := 1.35
@export var burst_damage := 46
@export var charge_bonus := 12
@export var return_speed := 58.0
@export var return_damage := 34
@export var cross_gap := 0.4
@export var cross_angle := 30.0
@export var cross_damage := 50
@export var cross_radius := 3.2

@export_group("Projector")
@export var repeat_ticks := 180
@export var warning_ticks := 54
@export var ring_spacing := 10
@export var ring_speed := 11.0
@export var shot_radius := 0.09
@export var shot_life := 300
@export var use_distance := 2.5
@export var pickup_radius := 1.7
@export var footprints_after := 2
@export var manual_after := 4

@export_group("Weapons")
@export var swap_ticks := 8
@export var fire_lock := 6
@export var rivet_damage := 24
@export var rivet_interval := 12
@export var eye_multiplier := 2.0
@export var mark_interval := 144
@export var mark_life := 240
@export var mark_range := 40.0
@export var palm_ticks := 9
@export var palm_angle := 110.0
@export var palm_range := 2.4
@export var palm_interval := 27
@export var palm_contact := 4
@export var palm_damage := 25
@export var deflect_damage := 60
@export var parry_damage := 45
@export var stun_ticks := 42
@export var parry_recharge := 18

@export_group("Suit")
@export var max_hp := 100
@export var grey_fraction := 0.7
@export var grey_life := 240
@export var parry_heal := 12
@export var snap_heal := 10
@export var snap_heal_limit := 24
@export var hurt_shield := 18
@export var fall_damage := 15
@export var fall_shield := 60

@export_group("Runner E01")
@export var runner_hp := 48
@export var runner_speed := 8.0
@export var runner_radius := 0.46
@export var runner_height := 1.72
@export var runner_trigger := 3.0
@export var runner_windup := 29
@export var runner_distance := 3.8
@export var runner_lunge_speed := 16.0
@export var runner_skid := 1.2
@export var runner_interval := 108
@export var runner_damage := 14
@export var port_ticks := 39
@export var wait_ticks := 24
@export var spawn_distance := 7.0
