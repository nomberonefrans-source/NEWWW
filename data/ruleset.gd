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
@export var eye_bonus := 1.25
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

@export_group("Hook")
@export var hook_distance := 24.0
@export var hook_half_angle := 5.0
@export var hook_speed := 25.0
@export var hook_return_speed := 18.0
@export var hook_stop := 1.8
@export var hook_duration := 48
@export var hook_cooldown := 39
@export var hook_keep := 0.85
@export var hook_launch := 7.0

@export_group("W2 Bellows")
@export var bellows_interval := 38
@export var bellows_alt_interval := 108
@export var pellet_damage := 9
@export var pellet_angle := 5.0
@export var pellet_full := 8.0
@export var pellet_range := 20.0
@export var shove_distance := 6.0
@export var shove_angle := 35.0
@export var shove_damage := 22
@export var shove_speed := 14.0
@export var shove_recoil := 8.0
@export var shove_impact := 35
@export var shove_min_speed := 9.0
@export var shove_duration := 21
@export var shove_credit := 180

@export_group("W3 Lancet")
@export var lancet_interval := 42
@export var lancet_alt_interval := 120
@export var spear_damage := 64
@export var spear_speed := 65.0
@export var spear_range := 52.0
@export var spear_pin_depth := 3.0
@export var pin_ticks := 66
@export var anchor_life := 180
@export var drill_damage := 36
@export var drill_speed := 40.0
@export var drill_ticks := 180

@export_group("W4 Brine")
@export var brine_interval := 28
@export var brine_alt_interval := 90
@export var glob_damage := 26
@export var glob_speed := 24.0
@export var glob_gravity := 12.0
@export var pool_radius := 2.6
@export var pool_life := 240
@export var pool_limit := 3
@export var wet_ticks := 60
@export var pool_drop := 4.0
@export var arc_range := 32.0
@export var arc_reach := 7.0
@export var arc_damage := PackedInt32Array([35, 30, 25])
@export var electric_bonus := 16
@export var dry_ticks := 30

@export_group("W5 Choir")
@export var choir_interval := 33
@export var choir_alt_interval := 180
@export var wave_speed := 36.0
@export var wave_damage := 52
@export var wave_width := 1.2
@export var wave_range := 28.0
@export var wave_pierce := 3
@export var resonator_range := 18.0
@export var resonator_life := 360
@export var resonator_damage := 75
@export var resonator_radius := 4.0
@export var resonator_launch := 9.0
@export var resonator_size := 1.0
@export var silence_ticks := 48
@export var unpin_damage := 40

@export_group("W6 Breaker")
@export var breaker_interval := 35
@export var breaker_alt_interval := 72
@export var disc_speed := 32.0
@export var disc_damage := 48
@export var disc_bounces := 2
@export var disc_life := 120
@export var disc_limit := 3
@export var recall_speed := 50.0
@export var recall_damage := 40
@export var redirect_bonus := 20

@export_group("Arena")
@export var gunner_hp := 72
@export var gunner_speed := 3.5
@export var gunner_retreat := 11.0
@export var gunner_far := 17.0
@export var gunner_windup := 42
@export var gunner_speed_shot := 18.0
@export var gunner_damage := 10
@export var gunner_interval := 156
@export var gunner_gap := 8
@export var gunner_open := 54
@export var gull_hp := 54
@export var gull_speed := 7.0
@export var gull_distance := 10.0
@export var gull_dive_speed := 21.0
@export var gull_height := 5.0
@export var gull_windup := 36
@export var gull_damage := 16
@export var gull_interval := 180
@export var gull_recover := 60
@export var shield_hp := 110
@export var shield_speed := 4.0
@export var shield_windup := 45
@export var shield_damage := 22
@export var shield_distance := 6.0
@export var shield_charge := 15.0
@export var shield_interval := 204
@export var shield_angle := 130.0
@export var shield_reduction := 0.8
@export var threat_limit := 7
@export var melee_slots := 2
@export var ranged_slots := 2
@export var port_spacing := 21
@export var exit_station := 75

@export_group("Advanced machines")
@export var gauge_hp := 80
@export var gauge_speed := 3.0
@export var gauge_retreat := 16.0
@export var gauge_reach := 24.0
@export var gauge_windup := 63
@export var gauge_lock := 18
@export var gauge_damage := 25
@export var gauge_interval := 192
@export var roller_hp := 260
@export var roller_speed := 4.0
@export var roller_height := 2.6
@export var roller_radius := 1.1
@export var roller_reach := 14.0
@export var roller_charge := 19.0
@export var roller_windup := 54
@export var roller_damage := 32
@export var roller_interval := 270
@export var roller_open := 108

@export_group("B1 Weighmaster")
@export var scale_hp := 1500
@export var scale_torso := 0.65
@export var scale_eye := 1.5
@export var scale_cup := 70
@export var scale_window := 60
@export var scale_reveal := 132
@export var scale_resist := 240
@export var scale_recover := 66
@export var scale_rail := 9.0
@export var scale_speed := 3.0
@export var scale_gun_warn := 45
@export var scale_gun_power := 11
@export var scale_gun_speed := 17.0
@export var scale_gun_repeat := 9
@export var scale_drop_warn := 66
@export var scale_drop_radius := 3.2
@export var scale_drop_power := 26
@export var scale_drop_cover := 180
@export var scale_drop_repeat := 33
@export var scale_sweep_warn := 51
@export var scale_sweep_radius := 7.0
@export var scale_sweep_power := 20
@export var scale_gust_warn := 75
@export var scale_gust_speed := 12.0
@export var scale_gust_duration := 27
@export var scale_last_open := 180
@export var scale_bridge_warn := 120
@export var scale_rail_height := 4.0
@export var scale_cup_distance := 3.0
@export var scale_phase_two := 0.6
@export var scale_phase_three := 0.25

@export_group("Seamstress")
@export var seam_hp := 90
@export var seam_speed := 5.0
@export var seam_radius := 9.0
@export var seam_windup := 48
@export var seam_interval := 360
@export var seam_life := 240
@export var seam_occlusion := 12
@export var seam_factor := 0.5
@export var seam_solo_windup := 36
@export var seam_solo_interval := 120
@export var seam_solo_speed := 16.0
@export var seam_solo_damage := 14
@export var seam_solo_range := 22.0

@export_group("Caisson")
@export var caisson_hp := 310
@export var caisson_speed := 3.0
@export var caisson_windup := 57
@export var caisson_interval := 222
@export var caisson_open := 42
@export var caisson_limit := 13.0
@export var caisson_wave := 11.0
@export var caisson_height := 0.65
@export var caisson_damage := 24
@export var caisson_armour := 0.5
@export var caisson_radius := 0.85
@export var caisson_size := 2.6

@export_group("Drydock")
@export var dock_hp := 2100
@export var dock_outer := 0.65
@export var dock_pump := 1.5
@export var dock_nozzle_hp := 90
@export var dock_nozzle_offset := 4.2
@export var dock_nozzle_radius := 1.1
@export var dock_open := 240
@export var dock_final_open := 150
@export var dock_recover := 60
@export var dock_wash_warn := 84
@export var dock_wash_ticks := 192
@export var dock_wash_shot := 102
@export var dock_wash_height := 1.0
@export var dock_wash_damage := 12
@export var dock_comb_warn := 48
@export var dock_comb_damage := 10
@export var dock_comb_speed := 16.0
@export var dock_comb_gap := 9
@export var dock_spin_warn := 69
@export var dock_spin_speed := 8.0
@export var dock_spin_half := 1.0
@export var dock_spin_lane := 5.0
@export var dock_spin_damage := 25
@export var dock_double_rest := 48
@export var dock_bite_warn := 39
@export var dock_bite_damage := 24
@export var dock_bite_range := 2.8
@export var dock_phase_two := 0.65
@export var dock_phase_three := 0.30

@export_group("Wire anchors")
@export var compass_hp := 96
@export var compass_speed := 9.0
@export var compass_windup := 51
@export var compass_interval := 330
@export var compass_reach := 25.0
@export var compass_damage := 16
@export var compass_pin := 24
@export var wire_radius := 0.064
@export var wire_socket := 0.38
@export var wire_life := 240
@export var wire_delay := 60

@export_group("Hanging basket")
@export var basket_hp := 120
@export var basket_speed := 3.0
@export var basket_height := 3.7
@export var basket_windup := 72
@export var basket_interval := 420
@export var basket_interrupt := 48
@export var basket_children := 2
@export var basket_charges := 2
@export var basket_warmup := 48
@export var basket_cooldown := 138
@export var basket_distance := 26.0
@export var basket_damage := 16
@export var basket_velocity := 12.0

@export_group("Electromagnet")
@export var magnet_hp := 285
@export var magnet_speed := 4.0
@export var magnet_size := 2.55
@export var magnet_radius := 0.87
@export var magnet_reach := 12.0
@export var magnet_angle := 60.0
@export var magnet_windup := 60
@export var magnet_pull := 39
@export var magnet_drag := 9.0
@export var magnet_strike := 3.0
@export var magnet_damage := 34
@export var magnet_interval := 300
@export var magnet_interrupt := 50
@export var magnet_recovery := 92

@export_group("Pipe organ")
@export var organ_hp := 360
@export var organ_speed := 2.5
@export var organ_size := 3.16
@export var organ_radius := 0.91
@export var organ_reach := 31.0
@export var organ_windup := 54
@export var organ_angles := PackedFloat32Array([-24, -12, 0, 12, 24])
@export var organ_damage := 12
@export var organ_projectile := 21.0
@export var organ_delay := 54
@export var organ_beam := 28
@export var organ_interval := 288
@export var organ_open := 84

@export_group("B3 Second Hand")
@export var crane_hp := 2450
@export var crane_hull := 0.8
@export var crane_motor := 1.4
@export var crane_hand_hp := 160
@export var crane_window := 120
@export var crane_reveal := 156
@export var crane_lock := 300
@export var crane_grab_warn := 51
@export var crane_grab_width := 3.0
@export var crane_grab_length := 18.0
@export var crane_drag := 30
@export var crane_grab_damage := 30
@export var crane_cut_warn := 66
@export var crane_wire_hp := 36
@export var crane_wire_damage := 18
@export var crane_throw_warn := 39
@export var crane_throw_gap := 45
@export var crane_throw_damage := 12
@export var crane_velocity := 22.0
@export var crane_throw_spread := 11.0
@export var crane_cabin_warn := 60
@export var crane_cabin_radius := 5.0
@export var crane_cabin_damage := 36
@export var crane_shock := 14
@export var crane_wave_speed := 13.0
@export var crane_wave_height := 0.7
@export var crane_recover := 57
@export var crane_final := 180
@export var crane_phase_two := 0.55
@export var crane_phase_three := 0.20

@export_group("Supply")
@export var terrain_shield := 36
@export var ampoule_amount := 12
@export var ampoule_range := 3.0
@export var ampoule_life := 480

@export_group("Difficulty")
@export var raid_damage := 0.7
@export var raid_warning := 1.25
@export var raid_line_life := 210
@export var storm_damage := 1.15
@export var storm_interval := 0.88
@export var assist_parry := 15
var received := 1.0
var invincible := false
var auto_return := false

func tune(mode: String) -> void:
	if mode == "RAID":
		received = raid_damage
		ranged_slots = maxi(1, ranged_slots - 1)
		line_life = raid_line_life
		for key in ["runner_windup", "gunner_windup", "gull_windup", "shield_windup",
				"gauge_windup", "roller_windup", "scale_gun_warn", "scale_drop_warn",
				"scale_sweep_warn", "scale_gust_warn", "caisson_windup", "seam_windup", "seam_solo_windup",
				"dock_wash_warn", "dock_comb_warn", "dock_spin_warn", "dock_bite_warn",
				"compass_windup", "basket_windup", "basket_warmup", "magnet_windup", "organ_windup",
				"crane_grab_warn", "crane_cut_warn", "crane_throw_warn", "crane_cabin_warn"]:
			set(key, ceili(get(key) * raid_warning))
	elif mode == "STORM":
		received = storm_damage
		for key in ["runner_interval", "gunner_interval", "gull_interval", "shield_interval",
				"gauge_interval", "roller_interval", "scale_recover", "caisson_interval", "seam_interval", "seam_solo_interval", "dock_recover",
				"compass_interval", "basket_interval", "basket_cooldown", "magnet_interval", "organ_interval", "crane_recover"]:
			set(key, maxi(18, ceili(get(key) * storm_interval)))
