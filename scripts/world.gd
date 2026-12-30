extends Node3D
const TankScript := preload("res://scripts/tank.gd")
const PlaneScript := preload("res://scripts/plane.gd")
const BuildingScript := preload("res://scripts/building.gd")

const MAP := 1200.0
var map_size := 1200.0
var map_half := 600.0
var map_bare := false
var river_cfg: Dictionary = {}
var bridge_segs: Array = []
var enemy_hold_t := 0.0
var enemy_hold_warned := false
const LEVEL := "res://scenes/level.tscn"
const ENEMY_SPAWN := Vector3(242, 0.05, -132)
const ALLY_SPAWN := Vector3(176, 0.05, 132)
const ALLY_MAX := 6
const ENEMY_MAX := 5
var enemy_cap := ENEMY_MAX
const CAP_POS := Vector3(241.6, 0, 24.9)
const CAP_R := 8.0
const SCORE_MAX := 200.0

var obstacles: Array = []
var obstacles3: Array = []
var buildings: Array = []
var stairs_spec: Array = []
var holes_spec: Array = []
var floor_regions: Array = []
var nav_floors := 1
var nav_floor_y: Array = [0.0]
var nav: NavGrid
var player: Player
var hud: Control
var kills := 0
var losses := 0
var wave_t := 0.0
var bake_mode := false

var cap_prog := 0.0
var cap_team := 0
var score_us := 0.0
var score_them := 0.0
var game_over := false
var won := false
var ring_mat: StandardMaterial3D
var beam_mat: StandardMaterial3D
var tracer_mat: StandardMaterial3D
var win_mat: StandardMaterial3D
var win_box: BoxMesh
var trim_mat: StandardMaterial3D
var lit_mat: StandardMaterial3D
var feed: Array = []
var map_def: Dictionary = {}
var ally_spawn := Vector3(191.6, 0.2, 132.0)
var enemy_spawn := Vector3(242, 0.05, -132)
var ally_yaw := 0.0
var sectors: Array = []
var sector_i := 0
var cap_pos := Vector3(241.6, 0, 24.9)
var cap_r := 8.0
var tickets_us := 300.0
var time_left := 3600.0
var zone_root: Node3D
var env_res: Environment
var sun_node: DirectionalLight3D
var editor
var edit_blocks: Array = []
var edit_nodes: Array = []
var _cover_nodes: Array = []
var _cover_obs: Array = []
var prev_player_dead := false
var vehicles: Array = []
var tanks: Array = []
var planes: Array = []
var tank_respawn := [28.0, 28.0]
var plane_respawn := [36.0, 36.0]
var veh_respawn_t := 1.0
var veh_homes: Array = []
var veh_slot: Array = []
var captured: Array = []
var p_score := 0
var pickups: Array = []
var airdrop_t := 55.0
var front_point := Vector3.ZERO
var front_yaw := 0.0
var deploy_idx := 0
var pause_layer: CanvasLayer
var paused_flag := false
# 标记进攻点：按下后友军与无人载具改去该点，超时或占点后自动取消
var ping_pos := Vector3.ZERO
var ping_active := false
var ping_t := 0.0
var ping_root: Node3D

const BLOCKS := [
	[-30.0, -30.0, 18.0, 14.0, 8.0, Color(0.40, 0.38, 0.35)],
	[10.0, -32.0, 22.0, 12.0, 6.0, Color(0.44, 0.41, 0.37)],
	[35.0, -20.0, 12.0, 16.0, 9.0, Color(0.36, 0.35, 0.33)],
	[-40.0, 5.0, 10.0, 20.0, 5.0, Color(0.42, 0.39, 0.35)],
	[-8.0, -8.0, 14.0, 10.0, 4.5, Color(0.46, 0.43, 0.38)],
	[20.0, 8.0, 16.0, 12.0, 7.0, Color(0.38, 0.36, 0.33)],
	[-25.0, 25.0, 14.0, 12.0, 6.0, Color(0.43, 0.40, 0.36)],
	[15.0, 35.0, 20.0, 10.0, 5.0, Color(0.41, 0.38, 0.34)],
	[40.0, 30.0, 10.0, 14.0, 8.0, Color(0.37, 0.35, 0.32)],
	[-45.0, -8.0, 7.0, 7.0, 2.6, Color(0.30, 0.34, 0.33)],
	[-18.0, 8.0, 6.0, 6.0, 2.4, Color(0.32, 0.36, 0.34)],
	[4.0, 22.0, 6.0, 6.0, 2.4, Color(0.31, 0.35, 0.33)],
	[30.0, -6.0, 5.0, 5.0, 2.2, Color(0.33, 0.31, 0.29)],
	[-2.0, 40.0, 12.0, 6.0, 3.2, Color(0.40, 0.37, 0.33)],
	[-12.0, -20.0, 5.0, 12.0, 1.4, Color(0.35, 0.33, 0.30)],
	[16.0, -14.0, 12.0, 1.4, 1.4, Color(0.35, 0.33, 0.30)],
	[-34.0, 12.0, 1.4, 14.0, 1.4, Color(0.35, 0.33, 0.30)],
	[-64.0, -56.0, 22.0, 14.0, 9.0, Color(0.40, 0.38, 0.35)],
	[-92.0, -30.0, 16.0, 20.0, 10.0, Color(0.38, 0.36, 0.33)],
	[-88.0, -72.0, 20.0, 16.0, 7.0, Color(0.42, 0.39, 0.35)],
	[-52.0, -92.0, 18.0, 12.0, 8.0, Color(0.39, 0.37, 0.34)],
	[52.0, -92.0, 16.0, 12.0, 7.0, Color(0.41, 0.38, 0.34)],
	[84.0, -70.0, 20.0, 16.0, 11.0, Color(0.37, 0.35, 0.32)],
	[-64.0, 52.0, 18.0, 14.0, 7.0, Color(0.41, 0.38, 0.34)],
	[-92.0, 64.0, 20.0, 16.0, 10.0, Color(0.38, 0.36, 0.33)],
	[-58.0, 88.0, 16.0, 12.0, 6.0, Color(0.43, 0.40, 0.36)],
	[-96.0, 100.0, 16.0, 14.0, 8.0, Color(0.39, 0.37, 0.34)],
	[64.0, 70.0, 18.0, 14.0, 8.0, Color(0.40, 0.38, 0.35)],
	[94.0, 70.0, 16.0, 16.0, 9.0, Color(0.37, 0.35, 0.32)],
	[58.0, 96.0, 16.0, 12.0, 7.0, Color(0.42, 0.39, 0.35)],
	[94.0, 104.0, 16.0, 12.0, 8.0, Color(0.38, 0.36, 0.33)],
	[58.0, -10.0, 22.0, 14.0, 12.0, Color(0.40, 0.38, 0.35)],
	[58.0, 12.0, 22.0, 14.0, 9.0, Color(0.42, 0.39, 0.35)],
	[88.0, -12.0, 18.0, 16.0, 14.0, Color(0.37, 0.35, 0.32)],
	[90.0, 12.0, 18.0, 18.0, 10.0, Color(0.41, 0.38, 0.34)],
	[177.5, -84.9, 94.0, 23.5, 17.0, Color(0.19, 0.20, 0.22), "dark"],
	# 教学楼群五栋（A/B/C/D/E）全部是空心可进入的，由 _build_teach_hollow() 生成，不再写进 BLOCKS
	[182.1, 20.2, 54.1, 39.0, 13.0, Color(0.16, 0.32, 0.25)],
	[132.0, -170.0, 22.0, 16.0, 88.0, Color(0.78, 0.72, 0.60), "tower"],
	[160.0, -172.0, 22.0, 16.0, 94.0, Color(0.82, 0.76, 0.64), "tower"],
	[190.0, -168.0, 22.0, 16.0, 90.0, Color(0.76, 0.70, 0.58), "tower"],
	[220.0, -172.0, 22.0, 16.0, 96.0, Color(0.80, 0.74, 0.62), "tower"],
	[250.0, -168.0, 22.0, 16.0, 86.0, Color(0.78, 0.72, 0.60), "tower"],
	[280.0, -170.0, 22.0, 16.0, 92.0, Color(0.82, 0.76, 0.64), "tower"],
	[312.0, -168.0, 22.0, 16.0, 88.0, Color(0.76, 0.70, 0.58), "tower"],
	[342.0, -172.0, 22.0, 16.0, 94.0, Color(0.80, 0.74, 0.62), "tower"],
	[146.0, -198.0, 22.0, 16.0, 92.0, Color(0.78, 0.72, 0.60), "tower"],
	[178.0, -200.0, 22.0, 16.0, 98.0, Color(0.80, 0.74, 0.62), "tower"],
	[210.0, -198.0, 22.0, 16.0, 90.0, Color(0.76, 0.70, 0.58), "tower"],
	[242.0, -200.0, 22.0, 16.0, 96.0, Color(0.82, 0.76, 0.64), "tower"],
	[274.0, -198.0, 22.0, 16.0, 92.0, Color(0.78, 0.72, 0.60), "tower"],
	[306.0, -200.0, 22.0, 16.0, 94.0, Color(0.80, 0.74, 0.62), "tower"],
	[338.0, -198.0, 22.0, 16.0, 88.0, Color(0.76, 0.70, 0.58), "tower"],
]

const PROPS := [
	["concrete_road_barrier", Vector3(-12.0, 0.0, 34.0), 8.0],
	["concrete_road_barrier", Vector3(-6.0, 0.0, 34.0), 2.0],
	["concrete_road_barrier", Vector3(12.0, 0.0, 26.0), 96.0],
	["concrete_road_barrier", Vector3(18.0, 0.0, 26.0), 88.0],
	["concrete_road_barrier", Vector3(-20.0, 0.0, -2.0), 0.0],
	["concrete_road_barrier", Vector3(2.0, 0.0, -24.0), 4.0],
	["concrete_road_barrier", Vector3(8.0, 0.0, -22.0), 14.0],
	["wooden_military_crate", Vector3(8.0, 0.0, 16.0), 12.0],
	["wooden_military_crate", Vector3(9.4, 0.0, 17.1), 32.0],
	["wooden_military_crate", Vector3(8.4, 0.0, 18.4), 62.0],
	["wooden_military_crate", Vector3(-4.0, 0.0, 30.0), 20.0],
	["wooden_military_crate", Vector3(-3.0, 0.0, 32.0), 74.0],
	["plastic_crate_01", Vector3(-24.0, 0.0, 14.0), 0.0],
	["plastic_crate_01", Vector3(-23.0, 0.0, 15.2), 40.0],
	["Barrel_01", Vector3(-16.0, 0.0, 20.0), 0.0],
	["Barrel_01", Vector3(-15.2, 0.0, 21.4), 0.0],
	["Barrel_01", Vector3(26.0, 0.0, -4.0), 0.0],
	["Barrel_01", Vector3(27.2, 0.0, -2.6), 0.0],
	["Barrel_01", Vector3(-6.0, 0.0, -16.0), 0.0],
	["concrete_road_barrier", Vector3(-8.0, 0.0, 80.0), 0.0],
	["concrete_road_barrier", Vector3(10.0, 0.0, 78.0), 90.0],
	["concrete_road_barrier", Vector3(-6.0, 0.0, -78.0), 0.0],
	["wooden_military_crate", Vector3(12.0, 0.0, -80.0), 15.0],
	["Barrel_01", Vector3(20.0, 0.0, 82.0), 0.0],
	["Barrel_01", Vector3(-20.0, 0.0, -82.0), 0.0],
	["plastic_crate_01", Vector3(38.0, 0.0, 44.0), 0.0],
	["wooden_military_crate", Vector3(38.0, 0.0, -44.0), 45.0],
	["concrete_road_barrier", Vector3(-4.0, 0.0, 62.0), 4.0],
	["concrete_road_barrier", Vector3(4.0, 0.0, -60.0), 4.0],
]


func _ready() -> void:
	if bake_mode:
		return
	randomize()
	if GS.edit_mode:
		if GS.edit_slot != "":
			map_def = _load_custom_def(GS.edit_slot)
		else:
			map_def = Maps.blank()
		if map_def.is_empty():
			map_def = Maps.blank()
		edit_blocks = map_def.get("blocks", []).duplicate(true)
		edit_nodes.clear()
	elif GS.custom_map != "":
		map_def = _load_custom_def(GS.custom_map)
		if map_def.is_empty():
			map_def = Maps.def(GS.map_id)
	else:
		map_def = Maps.def(GS.map_id)

	ally_spawn = map_def.get("ally", ally_spawn)
	enemy_spawn = map_def.get("enemy", enemy_spawn)
	ally_yaw = float(map_def.get("ally_yaw", 0.0))
	enemy_cap = int(map_def.get("enemy_max", ENEMY_MAX))
	map_size = float(map_def.get("size", MAP))
	map_half = map_size * 0.5
	map_bare = bool(map_def.get("bare", false))
	river_cfg = map_def.get("river", {})
	sectors.clear()
	for sd in map_def.get("sectors", []):
		var sp: Vector3
		if sd[0] is Vector3:
			sp = sd[0]
		else:
			sp = Vector3(float(sd[0][0]), 0.0, float(sd[0][1]))
		sectors.append([sp, float(sd[1]), String(sd[2])])

	_setup_env()
	_setup_audio()
	_build_ground()
	var i := 0
	if not map_bare:
		for b in BLOCKS:
			if map_def.get("only_old", false) and i > 34:
				break
			_add_block(b, i)
			i += 1
		for p in PROPS:
			_add_prop(p[0], p[1], p[2])
	if map_def.get("gen", "") == "harbin":
		_build_harbin_campus_ctx()
		_build_campus()
		_build_harbin_city()
	elif map_def.get("gen", "") == "songnan_real":
		_build_songnan_real()
	elif map_def.get("campus", false):
		_build_dressing()
		_build_campus()
		_build_songnan_outskirts()
	if map_def.get("gen", "") == "oldtown":
		_build_oldtown()
	elif map_def.get("gen", "") == "harbor":
		_build_harbor()
	if map_def.get("skyline", true):
		_build_skyline()
	i = 500
	for cb in edit_blocks:
		var before := get_child_count()
		_add_block(cb, i)
		edit_nodes.append(get_children().slice(before))
		i += 1
	_setup_postfx()
	apply_quality(GS.quality)
	if not GS.edit_mode and map_def.get("gen", "") != "harbin":
		_build_sector_cover()
	nav = NavGrid.new(map_size, 1.6, obstacles, obstacles3, stairs_spec, holes_spec, nav_floors, nav_floor_y, floor_regions, map_size <= 1300.0)
	_ensure_sectors_connected()
	_spawn_player()
	if GS.start_weapon > 0:
		player.switch_weapon(clampi(GS.start_weapon, 0, Player.WEAPONS.size() - 1))
	if GS.edit_mode:
		_setup_editor()
		return
	_build_capture_zone()
	_apply_sector(0)
	_spawn_wave(enemy_cap)
	for k in range(ALLY_MAX - 1):
		var p2 := ally_spawn + Vector3(k * 2.6, 0.0, randf_range(-1.2, 1.2))
		_spawn_soldier(0, p2)
	_spawn_vehicles()
	_spawn_tank(0)
	_spawn_tank(1)
	_spawn_plane(0)
	_spawn_plane(1)
	_spawn_pickup("ammo", ally_spawn + Vector3(4, 0, 2))
	_spawn_pickup("med", ally_spawn + Vector3(-4, 0, -2))
	_spawn_pickup("ammo", cap_pos + Vector3(9, 0, 0))
	_spawn_pickup("med", cap_pos + Vector3(-9, 0, 0))
	if map_def.get("gen", "") == "harbin":
		# 松南教学楼楼内与校园里的补给点
		_spawn_pickup("ammo", Vector3(262.0, 0.0, -92.0))
		_spawn_pickup("ammo", Vector3(302.0, 0.0, -92.0))
		_spawn_pickup("med", Vector3(232.8, 0.0, -102.0))
		_spawn_pickup("ammo", Vector3(196.0, 0.0, -38.0))
		_spawn_pickup("med", Vector3(240.0, 0.0, 400.0))
	if GS.battle_min <= 0.0:
		time_left = 359999.0
	else:
		time_left = GS.battle_min * 60.0
	tickets_us = 300.0
	_setup_hud()



func start_match() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if hud != null:
		hud.visible = true


func _setup_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	var sk: Array = map_def.get("sky", [Color(0.10, 0.16, 0.30), Color(0.74, 0.60, 0.50), Color(0.26, 0.22, 0.19)])
	sky_mat.sky_top_color = sk[0]
	sky_mat.sky_horizon_color = sk[1]
	sky_mat.ground_horizon_color = sk[2]
	sky_mat.sun_angle_max = 10.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = float(map_def.get("ambient", 0.36))
	env.fog_enabled = true
	env.fog_light_color = map_def.get("fog", Color(0.52, 0.56, 0.64))
	env.fog_density = float(map_def.get("fog_density", 0.0005))
	env.fog_sky_affect = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = float(map_def.get("exposure", 1.05))
	env.tonemap_white = 4.5
	env.ssao_enabled = true
	env.ssao_intensity = 2.4
	env.ssao_radius = 1.6
	env.ssao_ao_channel_affect = 0.35
	env.ssil_enabled = true
	env.ssil_intensity = 0.85
	env.ssil_radius = 4.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.glow_hdr_scale = 2.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = float(map_def.get("saturation", 1.18))
	env.adjustment_contrast = 1.12
	we.environment = env
	add_child(we)
	env_res = env

	var sun := DirectionalLight3D.new()
	var srot: Vector3 = map_def.get("sun_rot", Vector3(-24.0, -40.0, 0.0))
	sun.rotation_degrees = srot
	sun.light_energy = float(map_def.get("sun_energy", 2.5))
	sun.light_color = map_def.get("sun_color", Color(1.0, 0.84, 0.66))
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_max_distance = 300.0
	add_child(sun)
	sun_node = sun


func apply_quality(q: int) -> void:
	if env_res == null:
		return
	var vp := get_viewport()
	match q:
		0:
			env_res.ssao_enabled = false
			env_res.ssil_enabled = false
			env_res.glow_enabled = false
			if sun_node != null:
				sun_node.shadow_enabled = false
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.scaling_3d_scale = 0.85
		1:
			env_res.ssao_enabled = false
			env_res.ssil_enabled = false
			env_res.glow_enabled = true
			if sun_node != null:
				sun_node.shadow_enabled = true
				sun_node.directional_shadow_max_distance = 200.0
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_DISABLED
				vp.scaling_3d_scale = 1.0
		2:
			env_res.ssao_enabled = true
			env_res.ssil_enabled = true
			env_res.glow_enabled = true
			if sun_node != null:
				sun_node.shadow_enabled = true
				sun_node.directional_shadow_max_distance = 300.0
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_2X
				vp.scaling_3d_scale = 1.0
		_:
			env_res.ssao_enabled = true
			env_res.ssao_intensity = 2.4
			env_res.ssil_enabled = true
			env_res.glow_enabled = true
			env_res.glow_intensity = 0.6
			if sun_node != null:
				sun_node.shadow_enabled = true
				sun_node.directional_shadow_max_distance = 430.0
				sun_node.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			if vp != null:
				vp.msaa_3d = Viewport.MSAA_4X
				vp.scaling_3d_scale = 1.0



func _build_ground() -> void:
	var g: Array = map_def.get("ground", ["Gravel043", 0.05, Color(0.66, 0.63, 0.56)])
	var ground_mat := Mats.pbr(String(g[0]), float(g[1]), g[2])
	if not river_cfg.is_empty():
		_build_river_ground(ground_mat)
		return
	var span: float = maxf(1500.0, map_size + 300.0)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(span, span)
	pm.subdivide_width = 8
	pm.subdivide_depth = 8
	mi.mesh = pm
	mi.material_override = ground_mat
	add_child(mi)

	if map_def.get("id", "songnan") == "songnan":
		var road := MeshInstance3D.new()
		var rm := PlaneMesh.new()
		rm.size = Vector2(18, 250)
		road.mesh = rm
		road.material_override = Mats.pbr("Asphalt033", 0.08, Color(0.85, 0.85, 0.86))
		road.position = Vector3(0, 0.012, 0)
		add_child(road)

		var dash := Mats.flat(Color(0.44, 0.43, 0.40), 0.95)
		for k in range(17):
			var dm := MeshInstance3D.new()
			var db := BoxMesh.new()
			db.size = Vector3(0.16, 0.012, 3.0)
			dm.mesh = db
			dm.material_override = dash
			dm.position = Vector3(0.0, 0.018, -104.0 + k * 13.0)
			add_child(dm)
	else:
		var road2 := MeshInstance3D.new()
		var rm2 := PlaneMesh.new()
		rm2.size = Vector2(20, 1240)
		road2.mesh = rm2
		road2.material_override = Mats.pbr("Asphalt033", 0.08, Color(0.62, 0.62, 0.63))
		road2.position = Vector3(0, 0.012, 0)
		add_child(road2)
		var dash2 := Mats.flat(Color(0.80, 0.80, 0.76), 0.9)
		for k in range(46):
			var dm2 := MeshInstance3D.new()
			var db2 := BoxMesh.new()
			db2.size = Vector3(0.18, 0.012, 3.2)
			dm2.mesh = db2
			dm2.material_override = dash2
			dm2.position = Vector3(0.0, 0.018, -580.0 + k * 26.0)
			add_child(dm2)

	if map_def.get("gen", "") == "harbor":
		var water := MeshInstance3D.new()
		var wm := PlaneMesh.new()
		wm.size = Vector2(1700, 320)
		water.mesh = wm
		water.material_override = Mats.flat(Color(0.10, 0.22, 0.30), 0.10, 0.4)
		water.position = Vector3(0, 0.06, -700)
		add_child(water)
		var quay := MeshInstance3D.new()
		var qb := BoxMesh.new()
		qb.size = Vector3(1500, 1.4, 3.0)
		quay.mesh = qb
		quay.material_override = Mats.pbr("Concrete034", 0.5, Color(0.58, 0.58, 0.58))
		quay.position = Vector3(0, 0.7, -540)
		add_child(quay)

	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(span, 1, span)
	cs.shape = bs
	cs.position.y = -0.5
	body.add_child(cs)
	add_child(body)


# 大图地面：中间断成河槽，两岸各一块实体地面，河道上方只靠桥面连通
func _build_river_ground(ground_mat: Material) -> void:
	var z0: float = float(river_cfg.get("z0", 250.0))
	var z1: float = float(river_cfg.get("z1", 570.0))
	var wy: float = float(river_cfg.get("y", -3.4))
	var main_x: float = float(river_cfg.get("main_x", 241.6))
	var main_w: float = float(river_cfg.get("main_w", 26.0))
	var alt_x: float = float(river_cfg.get("alt_x", 430.0))
	var alt_w: float = float(river_cfg.get("alt_w", 12.0))
	var ext: float = map_half + 140.0
	var width: float = map_size + 420.0
	for bank in [[-ext, z0], [z1, ext]]:
		var z_lo: float = bank[0]
		var z_hi: float = bank[1]
		var depth: float = z_hi - z_lo
		var cz: float = (z_lo + z_hi) * 0.5
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, 1.0, depth)
		mi.mesh = bm
		mi.material_override = ground_mat
		mi.position = Vector3(0, -0.5, cz)
		add_child(mi)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(width, 1.0, depth)
		cs.shape = shape
		cs.position = Vector3(0, -0.5, cz)
		body.add_child(cs)
		add_child(body)
	var bed := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(width, 0.4, z1 - z0)
	bed.mesh = bbm
	bed.material_override = Mats.flat(Color(0.16, 0.17, 0.15), 0.95)
	bed.position = Vector3(0, wy - 2.6, (z0 + z1) * 0.5)
	add_child(bed)
	var bed_body := StaticBody3D.new()
	var bed_cs := CollisionShape3D.new()
	var bed_shape := BoxShape3D.new()
	bed_shape.size = Vector3(width, 0.4, z1 - z0)
	bed_cs.shape = bed_shape
	bed_cs.position = Vector3(0, wy - 2.6, (z0 + z1) * 0.5)
	bed_body.add_child(bed_cs)
	add_child(bed_body)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(width, z1 - z0)
	water.mesh = wm
	water.material_override = Mats.flat(Color(0.07, 0.17, 0.22), 0.06, 0.55)
	water.position = Vector3(0, wy, (z0 + z1) * 0.5)
	add_child(water)
	# 驳岸挡墙：除两座桥的开口外，沿河沿连续封住，防止人和车直接开进江里
	var stone := Mats.pbr("Rock030", 0.26, _hb_tex_tint("Rock030", Color(0.52, 0.50, 0.45), 1.0), 1.6)
	var gaps := [[main_x - main_w * 0.5 - 1.0, main_x + main_w * 0.5 + 1.0], [alt_x - alt_w * 0.5 - 1.0, alt_x + alt_w * 0.5 + 1.0]]
	for edge in [z0 - 0.45, z1 + 0.45]:
		var xs: float = -map_half - 40.0
		for gp in gaps:
			if gp[0] > xs:
				_wall_x(Vector3((xs + gp[0]) * 0.5, 0.0, edge), gp[0] - xs, 1.1, 4.7, stone)
			xs = gp[1]
		if xs < map_half + 40.0:
			_wall_x(Vector3((xs + map_half + 40.0) * 0.5, 0.0, edge), map_half + 40.0 - xs, 1.1, 4.7, stone)
	# 寻路：江面不可通行，只留两座桥的桥面走廊
	var zc: float = (z0 + z1) * 0.5
	var zd: float = z1 - z0 + 2.0
	var seg_x := [-map_half, main_x - main_w * 0.5, main_x + main_w * 0.5, alt_x - alt_w * 0.5, alt_x + alt_w * 0.5, map_half]
	for bl in [[seg_x[0], seg_x[1]], [seg_x[2], seg_x[3]], [seg_x[4], seg_x[5]]]:
		obstacles.append(Rect2(Vector2((bl[0] + bl[1]) * 0.5, zc), Vector2(bl[1] - bl[0], zd)))
	for rail in [[main_x - main_w * 0.5, zc, 0.7, zd], [main_x + main_w * 0.5, zc, 0.7, zd], [alt_x - alt_w * 0.5, zc, 0.6, zd], [alt_x + alt_w * 0.5, zc, 0.6, zd]]:
		obstacles.append(Rect2(Vector2(rail[0], rail[1]), Vector2(rail[2], rail[3])))


func _wall_x(pos: Vector3, length: float, thick: float, height: float, mat: Material) -> void:
	if length <= 0.5:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(length, height, thick)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos + Vector3(0, 0.55 - height * 0.5, 0)
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(length, height, thick)
	cs.shape = bs
	cs.position = mi.position
	body.add_child(cs)
	add_child(body)



func _collect_obstacles(root: Node) -> void:
	for n in root.find_children("*", "StaticBody3D", true, false):
		var sb := n as StaticBody3D
		for c in sb.get_children():
			if c is CollisionShape3D and c.shape is BoxShape3D:
				var bs: BoxShape3D = c.shape
				var sx: float = bs.size.x * sb.scale.x
				var sz: float = bs.size.z * sb.scale.z
				if sx > 100.0 or sz > 100.0:
					continue
				var p := sb.global_position + (c as CollisionShape3D).position
				obstacles.append(Rect2(Vector2(p.x, p.z), Vector2(sx, sz)))


const HB_TEX_AVG := {
	"Plaster001": Color(0.843, 0.827, 0.812),
	"Bricks051": Color(0.655, 0.439, 0.365),
	"Bricks097": Color(0.522, 0.416, 0.329),
	"Rock030": Color(0.314, 0.302, 0.271),
	"CorrugatedSteel005": Color(0.60, 0.608, 0.62),
	"MetalPlates013": Color(0.357, 0.329, 0.318),
	"Concrete034": Color(0.72, 0.72, 0.72),
	"Concrete016": Color(0.494, 0.514, 0.529),
	"RoofingTiles015A": Color(0.404, 0.361, 0.384),
	"PavingStones128": Color(0.624, 0.604, 0.553),
	"PavingStones152": Color(0.514, 0.416, 0.357),
	"Rust009": Color(0.549, 0.298, 0.153),
	"Planks037A": Color(0.310, 0.239, 0.176),
	"Grass004": Color(0.376, 0.427, 0.188),
	"Asphalt021": Color(0.376, 0.376, 0.361),
}


# 让贴图平均色压到目标色：tint = 目标色 / 贴图均色
func _hb_tex_tint(tex: String, col: Color, gain := 1.0) -> Color:
	var a: Color = HB_TEX_AVG.get(tex, Color(0.7, 0.7, 0.7))
	return Color(clampf(col.r * gain / maxf(a.r, 0.05), 0.0, 2.4), clampf(col.g * gain / maxf(a.g, 0.05), 0.0, 2.4), clampf(col.b * gain / maxf(a.b, 0.05), 0.0, 2.4))


# 哈尔滨城市楼群材质：程序化立面 shader（窗洞/窗框/腰线/檐口/雨痕/随机亮灯窗），矮墙和暗色构件走原贴图
var _hb_facade_sh: Shader = null
var _hb_facade_cache: Dictionary = {}


func _hb_facade_mat(col: Color, h: float, idx: int, curtain: bool, lit_ratio: float) -> ShaderMaterial:
	if _hb_facade_sh == null:
		_hb_facade_sh = load("res://shaders/building_facade.gdshader") as Shader
	if _hb_facade_sh == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = _hb_facade_sh
	var wc: Color = col
	var glass_tint := Color(0.18 + col.b * 0.30, 0.24 + col.g * 0.25, 0.32 + col.r * 0.30)
	if curtain:
		# 玻璃幕墙：楼板压暗、整面偏冷色玻璃
		wc = Color(col.r * 0.60 + 0.16, col.g * 0.64 + 0.18, col.b * 0.72 + 0.20)
		glass_tint = Color(0.16 + col.b * 0.55, 0.24 + col.b * 0.50, 0.34 + col.b * 0.50)
	var trim := Color(clampf(wc.r * 0.55 + 0.44, 0.0, 1.0), clampf(wc.g * 0.55 + 0.44, 0.0, 1.0), clampf(wc.b * 0.55 + 0.44, 0.0, 1.0))
	m.set_shader_parameter("wall_color", wc)
	m.set_shader_parameter("trim_color", trim)
	m.set_shader_parameter("glass_color", Color(0.05, 0.08, 0.12))
	m.set_shader_parameter("glass_tint", glass_tint)
	m.set_shader_parameter("lit_color", Color(1.0, 0.72, 0.38))
	m.set_shader_parameter("bay_w", 2.5 if curtain else 3.3)
	m.set_shader_parameter("floor_h", 3.7 if curtain else 3.1)
	m.set_shader_parameter("win_w", 1.55)
	m.set_shader_parameter("win_h", 1.75)
	m.set_shader_parameter("lit_ratio", clampf(lit_ratio, 0.0, 1.0))
	m.set_shader_parameter("seed", fmod(float(idx) * 0.61803, 37.0) + 0.37)
	m.set_shader_parameter("bldg_h", h)
	m.set_shader_parameter("curtain", 1.0 if curtain else 0.0)
	return m


func _hb_block_mat(col: Color, tag: String, idx: int, h := 12.0) -> Material:
	if tag == "dark":
		return Mats.pbr_metal("MetalPlates013", 0.16, _hb_tex_tint("MetalPlates013", Color(0.30, 0.31, 0.33), 1.0), 0.55, 1.2)
	if h >= 5.0:
		var curtain: bool = (tag == "tower") or (col.b > col.r * 1.25 and col.r < 0.30)
		var fm := _hb_facade_mat(col, h, idx, curtain, 0.10 if curtain else 0.17)
		if fm != null:
			return fm
	# 矮墙 / shader 加载失败：退回原贴图方案
	var mx: float = maxf(col.r, maxf(col.g, col.b))
	var mn: float = minf(col.r, minf(col.g, col.b))
	var sat: float = (mx - mn) / maxf(mx, 0.001)
	if col.r > col.g * 1.18 and col.r > col.b * 1.28:
		var bt := "Bricks051" if idx % 2 == 0 else "Bricks097"
		return Mats.pbr(bt, 0.85, _hb_tex_tint(bt, col, 1.1), 1.4)
	if mx < 0.30:
		return Mats.pbr("Rock030", 0.22, _hb_tex_tint("Rock030", col, 1.15), 1.3)
	if sat < 0.12:
		var ct := "Concrete034" if idx % 2 == 0 else "Concrete016"
		return Mats.pbr(ct, 0.22, _hb_tex_tint(ct, col, 1.1), 1.2)
	return Mats.pbr("Plaster001", 0.17, _hb_tex_tint("Plaster001", col, 1.05), 1.0)


func _add_block(b: Array, idx: int) -> void:
	var x: float = b[0]
	var z: float = b[1]
	var w: float = b[2]
	var d: float = b[3]
	var h: float = b[4]
	var col: Color = b[5]
	var tag := ""
	if b.size() > 6:
		tag = b[6]
	# 可摧毁判定：够大够高、在战场范围内的楼（远景天际线高楼不参与）
	var destruct: bool = (not GS.edit_mode) and h >= 4.5 and h <= 48.0 and minf(w, d) >= 4.0 and not (tag == "tower" and h >= 42.0)
	var vis0: int = get_child_count()

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, d)
	mi.mesh = bm
	if map_def.get("gen", "") == "harbin" and not GS.edit_mode:
		mi.material_override = _hb_block_mat(col, tag, idx, h)
	elif idx % 5 == 3:
		mi.material_override = Mats.metal(0.5, Color(0.42, 0.43, 0.45))
	else:
		var dir := "Concrete034" if idx % 2 == 0 else "Concrete016"
		var tint := Color(col.r, col.g, col.b) * 1.05
		mi.material_override = Mats.pbr(dir, 0.9, tint, 1.6)
	mi.position = Vector3(x, h * 0.5, z)
	if tag == "tower":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

	if tag == "":
		_decorate(x, z, w, d, h)
	else:
		_facade(x, z, w, d, h, tag)

	if destruct:
		var bd = BuildingScript.new()
		bd.world = self
		bd.kind = "block"
		bd.max_hp = clampf(w * d * h * 0.11, 700.0, 2200.0)
		bd.hp = bd.max_hp
		bd.score_award = 200
		bd.feed_name = "建筑"
		bd.footprint = Rect2(Vector2(x, z), Vector2(w, d))
		bd.height = h
		bd.tint = col
		bd.hollow = false
		for k in range(vis0, get_child_count()):
			if get_child(k) != bd:
				bd.visuals.append(get_child(k))
		bd.add_child(_block_collision(w, h, d))
		bd.position = Vector3(x, h * 0.5, z)
		add_child(bd)
		buildings.append(bd)
	else:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(w, h, d)
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(x, h * 0.5, z)
		add_child(body)

	obstacles.append(Rect2(Vector2(x, z), Vector2(w, d)))


func _block_collision(w: float, h: float, d: float) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, d)
	cs.shape = bs
	return cs


func _ensure_mats() -> void:
	if win_mat != null:
		return
	win_mat = StandardMaterial3D.new()
	win_mat.albedo_color = Color(0.055, 0.07, 0.085)
	win_mat.metallic = 0.7
	win_mat.roughness = 0.14
	trim_mat = Mats.flat(Color(0.26, 0.25, 0.23), 0.9)
	lit_mat = StandardMaterial3D.new()
	lit_mat.albedo_color = Color(0.92, 0.74, 0.46)
	lit_mat.emission_enabled = true
	lit_mat.emission = Color(1.0, 0.72, 0.40)
	lit_mat.emission_energy_multiplier = 1.5
	win_box = BoxMesh.new()
	win_box.size = Vector3(1.0, 1.0, 1.0)


func _facade(x: float, z: float, w: float, d: float, h: float, tag: String) -> void:
	_ensure_mats()
	if tag == "teach":
		_facade_teach(x, z, w, d, h)
	elif tag == "dark":
		_facade_dark(x, z, w, d, h)
	else:
		_facade_tower(x, z, w, d, h)


func _facade_teach(x: float, z: float, w: float, d: float, h: float) -> void:
	var white := Mats.flat(Color(0.90, 0.88, 0.84), 0.85)
	var frames: Array = []
	var glass: Array = []
	var strips: Array = []
	var rows := 4
	var y0 := 2.3
	var fh := (h - y0 - 0.9) / float(rows)
	for face: float in [-1.0, 1.0]:
		var cols: int = clampi(int(w / 4.6), 1, 30)
		for r in range(rows):
			var wy := y0 + (r + 0.5) * fh
			for c in range(cols):
				var wx := x - w * 0.5 + (c + 0.5) * (w / float(cols))
				frames.append(Transform3D(Basis().scaled(Vector3(1.95, 1.55, 0.08)), Vector3(wx, wy, z + face * (d * 0.5 + 0.035))))
				glass.append(Transform3D(Basis().scaled(Vector3(1.60, 1.20, 0.10)), Vector3(wx, wy, z + face * (d * 0.5 + 0.055))))
		for c in range(cols + 1):
			var px := x - w * 0.5 + c * (w / float(cols))
			var pw := 0.75 if (c == 0 or c == cols) else 0.30
			strips.append(Transform3D(Basis().scaled(Vector3(pw, h - 0.3, 0.12)), Vector3(px, h * 0.5, z + face * (d * 0.5 + 0.03))))
		var cols2: int = clampi(int(d / 4.6), 1, 30)
		for r in range(rows):
			var wy2 := y0 + (r + 0.5) * fh
			for c in range(cols2):
				var wz := z - d * 0.5 + (c + 0.5) * (d / float(cols2))
				frames.append(Transform3D(Basis().scaled(Vector3(0.08, 1.55, 1.95)), Vector3(x + face * (w * 0.5 + 0.035), wy2, wz)))
				glass.append(Transform3D(Basis().scaled(Vector3(0.10, 1.20, 1.60)), Vector3(x + face * (w * 0.5 + 0.055), wy2, wz)))
		for c in range(cols2 + 1):
			var pz := z - d * 0.5 + c * (d / float(cols2))
			var pw2 := 0.75 if (c == 0 or c == cols2) else 0.30
			strips.append(Transform3D(Basis().scaled(Vector3(0.12, h - 0.3, pw2)), Vector3(x + face * (w * 0.5 + 0.03), h * 0.5, pz)))
	_mm(frames, white)
	_mm(glass, win_mat)
	_mm(strips, white)

	var base := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(w + 0.16, 1.25, d + 0.16)
	base.mesh = bb
	base.material_override = Mats.flat(Color(0.60, 0.58, 0.56), 0.9)
	base.position = Vector3(x, 0.62, z)
	add_child(base)

	var cornice := MeshInstance3D.new()
	var cb2 := BoxMesh.new()
	cb2.size = Vector3(w + 0.6, 0.55, d + 0.6)
	cornice.mesh = cb2
	cornice.material_override = white
	cornice.position = Vector3(x, h - 0.1, z)
	add_child(cornice)

	var roof := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(w + 0.2, 0.4, d + 0.2)
	roof.mesh = rb
	roof.material_override = Mats.pbr("Concrete034", 0.9, Color(0.40, 0.40, 0.39))
	roof.position = Vector3(x, h + 0.35, z)
	add_child(roof)

	var door := MeshInstance3D.new()
	var db := BoxMesh.new()
	db.size = Vector3(minf(w * 0.22, 10.0), 3.0, 0.25)
	door.mesh = db
	door.material_override = Mats.flat(Color(0.09, 0.10, 0.11), 0.5)
	door.position = Vector3(x, 1.5, z + d * 0.5 + 0.12)
	add_child(door)


func _facade_dark(x: float, z: float, w: float, d: float, h: float) -> void:
	var grey := Mats.flat(Color(0.62, 0.63, 0.65), 0.8)
	var frames: Array = []
	var glass_d: Array = []
	var glass_l: Array = []
	var rows := 4
	var y0 := 2.6
	var fh := (h - y0 - 0.8) / float(rows)
	for face: float in [-1.0, 1.0]:
		var cols: int = clampi(int(w / 5.0), 1, 30)
		for r in range(rows):
			var wy := y0 + (r + 0.5) * fh
			for c in range(cols):
				var wx := x - w * 0.5 + (c + 0.5) * (w / float(cols))
				frames.append(Transform3D(Basis().scaled(Vector3(2.9, 2.5, 0.08)), Vector3(wx, wy, z + face * (d * 0.5 + 0.035))))
				var t := Transform3D(Basis().scaled(Vector3(2.6, 2.2, 0.10)), Vector3(wx, wy, z + face * (d * 0.5 + 0.055)))
				if randf() < 0.3:
					glass_l.append(t)
				else:
					glass_d.append(t)
		var cols2: int = clampi(int(d / 5.0), 1, 30)
		for r in range(rows):
			var wy2 := y0 + (r + 0.5) * fh
			for c in range(cols2):
				var wz := z - d * 0.5 + (c + 0.5) * (d / float(cols2))
				frames.append(Transform3D(Basis().scaled(Vector3(0.08, 2.5, 2.9)), Vector3(x + face * (w * 0.5 + 0.035), wy2, wz)))
				var t2 := Transform3D(Basis().scaled(Vector3(0.10, 2.2, 2.6)), Vector3(x + face * (w * 0.5 + 0.055), wy2, wz))
				if randf() < 0.3:
					glass_l.append(t2)
				else:
					glass_d.append(t2)
	_mm(frames, grey)
	_mm(glass_d, win_mat)
	_mm(glass_l, lit_mat)

	var roof := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(w + 0.5, 0.5, d + 0.5)
	roof.mesh = rb
	roof.material_override = Mats.flat(Color(0.32, 0.33, 0.35), 0.9)
	roof.position = Vector3(x, h + 0.15, z)
	add_child(roof)

	var base := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(w + 0.16, 1.2, d + 0.16)
	base.mesh = bb
	base.material_override = Mats.flat(Color(0.14, 0.15, 0.16), 0.9)
	base.position = Vector3(x, 0.6, z)
	add_child(base)


func _facade_tower(x: float, z: float, w: float, d: float, h: float) -> void:
	var slab := Mats.flat(Color(0.90, 0.87, 0.80), 0.9)
	var accent := Mats.flat(Color(0.48, 0.46, 0.45), 0.9)
	var frames: Array = []
	var glass_d: Array = []
	var glass_l: Array = []
	var rows: int = maxi(int((h - 1.2) / 3.0), 1)
	var y0 := 1.2
	var fh := (h - y0 - 0.8) / float(rows)
	for face: float in [-1.0, 1.0]:
		var cols: int = clampi(int(w / 2.6), 1, 30)
		for c in range(cols):
			var wx := x - w * 0.5 + (c + 0.5) * (w / float(cols))
			var balc := c % 3 == 1
			for r in range(rows):
				var wy := y0 + (r + 0.5) * fh
				var t := Transform3D(Basis().scaled(Vector3(1.35, 1.45, 0.09)), Vector3(wx, wy, z + face * (d * 0.5 + 0.03)))
				if randf() < 0.15:
					glass_l.append(t)
				else:
					glass_d.append(t)
				frames.append(Transform3D(Basis().scaled(Vector3(1.7, 0.10, 0.14)), Vector3(wx, wy - 0.76, z + face * (d * 0.5 + 0.04))))
				if balc:
					frames.append(Transform3D(Basis().scaled(Vector3(2.3, 0.16, 0.85)), Vector3(wx, wy - fh * 0.40, z + face * (d * 0.5 + 0.42))))
					frames.append(Transform3D(Basis().scaled(Vector3(2.3, 0.92, 0.10)), Vector3(wx, wy - fh * 0.40 + 0.54, z + face * (d * 0.5 + 0.82))))
		for c in range(0, cols, 4):
			var ax := x - w * 0.5 + c * (w / float(cols)) + 0.2
			frames.append(Transform3D(Basis().scaled(Vector3(0.55, h - 0.6, 0.14)), Vector3(ax, h * 0.5, z + face * (d * 0.5 + 0.04))))
		var cols2: int = clampi(int(d / 2.6), 1, 30)
		for c in range(cols2):
			var wz := z - d * 0.5 + (c + 0.5) * (d / float(cols2))
			for r in range(rows):
				var wy2 := y0 + (r + 0.5) * fh
				var t2 := Transform3D(Basis().scaled(Vector3(0.09, 1.45, 1.35)), Vector3(x + face * (w * 0.5 + 0.03), wy2, wz))
				if randf() < 0.15:
					glass_l.append(t2)
				else:
					glass_d.append(t2)
				frames.append(Transform3D(Basis().scaled(Vector3(0.14, 0.10, 1.7)), Vector3(x + face * (w * 0.5 + 0.04), wy2 - 0.76, wz)))
	_mm(frames, slab, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_mm(glass_d, win_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_mm(glass_l, lit_mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var cap := MeshInstance3D.new()
	var cb := BoxMesh.new()
	cb.size = Vector3(w + 0.5, 0.5, d + 0.5)
	cap.mesh = cb
	cap.material_override = slab
	cap.position = Vector3(x, h + 0.2, z)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cap)

	var band := MeshInstance3D.new()
	var bnd := BoxMesh.new()
	bnd.size = Vector3(w + 0.36, 1.8, d + 0.36)
	band.mesh = bnd
	band.material_override = accent
	band.position = Vector3(x, h - 1.2, z)
	band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(band)

	var core := MeshInstance3D.new()
	var kb := BoxMesh.new()
	kb.size = Vector3(w * 0.34, 3.0, d * 0.42)
	core.mesh = kb
	core.material_override = Mats.flat(Color(0.40, 0.39, 0.38), 0.95)
	core.position = Vector3(x, h + 1.4, z)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(core)


func _decorate(x: float, z: float, w: float, d: float, h: float) -> void:
	if win_mat == null:
		win_mat = StandardMaterial3D.new()
		win_mat.albedo_color = Color(0.055, 0.07, 0.085)
		win_mat.metallic = 0.7
		win_mat.roughness = 0.14
		trim_mat = Mats.flat(Color(0.26, 0.25, 0.23), 0.9)
		lit_mat = StandardMaterial3D.new()
		lit_mat.albedo_color = Color(0.92, 0.74, 0.46)
		lit_mat.emission_enabled = true
		lit_mat.emission = Color(1.0, 0.72, 0.40)
		lit_mat.emission_energy_multiplier = 1.5
		win_box = BoxMesh.new()
		win_box.size = Vector3(1.0, 1.0, 1.0)
	if h < 3.2:
		return
	var rows: int = clampi(int(h / 3.4), 1, 12)
	var y0 := 1.7
	var span := maxf(h - y0 - 0.8, 0.6)
	var cols: int = clampi(int(w / 3.0), 1, 24)
	var cols2: int = clampi(int(d / 3.0), 1, 24)
	var xf_dark: Array = []
	var xf_lit: Array = []
	var xf_trim: Array = []
	for face: float in [-1.0, 1.0]:
		for r in range(rows):
			for c in range(cols):
				var ww: float = minf(0.95, w / float(cols) * 0.42)
				var wh: float = minf(1.05, span / float(rows) * 0.46)
				var wx := x - w * 0.5 + (c + 0.5) * (w / float(cols))
				var wy := y0 + (r + 0.5) * (span / float(rows))
				var t := Transform3D(Basis().scaled(Vector3(ww, wh, 0.09)), Vector3(wx, wy, z + face * (d * 0.5 + 0.02)))
				if randf() < 0.22:
					xf_lit.append(t)
				else:
					xf_dark.append(t)
				xf_trim.append(Transform3D(Basis().scaled(Vector3(ww + 0.16, 0.07, 0.16)), Vector3(wx, wy - wh * 0.5 - 0.04, z + face * (d * 0.5 + 0.03))))
		for r in range(rows):
			for c in range(cols2):
				var ww2: float = minf(0.95, d / float(cols2) * 0.42)
				var wh2: float = minf(1.05, span / float(rows) * 0.46)
				var wz := z - d * 0.5 + (c + 0.5) * (d / float(cols2))
				var wy2 := y0 + (r + 0.5) * (span / float(rows))
				var t2 := Transform3D(Basis().scaled(Vector3(0.09, wh2, ww2)), Vector3(x + face * (w * 0.5 + 0.02), wy2, wz))
				if randf() < 0.22:
					xf_lit.append(t2)
				else:
					xf_dark.append(t2)
				xf_trim.append(Transform3D(Basis().scaled(Vector3(0.16, 0.07, ww2 + 0.16)), Vector3(x + face * (w * 0.5 + 0.03), wy2 - wh2 * 0.5 - 0.04, wz)))
	_mm(xf_dark, win_mat)
	_mm(xf_lit, lit_mat)
	_mm(xf_trim, trim_mat)

	var cap_mi := MeshInstance3D.new()
	var cap_bm := BoxMesh.new()
	cap_bm.size = Vector3(w + 0.24, 0.22, d + 0.24)
	cap_mi.mesh = cap_bm
	if map_def.get("gen", "") == "harbin" and h <= 26.0:
		cap_mi.material_override = Mats.pbr("RoofingTiles015A", 0.35, _hb_tex_tint("RoofingTiles015A", Color(0.46, 0.30, 0.26), 1.0), 1.3)
	else:
		cap_mi.material_override = trim_mat
	cap_mi.position = Vector3(x, h + 0.02, z)
	add_child(cap_mi)

	var base_mi := MeshInstance3D.new()
	var base_bm := BoxMesh.new()
	base_bm.size = Vector3(w + 0.10, 0.26, d + 0.10)
	base_mi.mesh = base_bm
	base_mi.material_override = trim_mat
	base_mi.position = Vector3(x, 0.13, z)
	add_child(base_mi)


func _mm(list: Array, mat: Material, shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_ON) -> void:
	if list.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = win_box
	mm.instance_count = list.size()
	for i in range(list.size()):
		mm.set_instance_transform(i, list[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = shadow
	add_child(mmi)


func _setup_audio() -> void:
	for k in [["wind", -21.0], ["battle", -19.0]]:
		var path := "res://assets/audio/%s.wav" % k[0]
		if not ResourceLoader.exists(path):
			continue
		var p := AudioStreamPlayer.new()
		var st = load(path)
		if st is AudioStreamWAV:
			(st as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		p.stream = st
		p.volume_db = float(k[1])
		add_child(p)
		p.play()


func _setup_postfx() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var fx: ColorRect = load("res://scripts/postfx.gd").new()
	layer.add_child(fx)


func _build_dressing() -> void:
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	var wood := Mats.flat(Color(0.30, 0.24, 0.17), 0.92)
	var rust := Mats.metal(3.0, Color(0.30, 0.26, 0.22))
	var steel := Mats.metal(5.0, Color(0.34, 0.35, 0.36))
	var concrete := Mats.pbr("Concrete016", 0.8, Color(0.62, 0.60, 0.56), 1.4)

	_sandbag_line(Vector3(-7.0, 0, 11.0), 0.0, 6, sand)
	_sandbag_line(Vector3(10.0, 0, 1.0), 90.0, 5, sand)
	_sandbag_line(Vector3(1.0, 0, -6.0), 20.0, 5, sand)
	_sandbag_line(Vector3(-14.0, 0, 26.0), 0.0, 4, sand)

	_container(Vector3(-34.0, 0, 40.0), 8.0, rust)
	_container(Vector3(-26.0, 0, 41.0), 96.0, steel)
	_container(Vector3(-30.0, 0, 82.0), 4.0, steel)
	_container(Vector3(32.0, 0, -84.0), 88.0, rust)
	_sandbag_line(Vector3(-8.0, 0, 72.0), 0.0, 6, sand)
	_sandbag_line(Vector3(8.0, 0, -70.0), 0.0, 6, sand)
	_sandbag_line(Vector3(38.0, 0, 48.0), 0.0, 5, sand)
	_power_pole(Vector3(12.0, 0, 78.0), 0.0, wood)
	_power_pole(Vector3(12.0, 0, -78.0), 0.0, wood)
	_lamp(Vector3(-16.0, 0, 84.0), 0.0, steel)
	_lamp(Vector3(16.0, 0, -84.0), 180.0, steel)

	for spec in [[Vector3(-46.0, 0, 18.0), 0.0], [Vector3(-46.0, 0, 26.0), 0.0], [Vector3(46.0, 0, -10.0), 90.0]]:
		_power_pole(spec[0], spec[1], wood)
	_fence(Vector3(30.0, 0, 46.0), 0.0, 6, steel)
	_fence(Vector3(-30.0, 0, -40.0), 90.0, 5, steel)
	_lamp(Vector3(16.0, 0, 34.0), 200.0, steel)
	_lamp(Vector3(-18.0, 0, -24.0), 20.0, steel)
	_sign(Vector3(-8.0, 0, 42.0), 10.0, steel)

	for i in range(14):
		var a := randf() * TAU
		var r := randf_range(8.0, 46.0)
		var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(0.3, 1.1), randf_range(0.08, 0.28), randf_range(0.3, 1.0))
		mi.mesh = bm
		mi.material_override = concrete if i % 2 == 0 else sand
		mi.position = p + Vector3(0, 0.1, 0)
		mi.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
		add_child(mi)


func _spot_free(x: float, z: float, margin := 1.5) -> bool:
	var lim: float = map_half - 18.0
	if absf(x) > lim or absf(z) > lim:
		return false
	var p := Vector2(x, z)
	for r in obstacles:
		var half: Vector2 = r.size * 0.5
		if Rect2(r.position - half, r.size).grow(margin).has_point(p):
			return false
		if Rect2(r.position, r.size).grow(margin).has_point(p):
			return false
	for o in obstacles3:
		if float(o[1]) > 1.6:
			continue
		var r3: Rect2 = o[0]
		var h3: Vector2 = r3.size * 0.5
		if Rect2(r3.position - h3, r3.size).grow(margin).has_point(p):
			return false
	return true


func _barrier(pos: Vector3, yaw: float, w: float, d: float, h: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, d)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos + Vector3(0, h * 0.5, 0)
	mi.rotation.y = deg_to_rad(yaw)
	add_child(mi)
	var top := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(w + 0.14, 0.14, d + 0.14)
	top.mesh = tb
	top.material_override = Mats.pbr("Concrete034", 0.9, Color(0.48, 0.47, 0.44), 1.6)
	top.position = Vector3(0, h * 0.5, 0)
	mi.add_child(top)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, d)
	cs.shape = bs
	body.add_child(cs)
	body.position = mi.position
	body.rotation.y = mi.rotation.y
	add_child(body)
	var ca: float = absf(cos(deg_to_rad(yaw)))
	var sa: float = absf(sin(deg_to_rad(yaw)))
	var ex: float = ca * w + sa * d
	var ez: float = sa * w + ca * d
	obstacles.append(Rect2(Vector2(pos.x - ex * 0.5, pos.z - ez * 0.5), Vector2(ex, ez)))


func _build_sector_cover() -> void:
	_cover_nodes.clear()
	_cover_obs.clear()
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	var concrete := Mats.pbr("Concrete016", 0.8, Color(0.62, 0.60, 0.56), 1.4)
	var sheet := Mats.metal(3.0, Color(0.36, 0.38, 0.36))
	for sd in sectors:
		var c: Vector3 = sd[0]
		var rr: float = float(sd[1]) * 0.86
		# 朝我方来路留出缺口，避免掩体环把据点围成死胡同
		var to_ally: float = atan2(ally_spawn.z - c.z, ally_spawn.x - c.x)
		var ch0 := get_child_count()
		var ob0 := obstacles.size()
		for k in range(10):
			var a: float = float(k) / 10.0 * TAU + 0.22 + float((int(c.x) + int(c.z)) % 5) * 0.12
			if cos(a - to_ally) > 0.5:
				continue
			var px: float = c.x + cos(a) * rr
			var pz: float = c.z + sin(a) * rr
			if not _spot_free(px, pz, 2.0):
				continue
			if k % 3 == 0:
				_sandbag_line(Vector3(px, 0.0, pz), rad_to_deg(a), 5, sand)
			elif k % 3 == 1:
				_barrier(Vector3(px, 0.0, pz), rad_to_deg(a) + 90.0, 3.4, 0.55, 1.35, concrete)
			else:
				_barrier(Vector3(px, 0.0, pz), rad_to_deg(a) + 90.0, 2.8, 0.9, 1.9, sheet)
		_cover_nodes.append(get_children().slice(ch0))
		_cover_obs.append([ob0, obstacles.size()])


# 掩体环如果恰好和建筑一起把据点封成孤岛，士兵就再也走不进来。
# 烘焙完寻路网格后检查一遍连通性，被围死的据点直接撤掉它周围的掩体环再重新烘焙。
func _ensure_sectors_connected() -> void:
	if nav == null or sectors.is_empty() or _cover_nodes.is_empty():
		return
	if nav.comp.is_empty():
		return
	for attempt in range(sectors.size()):
		var ac: Vector2i = nav.cell_of(ally_spawn)
		if not nav.is_free(ac):
			ac = nav.nearest_free(ac)
		if ac.x < 0:
			return
		var ally_comp: int = nav.comp[ac.y * nav.n + ac.x]
		var bad := -1
		for si in range(mini(sectors.size(), _cover_nodes.size())):
			var c: Vector3 = sectors[si][0]
			var cc: Vector2i = nav.cell_of(c)
			if not nav.is_free(cc):
				cc = nav.nearest_free(cc)
			if cc.x < 0 or nav.comp[cc.y * nav.n + cc.x] != ally_comp:
				bad = si
				break
		if bad < 0:
			return
		for nd in _cover_nodes[bad]:
			if is_instance_valid(nd):
				if nd.get_parent() == self:
					remove_child(nd)
				nd.queue_free()
		_cover_nodes[bad] = []
		var rg: Array = _cover_obs[bad]
		var lo: int = int(rg[0])
		var cnt: int = int(rg[1]) - lo
		for k in range(cnt):
			if lo < obstacles.size():
				obstacles.remove_at(lo)
		for sj in range(bad + 1, _cover_obs.size()):
			_cover_obs[sj][0] = int(_cover_obs[sj][0]) - cnt
			_cover_obs[sj][1] = int(_cover_obs[sj][1]) - cnt
		_cover_obs[bad] = [lo, lo]
		nav = NavGrid.new(map_size, 1.6, obstacles, obstacles3, stairs_spec, holes_spec, nav_floors, nav_floor_y, floor_regions, map_size <= 1300.0)
	print("sector connectivity: cover rings removed but a sector is still cut off")


func _sandbag_line(pos: Vector3, yaw: float, count: int, mat: Material) -> void:
	var dir := Vector3(cos(deg_to_rad(yaw)), 0, sin(deg_to_rad(yaw)))
	var side := Vector3(-dir.z, 0, dir.x)
	for row in range(3):
		var n: int = count - row % 2
		for i in range(n):
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.52, 0.19, 0.30)
			mi.mesh = bm
			mi.material_override = mat
			mi.position = pos + side * (i - n * 0.5) * 0.52 + Vector3(0, 0.10 + row * 0.19, 0) + dir * (row % 2) * 0.12
			mi.rotation.y = deg_to_rad(yaw) + randf_range(-0.06, 0.06)
			add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.52 * count, 0.58, 0.38)
	cs.shape = bs
	body.add_child(cs)
	body.position = pos + Vector3(0, 0.29, 0)
	body.rotation.y = deg_to_rad(yaw)
	add_child(body)
	obstacles.append(Rect2(Vector2(pos.x, pos.z), Vector2(0.52 * count, 0.38)) if absf(cos(deg_to_rad(yaw))) > 0.5
		else Rect2(Vector2(pos.x, pos.z), Vector2(0.38, 0.52 * count)))


func _container(pos: Vector3, yaw: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(6.0, 2.6, 2.4)
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos + Vector3(0, 1.3, 0)
	mi.rotation.y = deg_to_rad(yaw)
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(6.0, 2.6, 2.4)
	cs.shape = bs
	body.add_child(cs)
	body.position = mi.position
	body.rotation.y = mi.rotation.y
	add_child(body)
	var half := Vector2(3.0, 1.2)
	var c := Vector2(pos.x, pos.z)
	obstacles.append(Rect2(c - half, half * 2.0))


func _power_pole(pos: Vector3, yaw: float, mat: Material) -> void:
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.10
	cm.bottom_radius = 0.14
	cm.height = 8.0
	pole.mesh = cm
	pole.material_override = mat
	pole.position = pos + Vector3(0, 4.0, 0)
	add_child(pole)
	var arm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.8, 0.10, 0.10)
	arm.mesh = bm
	arm.material_override = mat
	arm.position = pos + Vector3(0, 7.4, 0)
	arm.rotation.y = deg_to_rad(yaw)
	add_child(arm)


func _fence(pos: Vector3, yaw: float, segs: int, mat: Material, step := 2.0) -> void:
	var dir := Vector3(cos(deg_to_rad(yaw)), 0, sin(deg_to_rad(yaw)))
	var rot := Basis().from_euler(Vector3(0, deg_to_rad(yaw), 0))
	var posts: Array = []
	var rails: Array = []
	for i in range(segs + 1):
		var p := pos + dir * (i * step) + Vector3(0, 0.85, 0)
		posts.append(Transform3D(Basis().scaled(Vector3(0.09, 1.7, 0.09)), p))
	for i in range(segs):
		for h in [0.55, 1.35]:
			var r := pos + dir * (i * step + step * 0.5) + Vector3(0, h, 0)
			rails.append(Transform3D(rot * Basis().scaled(Vector3(step, 0.05, 0.05)), r))
	_mm(posts, mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_mm(rails, mat, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _lamp(pos: Vector3, yaw: float, mat: Material) -> void:
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.10
	cm.height = 5.2
	pole.mesh = cm
	pole.material_override = mat
	pole.position = pos + Vector3(0, 2.6, 0)
	add_child(pole)
	var head := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.7, 0.12, 0.28)
	head.mesh = bm
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.albedo_color = Color(1.0, 0.92, 0.75)
	hm.emission_enabled = true
	hm.emission = Color(1.0, 0.88, 0.66)
	hm.emission_energy_multiplier = 2.2
	head.material_override = hm
	head.position = pos + Vector3(cos(deg_to_rad(yaw)) * 0.6, 5.2, sin(deg_to_rad(yaw)) * 0.6)
	add_child(head)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.86, 0.62)
	light.light_energy = 2.2
	light.omni_range = 14.0
	light.position = head.position + Vector3(0, -0.2, 0)
	add_child(light)


func _sign(pos: Vector3, yaw: float, mat: Material) -> void:
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.04
	cm.bottom_radius = 0.05
	cm.height = 2.6
	pole.mesh = cm
	pole.material_override = mat
	pole.position = pos + Vector3(0, 1.3, 0)
	add_child(pole)
	var panel := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.2, 0.75, 0.06)
	panel.mesh = bm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.72, 0.68, 0.24)
	pm.roughness = 0.7
	panel.material_override = pm
	panel.position = pos + Vector3(0, 2.3, 0)
	panel.rotation.y = deg_to_rad(yaw)
	add_child(panel)


func _build_campus() -> void:
	var pond := Mats.pbr("Concrete016", 0.9, Color(0.62, 0.59, 0.54), 1.5)
	var dark := Mats.metal(2.0, Color(0.20, 0.21, 0.22))
	var line := Mats.flat(Color(0.88, 0.88, 0.85), 0.9)
	var white := Mats.flat(Color(0.92, 0.92, 0.92), 0.6)
	var cx := 325.5
	var cz := 17.5
	var fz := 21.5

	# 道路：南侧群力第二大道、东侧朗江路
	var road_mat := Mats.pbr("Asphalt033", 0.08, Color(0.85, 0.85, 0.86))
	_flat_strip(Vector3(250.0, 0.012, 132.0), Vector3(300.0, 0.02, 14.0), road_mat)
	_flat_strip(Vector3(390.0, 0.012, 0.0), Vector3(12.0, 0.02, 260.0), road_mat)
	var dash := Mats.flat(Color(0.88, 0.88, 0.84), 0.95)
	for k in range(19):
		_flat_strip(Vector3(112.0 + k * 15.0, 0.024, 132.0), Vector3(3.0, 0.012, 0.18), dash)
	for k in range(17):
		_flat_strip(Vector3(390.0, 0.024, -120.0 + k * 15.0), Vector3(0.18, 0.012, 3.0), dash)

	# 跑道：椭圆环
	var track := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 11.0
	tm.outer_radius = 15.0
	tm.rings = 72
	tm.ring_segments = 10
	track.mesh = tm
	track.material_override = Mats.flat(Color(0.62, 0.27, 0.18), 0.95)
	track.position = Vector3(cx, 0.03, cz)
	track.scale = Vector3(3.517, 0.012, 5.41)
	add_child(track)
	for lr in [11.9, 12.8, 13.7, 14.6]:
		var ln := MeshInstance3D.new()
		var lt := TorusMesh.new()
		lt.inner_radius = lr
		lt.outer_radius = lr + 0.10
		lt.rings = 72
		lt.ring_segments = 4
		ln.mesh = lt
		ln.material_override = white
		ln.position = Vector3(cx, 0.055, cz)
		ln.scale = Vector3(3.517, 0.05, 5.41)
		add_child(ln)

	# 草坪 + 修剪条纹
	var field := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = Vector2(70.3, 94.7)
	field.mesh = fp
	field.material_override = Mats.flat(Color(0.15, 0.36, 0.14), 0.95)
	field.position = Vector3(cx, 0.026, fz)
	add_child(field)
	for k in range(10):
		if k % 2 == 0:
			_flat_strip(Vector3(cx, 0.032, fz + k * 9.47 - 42.6), Vector3(69.8, 0.008, 9.0), Mats.flat(Color(0.21, 0.47, 0.19), 0.95))

	# 白线：边线、中线、中圈、禁区、球门
	_flat_strip(Vector3(cx, 0.05, fz - 45.35), Vector3(66.3, 0.014, 0.3), line)
	_flat_strip(Vector3(cx, 0.05, fz + 45.35), Vector3(66.3, 0.014, 0.3), line)
	_flat_strip(Vector3(cx - 33.15, 0.05, fz), Vector3(0.3, 0.014, 91.0), line)
	_flat_strip(Vector3(cx + 33.15, 0.05, fz), Vector3(0.3, 0.014, 91.0), line)
	_flat_strip(Vector3(cx, 0.05, fz), Vector3(66.3, 0.014, 0.3), line)
	var circ := MeshInstance3D.new()
	var ct := TorusMesh.new()
	ct.inner_radius = 8.9
	ct.outer_radius = 9.2
	ct.rings = 56
	ct.ring_segments = 6
	circ.mesh = ct
	circ.material_override = line
	circ.position = Vector3(cx, 0.05, fz)
	circ.scale = Vector3(1.0, 0.08, 1.0)
	add_child(circ)
	for sdir in [-1.0, 1.0]:
		var zb: float = fz + sdir * 45.35
		_flat_strip(Vector3(cx, 0.05, zb - sdir * 16.5), Vector3(40.3, 0.014, 0.3), line)
		_flat_strip(Vector3(cx - 20.15, 0.05, zb - sdir * 8.25), Vector3(0.3, 0.014, 16.5), line)
		_flat_strip(Vector3(cx + 20.15, 0.05, zb - sdir * 8.25), Vector3(0.3, 0.014, 16.5), line)
		var gz: float = fz + sdir * 45.8
		_flat_strip(Vector3(cx - 3.66, 1.22, gz), Vector3(0.2, 2.44, 0.2), white)
		_flat_strip(Vector3(cx + 3.66, 1.22, gz), Vector3(0.2, 2.44, 0.2), white)
		_flat_strip(Vector3(cx, 2.44, gz), Vector3(7.5, 0.2, 0.2), white)

	# 彩色球场：四块竖条（蓝红红蓝）
	var court_x := 192.9
	var court_z := 60.6
	var cols := [Color(0.24, 0.46, 0.74), Color(0.72, 0.20, 0.18), Color(0.72, 0.20, 0.18), Color(0.24, 0.46, 0.74)]
	for ci in range(4):
		var px := court_x - 21.7 + ci * 14.47
		var cu := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(13.9, 38.6)
		cu.mesh = pm
		cu.material_override = Mats.flat(cols[ci], 0.9)
		cu.position = Vector3(px, 0.024, court_z)
		add_child(cu)
		_flat_strip(Vector3(px, 0.045, court_z - 19.3), Vector3(13.9, 0.014, 0.22), line)
		_flat_strip(Vector3(px, 0.045, court_z + 19.3), Vector3(13.9, 0.014, 0.22), line)
		_flat_strip(Vector3(px, 0.045, court_z), Vector3(13.9, 0.014, 0.22), line)
	_flat_strip(Vector3(court_x - 28.95, 0.045, court_z), Vector3(0.22, 0.014, 38.6), line)
	_flat_strip(Vector3(court_x + 28.95, 0.045, court_z), Vector3(0.22, 0.014, 38.6), line)
	for dx in [-14.47, 0.0, 14.47]:
		_flat_strip(Vector3(court_x + dx, 0.045, court_z), Vector3(0.22, 0.014, 38.6), line)

	# 中央灰色广场 + 体育馆深色屋顶
	_flat_strip(Vector3(241.6, 0.014, 24.9), Vector3(56.8, 0.02, 104.1), Mats.pbr("Concrete016", 1.2, Color(0.50, 0.50, 0.48), 1.5))
	_flat_strip(Vector3(182.1, 13.06, 20.2), Vector3(52.5, 0.3, 37.4), Mats.flat(Color(0.11, 0.25, 0.19), 0.9))

	_planter(Vector3(191.6, 0.0, 109.5))

	for zt in [124.2, 127.6]:
		for k in range(8):
			var fx := 228.0 + k * 15.6
			_flat_strip(Vector3(fx, 0.11, zt), Vector3(8.0, 0.22, 2.4), Mats.flat(Color(0.16, 0.32, 0.14), 0.95))
			var fc: Color = [Color(0.72, 0.16, 0.14), Color(0.82, 0.46, 0.12), Color(0.84, 0.72, 0.16)][(k + int(zt)) % 3]
			_flat_strip(Vector3(fx, 0.30, zt), Vector3(6.8, 0.20, 1.6), Mats.flat(fc, 0.9))

	# 主校门（正对教学楼，进门左手篮球场、右手操场）：红砖门柱 + 钢架 + 校名
	var brick := Mats.pbr("Concrete034", 0.9, Color(0.46, 0.16, 0.12), 1.6)
	var steel := Mats.metal(0.6, Color(0.16, 0.17, 0.18))
	for gx in [230.0, 253.2]:
		_flat_strip(Vector3(gx, 3.4, 120.3), Vector3(3.2, 6.8, 2.6), brick)
	var lintel := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(24.0, 0.9, 2.8)
	lintel.mesh = lb
	lintel.material_override = steel
	lintel.position = Vector3(241.6, 7.1, 120.3)
	add_child(lintel)
	_flat_strip(Vector3(241.6, 8.45, 120.3), Vector3(23.0, 0.12, 0.12), steel)
	_flat_strip(Vector3(241.6, 7.75, 120.3), Vector3(23.0, 0.12, 0.12), steel)
	for fx in [231.0, 241.6, 252.2]:
		_flat_strip(Vector3(fx, 8.1, 120.3), Vector3(0.14, 1.4, 0.14), steel)
		_flat_strip(Vector3(fx, 9.0, 120.3), Vector3(0.08, 2.2, 0.08), steel)
		var flag := MeshInstance3D.new()
		var fm := QuadMesh.new()
		fm.size = Vector2(1.5, 0.95)
		flag.mesh = fm
		flag.material_override = Mats.flat(Color(0.78, 0.12, 0.10), 0.85)
		flag.position = Vector3(fx + 0.78, 9.55, 120.3)
		add_child(flag)
	_place_label("哈尔滨市松南学校", Vector3(241.6, 8.62, 121.4), 0.0, 170, 0.0135, Color(0.90, 0.92, 0.94))

	# 西侧侧门：红砖矮柱 + 钢架
	for gx in [173.0, 187.0]:
		_flat_strip(Vector3(gx, 2.6, 120.3), Vector3(2.6, 5.2, 2.2), brick)
	var wl := MeshInstance3D.new()
	var wb := BoxMesh.new()
	wb.size = Vector3(16.0, 0.7, 2.4)
	wl.mesh = wb
	wl.material_override = steel
	wl.position = Vector3(180.0, 4.6, 120.3)
	add_child(wl)

	# 门内三支铅笔雕塑
	_pencil(234.5, 113.0, 5.2, Color(0.80, 0.14, 0.12))
	_pencil(237.8, 111.8, 4.4, Color(0.16, 0.34, 0.72))
	_pencil(241.0, 113.0, 6.0, Color(0.80, 0.14, 0.12))

	# 黑色松南柱 + 白球顶（门内西侧）
	var col_x := 172.0
	var col_z := 113.5
	var pillar := MeshInstance3D.new()
	var pcl := CylinderMesh.new()
	pcl.top_radius = 0.38
	pcl.bottom_radius = 0.40
	pcl.height = 5.4
	pillar.mesh = pcl
	pillar.material_override = Mats.metal(0.5, Color(0.07, 0.07, 0.08))
	pillar.position = Vector3(col_x, 2.7, col_z)
	add_child(pillar)
	var orb := MeshInstance3D.new()
	var om := SphereMesh.new()
	om.radius = 0.55
	om.height = 1.1
	orb.mesh = om
	orb.material_override = Mats.flat(Color(0.90, 0.90, 0.88), 0.6)
	orb.position = Vector3(col_x, 5.95, col_z)
	add_child(orb)
	_place_label("松南", Vector3(col_x, 3.4, col_z + 0.42), 0.0, 120, 0.012, Color(0.92, 0.72, 0.26))

	# 门内停车场
	_parking(211.0, 108.0, 24.0, 16.0, 6, true)

	# 校门前黄色斑马线（主门 + 侧门）
	var yellow := Mats.flat(Color(0.86, 0.72, 0.18), 0.85)
	for k in range(6):
		_flat_strip(Vector3(235.0 + k * 2.2, 0.03, 130.0), Vector3(1.2, 0.012, 11.0), yellow)
	for k in range(5):
		_flat_strip(Vector3(175.5 + k * 2.2, 0.03, 130.0), Vector3(1.2, 0.012, 11.0), yellow)

	var badge_path := "res://assets/textures/songnan_badge.webp"
	if ResourceLoader.exists(badge_path):
		var badge := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.9, 1.9)
		badge.mesh = qm
		var bmat := StandardMaterial3D.new()
		bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bmat.albedo_texture = load(badge_path)
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		badge.material_override = bmat
		badge.position = Vector3(253.2, 4.6, 121.65)
		add_child(badge)

	_fence(Vector3(128.0, 0.0, -120.5), 0.0, 63, dark, 4.0)
	_fence(Vector3(128.0, 0.0, 120.3), 0.0, 10, dark, 4.0)
	_fence(Vector3(190.0, 0.0, 120.3), 0.0, 10, dark, 4.0)
	_fence(Vector3(254.0, 0.0, 120.3), 0.0, 31, dark, 4.0)
	_fence(Vector3(379.6, 0.0, -120.5), 90.0, 60, dark, 4.0)
	_fence(Vector3(128.0, 0.0, -120.5), 90.0, 60, dark, 4.0)

	for tz in range(-110, 114, 24):
		_tree(Vector3(126.2, 0.0, float(tz)))
	for tz in range(-55, 92, 22):
		_tree(Vector3(271.6, 0.0, float(tz)))
	# 灌木丛：沿南围栏内侧、广场两侧，可遮挡视线
	for bx in range(132, 372, 16):
		if bx in range(168, 192) or bx in range(228, 256):
			continue
		_bush(Vector3(bx, 0.0, 115.0), randf_range(0.9, 1.2))
	for bx in range(134, 178, 14):
		_bush(Vector3(bx, 0.0, 30.0), randf_range(0.8, 1.1))
	for bx in range(278, 372, 16):
		_bush(Vector3(bx, 0.0, 40.0), randf_range(0.8, 1.1))

	_lamp(Vector3(182.0, 0.0, 124.6), 90.0, Mats.metal(4.0, Color(0.24, 0.25, 0.26)))
	_lamp(Vector3(201.0, 0.0, 124.6), 270.0, Mats.metal(4.0, Color(0.24, 0.25, 0.26)))

	# 教学楼群 A、B 两栋：空心可进入，三层，走廊 + 两侧教室 + 双跑楼梯，可从窗口和楼上交火
	_build_teach_hollow(232.8, -89.4, 43.3, 16.5, 15.0, false, -1.0, Color(0.74, 0.27, 0.15))
	_build_teach_hollow(282.6, -92.0, 78.0, 27.9, 18.0, true, 1.0, Color(0.74, 0.27, 0.15))
	# 其余三栋：D 栋（南北长）、C 栋（东西长，西端缩到 D 栋东墙边避免打架）、E 栋（B 栋东侧小楼）
	_build_teach_hollow(148.3, -36.6, 73.0, 21.6, 15.5, false, -1.0, Color(0.72, 0.28, 0.16))
	_build_teach_hollow(196.2, -38.3, 71.9, 24.9, 15.5, true, -1.0, Color(0.68, 0.26, 0.14))
	_build_teach_hollow(330.1, -78.8, 29.2, 16.2, 15.5, false, -1.0, Color(0.72, 0.28, 0.16))


func _grid_center(v: float) -> float:
	return round((v - 0.8) / 1.6) * 1.6 + 0.8


func _th_pos(ctx: Dictionary, w: float, v: float, y: float) -> Vector3:
	var cx: float = ctx.cx
	var cz: float = ctx.cz
	var s: float = ctx.s
	if ctx.axis_x:
		return Vector3(cx + s * w, y, cz + v)
	return Vector3(cx + v, y, cz + s * w)


func _th_box(ctx: Dictionary, list: Array, w0: float, w1: float, v0: float, v1: float, y0: float, y1: float, kind: String, pad := 0.2) -> void:
	if w1 - w0 <= 0.001 or v1 - v0 <= 0.001 or y1 - y0 <= 0.001:
		return
	var c: Vector3 = _th_pos(ctx, (w0 + w1) * 0.5, (v0 + v1) * 0.5, (y0 + y1) * 0.5)
	var dw: float = w1 - w0
	var dv: float = v1 - v0
	var dy: float = y1 - y0
	var sz: Vector3 = Vector3(dw, dy, dv) if ctx.axis_x else Vector3(dv, dy, dw)
	list.append(Transform3D(Basis().scaled(sz), c))
	if kind == "trim" or kind == "slab":
		ctx.shapes.append([c, sz, Basis()])
		if kind == "slab":
			var flf: float = y1 / 4.7
			var fli: int = int(round(flf))
			if fli >= 1 and fli <= 2 and absf(y1 - float(fli) * 4.7) < 0.02:
				floor_regions.append([Rect2(Vector2(c.x, c.z), Vector2(sz.x, sz.z)), fli])
		return
	ctx.shapes.append([c, sz, Basis()])
	obstacles3.append([Rect2(Vector2(c.x, c.z), Vector2(sz.x, sz.z)), y0, y1, pad])


func _th_hole(ctx: Dictionary, w0: float, w1: float, v0: float, v1: float, fls: Array) -> void:
	var p0: Vector3 = _th_pos(ctx, w0, v0, 0.0)
	var p1: Vector3 = _th_pos(ctx, w1, v1, 0.0)
	var r := Rect2(Vector2((p0.x + p1.x) * 0.5, (p0.z + p1.z) * 0.5), Vector2(absf(p1.x - p0.x), absf(p1.z - p0.z)))
	holes_spec.append([r, fls])


# 一面带窗的墙：a 是沿墙方向，b 是墙厚方向
func _th_win_span(ctx: Dictionary, ext_xf: Array, trim_xf: Array, is_long: bool, a0: float, a1: float, b0: float, b1: float, fy: float, out_max: bool) -> void:
	var win_lo := 1.15
	var win_hi := 2.95
	var ch := 4.46
	var span: float = a1 - a0
	if span < 2.0:
		return
	var nb: int = maxi(1, int(round(span / 7.0)))
	var bay: float = span / float(nb)
	var pier_w: float = clampf(bay * 0.25, 0.7, 2.0)
	if bay - 2.0 * pier_w < 1.6:
		pier_w = maxf(0.5, (bay - 1.6) * 0.5)
	var bax := func(x0: float, x1: float, y0: float, y1: float, lst: Array, kind: String) -> void:
		if is_long:
			_th_box(ctx, lst, x0, x1, b0, b1, y0, y1, kind, 0.5)
		else:
			_th_box(ctx, lst, b0, b1, x0, x1, y0, y1, kind, 0.5)
	bax.call(a0, a1, fy, fy + win_lo, ext_xf, "ext")
	bax.call(a0, a1, fy + win_hi, fy + ch, ext_xf, "ext")
	var tb0: float = b1 - 0.02 if out_max else b0 - 0.10
	var tb1: float = b1 + 0.10 if out_max else b0 + 0.02
	for k in range(nb):
		var bw0: float = a0 + float(k) * bay
		var ww0: float = bw0 + pier_w
		var ww1: float = bw0 + bay - pier_w
		bax.call(bw0, ww0, fy + win_lo, fy + win_hi, ext_xf, "ext")
		bax.call(ww1, bw0 + bay, fy + win_lo, fy + win_hi, ext_xf, "ext")
		if is_long:
			_th_box(ctx, trim_xf, ww0 - 0.14, ww0, tb0, tb1, fy + win_lo, fy + win_hi, "trim")
			_th_box(ctx, trim_xf, ww1, ww1 + 0.14, tb0, tb1, fy + win_lo, fy + win_hi, "trim")
			_th_box(ctx, trim_xf, ww0 - 0.14, ww1 + 0.14, tb0, tb1, fy + win_hi, fy + win_hi + 0.14, "trim")
			_th_box(ctx, trim_xf, ww0 - 0.18, ww1 + 0.18, tb0 - 0.04, tb1 + 0.04, fy + win_lo - 0.12, fy + win_lo, "trim")
		else:
			_th_box(ctx, trim_xf, tb0, tb1, ww0 - 0.14, ww0, fy + win_lo, fy + win_hi, "trim")
			_th_box(ctx, trim_xf, tb0, tb1, ww1, ww1 + 0.14, fy + win_lo, fy + win_hi, "trim")
			_th_box(ctx, trim_xf, tb0, tb1, ww0 - 0.14, ww1 + 0.14, fy + win_hi, fy + win_hi + 0.14, "trim")
			_th_box(ctx, trim_xf, tb0 - 0.04, tb1 + 0.04, ww0 - 0.18, ww1 + 0.18, fy + win_lo - 0.12, fy + win_lo, "trim")


# 空心教学楼：w 沿长轴（入口在 w=-L/2 一端），v 沿短轴，走廊居中，楼梯在入口同侧尽端
func _build_teach_hollow(cx: float, cz: float, L: float, W: float, H: float, axis_x: bool, s: float, tint: Color) -> void:
	_ensure_mats()
	var vis0: int = get_child_count()
	nav_floors = 3
	nav_floor_y = [0.0, 4.7, 9.4]
	var ctx := {"cx": cx, "cz": cz, "axis_x": axis_x, "s": s, "shapes": []}
	var TE := 0.35
	var TI := 0.25
	var CW := 2.4
	var RL := 6.4
	var LANE := 1.5
	var FH := 4.7
	var CH := 4.46
	var SLAB := 0.24
	var win_lo := 1.15
	var win_hi := 2.95
	var ext_xf: Array = []
	var int_xf: Array = []
	var slab_xf: Array = []
	var trim_xf: Array = []
	var frame_xf: Array = []
	var w_in0: float = -(L * 0.5 - TE)
	var w_in1: float = L * 0.5 - TE
	var v_in: float = W * 0.5 - TE
	var c_axis: float = cx if axis_x else cz
	# 楼梯起步点对准格子边界，这样上/下端点的格子中心刚好落在格子正中
	var a_world: float = round((c_axis + s * (w_in1 - RL - 2.3)) / 1.6) * 1.6
	var a_w: float = s * (a_world - c_axis)

	# ---- 外墙 ----
	for f in range(3):
		var fy: float = float(f) * FH
		_th_win_span(ctx, ext_xf, trim_xf, true, -L * 0.5, L * 0.5, W * 0.5 - TE, W * 0.5, fy, true)
		_th_win_span(ctx, ext_xf, trim_xf, true, -L * 0.5, L * 0.5, -W * 0.5, -W * 0.5 + TE, fy, false)
		if f == 0:
			_th_win_span(ctx, ext_xf, trim_xf, false, -W * 0.5, -1.5, -L * 0.5, -L * 0.5 + TE, fy, false)
			_th_win_span(ctx, ext_xf, trim_xf, false, 1.5, W * 0.5, -L * 0.5, -L * 0.5 + TE, fy, false)
			_th_box(ctx, ext_xf, -L * 0.5, -L * 0.5 + TE, -1.5, 1.5, 2.8, CH, "ext", 0.5)
			# 入口门框
			_th_box(ctx, frame_xf, -L * 0.5 - 0.08, -L * 0.5 + 0.06, -1.66, -1.5, 0.0, 2.94, "trim")
			_th_box(ctx, frame_xf, -L * 0.5 - 0.08, -L * 0.5 + 0.06, 1.5, 1.66, 0.0, 2.94, "trim")
			_th_box(ctx, frame_xf, -L * 0.5 - 0.08, -L * 0.5 + 0.06, -1.66, 1.66, 2.8, 2.94, "trim")
		else:
			_th_win_span(ctx, ext_xf, trim_xf, false, -W * 0.5, W * 0.5, -L * 0.5, -L * 0.5 + TE, fy, false)
		_th_win_span(ctx, ext_xf, trim_xf, false, -W * 0.5, W * 0.5, L * 0.5 - TE, L * 0.5, fy, true)
	# 女儿墙
	_th_box(ctx, ext_xf, -L * 0.5, L * 0.5, W * 0.5 - TE, W * 0.5, 13.86, H, "ext", 0.5)
	_th_box(ctx, ext_xf, -L * 0.5, L * 0.5, -W * 0.5, -W * 0.5 + TE, 13.86, H, "ext", 0.5)
	_th_box(ctx, ext_xf, -L * 0.5, -L * 0.5 + TE, -W * 0.5, W * 0.5, 13.86, H, "ext", 0.5)
	_th_box(ctx, ext_xf, L * 0.5 - TE, L * 0.5, -W * 0.5, W * 0.5, 13.86, H, "ext", 0.5)

	# ---- 走廊墙、门、隔墙、楼板 ----
	var total: float = w_in1 - w_in0
	var n_rooms: int = maxi(1, int(round(total / 8.0)))
	var rw: float = total / float(n_rooms)
	for f in range(3):
		var fy2: float = float(f) * FH
		for side in [1.0, -1.0]:
			var vs: float = CW * side
			for k in range(n_rooms):
				var r0: float = w_in0 + float(k) * rw
				var r1: float = r0 + rw
				var wc: float = (r0 + r1) * 0.5
				var snapped: float = _grid_center(c_axis + s * wc)
				var d_w: float = clampf(s * (snapped - c_axis), r0 + 1.35, r1 - 1.35)
				_th_box(ctx, int_xf, r0, d_w - 1.1, vs - TI * 0.5, vs + TI * 0.5, fy2, fy2 + CH, "int", 0.2)
				_th_box(ctx, int_xf, d_w + 1.1, r1, vs - TI * 0.5, vs + TI * 0.5, fy2, fy2 + CH, "int", 0.2)
				_th_box(ctx, int_xf, d_w - 1.1, d_w + 1.1, vs - TI * 0.5, vs + TI * 0.5, fy2 + 2.25, fy2 + CH, "int", 0.2)
				_th_box(ctx, int_xf, d_w - 1.1, d_w - 1.0, vs - TI * 0.5 - 0.06, vs + TI * 0.5 + 0.06, fy2, fy2 + 2.25, "trim")
				_th_box(ctx, int_xf, d_w + 1.0, d_w + 1.1, vs - TI * 0.5 - 0.06, vs + TI * 0.5 + 0.06, fy2, fy2 + 2.25, "trim")
			for k in range(1, n_rooms):
				var bw: float = w_in0 + float(k) * rw
				if side > 0.0:
					_th_box(ctx, int_xf, bw - TI * 0.5, bw + TI * 0.5, CW, v_in, fy2, fy2 + CH, "int", 0.2)
				else:
					_th_box(ctx, int_xf, bw - TI * 0.5, bw + TI * 0.5, -v_in, -CW, fy2, fy2 + CH, "int", 0.2)
	# 二层、三层楼板：两跑楼梯各占走廊一侧（北侧上行 1F→2F，南侧上行 2F→3F）
	# 2F 在 [a, a+RL] 段北、南两条梯道都开洞，中间留一条过道；3F 只南侧开洞，北侧是封住平台的楼板
	for f in [1, 2]:
		var t: float = float(f) * FH
		var y0: float = t - SLAB
		_th_box(ctx, slab_xf, -L * 0.5 + 0.05, a_w, -W * 0.5 + 0.05, W * 0.5 - 0.05, y0, t, "slab")
		_th_box(ctx, slab_xf, a_w, a_w + RL, CW, W * 0.5 - 0.05, y0, t, "slab")
		_th_box(ctx, slab_xf, a_w, a_w + RL, -W * 0.5 + 0.05, -CW, y0, t, "slab")
		_th_box(ctx, slab_xf, a_w, a_w + RL, -0.7, 0.7, y0, t, "slab")
		if f == 2:
			_th_box(ctx, slab_xf, a_w, a_w + RL, 0.7, CW, y0, t, "slab")
		_th_box(ctx, slab_xf, a_w + RL, L * 0.5 - 0.05, -W * 0.5 + 0.05, W * 0.5 - 0.05, y0, t, "slab")
	# 屋顶板
	_th_box(ctx, slab_xf, -L * 0.5 - 0.1, L * 0.5 + 0.1, -W * 0.5 - 0.1, W * 0.5 + 0.1, 13.86, 14.10, "slab")
	# 室内顶灯：每层走廊 3 盏，照亮走廊和两侧教室
	for f in range(3):
		for k in range(3):
			var lw: float = lerp(w_in0 + 3.0, w_in1 - 5.0, float(k) / 2.0)
			var ol := OmniLight3D.new()
			ol.light_color = Color(1.0, 0.94, 0.84)
			ol.light_energy = 1.5
			ol.omni_range = 13.0
			ol.omni_attenuation = 1.1
			ol.shadow_enabled = false
			ol.position = _th_pos(ctx, lw, 0.0, float(f) * FH + 3.9)
			add_child(ol)

	# 封闭区域（供寻路）：一层北侧梯道、二层两条梯道、三层南侧梯道
	_th_hole(ctx, a_w, a_w + RL + 0.3, 0.75, CW, [0])
	_th_hole(ctx, a_w, a_w + RL, 0.75, CW, [1])
	_th_hole(ctx, a_w, a_w + RL, -CW, -0.75, [1, 2])

	# ---- 楼梯：两条直跑梯道，并行放在走廊两侧 ----
	var ang: float = atan2(FH, RL)
	var rlen: float = sqrt(RL * RL + FH * FH) + 0.25
	var rt := 0.26
	var seg_w := 1.3
	for k in range(2):
		var up_w: float = 1.0 if k == 0 else -1.0
		var lane_v: float = LANE if k == 0 else -LANE
		var wm: float = a_w + RL * 0.5
		var rcy: float = (float(k) + 0.5) * FH
		var rcx: float = wm + up_w * sin(ang) * rt * 0.5
		var rcy2: float = rcy - cos(ang) * rt * 0.5
		var rpos: Vector3 = _th_pos(ctx, rcx, lane_v, rcy2)
		var rsz: Vector3 = Vector3(rlen, rt, seg_w) if axis_x else Vector3(seg_w, rt, rlen)
		var rot_deg: float = 0.0
		if axis_x:
			rot_deg = rad_to_deg(ang) * s * up_w
		else:
			rot_deg = -rad_to_deg(ang) * s * up_w
		var rb: Basis
		if axis_x:
			rb = Basis(Vector3(0, 0, 1), deg_to_rad(rot_deg))
		else:
			rb = Basis(Vector3(1, 0, 0), deg_to_rad(rot_deg))
		ctx.shapes.append([rpos, rsz, rb])
		var rmi := MeshInstance3D.new()
		var rbm := BoxMesh.new()
		rbm.size = rsz
		rmi.mesh = rbm
		rmi.material_override = Mats.pbr("Concrete034", 0.85, Color(0.50, 0.49, 0.47), 1.4)
		add_child(rmi)
		rmi.transform = Transform3D(rb, rpos)
	stairs_spec.append([0, _th_pos(ctx, a_w - 0.8, LANE, 0.0), _th_pos(ctx, a_w + RL + 0.8, LANE, FH)])
	stairs_spec.append([1, _th_pos(ctx, a_w + RL + 0.8, -LANE, FH), _th_pos(ctx, a_w - 0.8, -LANE, FH * 2.0)])

	# ---- 生成节点 ----
	var body = BuildingScript.new() if not GS.edit_mode else StaticBody3D.new()
	for sh in ctx.shapes:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sh[1]
		cs.shape = bs
		cs.transform = Transform3D(sh[2], sh[0])
		body.add_child(cs)
	if not GS.edit_mode:
		body.world = self
		body.kind = "hollow"
		body.max_hp = 3200.0
		body.hp = body.max_hp
		body.score_award = 500
		body.feed_name = "教学楼"
		var fw: float = L if axis_x else W
		var fd: float = W if axis_x else L
		body.footprint = Rect2(Vector2(cx, cz), Vector2(fw, fd))
		body.height = H
		body.tint = tint
		body.hollow = true
	add_child(body)
	if not GS.edit_mode:
		for k in range(vis0, get_child_count()):
			if get_child(k) != body:
				body.visuals.append(get_child(k))
		buildings.append(body)
	var brick := Mats.pbr("Concrete016", 0.9, tint * 1.05, 1.6)
	var plaster := Mats.flat(Color(0.84, 0.82, 0.76), 0.92)
	var slab_m := Mats.flat(Color(0.52, 0.51, 0.49), 0.92)
	var white := Mats.flat(Color(0.90, 0.88, 0.84), 0.75)
	var dark := Mats.flat(Color(0.16, 0.17, 0.19), 0.7)
	_mm(ext_xf, brick)
	_mm(int_xf, plaster)
	_mm(slab_xf, slab_m)
	_mm(trim_xf, white)
	_mm(frame_xf, dark)


func _bands(x: float, z: float, w: float, d: float, h: float, mat: Material) -> void:
	var n := int(h / 3.4)
	for k in range(1, n):
		_flat_strip(Vector3(x, float(k) * 3.4, z), Vector3(w + 0.18, 0.30, d + 0.18), mat)


func _flat_strip(pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _tree(pos: Vector3) -> void:
	var s := 0.85 + fmod(absf(sin(pos.x * 1.7 + pos.z * 0.9)), 0.45)
	var trunk := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.10 * s
	cm.bottom_radius = 0.16 * s
	cm.height = 2.6 * s
	trunk.mesh = cm
	trunk.material_override = Mats.flat(Color(0.24, 0.18, 0.12), 0.95)
	trunk.position = pos + Vector3(0, 1.3 * s, 0)
	add_child(trunk)
	var greens := [Color(0.17, 0.34, 0.15), Color(0.22, 0.40, 0.16), Color(0.13, 0.28, 0.14)]
	for i in range(5):
		var crown := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = (0.85 + randf() * 0.55) * s
		sm.height = sm.radius * 1.7
		crown.mesh = sm
		crown.material_override = Mats.flat(greens[i % 3], 0.95)
		var off := Vector3(randf_range(-0.7, 0.7), randf_range(-0.2, 0.5), randf_range(-0.7, 0.7)) * s
		crown.position = pos + off + Vector3(0, 3.4 * s, 0)
		crown.scale = Vector3(1.0, 0.82, 1.0)
		add_child(crown)


func _bush(pos: Vector3, scale := 1.0) -> void:
	var greens := [Color(0.16, 0.32, 0.15), Color(0.22, 0.40, 0.17), Color(0.12, 0.26, 0.13)]
	for i in range(4):
		var bm := SphereMesh.new()
		bm.radius = (0.45 + randf() * 0.25) * scale
		bm.height = bm.radius * 1.7
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = Mats.flat(greens[i % 3], 0.95)
		var off := Vector3(randf_range(-0.4, 0.4), randf_range(0.1, 0.3), randf_range(-0.4, 0.4)) * scale
		mi.position = pos + off + Vector3(0, 0.35 * scale, 0)
		mi.scale = Vector3(1.0, 0.75, 1.0)
		add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.5 * scale, 1.0, 1.5 * scale)
	cs.shape = bs
	body.add_child(cs)
	body.position = pos + Vector3(0, 0.5 * scale, 0)
	add_child(body)
	obstacles.append(Rect2(Vector2(pos.x - 0.75 * scale, pos.z - 0.75 * scale), Vector2(1.5 * scale, 1.5 * scale)))


func _pencil(x: float, z: float, h: float, body: Color) -> void:
	var r := 0.36
	var pb := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = r
	pc.bottom_radius = r
	pc.height = h
	pb.mesh = pc
	pb.material_override = Mats.flat(body, 0.85)
	pb.position = Vector3(x, h * 0.5, z)
	add_child(pb)
	var side := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(r * 0.2, h * 0.95, r * 1.2)
	side.mesh = sb
	side.material_override = Mats.flat(Color(0.16, 0.34, 0.72), 0.85)
	side.position = Vector3(x - r * 0.02, h * 0.5, z)
	add_child(side)
	var tip := MeshInstance3D.new()
	var tc := CylinderMesh.new()
	tc.top_radius = 0.0
	tc.bottom_radius = r
	tc.height = 1.2
	tip.mesh = tc
	tip.material_override = Mats.flat(Color(0.90, 0.86, 0.78), 0.8)
	tip.position = Vector3(x, h + 0.6, z)
	add_child(tip)
	var core := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.0
	cc.bottom_radius = 0.13
	cc.height = 0.4
	core.mesh = cc
	core.material_override = Mats.flat(Color(0.12, 0.12, 0.14), 0.7)
	core.position = Vector3(x, h + 1.4, z)
	add_child(core)


func _parking(cx: float, cz: float, w: float, d: float, bays: int, along_x: bool) -> void:
	var asphalt := Mats.pbr("Asphalt033", 0.08, Color(0.30, 0.31, 0.32))
	var line := Mats.flat(Color(0.86, 0.86, 0.82), 0.9)
	_flat_strip(Vector3(cx, 0.016, cz), Vector3(w, 0.02, d), asphalt)
	for i in range(bays + 1):
		if along_x:
			var px := cx - w * 0.5 + w * float(i) / bays
			_flat_strip(Vector3(px, 0.03, cz), Vector3(0.16, 0.012, d * 0.86), line)
		else:
			var pz := cz - d * 0.5 + d * float(i) / bays
			_flat_strip(Vector3(cx, 0.03, pz), Vector3(w * 0.86, 0.012, 0.16), line)
	var cols := [Color(0.72, 0.70, 0.66), Color(0.30, 0.34, 0.40), Color(0.55, 0.18, 0.16), Color(0.20, 0.20, 0.22)]
	for i in range(bays):
		var car := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(1.75, 1.35, 3.9)
		car.mesh = cb
		car.material_override = Mats.flat(cols[i % 4], 0.7)
		if along_x:
			var px := cx - w * 0.5 + w * (i + 0.5) / bays
			car.position = Vector3(px, 0.68, cz)
		else:
			var pz := cz - d * 0.5 + d * (i + 0.5) / bays
			car.position = Vector3(cx, 0.68, pz)
			car.rotation.y = deg_to_rad(90)
		add_child(car)


func _planter(pos: Vector3) -> void:
	var soil := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 3.4
	sm.bottom_radius = 3.4
	sm.height = 0.35
	soil.mesh = sm
	soil.material_override = Mats.flat(Color(0.24, 0.38, 0.18), 0.95)
	soil.position = pos + Vector3(0, 0.18, 0)
	add_child(soil)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.3
	tm.outer_radius = 3.75
	tm.rings = 40
	tm.ring_segments = 8
	rim.mesh = tm
	rim.material_override = Mats.pbr("Concrete016", 0.9, Color(0.62, 0.59, 0.54), 1.5)
	rim.position = pos + Vector3(0, 0.30, 0)
	rim.scale = Vector3(1.0, 0.25, 1.0)
	add_child(rim)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 3.7
	cy.height = 0.7
	cs.shape = cy
	body.add_child(cs)
	body.position = pos + Vector3(0, 0.35, 0)
	add_child(body)
	obstacles.append(Rect2(Vector2(pos.x - 3.7, pos.z - 3.7), Vector2(7.4, 7.4)))


func _place_label(text: String, pos: Vector3, yaw: float, size: int, px: float, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 12
	l.outline_modulate = Color(0.05, 0.05, 0.06)
	l.position = pos
	l.rotation.y = yaw
	add_child(l)


func _build_skyline() -> void:
	var m := Mats.flat(Color(0.19, 0.21, 0.25), 1.0)
	var cool := StandardMaterial3D.new()
	cool.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cool.albedo_color = Color(0.34, 0.72, 0.92)
	cool.emission_enabled = true
	cool.emission = Color(0.30, 0.70, 0.95)
	cool.emission_energy_multiplier = 1.4
	var warm := StandardMaterial3D.new()
	warm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	warm.albedo_color = Color(0.95, 0.72, 0.42)
	warm.emission_enabled = true
	warm.emission = Color(1.0, 0.66, 0.32)
	warm.emission_energy_multiplier = 1.2

	for i in range(76):
		var a := (float(i) / 76.0) * TAU + randf_range(-0.05, 0.05)
		var r := randf_range(map_size * 0.46, map_size * 0.60)
		var hh := randf_range(26.0, 62.0)
		var ww := randf_range(26.0, 46.0)
		var dd := randf_range(26.0, 46.0)
		var sx := cos(a) * r
		var sz := sin(a) * r
		if sx > 140.0 and sx < 390.0 and sz > -560.0 and sz < 560.0:
			continue
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(ww, hh, dd)
		mi.mesh = bm
		mi.material_override = m
		mi.position = Vector3(sx, hh * 0.5 - 0.5, sz)
		add_child(mi)

		if i % 2 == 0:
			var strip := MeshInstance3D.new()
			var sb := BoxMesh.new()
			sb.size = Vector3(ww + 0.35, 0.45, dd + 0.35)
			strip.mesh = sb
			strip.material_override = cool if i % 4 == 0 else warm
			strip.position = mi.position + Vector3(0, hh * 0.5 * randf_range(0.2, 0.6), 0)
			add_child(strip)


func _add_prop(asset: String, pos: Vector3, yaw: float, s := 1.0) -> void:
	var path := "res://assets/props/%s/%s.gltf" % [asset, asset]
	if not ResourceLoader.exists(path):
		return
	var scene := load(path) as PackedScene
	if scene == null:
		return

	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw
	holder.scale = Vector3(s, s, s)
	add_child(holder)
	holder.add_child(scene.instantiate())

	var box := AABB()
	var has := false
	for n in holder.find_children("*", "MeshInstance3D", true, false):
		var m := n as MeshInstance3D
		var a := m.global_transform * m.get_aabb()
		box = a if not has else box.merge(a)
		has = true
	if not has:
		return

	var dy := -box.position.y
	holder.position.y += dy
	box.position.y = 0.0

	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(box.size.x, maxf(box.size.y, 0.6), box.size.z)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(box.get_center().x, maxf(box.size.y, 0.6) * 0.5, box.get_center().z)
	add_child(body)

	var foot := maxf(box.size.x, box.size.z) * 0.5
	obstacles.append(Rect2(Vector2(box.get_center().x - foot, box.get_center().z - foot), Vector2(foot * 2.0, foot * 2.0)))


func _build_capture_zone() -> void:
	zone_root = Node3D.new()
	add_child(zone_root)
	beam_mat = StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.albedo_color = Color(0.45, 0.82, 0.96, 0.10)
	beam_mat.emission_enabled = true
	beam_mat.emission = Color(0.35, 0.78, 0.95)
	beam_mat.emission_energy_multiplier = 0.8

	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.45
	cyl.height = 26.0
	beam.mesh = cyl
	beam.material_override = beam_mat
	beam.position = Vector3(0, 13, 0)
	zone_root.add_child(beam)

	ring_mat = StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.albedo_color = Color(0.40, 0.84, 1.0)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(0.32, 0.80, 1.0)
	ring_mat.emission_energy_multiplier = 0.9

	var ring := MeshInstance3D.new()
	var tmesh := TorusMesh.new()
	tmesh.inner_radius = 7.70
	tmesh.outer_radius = 7.81
	tmesh.rings = 64
	tmesh.ring_segments = 8
	ring.mesh = tmesh
	ring.material_override = ring_mat
	ring.position = Vector3(0, 0.08, 0)
	zone_root.add_child(ring)

	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.11
	cm.height = 4.2
	pole.mesh = cm
	pole.material_override = Mats.metal(2.0, Color(0.8, 0.82, 0.85))
	pole.position = Vector3(0, 2.1, 0)
	zone_root.add_child(pole)


func _apply_sector(idx: int) -> void:
	if idx < 0 or idx >= sectors.size():
		return
	sector_i = idx
	cap_pos = sectors[idx][0]
	cap_r = float(sectors[idx][1])
	if zone_root != null:
		zone_root.position = Vector3(cap_pos.x, 0.0, cap_pos.z)
		zone_root.scale = Vector3(cap_r / 8.0, 1.0, cap_r / 8.0)
	cap_prog = 0.0
	cap_team = -1
	clear_ping(true)
	if ring_mat != null:
		_paint_zone()
	var dir := Vector2(ally_spawn.x - cap_pos.x, ally_spawn.z - cap_pos.z)
	if dir.length() < 1.0:
		dir = Vector2(0, 1)
	dir = dir.normalized()
	var lim: float = map_half - 15.0
	var rally := Vector3(cap_pos.x + dir.x * 36.0, 0.2, cap_pos.z + dir.y * 36.0)
	rally.x = clampf(rally.x, -lim, lim)
	rally.z = clampf(rally.z, -lim, lim)
	if player != null:
		player.spawn_point = rally
	front_point = rally
	front_yaw = _yaw_to(rally, cap_pos)
	deploy_idx = 0
	var obj := _nav_free_pos(cap_pos)
	for s in get_tree().get_nodes_in_group("soldiers"):
		if is_instance_valid(s) and not s.dead:
			s.set_objective(obj, cap_r)
	for v in vehicles:
		if is_instance_valid(v) and v.ai_on:
			v.ai_obj = Vector3(cap_pos.x, 0.0, cap_pos.z)
			v.ai_has_obj = true
	for tk in tanks:
		if is_instance_valid(tk) and not tk.dead:
			tk.objective = obj if tk.team == 0 else Vector3(cap_pos.x, 0.0, cap_pos.z)
			tk.has_obj = true
			tk.repath_t = 0.0
	for pl in planes:
		if is_instance_valid(pl) and not pl.dead:
			pl.obj = Vector3(cap_pos.x, 0.0, cap_pos.z)


func ping_from_player() -> void:
	if player == null or game_over or GS.edit_mode:
		return
	var p := Vector3.ZERO
	var found := false
	var cam: Camera3D = player.cam
	if cam != null and is_instance_valid(cam):
		var from: Vector3 = cam.global_position
		var dir: Vector3 = -cam.global_transform.basis.z
		var q := PhysicsRayQueryParameters3D.create(from, from + dir * 260.0)
		q.collision_mask = 1
		if player.in_vehicle != null and is_instance_valid(player.in_vehicle):
			q.exclude = [player.in_vehicle.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			p = hit.get("position")
			found = true
	if not found:
		var fwd: Vector3 = Vector3(-sin(player.yaw), 0.0, -cos(player.yaw))
		p = player.global_position + fwd * 60.0
	p.y = 0.0
	var lim: float = map_half - 15.0
	if absf(p.x) > lim or absf(p.z) > lim:
		feed_msg("标记点超出地图范围")
		return
	set_ping(p)


func set_ping(p: Vector3) -> void:
	var obj: Vector3 = _nav_free_pos(Vector3(p.x, 0.0, p.z))
	ping_pos = obj
	ping_active = true
	ping_t = 30.0
	for s in get_tree().get_nodes_in_group("soldiers"):
		if is_instance_valid(s) and not s.dead and s.team == 0:
			s.set_objective(obj, 7.0)
	for v in vehicles:
		if is_instance_valid(v) and not v.dead and v.driver == null:
			v.ai_on = true
			v.ai_team = 0
			v.team = 0
			v.ai_obj = obj
			v.ai_has_obj = true
			v.ai_repath_t = 0.0
	for tk in tanks:
		if is_instance_valid(tk) and not tk.dead and tk.team == 0:
			tk.objective = obj
			tk.has_obj = true
			tk.repath_t = 0.0
	for pl in planes:
		if is_instance_valid(pl) and not pl.dead and pl.team == 0:
			pl.obj = obj
	_place_ping_beacon(obj)
	feed_msg("已标记进攻点  友军前往")


func clear_ping(silent := false) -> void:
	if not ping_active and not silent:
		return
	ping_active = false
	ping_t = 0.0
	if ping_root != null and is_instance_valid(ping_root):
		ping_root.queue_free()
	ping_root = null
	if not silent:
		feed_msg("标记结束  友军回到据点")
	var obj: Vector3 = _nav_free_pos(cap_pos)
	for s in get_tree().get_nodes_in_group("soldiers"):
		if is_instance_valid(s) and not s.dead and s.team == 0:
			s.set_objective(obj, cap_r)
	for v in vehicles:
		if is_instance_valid(v) and not v.dead and v.driver == null and v.ai_on:
			v.ai_obj = Vector3(cap_pos.x, 0.0, cap_pos.z)
			v.ai_has_obj = true
			v.ai_repath_t = 0.0
	for tk in tanks:
		if is_instance_valid(tk) and not tk.dead and tk.team == 0:
			tk.objective = Vector3(cap_pos.x, 0.0, cap_pos.z)
			tk.repath_t = 0.0
	for pl in planes:
		if is_instance_valid(pl) and not pl.dead and pl.team == 0:
			pl.obj = Vector3(cap_pos.x, 0.0, cap_pos.z)


func _place_ping_beacon(p: Vector3) -> void:
	if ping_root != null and is_instance_valid(ping_root):
		ping_root.queue_free()
	var n := Node3D.new()
	add_child(n)
	n.global_position = Vector3(p.x, 0.0, p.z)
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.28
	cm.bottom_radius = 0.28
	cm.height = 26.0
	beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.albedo_color = Color(1.0, 0.62, 0.15, 0.55)
	bm.emission_enabled = true
	bm.emission = Color(1.0, 0.55, 0.1)
	bm.emission_energy_multiplier = 2.0
	beam.material_override = bm
	beam.position = Vector3(0, 13.0, 0)
	n.add_child(beam)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.6
	tm.outer_radius = 4.0
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(1.0, 0.62, 0.15, 0.85)
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.55, 0.1)
	ring.material_override = rm
	ring.position = Vector3(0, 0.25, 0)
	n.add_child(ring)
	ping_root = n


func _nav_free_pos(p: Vector3) -> Vector3:
	if nav == null:
		return p
	var fl: int = nav.floor_at(p.y)
	var c: Vector2i = nav.cell_of(p)
	if nav.is_free(c, fl):
		return p
	var nf: Vector2i = nav.nearest_free(c, fl)
	if nf.x < 0:
		return p
	var w: Vector3 = nav.center(nf, fl)
	return Vector3(w.x, p.y, w.z)



func _spawn_player() -> void:
	player = Player.new()
	player.team = 0
	add_child(player)
	player.global_position = ally_spawn
	player.spawn_point = ally_spawn
	player.yaw = ally_yaw
	player.spawn_yaw = ally_yaw
	player.add_to_group("player")



func _yaw_to(from: Vector3, to: Vector3) -> float:
	return atan2(-(to.x - from.x), -(to.z - from.z))


func _enemy_base() -> Vector3:
	var d := Vector2(enemy_spawn.x - cap_pos.x, enemy_spawn.z - cap_pos.z)
	if d.length() < 1.0:
		d = Vector2(0, -1)
	d = d.normalized()
	var base := Vector3(cap_pos.x + d.x * 40.0, 0.05, cap_pos.z + d.y * 40.0)
	var lim: float = map_half - 15.0
	var away := Vector2(base.x - ally_spawn.x, base.z - ally_spawn.z)
	if away.length() < 70.0:
		var dd := Vector2(enemy_spawn.x - ally_spawn.x, enemy_spawn.z - ally_spawn.z)
		if dd.length() < 1.0:
			dd = Vector2(0, -1)
		dd = dd.normalized()
		base = Vector3(ally_spawn.x + dd.x * 70.0, 0.05, ally_spawn.z + dd.y * 70.0)
	base.x = clampf(base.x, -lim, lim)
	base.z = clampf(base.z, -lim, lim)
	return _nav_free_pos(base)


func _ally_base() -> Vector3:
	var d := Vector2(ally_spawn.x - cap_pos.x, ally_spawn.z - cap_pos.z)
	if d.length() < 1.0:
		d = Vector2(0, 1)
	d = d.normalized()
	var lim: float = map_half - 15.0
	var base := Vector3(cap_pos.x + d.x * 50.0, 0.05, cap_pos.z + d.y * 50.0)
	base.x = clampf(base.x, -lim, lim)
	base.z = clampf(base.z, -lim, lim)
	return _nav_free_pos(base)


func deploy_list() -> Array:
	var arr: Array = [[front_point, front_yaw, "前线集结点"]]
	for k in range(captured.size() - 1, -1, -1):
		var c: Vector3 = captured[k][0]
		var nm := String(captured[k][1])
		var d := Vector2(ally_spawn.x - c.x, ally_spawn.z - c.z)
		if d.length() < 1.0:
			d = Vector2(0, 1)
		d = d.normalized()
		var pos := Vector3(c.x + d.x * 9.0, 0.2, c.z + d.y * 9.0)
		arr.append([pos, _yaw_to(pos, c), nm])
	return arr


func deploy_name() -> String:
	var arr := deploy_list()
	deploy_idx = clampi(deploy_idx, 0, arr.size() - 1)
	return String(arr[deploy_idx][2])


func _deploy_cycle() -> void:
	var arr := deploy_list()
	deploy_idx = (deploy_idx + 1) % arr.size()
	feed.append("部署点切换：" + String(arr[deploy_idx][2]))
	while feed.size() > 6:
		feed.pop_front()


func _apply_deploy() -> void:
	var arr := deploy_list()
	deploy_idx = clampi(deploy_idx, 0, arr.size() - 1)
	player.spawn_point = arr[deploy_idx][0]
	player.spawn_yaw = float(arr[deploy_idx][1])


func _spawn_soldier(p_team: int, pos: Vector3) -> void:
	var s := Soldier.new()
	s.setup(p_team, nav, _nav_free_pos(cap_pos), cap_r)
	if p_team == 0 and ping_active:
		s.set_objective(_nav_free_pos(Vector3(ping_pos.x, 0.0, ping_pos.z)), 7.0)
	add_child(s)
	s.global_position = _nav_free_pos(pos)
	# 士兵与载具互不碰撞：避免车把兵顶飞/兵卡在车轮下
	for v in vehicles:
		if is_instance_valid(v):
			s.add_collision_exception_with(v)
			v.add_collision_exception_with(s)


func _spawn_wave(count: int) -> void:
	var base := _enemy_base()
	for i in range(count):
		var a := randf() * TAU
		var r := randf_range(0.0, 12.0)
		_spawn_soldier(1, base + Vector3(cos(a) * r, 0.0, sin(a) * r))



func spawn_tracer(from: Vector3, to: Vector3) -> void:
	var dist := from.distance_to(to)
	if dist < 1.0:
		return
	if tracer_mat == null:
		tracer_mat = StandardMaterial3D.new()
		tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tracer_mat.albedo_color = Color(1.0, 0.85, 0.55, 0.75)
		tracer_mat.emission_enabled = true
		tracer_mat.emission = Color(1.0, 0.75, 0.4)
		tracer_mat.emission_energy_multiplier = 2.2
		tracer_mat.no_depth_test = false
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.022, 0.022, dist)
	mi.mesh = bm
	mi.material_override = tracer_mat
	add_child(mi)
	mi.global_position = (from + to) * 0.5
	var dir := (to - from).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT
	mi.look_at(mi.global_position + dir, up)
	var tw := mi.create_tween()
	tw.tween_interval(0.05)
	tw.tween_callback(mi.queue_free)


func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = load("res://scripts/hud.gd").new()
	layer.add_child(hud)
	hud.player = player
	hud.world = self
	if GS.touch_enabled():
		var t: Control = load("res://scripts/touch.gd").new()
		t.set("player", player)
		t.set("world", self)
		layer.add_child(t)


func feed_msg(msg: String) -> void:
	feed.append(msg)
	if feed.size() > 6:
		feed.pop_front()


func add_score(v: int) -> void:
	p_score += v


# 爆炸范围伤害：命中范围内的可摧毁建筑（炮弹 / 航弹 / 手雷 / 车栽武器共用）
# w_kg = 装药 TNT 当量（kg）。缺省时按标称伤害折算，兼容旧调用。
# 每栋楼按 比例距离 Z=R/W^(1/3) → Henrych/Sadovsky 峰值超压 → 超压+冲量分级判据 → 朝向/遮挡折减 结算。
func damage_buildings_at(pos: Vector3, radius: float, dmg: float, from = null, w_kg: float = -1.0) -> void:
	_damage_bridge(pos, radius, dmg, from)
	if buildings.is_empty():
		return
	if w_kg <= 0.0:
		w_kg = clampf(dmg / 45.0, 0.25, 450.0)
	for node in buildings:
		var b = node
		if not is_instance_valid(b) or b.dead:
			continue
		if b.has_method("apply_blast"):
			b.apply_blast(pos, w_kg, dmg, from)
		elif b.footprint.grow(radius).has_point(Vector2(pos.x, pos.z)):
			b.take_damage(dmg, from)
	buildings = buildings.filter(func(x): return is_instance_valid(x) and not x.dead)


func _spawn_pickup(kind: String, pos: Vector3, drop_from := 0.0) -> void:
	var p := Pickup.new()
	p.kind = kind
	p.world_ref = self
	p.drop_from = drop_from
	add_child(p)
	p.global_position = pos
	pickups.append(p)


func on_soldier_died(s) -> void:
	if s.team == 1:
		kills += 1
		if s.last_hitter != null and s.last_hitter == player:
			add_score(100)
		feed.append("敌方单位阵亡")
	else:
		losses += 1
		tickets_us = maxf(0.0, tickets_us - 1.0)
		feed.append("我方单位阵亡  兵力 -1")
	if feed.size() > 6:
		feed.pop_front()



func _count_in_zone(p_team: int) -> int:
	var n := 0
	for s in get_tree().get_nodes_in_group("soldiers"):
		if not is_instance_valid(s) or s.dead or s.team != p_team:
			continue
		if absf(s.global_position.y - cap_pos.y) > 2.0:
			continue
		var d := Vector2(s.global_position.x - cap_pos.x, s.global_position.z - cap_pos.z).length()
		if d < cap_r:
			n += 1
	if p_team == 0 and player and not player.dead and player.in_vehicle == null:
		if absf(player.global_position.y - cap_pos.y) <= 2.0:
			var pd := Vector2(player.global_position.x - cap_pos.x, player.global_position.z - cap_pos.z).length()
			if pd < cap_r:
				n += 2
	return n



func _process(delta: float) -> void:
	if game_over or GS.edit_mode:
		return
	if ping_active:
		ping_t -= delta
		if ping_root != null and is_instance_valid(ping_root):
			ping_root.rotate_y(delta * 1.4)
		if ping_t <= 0.0:
			clear_ping()
	if GS.battle_min > 0.0 and time_left > 0.0:
		time_left = maxf(0.0, time_left - delta)
		if time_left <= 0.0:
			game_over = true
			won = false
			return
	if player != null:
		if not player.dead and player.in_vehicle == null and player.global_position.y < -1.2:
			player.take_damage(9999.0, null, Vector3.UP)
			feed_msg("坠入江中")
		if player.dead:
			_apply_deploy()
		if player.dead and not prev_player_dead:
			tickets_us = maxf(0.0, tickets_us - 1.0)
			if tickets_us <= 0.0:
				game_over = true
				won = false
				return
		prev_player_dead = player.dead

	var ours := _count_in_zone(0)
	var theirs := _count_in_zone(1)

	if ours > theirs:
		cap_prog = minf(1.0, cap_prog + delta * 0.072 * (1.0 + 0.35 * float(mini(ours - theirs - 1, 3))))
	elif theirs > ours:
		cap_prog = maxf(-1.0, cap_prog - delta * 0.086 * (1.0 + 0.15 * float(mini(theirs - ours - 1, 3))))

	if cap_prog >= 1.0 and cap_team != 1:
		cap_team = 1
		enemy_hold_t = 0.0
		enemy_hold_warned = false
		_paint_zone()
		feed.append("攻占成功：%s" % String(sectors[sector_i][2]))
		var just_cap := cap_pos
		captured.append([cap_pos, String(sectors[sector_i][2])])
		sector_i += 1
		if sector_i >= sectors.size():
			game_over = true
			won = true
			return
		_apply_sector(sector_i)
		add_score(300)
		_spawn_pickup("ammo", just_cap + Vector3(9, 0, 0))
		_spawn_pickup("med", just_cap + Vector3(-9, 0, 0))
		feed.append("下一目标：%s" % String(sectors[sector_i][2]))
		while feed.size() > 6:
			feed.pop_front()
		score_us = tickets_us
		score_them = float(sectors.size() - sector_i)
		return
	elif cap_prog <= -0.999:
		if cap_team != -1:
			cap_team = -1
			_paint_zone()
			feed.append("据点被敌方控制：%s" % String(sectors[sector_i][2]))
		# 敌方占稳后开始反推：守满 9 秒就把战线往我方压一段
		enemy_hold_t += delta
		if not enemy_hold_warned and enemy_hold_t > 2.0 and sector_i > 0:
			enemy_hold_warned = true
			feed_msg("敌方正在反推前线  回防夺回据点")
		if enemy_hold_t >= 9.0 and sector_i > 0 and not game_over:
			_retreat_front()
			return
	else:
		if cap_team == -1:
			cap_team = 0
			_paint_zone()
		enemy_hold_t = maxf(0.0, enemy_hold_t - delta * 2.0)
		if enemy_hold_t <= 0.0:
			enemy_hold_warned = false

	score_us = tickets_us
	score_them = float(sectors.size() - sector_i)

	wave_t -= delta
	if wave_t <= 0.0:
		wave_t = 4.6
		var enemies := 0
		var allies := 0
		for s in get_tree().get_nodes_in_group("soldiers"):
			if not is_instance_valid(s) or s.dead:
				continue
			if s.team == 1:
				enemies += 1
			else:
				allies += 1
		if enemies < enemy_cap:
			_spawn_wave(mini(2, enemy_cap - enemies))
		if allies < ALLY_MAX and tickets_us > 0.0:
			var n := mini(2, ALLY_MAX - allies)
			var base := _ally_base()
			for i in range(n):
				_spawn_soldier(0, base + Vector3(randf_range(-4, 4), 0.0, randf_range(-2, 2)))

	airdrop_t -= delta
	if airdrop_t <= 0.0:
		airdrop_t = 75.0
		var ap := cap_pos + Vector3(randf_range(-20, 20), 0.0, randf_range(-20, 20))
		_spawn_pickup("airdrop", ap, 50.0)
		feed_msg("空投补给已投放，注意伞降位置")

	# 载具独立重生：每辆被摧毁或卡死回收后，20 秒在出发点补齐
	veh_respawn_t -= delta
	if veh_respawn_t <= 0.0:
		veh_respawn_t = 1.0
		_tick_vehicle_respawn()

	# 坦克 / 飞机阵亡后补充
	for tk in [0, 1]:
		var has_t := false
		for t in tanks:
			if is_instance_valid(t) and not t.dead and t.team == tk:
				has_t = true
				break
		if has_t:
			tank_respawn[tk] = 28.0
		else:
			tank_respawn[tk] = float(tank_respawn[tk]) - delta
			if float(tank_respawn[tk]) <= 0.0:
				_spawn_tank(tk)
				tank_respawn[tk] = 28.0
		var has_p := false
		for pl in planes:
			if is_instance_valid(pl) and not pl.dead and pl.team == tk:
				has_p = true
				break
		if has_p:
			plane_respawn[tk] = 36.0
		else:
			plane_respawn[tk] = float(plane_respawn[tk]) - delta
			if float(plane_respawn[tk]) <= 0.0:
				_spawn_plane(tk)
				plane_respawn[tk] = 36.0


func _spawn_tank(p_team: int) -> void:
	var base: Vector3 = ally_spawn if p_team == 0 else enemy_spawn
	var off := Vector3(0.0, 0.0, 12.0) if p_team == 0 else Vector3(0.0, 0.0, -12.0)
	var p: Vector3 = _nav_free_pos(Vector3(base.x, 0.0, base.z) + off)
	var t = TankScript.new()
	t.team = p_team
	t.world = self
	t.objective = Vector3(ping_pos.x, 0.0, ping_pos.z) if (p_team == 0 and ping_active) else Vector3(cap_pos.x, 0.0, cap_pos.z)
	t.has_obj = true
	add_child(t)
	t.global_position = Vector3(p.x, 0.0, p.z)
	t.rotation.y = 0.0 if p_team == 0 else PI
	tanks.append(t)
	feed_msg("我方坦克就位" if p_team == 0 else "敌方坦克出动")


func _plane_home(p_team: int) -> Vector3:
	var key := "ally_air" if p_team == 0 else "enemy_air"
	if map_def.has(key):
		var hv: Vector3 = map_def[key]
		return Vector3(hv.x, 0.0, hv.z)
	if p_team == 0:
		return Vector3(ally_spawn.x + 17.0, 0.0, ally_spawn.z + 15.0)
	return Vector3(enemy_spawn.x, 0.0, enemy_spawn.z - 14.0)


func _spawn_plane(p_team: int) -> void:
	var b: Vector3 = ally_spawn if p_team == 0 else enemy_spawn
	var home: Vector3 = _plane_home(p_team)
	var pl = PlaneScript.new()
	pl.team = p_team
	pl.world = self
	pl.obj = Vector3(ping_pos.x, 0.0, ping_pos.z) if (p_team == 0 and ping_active) else Vector3(cap_pos.x, 0.0, cap_pos.z)
	add_child(pl)
	if p_team == 0:
		# 我方战机停在机场，玩家靠近按 F 登机；没人开时 AI 也会自己起飞巡逻、回机场降落休整
		pl.parked = true
		var sp: Vector3 = _nav_free_pos(home)
		pl.global_position = Vector3(sp.x, 0.02, sp.z)
		pl.rotation.y = 0.0
		pl.home_pos = Vector3(sp.x, 0.02, sp.z)
		pl.ai_state = "parked"
		pl.auto_t = 26.0
		pl.sortie_t = 65.0
		pl.bombs = 6
		feed_msg("我方战机已在机场待命（靠近按 F 登机）")
	else:
		pl.home_pos = Vector3(home.x, 0.02, home.z)
		pl.global_position = Vector3(home.x, 52.0, home.z + 46.0)
		pl.rotation.y = PI
		pl.ai_state = "sortie"
		pl.sortie_t = 72.0
		pl.alt = 52.0
		pl.attack_cd = 4.5
		pl.bombs = 6
		feed_msg("敌方战机来袭")
	planes.append(pl)


func _spawn_one_vehicle(slot: int) -> void:
	if slot < 0 or slot >= veh_homes.size():
		return
	var vp: Vector3 = veh_homes[slot]
	var v := Vehicle.new()
	v.world = self
	add_child(v)
	var fp: Vector3 = _nav_free_pos(Vector3(vp.x, 0.0, vp.z))
	v.global_position = Vector3(fp.x, maxf(vp.y, 1.0), fp.z)
	v.home_pos = v.global_position
	v.set_meta("slot", slot)
	# 所有载具在无人驾驶时都由我方 AI 驾驶：自己开到据点附近，炮塔自动索敌开火；玩家上车即接管
	v.ai_on = true
	v.ai_team = 0
	v.team = 0
	v.ai_obj = Vector3(ping_pos.x, 0.0, ping_pos.z) if ping_active else Vector3(cap_pos.x, 0.0, cap_pos.z)
	v.ai_has_obj = true
	for s in get_tree().get_nodes_in_group("soldiers"):
		if is_instance_valid(s):
			s.add_collision_exception_with(v)
			v.add_collision_exception_with(s)
	vehicles.append(v)


func _spawn_vehicles() -> void:
	vehicles.clear()
	veh_homes = map_def.get("vehicles", []).duplicate()
	veh_slot.clear()
	for i in range(veh_homes.size()):
		veh_slot.append(15.0)
		_spawn_one_vehicle(i)


func _tick_vehicle_respawn() -> void:
	if veh_homes.is_empty():
		return
	for i in range(veh_homes.size()):
		var alive := false
		for v in vehicles:
			if is_instance_valid(v) and not v.dead and int(v.get_meta("slot", -1)) == i:
				alive = true
				break
		if alive:
			veh_slot[i] = 15.0
		else:
			veh_slot[i] = float(veh_slot[i]) - 1.0
			if float(veh_slot[i]) <= 0.0:
				_spawn_one_vehicle(i)
				veh_slot[i] = 15.0
				feed_msg("我方载具已重新部署")
	var keep: Array = []
	for v in vehicles:
		if is_instance_valid(v) and not v.dead:
			keep.append(v)
	vehicles = keep


# ================= 大图通用：水 / 桥 / 坠毁 / 拉锯 =================

func map_bound() -> float:
	return map_half - 15.0


func bridge_deck_at(p: Vector3) -> bool:
	if river_cfg.is_empty():
		return false
	var z0: float = float(river_cfg.get("z0", 250.0))
	var z1: float = float(river_cfg.get("z1", 570.0))
	if p.z < z0 or p.z > z1:
		return false
	var main_x: float = float(river_cfg.get("main_x", 241.6))
	var main_w: float = float(river_cfg.get("main_w", 26.0))
	var alt_x: float = float(river_cfg.get("alt_x", 430.0))
	var alt_w: float = float(river_cfg.get("alt_w", 12.0))
	if absf(p.x - alt_x) <= alt_w * 0.5 - 0.4:
		return true
	if absf(p.x - main_x) <= main_w * 0.5 - 0.8:
		for s in bridge_segs:
			if not s.fallen and p.z >= float(s.z0) and p.z <= float(s.z1):
				return true
		return false
	return false


func is_water_point(p: Vector3) -> bool:
	if river_cfg.is_empty():
		return false
	var z0: float = float(river_cfg.get("z0", 250.0))
	var z1: float = float(river_cfg.get("z1", 570.0))
	if p.z < z0 - 0.5 or p.z > z1 + 0.5:
		return false
	return not bridge_deck_at(p)


func ground_height_at(p: Vector3) -> float:
	if is_water_point(p):
		return float(river_cfg.get("y", -3.4))
	return 0.0


func play_boom(pos: Vector3, big := true) -> void:
	var path := "res://assets/audio/collapse.wav" if big else "res://assets/audio/boom.wav"
	if not ResourceLoader.exists(path):
		return
	if _boom_stream == null:
		_boom_stream = load(path)
	var p := AudioStreamPlayer3D.new()
	p.stream = _boom_stream
	p.max_distance = 340.0
	p.unit_size = 38.0
	p.volume_db = 3.0 if big else -1.0
	add_child(p)
	p.global_position = pos
	p.play()
	p.finished.connect(p.queue_free)
	var pl = player
	if pl != null and is_instance_valid(pl) and pl.has_method("add_shake"):
		var d: float = pl.global_position.distance_to(pos)
		var rng_r: float = 95.0 if big else 65.0
		if d < rng_r:
			pl.add_shake((1.0 - d / rng_r) * (0.55 if big else 0.28), 0.75)


func _hb_splash(pos: Vector3) -> void:
	if _splash_mat == null:
		_splash_mat = StandardMaterial3D.new()
		_splash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_splash_mat.albedo_color = Color(0.78, 0.86, 0.90, 0.62)
		_splash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(10):
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = randf_range(0.5, 1.0)
		cm.bottom_radius = randf_range(1.0, 1.8)
		cm.height = randf_range(6.0, 14.0)
		cm.radial_segments = 8
		c.mesh = cm
		c.material_override = _splash_mat
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		c.global_position = pos + Vector3(randf_range(-9.0, 9.0), 2.5, randf_range(-7.0, 7.0))
		var tw := c.create_tween()
		tw.set_parallel(true)
		tw.tween_property(c, "position:y", c.position.y + randf_range(6.0, 13.0), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(c, "scale", Vector3(1.6, 0.6, 1.6), 0.9)
		tw.tween_property(c, "transparency", 1.0, 0.95)
		tw.chain().tween_callback(c.queue_free)
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.8
	rm.outer_radius = 1.15
	rm.rings = 28
	ring.mesh = rm
	ring.material_override = _splash_mat
	ring.scale = Vector3(4.0, 0.35, 4.0)
	add_child(ring)
	ring.global_position = pos + Vector3(0, 0.15, 0)
	var rt := ring.create_tween()
	rt.set_parallel(true)
	rt.tween_property(ring, "scale", Vector3(22.0, 0.2, 22.0), 1.4).set_ease(Tween.EASE_OUT)
	rt.tween_property(ring, "transparency", 1.0, 1.4)
	rt.chain().tween_callback(ring.queue_free)


func _boom(pos: Vector3, r: float) -> void:
	play_boom(pos, r > 14.0)
	# 地面冲击波尘环
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.35
	cm.radial_segments = 24
	ring.mesh = cm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.72, 0.68, 0.60, 0.42)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	var gy: float = pos.y
	if pos.y < 0.2 and is_water_point(pos) and pos.z >= float(river_cfg.get("z0", 250.0)) and pos.z <= float(river_cfg.get("z1", 570.0)) and absf(pos.x - float(river_cfg.get("main_x", 241.6))) < float(river_cfg.get("main_w", 26.0)):
		gy = 0.0
	ring.global_position = Vector3(pos.x, gy + 0.35, pos.z)
	ring.scale = Vector3(1.0, 1.0, 1.0)
	var rt := ring.create_tween()
	rt.set_parallel(true)
	rt.tween_property(ring, "scale", Vector3(r * 1.35, 1.0, r * 1.35), 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	rt.tween_property(ring, "transparency", 1.0, 0.55)
	rt.chain().tween_callback(ring.queue_free)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r * 0.30
	sm.height = r * 0.60
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.62, 0.22)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.48, 0.14)
	m.emission_energy_multiplier = 3.2
	mi.material_override = m
	mi.position = pos + Vector3(0, 1.2, 0)
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(2.6, 2.6, 2.6), 0.42)
	tw.tween_property(mi, "transparency", 1.0, 0.55)
	tw.chain().tween_callback(mi.queue_free)


func _damage_bridge(pos: Vector3, radius: float, dmg: float, from = null) -> void:
	if bridge_segs.is_empty():
		return
	var main_x: float = float(river_cfg.get("main_x", 241.6))
	var main_w: float = float(river_cfg.get("main_w", 26.0))
	if absf(pos.x - main_x) > main_w * 0.5 + radius:
		return
	if pos.z < 160.0 or pos.z > 660.0:
		return
	for s in bridge_segs:
		if s.fallen:
			continue
		var seg_len: float = float(s.z1) - float(s.z0)
		if absf(pos.z - float(s.zc)) > seg_len * 0.5 + radius:
			continue
		s.hp = float(s.hp) - dmg
		if float(s.hp) <= 0.0:
			_collapse_bridge_seg(s, from)


func _collapse_bridge_seg(s: Dictionary, from = null) -> void:
	s.fallen = true
	var body: StaticBody3D = s.body
	if body != null and is_instance_valid(body):
		for ch in body.get_children():
			if ch is CollisionShape3D:
				ch.set_deferred("disabled", true)
	var main_x: float = float(river_cfg.get("main_x", 241.6))
	var main_w: float = float(river_cfg.get("main_w", 26.0))
	if nav != null:
		nav._fill_rect(0, Rect2(Vector2(main_x, float(s.zc)), Vector2(main_w, float(s.z1) - float(s.z0))), 0.0, 1)
		nav.invalidate_nav()
	var node: Node3D = s.node
	if node != null and is_instance_valid(node):
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(node, "position:y", -9.5, 1.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "rotation:x", randf_range(-0.55, 0.55), 1.9)
		tw.tween_property(node, "rotation:z", randf_range(0.25, 0.6) * (1.0 if randf() < 0.5 else -1.0), 1.9)
		var tw2 := create_tween()
		tw2.tween_interval(2.1)
		tw2.tween_callback(func(): node.visible = false)
	_boom(Vector3(main_x, 0.8, float(s.zc)), 20.0)
	_boom(Vector3(main_x - 6.0, 0.5, float(s.zc) + 6.0), 12.0)
	_boom(Vector3(main_x + 6.0, 0.5, float(s.zc) - 5.0), 12.0)
	_hb_splash(Vector3(main_x, float(river_cfg.get("y", -3.4)), float(s.zc)))
	feed_msg("桥面被炸塌  跨江大桥中断  可从东侧备用桥绕行")
	if from == player:
		add_score(200)
		feed_msg("炸毁桥面  +200")


func _retreat_front() -> void:
	var lost: String = String(sectors[sector_i][2]) if sector_i < sectors.size() else ""
	if sector_i > 0 and captured.size() >= sector_i and not captured.is_empty():
		captured.pop_back()
	sector_i = maxi(0, sector_i - 1)
	_apply_sector(sector_i)
	cap_prog = -0.35
	cap_team = -1
	enemy_hold_t = 0.0
	enemy_hold_warned = false
	_paint_zone()
	feed.append("敌方反推得手  我方失去：%s" % lost)
	feed.append("回防目标：%s" % String(sectors[sector_i][2]))
	while feed.size() > 6:
		feed.pop_front()
	score_them = float(sectors.size() - sector_i)


# ================= 哈尔滨战役：城市级大图 =================
var _hb_i := 300
var _boom_stream: AudioStream = null
var _splash_mat: StandardMaterial3D = null
var _hb_mats: Dictionary = {}


func _hb_add(x: float, z: float, w: float, d: float, h: float, col: Color, tag := "") -> void:
	var b := [x, z, w, d, h, col]
	if tag != "":
		b.append(tag)
	_hb_i += 1
	_add_block(b, _hb_i)


# ---------------- 哈尔滨 GLB 模型接入口 ----------------
var _hb_glb_ps: Dictionary = {}
var _hb_glb_aabb: Dictionary = {}
var _hb_glb_cnt: int = 0


func _hb_glb_info(model: String) -> AABB:
	if _hb_glb_aabb.has(model):
		return _hb_glb_aabb[model]
	var ps: PackedScene = load("res://assets/models/%s.glb" % model) as PackedScene
	if ps == null:
		push_warning("缺失模型 " + model)
		_hb_glb_aabb[model] = AABB()
		return AABB()
	var probe: Node3D = ps.instantiate() as Node3D
	var box := AABB()
	var first := true
	for c in probe.get_children():
		if c is MeshInstance3D and c.mesh != null:
			var a: AABB = c.transform * c.mesh.get_aabb()
			if first:
				box = a
				first = false
			else:
				box = box.merge(a)
	probe.free()
	_hb_glb_ps[model] = ps
	_hb_glb_aabb[model] = box
	return box


func _hb_glb_node(model: String) -> Node3D:
	_hb_glb_info(model)
	var ps: PackedScene = _hb_glb_ps.get(model)
	if ps == null:
		return null
	var n: Node3D = ps.instantiate() as Node3D
	_hb_glb_cnt += 1
	n.name = "%s_%d" % [model, _hb_glb_cnt]
	return n


# 静态模型（纪念物 / 桥塔 / 牌楼 / 桁架 / 栏杆）
func _hb_glb_prop(model: String, x: float, y: float, z: float, yaw := 0.0, sc := 1.0, shadow := true) -> Node3D:
	var node := _hb_glb_node(model)
	if node == null:
		return null
	node.position = Vector3(x, y, z)
	node.rotation_degrees = Vector3(0.0, yaw, 0.0)
	node.scale = Vector3.ONE * sc
	add_child(node)
	if not shadow:
		for m in node.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


# 可摧毁 GLB 建筑：用模型真实包围盒做碰撞 / 占地，整体挂进 Building（可被炸塌）
func _hb_glb_building(model: String, x: float, z: float, yaw := 0.0, sc := 1.0, feed := "建筑") -> Node3D:
	var box: AABB = _hb_glb_info(model)
	if box.size.x <= 0.0:
		return null
	var node := _hb_glb_node(model)
	if node == null:
		return null
	var w: float = box.size.x * sc
	var d: float = box.size.z * sc
	var h: float = box.size.y * sc
	if int(round(absf(yaw) / 90.0)) % 2 == 1:
		var t: float = w
		w = d
		d = t
	var bd = BuildingScript.new()
	bd.world = self
	bd.kind = "tower" if h >= 22.0 else "block"
	bd.max_hp = clampf(w * d * h * 0.11, 900.0, 3600.0)
	bd.hp = bd.max_hp
	bd.score_award = 300
	bd.feed_name = feed
	bd.footprint = Rect2(Vector2(x, z), Vector2(w, d))
	bd.height = h
	bd.tint = Color(0.60, 0.58, 0.54)
	bd.hollow = false
	node.position = Vector3(0.0, -box.position.y * sc - h * 0.5, 0.0)
	node.rotation_degrees = Vector3(0.0, yaw, 0.0)
	node.scale = Vector3.ONE * sc
	bd.add_child(node)
	bd.visuals.append(node)
	bd.add_child(_block_collision(w, h, d))
	bd.position = Vector3(x, h * 0.5, z)
	add_child(bd)
	buildings.append(bd)
	obstacles.append(Rect2(Vector2(x, z), Vector2(w, d)))
	return node


# 地标建筑：按包围盒中心对齐到给定占地中心（抵消模型自定义原点的 z 偏移），再交给 _hb_glb_building 走可摧毁流程
func _hb_glb_landmark(model: String, x: float, z: float, yaw: float, feed: String) -> Node3D:
	var box: AABB = _hb_glb_info(model)
	var n: Node3D = _hb_glb_building(model, x, z, yaw, 1.0, feed)
	if n == null:
		return null
	var zc: float = box.position.z + box.size.z * 0.5
	var a: float = deg_to_rad(yaw)
	n.position.x -= zc * sin(a)
	n.position.z -= zc * cos(a)
	return n


# 机库：空心碰撞（两侧墙 + 后墙 + 屋顶），正面门洞敞开，飞机可开进去
func _hb_hangar(x: float, z: float, yaw := 0.0, sc := 1.0) -> void:
	_hb_glb_prop("BLD_hangar", x, 0.0, z, yaw, sc)
	var w: float = 30.43 * sc
	var d: float = 22.3 * sc
	var h: float = 10.1 * sc
	var body := StaticBody3D.new()
	body.position = Vector3(x, 0.0, z)
	body.rotation_degrees = Vector3(0.0, yaw, 0.0)
	add_child(body)
	for sx in [-1.0, 1.0]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.6, h, d)
		cs.shape = bs
		cs.position = Vector3(sx * (w * 0.5 - 0.3), h * 0.5, 0.0)
		body.add_child(cs)
	var back := CollisionShape3D.new()
	var bbs := BoxShape3D.new()
	bbs.size = Vector3(w, h, 0.6)
	back.shape = bbs
	back.position = Vector3(0.0, h * 0.5, d * 0.5 - 0.3)
	body.add_child(back)
	var roof_cs := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = Vector3(w, 0.5, d)
	roof_cs.shape = rbs
	roof_cs.position = Vector3(0.0, h, 0.0)
	body.add_child(roof_cs)
	var swap: bool = int(round(absf(yaw) / 90.0)) % 2 == 1
	obstacles.append(Rect2(Vector2(x, z), Vector2(d if swap else w, w if swap else d)))


func _hb_mat(key: String, col: Color, emis := false, energy := 1.4) -> Material:
	if _hb_mats.has(key):
		return _hb_mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.72
	if emis:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = energy
	_hb_mats[key] = m
	return m


func _beam(a: Vector3, b: Vector3, thick: float, mat: Material) -> void:
	var dirv: Vector3 = b - a
	var d: float = dirv.length()
	if d < 0.05:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(thick, thick, d)
	mi.mesh = bm
	mi.material_override = mat
	add_child(mi)
	mi.position = (a + b) * 0.5
	var upv: Vector3 = Vector3.UP if absf(dirv.normalized().y) < 0.96 else Vector3.RIGHT
	mi.look_at(b, upv)


func _hb_res(p: Vector3, r: float, h: float, mat: Material, axis := Vector3.UP) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 16
	mi.mesh = cm
	mi.material_override = mat
	add_child(mi)
	mi.position = p + Vector3(0, h * 0.5, 0)
	return mi


func _hb_wall(pos: Vector3, length: float, thick: float, height: float, mat: Material) -> void:
	_wall_x(pos, length, thick, height, mat)
	obstacles.append(Rect2(Vector2(pos.x, pos.z), Vector2(length, thick + 0.1)))


func _hb_car(pos: Vector3, yaw_deg: float, col: Color) -> void:
	var body := Mats.metal(0.4, col) if col != Color(0, 0, 0, 0) else Mats.metal(0.4, Color(0.30, 0.32, 0.35))
	var dark := Mats.flat(Color(0.08, 0.09, 0.10), 0.5)
	var root := Node3D.new()
	add_child(root)
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.9, 0.85, 4.4)
	b.mesh = bm
	b.material_override = body
	b.position = Vector3(0, 0.78, 0)
	root.add_child(b)
	var c := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.72, 0.62, 2.2)
	c.mesh = cm
	c.material_override = Mats.flat(Color(0.12, 0.14, 0.16), 0.35)
	c.position = Vector3(0, 1.5, 0.15)
	root.add_child(c)
	for sx in [-0.92, 0.92]:
		for sz in [-1.38, 1.38]:
			var w := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.36
			wm.bottom_radius = 0.36
			wm.height = 0.26
			wm.radial_segments = 10
			w.mesh = wm
			w.material_override = dark
			w.rotation.z = PI * 0.5
			w.position = Vector3(sx, 0.36, sz)
			root.add_child(w)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 1.7, 4.5)
	cs.shape = bs
	cs.position = Vector3(0, 0.85, 0)
	sb.add_child(cs)
	root.add_child(sb)
	var ca: float = absf(cos(deg_to_rad(yaw_deg)))
	var sa: float = absf(sin(deg_to_rad(yaw_deg)))
	obstacles.append(Rect2(Vector2(pos.x, pos.z), Vector2(ca * 2.1 + sa * 4.6, sa * 2.1 + ca * 4.6)))


# 路灯（不挂实时灯，省性能；关键路口用带光的 _lamp）
func _hb_lamp(pos: Vector3, side: float, mat: Material) -> void:
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.11
	cm.height = 7.6
	pole.mesh = cm
	pole.material_override = mat
	pole.position = pos + Vector3(0, 3.8, 0)
	add_child(pole)
	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(2.0, 0.10, 0.10)
	arm.mesh = am
	arm.material_override = mat
	arm.position = pos + Vector3(side * 1.0, 7.5, 0)
	add_child(arm)
	var head := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.8, 0.12, 0.34)
	head.mesh = hm
	head.material_override = _hb_mat("lamp_warm", Color(1.0, 0.90, 0.72), true, 2.4)
	head.position = pos + Vector3(side * 1.9, 7.42, 0)
	add_child(head)


# 红绿灯：灯杆 + 横臂 + 三色灯箱
func _hb_traffic_light(pos: Vector3, yaw_deg: float) -> void:
	var mat := Mats.metal(0.4, Color(0.16, 0.17, 0.18))
	var root := Node3D.new()
	add_child(root)
	root.position = pos
	root.rotation.y = deg_to_rad(yaw_deg)
	var pole := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.09
	cm.bottom_radius = 0.12
	cm.height = 5.8
	pole.mesh = cm
	pole.material_override = mat
	pole.position = Vector3(0, 2.9, 0)
	root.add_child(pole)
	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.1, 0.1, 5.2)
	arm.mesh = am
	arm.material_override = mat
	arm.position = Vector3(0, 5.65, 2.4)
	root.add_child(arm)
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.5, 1.5, 0.42)
	box.mesh = bm
	box.material_override = Mats.flat(Color(0.05, 0.055, 0.06), 0.6)
	box.position = Vector3(0, 5.05, 4.8)
	root.add_child(box)
	var cols := [["tl_r", Color(1.0, 0.16, 0.12)], ["tl_y", Color(1.0, 0.74, 0.12)], ["tl_g", Color(0.18, 0.92, 0.42)]]
	for k in range(3):
		var bulb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.30
		sm.radial_segments = 10
		sm.rings = 5
		bulb.mesh = sm
		bulb.material_override = _hb_mat(String(cols[k][0]), cols[k][1], true, 3.0)
		bulb.position = Vector3(0, 5.52 - k * 0.44, 5.03)
		root.add_child(bulb)


func _hb_road_dashes(z_from: float, z_to: float, x: float, mat: Material, step := 26.0) -> void:
	var z: float = z_from
	while z >= z_to:
		_flat_strip(Vector3(x, 0.034, z), Vector3(0.18, 0.014, 3.4), mat)
		z -= step


func _build_harbin_campus_ctx() -> void:
	# 体育馆与报告楼（原松南校园固定布景）
	_hb_add(177.5, -84.9, 94.0, 23.5, 17.0, Color(0.19, 0.20, 0.22), "dark")
	_hb_add(182.1, 20.2, 54.1, 39.0, 13.0, Color(0.16, 0.32, 0.25))
	# 校园北侧高层住宅：让出中间松北大道，只在道路两侧排布
	for tz in [-172.0, -200.0]:
		for tx in [148.0, 176.0, 204.0, 294.0, 322.0, 350.0]:
			var hh: float = 88.0 + fmod(absf(sin(tx * 0.7 + tz)), 1.0) * 10.0
			_hb_add(tx, tz, 22.0, 16.0, hh, Color(0.80, 0.74, 0.62), "tower")


func _build_harbin_city() -> void:
	_hb_roads()
	_hb_bridge()
	_hb_yayuan()
	_hb_approach()
	_hb_roundabout()
	_hb_xingguangyao()
	_hb_central_street()
	_hb_riverside()
	_hb_monument()
	_hb_airfields()
	_hb_cover()
	_hb_greenery()


func _hb_roads() -> void:
	var asphalt := Mats.pbr("Asphalt021", 0.26, _hb_tex_tint("Asphalt021", Color(0.44, 0.44, 0.45), 1.0), 1.3)
	var white := Mats.flat(Color(0.86, 0.86, 0.82), 0.9)
	# 松北大道：桥南段与桥北段
	_flat_strip(Vector3(241.6, 0.012, 762.0), Vector3(20.0, 0.02, 386.0), asphalt)
	_flat_strip(Vector3(241.6, 0.012, -350.0), Vector3(20.0, 0.02, 1200.0), asphalt)
	# 横向支路
	for cz in [705.0, -258.0, -496.0, -722.0, -922.0]:
		_flat_strip(Vector3(241.6, 0.011, cz), Vector3(420.0, 0.02, 12.0), asphalt)
	# 中央大街石板路
	_flat_strip(Vector3(241.6, 0.016, -608.0), Vector3(15.0, 0.022, 204.0), Mats.pbr("PavingStones128", 0.30, _hb_tex_tint("PavingStones128", Color(0.62, 0.55, 0.48), 1.0), 1.5))
	# 大转盘环岛沥青圆盘
	var disc := MeshInstance3D.new()
	var dcm := CylinderMesh.new()
	dcm.top_radius = 33.0
	dcm.bottom_radius = 33.0
	dcm.height = 0.03
	dcm.radial_segments = 40
	disc.mesh = dcm
	disc.material_override = asphalt
	disc.position = Vector3(241.6, 0.014, 200.0)
	add_child(disc)
	# 车道虚线
	_hb_road_dashes(938.0, 580.0, 241.6, white)
	_hb_road_dashes(236.0, -250.0, 241.6, white)
	_hb_road_dashes(-420.0, -488.0, 241.6, white)
	_hb_road_dashes(-735.0, -900.0, 241.6, white)
	# 大转盘白色导流环
	var ring_mat := Mats.flat(Color(0.88, 0.88, 0.84), 0.9)
	for rr in [17.0, 29.0]:
		var tr := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rr - 0.13
		tm.outer_radius = rr + 0.13
		tm.rings = 48
		tm.ring_segments = 4
		tr.mesh = tm
		tr.material_override = ring_mat
		tr.scale = Vector3(1.0, 0.05, 1.0)
		tr.position = Vector3(241.6, 0.034, 200.0)
		add_child(tr)
	# 桥南桥北引道两侧人行道
	var pave := Mats.pbr("PavingStones152", 0.32, _hb_tex_tint("PavingStones152", Color(0.62, 0.60, 0.56), 1.0), 1.4)
	_flat_strip(Vector3(230.2, 0.022, 762.0), Vector3(2.6, 0.03, 386.0), pave)
	_flat_strip(Vector3(253.0, 0.022, 762.0), Vector3(2.6, 0.03, 386.0), pave)
	_flat_strip(Vector3(230.2, 0.022, -350.0), Vector3(2.6, 0.03, 1200.0), pave)
	_flat_strip(Vector3(253.0, 0.022, -350.0), Vector3(2.6, 0.03, 1200.0), pave)


func _hb_bridge() -> void:
	bridge_segs.clear()
	var z0: float = float(river_cfg.get("z0", 250.0))
	var z1: float = float(river_cfg.get("z1", 570.0))
	var main_x: float = float(river_cfg.get("main_x", 241.6))
	var main_w: float = float(river_cfg.get("main_w", 26.0))
	var alt_x: float = float(river_cfg.get("alt_x", 430.0))
	var alt_w: float = float(river_cfg.get("alt_w", 12.0))
	var deck_mat := Mats.pbr("Concrete034", 0.22, _hb_tex_tint("Concrete034", Color(0.52, 0.51, 0.49), 1.0), 1.5)
	var asphalt := Mats.pbr("Asphalt021", 0.28, _hb_tex_tint("Asphalt021", Color(0.46, 0.46, 0.47), 1.0), 1.3)
	var white := Mats.flat(Color(0.88, 0.88, 0.84), 0.9)
	var steel := Mats.pbr_metal("MetalPlates013", 0.22, _hb_tex_tint("MetalPlates013", Color(0.26, 0.29, 0.30), 1.0), 0.55, 1.4)
	var red := Mats.metal(0.6, Color(0.52, 0.16, 0.12))
	# ---------- 主桥：六段可炸塌的桥面 + 两侧钢桁架 ----------
	var seg_n := 6
	var seg_len: float = (z1 - z0) / float(seg_n)
	for k in range(seg_n):
		var zc: float = z0 + (float(k) + 0.5) * seg_len
		var za: float = z0 + float(k) * seg_len
		var zb: float = za + seg_len
		var node := Node3D.new()
		add_child(node)
		node.position = Vector3(main_x, 0.0, zc)
		var deck := MeshInstance3D.new()
		var db := BoxMesh.new()
		db.size = Vector3(main_w, 1.0, seg_len - 0.04)
		deck.mesh = db
		deck.material_override = deck_mat
		deck.position = Vector3(0, -0.5, 0)
		node.add_child(deck)
		var road := MeshInstance3D.new()
		var rb := BoxMesh.new()
		rb.size = Vector3(main_w - 6.4, 0.03, seg_len - 0.04)
		road.mesh = rb
		road.material_override = asphalt
		road.position = Vector3(0, 0.012, 0)
		node.add_child(road)
		var sumo := MeshInstance3D.new()
		var sup := BoxMesh.new()
		sup.size = Vector3(main_w, 0.8, seg_len - 0.04)
		sumo.mesh = sup
		sumo.material_override = Mats.metal(0.5, Color(0.30, 0.31, 0.32))
		sumo.position = Vector3(0, -1.35, 0)
		node.add_child(sumo)
		# 人行道 + 护栏
		for sx in [-1.0, 1.0]:
			var walk := MeshInstance3D.new()
			var wb := BoxMesh.new()
			wb.size = Vector3(2.6, 0.22, seg_len - 0.04)
			walk.mesh = wb
			walk.material_override = Mats.pbr("PavingStones152", 0.34, _hb_tex_tint("PavingStones152", Color(0.64, 0.62, 0.58), 1.0), 1.4)
			walk.position = Vector3(sx * (main_w * 0.5 - 1.5), 0.11, 0)
			node.add_child(walk)
			for hy in [0.62, 1.18]:
				var rail := MeshInstance3D.new()
				var hb := BoxMesh.new()
				hb.size = Vector3(0.12, 0.10, seg_len - 0.08)
				rail.mesh = hb
				rail.material_override = steel
				rail.position = Vector3(sx * (main_w * 0.5 - 0.22), hy, 0)
				node.add_child(rail)
			var posts: Array = []
			for pz in range(0, int(seg_len / 4.0) + 1):
				posts.append(Transform3D(Basis().scaled(Vector3(0.12, 1.25, 0.12)), Vector3(sx * (main_w * 0.5 - 0.22), 0.62, -seg_len * 0.5 + float(pz) * 4.0)))
			_mm(posts, steel, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		# 中心虚线
		for dz in [-18.0, -6.0, 6.0, 18.0]:
			var dm := MeshInstance3D.new()
			var dmb := BoxMesh.new()
			dmb.size = Vector3(0.18, 0.012, 3.0)
			dm.mesh = dmb
			dm.material_override = white
			dm.position = Vector3(0, 0.03, dz)
			node.add_child(dm)
		# 物理：桥面 + 两侧护栏
		var body := StaticBody3D.new()
		add_child(body)
		body.position = Vector3(main_x, 0.0, zc)
		var dcs := CollisionShape3D.new()
		var dbs := BoxShape3D.new()
		dbs.size = Vector3(main_w - 0.8, 1.0, seg_len)
		dcs.shape = dbs
		dcs.position = Vector3(0, -0.5, 0)
		body.add_child(dcs)
		for sx in [-1.0, 1.0]:
			var rcs := CollisionShape3D.new()
			var rbs := BoxShape3D.new()
			rbs.size = Vector3(0.5, 1.5, seg_len)
			rcs.shape = rbs
			rcs.position = Vector3(sx * (main_w * 0.5 - 0.25), 0.75, 0)
			body.add_child(rcs)
		bridge_segs.append({
			"node": node, "body": body, "hp": 1350.0, "max_hp": 1350.0, "fallen": false,
			"zc": zc, "z0": za, "z1": zb,
		})
	# 桥面掩体：报废车辆与集装箱（不挡满，留出车道）
	_hb_car(Vector3(main_x - 6.5, 0.0, 332.0), 8.0, Color(0.34, 0.36, 0.38))
	_hb_car(Vector3(main_x + 6.0, 0.0, 452.0), -8.0, Color(0.42, 0.30, 0.22))
	_hb_car(Vector3(main_x + 6.8, 0.0, 520.0), 4.0, Color(0.28, 0.30, 0.33))
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	_sandbag_line(Vector3(main_x - 5.8, 0.0, 392.0), 86.0, 6, sand)
	_sandbag_line(Vector3(main_x + 5.8, 0.0, 428.0), 94.0, 6, sand)
	_sandbag_line(Vector3(main_x - 6.0, 0.0, 470.0), 90.0, 5, sand)
	# ---------- 钢桁架：桥上方的标志性钢梁（纯装饰，不挡路） ----------
	for sz in [0.0, 1.0]:
		var zs: float = z0 + 22.0 if sz < 0.5 else z1 - 22.0
		for sx in [-1.0, 1.0]:
			var xx: float = main_x + sx * (main_w * 0.5 + 0.9)
			_beam(Vector3(xx, 0.2, zs), Vector3(xx, 15.0, zs + 18.0), 0.7, steel)
			_beam(Vector3(xx, 0.2, zs + 36.0), Vector3(xx, 15.0, zs + 18.0), 0.7, steel)
			_beam(Vector3(xx, 15.0, zs + 18.0), Vector3(xx, 15.0, zs + (30.0 if sz < 0.5 else -30.0)), 0.55, red)
	# 斜拉桥 H 型桥塔（Blender 模型）：主跨两端各一座，桥面从双塔肢之间穿过
	var cable_mat := Mats.metal(0.35, Color(0.74, 0.76, 0.78))
	for tz in [z0 + 70.0, z1 - 70.0]:
		_hb_glb_prop("LM_bridge_tower", main_x, 0.0, tz, 0.0, 1.0)
		for sx in [-1.0, 1.0]:
			var leg := StaticBody3D.new()
			var lcs := CollisionShape3D.new()
			var lbs := BoxShape3D.new()
			lbs.size = Vector3(7.0, 101.5, 15.0)
			lcs.shape = lbs
			leg.add_child(lcs)
			leg.position = Vector3(main_x + sx * 18.5, 50.75, tz)
			add_child(leg)
			# 斜拉索：塔身向两端桥面扇形拉索
			for di in [-1.0, 1.0]:
				for ci in range(6):
					var cy: float = 66.0 + float(ci) * 5.5
					var dz: float = di * (18.0 + float(ci) * 9.0)
					_beam(Vector3(main_x + sx * 16.2, cy, tz), Vector3(main_x + sx * (main_w * 0.5 - 0.6), 1.2, tz + dz), 0.16, cable_mat)
	# 桥头堡立柱（红白涂装）
	for bz in [z0 + 3.0, z1 - 3.0]:
		for sx in [-1.0, 1.0]:
			var px: float = main_x + sx * (main_w * 0.5 + 1.4)
			_hb_res(Vector3(px, 0.0, bz), 0.55, 9.0, red)
			_hb_res(Vector3(px, 4.5, bz), 0.62, 1.2, white)
			_hb_res(Vector3(px, 8.0, bz), 0.62, 1.2, white)
	# ---------- 东侧备用桥（滨洲铁路桥风格，不可炸） ----------
	var az0: float = z0 - 2.0
	var az1: float = z1 + 2.0
	var alen: float = az1 - az0
	var azc: float = (az0 + az1) * 0.5
	var alt_body := StaticBody3D.new()
	add_child(alt_body)
	alt_body.position = Vector3(alt_x, 0.0, azc)
	var ad := MeshInstance3D.new()
	var adb := BoxMesh.new()
	adb.size = Vector3(alt_w, 1.1, alen)
	ad.mesh = adb
	ad.material_override = Mats.pbr_metal("CorrugatedSteel005", 0.30, _hb_tex_tint("CorrugatedSteel005", Color(0.40, 0.38, 0.36), 1.0), 0.5, 1.4)
	ad.position = Vector3(0, -0.52, 0)
	alt_body.add_child(ad)
	var acs := CollisionShape3D.new()
	var absb := BoxShape3D.new()
	absb.size = Vector3(alt_w - 0.4, 1.0, alen)
	acs.shape = absb
	acs.position = Vector3(0, -0.5, 0)
	alt_body.add_child(acs)
	for sx in [-1.0, 1.0]:
		var arc := CollisionShape3D.new()
		var arbs := BoxShape3D.new()
		arbs.size = Vector3(0.4, 1.4, alen)
		arc.shape = arbs
		arc.position = Vector3(sx * (alt_w * 0.5 - 0.2), 0.7, 0)
		alt_body.add_child(arc)
	# 滨洲铁路桥钢桁架：Blender 模型每跨 12.84m，沿桥长首尾相接
	var truss_len: float = 12.84
	var truss_n: int = int(alen / truss_len)
	var truss_z0: float = azc - float(truss_n) * truss_len * 0.5
	for ti in range(truss_n):
		_hb_glb_prop("LM_railway_truss", alt_x, 0.02, truss_z0 + (float(ti) + 0.5) * truss_len)
	# 滨洲铁路桥南桥头堡：Blender 模型（13.44×11.82×11.35m 绿顶黄墙），守在桥东侧引桥旁、正门朝南
	_hb_glb_landmark("LM_railway_bridge_house", alt_x + alt_w * 0.5 + 8.4, az1 + 6.4, 180.0, "铁路桥桥头堡")


# 斯大林公园临江长廊 + 江堤台阶（Blender 模型）：沿南北驳岸铺开，给两座桥与主桥车道留口
func _hb_riverside() -> void:
	if river_cfg.is_empty():
		return
	var z0: float = float(river_cfg.get("z0", 250.0))
	var z1: float = float(river_cfg.get("z1", 570.0))
	var m_x: float = float(river_cfg.get("main_x", 241.6))
	var m_w: float = float(river_cfg.get("main_w", 26.0))
	var a_x: float = float(river_cfg.get("alt_x", 430.0))
	var a_w: float = float(river_cfg.get("alt_w", 12.0))
	# 长廊 20.6×4.3×4.5m，长边沿 X；北岸贴坝顶路南摆（z=244），南岸摆 z=576
	for cz in [z0 - 6.0, z1 + 6.0]:
		var cx: float = 84.0
		while cx <= 412.0:
			if absf(cx - m_x) > m_w * 0.5 + 11.6 and absf(cx - a_x) > a_w * 0.5 + 11.0:
				_hb_glb_prop("LM_stalin_park_corridor", cx, 0.0, cz, 0.0, 1.0)
			cx += 20.8
	# 江堤台阶 12.1×5.1×2.36m：主桥两侧各一对，台阶朝模型正面（-Z）下行——北岸转 180° 朝 +Z 入水，南岸不转朝 -Z 入水；台顶与岸面齐平
	for sx in [-1.0, 1.0]:
		var stx: float = m_x + sx * (m_w * 0.5 + 6.7)
		_hb_glb_prop("LM_river_steps", stx, -2.3, z0 + 0.55, 180.0, 1.0, false)
		_hb_glb_prop("LM_river_steps", stx, -2.3, z1 - 0.55, 0.0, 1.0, false)


func _toBeamV(a: Vector3, b: Vector3, thick: float, mat: Material) -> void:
	_beam(a, b, thick, mat)


func _hb_yayuan() -> void:
	var brick := Mats.pbr("Bricks051", 0.85, _hb_tex_tint("Bricks051", Color(0.46, 0.17, 0.13), 1.0), 1.5)
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	var concrete := Mats.pbr("Concrete016", 0.8, Color(0.62, 0.60, 0.56), 1.4)
	var c1 := Color(0.74, 0.66, 0.54)
	var c2 := Color(0.66, 0.60, 0.52)
	# 雅园西门牌坊
	for gx in [228.4, 254.8]:
		_hb_res(Vector3(gx, 0.0, 800.0), 0.95, 5.4, brick)
	var lintel := MeshInstance3D.new()
	var lb := BoxMesh.new()
	lb.size = Vector3(30.0, 1.6, 2.0)
	lintel.mesh = lb
	lintel.material_override = brick
	lintel.position = Vector3(241.6, 6.3, 800.0)
	add_child(lintel)
	_place_label("雅园小区", Vector3(241.6, 6.5, 801.1), 0.0, 170, 0.013, Color(0.94, 0.82, 0.52))
	# 西侧住宅（Blender 实景楼模：6 层砖混 + 高层点式 / 板式）
	_hb_glb_building("BLD_residential_6f", 164.0, 892.0, 0.0, 1.0, "雅园住宅")
	_hb_glb_building("BLD_tower_b", 168.0, 846.0, 90.0, 1.0, "雅园住宅")
	_hb_glb_building("BLD_residential_6f", 122.0, 868.0, 90.0, 1.0, "雅园住宅")
	_hb_glb_building("BLD_residential_6f", 196.0, 788.0, 0.0, 0.86, "雅园住宅")
	_hb_glb_building("BLD_residential_6f", 146.0, 782.0, 0.0, 1.0, "雅园住宅")
	_hb_glb_building("BLD_tower_b", 198.0, 744.0, 0.0, 1.0, "雅园住宅")
	_hb_glb_building("BLD_residential_6f", 118.0, 760.0, 90.0, 1.0, "雅园住宅")
	# 东侧住宅（让出停机跑道 x 310..350, z 797..927）
	_hb_glb_building("BLD_residential_6f", 292.0, 786.0, 0.0, 1.0, "雅园住宅")
	_hb_glb_building("BLD_tower_a", 292.0, 738.0, 90.0, 1.0, "雅园住宅")
	_hb_glb_building("BLD_residential_6f", 360.0, 766.0, 0.0, 0.9, "雅园住宅")
	_hb_glb_building("BLD_residential_6f", 302.0, 690.0, 0.0, 1.0, "雅园住宅")
	_hb_glb_building("BLD_tower_b", 364.0, 706.0, 0.0, 1.0, "雅园住宅")
	# 小区围墙（留出大门）
	_hb_wall(Vector3(190.0, 0.0, 906.0), 74.0, 0.36, 1.8, brick)
	_hb_wall(Vector3(190.0, 0.0, 748.0), 74.0, 0.36, 1.8, brick)
	_hb_wall(Vector3(153.0, 0.0, 827.0), 0.36, 158.0, 1.8, brick)
	# 花坛 / 沙袋 / 车辆
	_planter(Vector3(234.0, 0.0, 866.0))
	_planter(Vector3(249.0, 0.0, 836.0))
	_planter(Vector3(234.0, 0.0, 782.0))
	_sandbag_line(Vector3(238.6, 0.0, 852.0), 0.0, 6, sand)
	_sandbag_line(Vector3(246.0, 0.0, 826.0), 90.0, 5, sand)
	_sandbag_line(Vector3(236.0, 0.0, 812.0), 12.0, 5, sand)
	_barrier(Vector3(250.0, 0.0, 870.0), 90.0, 3.2, 0.55, 1.3, concrete)
	_hb_car(Vector3(229.6, 0.0, 848.0), 2.0, Color(0.32, 0.34, 0.36))
	_hb_car(Vector3(253.6, 0.0, 878.0), 178.0, Color(0.50, 0.16, 0.14))
	_hb_car(Vector3(268.0, 0.0, 806.0), 88.0, Color(0.72, 0.72, 0.70))
	_hb_car(Vector3(212.0, 0.0, 792.0), 92.0, Color(0.20, 0.30, 0.46))


func _hb_approach() -> void:
	var concrete := Mats.pbr("Concrete016", 0.22, _hb_tex_tint("Concrete016", Color(0.62, 0.60, 0.56), 1.0), 1.4)
	var steel := Mats.pbr_metal("MetalPlates013", 0.2, _hb_tex_tint("MetalPlates013", Color(0.22, 0.24, 0.26), 1.0), 0.55, 1.3)
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	var c1 := Color(0.62, 0.58, 0.52)
	var c2 := Color(0.52, 0.48, 0.44)
	_hb_glb_building("BLD_residential_6f", 160.0, 662.0, 0.0, 1.0, "松北住宅")
	_hb_glb_building("BLD_residential_6f", 158.0, 706.0, 0.0, 0.8, "松北住宅")
	_hb_glb_building("BLD_residential_6f", 112.0, 688.0, 90.0, 1.0, "松北住宅")
	_hb_glb_building("BLD_residential_6f", 120.0, 618.0, 0.0, 0.85, "松北住宅")
	_hb_glb_building("BLD_residential_6f", 292.0, 648.0, 0.0, 1.0, "松北住宅")
	_hb_glb_building("BLD_tower_b", 392.0, 732.0, 0.0, 1.0, "松北住宅")
	_hb_glb_building("BLD_residential_6f", 388.0, 688.0, 90.0, 1.0, "松北住宅")
	_hb_glb_building("BLD_residential_6f", 374.0, 624.0, 0.0, 0.8, "松北住宅")
	# 大桥南引道检查站龙门架
	for gx in [226.6, 256.6]:
		_hb_res(Vector3(gx, 0.0, 600.0), 0.5, 7.2, steel)
	var top := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(33.0, 1.2, 1.4)
	top.mesh = tb
	top.material_override = steel
	top.position = Vector3(241.6, 7.4, 600.0)
	add_child(top)
	_place_label("松北大道", Vector3(241.6, 7.4, 600.9), 0.0, 150, 0.013, Color(0.86, 0.90, 0.94))
	# 检查站岗亭与路障
	_hb_add(261.0, 604.0, 3.6, 3.6, 3.2, Color(0.84, 0.82, 0.74))
	_barrier(Vector3(233.6, 0.0, 592.0), 90.0, 4.4, 0.6, 1.25, concrete)
	_barrier(Vector3(247.4, 0.0, 592.0), 90.0, 4.4, 0.6, 1.25, concrete)
	_barrier(Vector3(240.6, 0.0, 580.4), 0.0, 3.4, 0.6, 1.2, concrete)
	_sandbag_line(Vector3(236.0, 0.0, 642.0), 4.0, 7, sand)
	_sandbag_line(Vector3(247.5, 0.0, 658.0), 96.0, 5, sand)
	_sandbag_line(Vector3(234.0, 0.0, 676.0), 90.0, 6, sand)
	_hb_car(Vector3(229.2, 0.0, 728.0), 0.0, Color(0.34, 0.38, 0.44))
	_hb_car(Vector3(253.4, 0.0, 668.0), 184.0, Color(0.56, 0.48, 0.20))
	_hb_car(Vector3(302.0, 0.0, 622.0), 70.0, Color(0.74, 0.74, 0.72))
	# 公交站台
	_flat_strip(Vector3(256.4, 2.7, 632.0), Vector3(1.6, 0.16, 9.0), steel)
	for pz in [628.0, 636.0]:
		_hb_res(Vector3(257.0, 0.0, pz), 0.09, 2.7, steel)


func _hb_roundabout() -> void:
	var stone := Mats.pbr("Concrete034", 0.22, _hb_tex_tint("Concrete034", Color(0.60, 0.58, 0.55), 1.0), 1.5)
	var grass := Mats.pbr("Grass004", 0.16, _hb_tex_tint("Grass004", Color(0.26, 0.44, 0.20), 1.0), 1.1)
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	var concrete := Mats.pbr("Concrete016", 0.22, _hb_tex_tint("Concrete016", Color(0.62, 0.60, 0.56), 1.0), 1.4)
	# 环岛绿心
	_hb_res(Vector3(241.6, 0.0, 200.0), 10.8, 0.42, grass)
	var curb := MeshInstance3D.new()
	var ct := TorusMesh.new()
	ct.inner_radius = 10.6
	ct.outer_radius = 11.3
	ct.rings = 48
	ct.ring_segments = 6
	curb.mesh = ct
	curb.material_override = stone
	curb.scale = Vector3(1.0, 0.5, 1.0)
	curb.position = Vector3(241.6, 0.10, 200.0)
	add_child(curb)
	# 中心纪念碑：Blender 实景模型（台阶 + 浮雕碑身 + 金球尖顶）
	_hb_glb_prop("LM_roundabout_monument", 241.6, 0.42, 200.0)
	# 碰撞与寻路：绿心整体占位
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 11.2
	cyl.height = 2.4
	cs.shape = cyl
	cs.position = Vector3(241.6, 1.0, 200.0)
	body.add_child(cs)
	add_child(body)
	obstacles.append(Rect2(Vector2(241.6, 200.0), Vector2(22.4, 22.4)))
	# 环路绿篱点缀 + 沙袋
	for k in range(8):
		var a: float = float(k) / 8.0 * TAU + 0.35
		_bush(Vector3(241.6 + cos(a) * 9.2, 0.0, 200.0 + sin(a) * 9.2), 0.9)
	_sandbag_line(Vector3(226.0, 0.0, 186.0), 68.0, 6, sand)
	_sandbag_line(Vector3(257.0, 0.0, 184.0), 112.0, 6, sand)
	_barrier(Vector3(222.0, 0.0, 201.0), 0.0, 3.0, 0.6, 1.2, concrete)
	_barrier(Vector3(261.0, 0.0, 216.0), 0.0, 3.0, 0.6, 1.2, concrete)
	_hb_car(Vector3(222.6, 0.0, 216.0), 40.0, Color(0.64, 0.64, 0.62))
	_hb_car(Vector3(261.0, 0.0, 186.0), 30.0, Color(0.32, 0.36, 0.42))


func _hb_xingguangyao() -> void:
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	var concrete := Mats.pbr("Concrete016", 0.8, Color(0.62, 0.60, 0.56), 1.4)
	var glass := Color(0.20, 0.25, 0.30)
	var stone := Color(0.34, 0.32, 0.30)
	# 星光耀双子商场
	_hb_add(188.0, -330.0, 48.0, 58.0, 22.0, glass)
	_hb_add(296.0, -330.0, 48.0, 58.0, 26.0, stone)
	# 周边高层（Blender 实景楼模：玻璃幕墙写字楼 + 板式 / 点式高层）
	_hb_glb_building("BLD_tower_c", 150.0, -410.0, 0.0, 1.0, "星光耀高层")
	_hb_glb_building("BLD_tower_b", 118.0, -382.0, 0.0, 1.0, "星光耀高层")
	_hb_glb_building("BLD_tower_c", 344.0, -412.0, 0.0, 1.0, "星光耀高层")
	_hb_glb_building("BLD_tower_a", 376.0, -380.0, 0.0, 1.0, "星光耀高层")
	_hb_glb_building("BLD_tower_b", 108.0, -330.0, 90.0, 1.0, "星光耀高层")
	_hb_glb_building("BLD_tower_a", 378.0, -330.0, 90.0, 1.0, "星光耀高层")
	# 广场入口牌楼
	var steel := Mats.pbr_metal("MetalPlates013", 0.22, _hb_tex_tint("MetalPlates013", Color(0.22, 0.24, 0.27), 1.0), 0.6, 1.3)
	for gx in [222.6, 260.6]:
		_flat_strip(Vector3(gx, 4.4, -262.0), Vector3(2.2, 8.8, 2.2), steel)
	_flat_strip(Vector3(241.6, 9.2, -262.0), Vector3(40.0, 1.4, 2.2), steel)
	var led := StandardMaterial3D.new()
	led.albedo_color = Color(0.10, 0.12, 0.18)
	led.emission_enabled = true
	led.emission = Color(0.28, 0.62, 1.0)
	led.emission_energy_multiplier = 1.8
	_flat_strip(Vector3(241.6, 9.3, -263.2), Vector3(32.0, 1.1, 0.2), led)
	_place_label("星光耀广场", Vector3(241.6, 9.3, -263.4), 0.0, 200, 0.016, Color(0.94, 0.96, 1.0))
	# 广场铺装
	_flat_strip(Vector3(241.6, 0.016, -336.0), Vector3(58.0, 0.02, 118.0), Mats.pbr("PavingStones128", 0.22, _hb_tex_tint("PavingStones128", Color(0.60, 0.58, 0.56), 1.0), 1.5))
	# 中央喷泉（发光水柱）
	_hb_res(Vector3(241.6, 0.0, -348.0), 5.2, 0.7, Mats.pbr("Concrete034", 0.9, Color(0.62, 0.60, 0.58), 1.5))
	var pool := _hb_res(Vector3(241.6, 0.62, -348.0), 4.7, 0.08, Mats.flat(Color(0.12, 0.42, 0.56), 0.08, 0.5))
	var jet := _hb_res(Vector3(241.6, 0.6, -348.0), 0.3, 6.0, _hb_mat("jet", Color(0.62, 0.88, 1.0), true, 2.2))
	var fbody := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	var fcyl := CylinderShape3D.new()
	fcyl.radius = 5.4
	fcyl.height = 1.6
	fcs.shape = fcyl
	fcs.position = Vector3(241.6, 0.7, -348.0)
	fbody.add_child(fcs)
	add_child(fbody)
	obstacles.append(Rect2(Vector2(241.6, -348.0), Vector2(11.0, 11.0)))
	# 商场前 LED 大屏（面向道路）
	var led2 := StandardMaterial3D.new()
	led2.albedo_color = Color(0.12, 0.10, 0.12)
	led2.emission_enabled = true
	led2.emission = Color(0.92, 0.36, 0.22)
	led2.emission_energy_multiplier = 1.2
	_flat_strip(Vector3(213.6, 8.4, -318.0), Vector3(0.3, 7.0, 16.0), led2)
	_flat_strip(Vector3(271.2, 9.0, -318.0), Vector3(0.3, 7.0, 14.0), _hb_mat("led_blue", Color(0.20, 0.52, 0.92), true, 1.2))
	# 沙袋、路障、废弃车辆、集装箱
	_sandbag_line(Vector3(234.0, 0.0, -316.0), 0.0, 7, sand)
	_sandbag_line(Vector3(249.0, 0.0, -334.0), 90.0, 6, sand)
	_sandbag_line(Vector3(236.0, 0.0, -362.0), 20.0, 6, sand)
	_barrier(Vector3(252.0, 0.0, -292.0), 0.0, 3.6, 0.6, 1.25, concrete)
	_barrier(Vector3(230.0, 0.0, -380.0), 90.0, 3.2, 0.6, 1.25, concrete)
	var rust := Mats.pbr_metal("Rust009", 0.35, _hb_tex_tint("Rust009", Color(0.42, 0.26, 0.16), 1.0), 0.35, 1.4)
	var steelc := Mats.pbr_metal("CorrugatedSteel005", 0.32, _hb_tex_tint("CorrugatedSteel005", Color(0.36, 0.40, 0.44), 1.0), 0.55, 1.4)
	_container(Vector3(219.0, 0.0, -292.0), 4.0, rust)
	_container(Vector3(264.0, 0.0, -372.0), 94.0, steelc)
	_hb_car(Vector3(230.4, 0.0, -344.0), 0.0, Color(0.74, 0.74, 0.72))
	_hb_car(Vector3(252.8, 0.0, -312.0), 182.0, Color(0.26, 0.30, 0.36))
	_hb_car(Vector3(246.0, 0.0, -386.0), 90.0, Color(0.52, 0.14, 0.14))
	_planter(Vector3(226.0, 0.0, -330.0))
	_planter(Vector3(257.0, 0.0, -330.0))
	_planter(Vector3(230.0, 0.0, -396.0))
	_planter(Vector3(254.0, 0.0, -276.0))


func _hb_cs_building(side: float, zc: float, h: float, col: Color) -> void:
	# side=-1 西侧楼(x≈214) 朝 +X；side=+1 东侧楼(x≈269) 朝 -X
	var sc: float = clampf(h / 18.42, 0.78, 1.0)
	var hh: float = h
	var front_x: float = 225.0 if side < 0.0 else 258.0
	var body_cx: float = front_x + side * 9.0
	var bd = BuildingScript.new()
	bd.world = self
	bd.kind = "block"
	bd.max_hp = clampf(18.0 * 20.7 * hh * 0.13, 900.0, 3200.0)
	bd.hp = bd.max_hp
	bd.score_award = 220
	bd.feed_name = "中央大街老楼"
	bd.footprint = Rect2(Vector2(body_cx, zc), Vector2(18.6, 20.7 * sc))
	bd.height = hh
	bd.tint = col
	bd.hollow = false
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(18.0, hh, 20.7 * sc)
	body.mesh = bm
	body.material_override = _hb_block_mat(col, "", _hb_i, hh)
	body.position = Vector3(body_cx, hh * 0.5, zc)
	add_child(body)
	bd.visuals.append(body)
	# 临街立面：Blender 欧式立面模块（默认正面朝 -Z）
	var facade := _hb_glb_node("LM_central_street")
	if facade != null:
		facade.scale = Vector3.ONE * sc
		facade.rotation_degrees = Vector3(0.0, -90.0 if side < 0.0 else 90.0, 0.0)
		facade.position = Vector3(front_x + side * 1.1 * sc, 0.0, zc)
		add_child(facade)
		bd.visuals.append(facade)
	bd.add_child(_block_collision(18.6, hh, 20.7 * sc))
	bd.position = Vector3(body_cx, hh * 0.5, zc)
	add_child(bd)
	buildings.append(bd)
	obstacles.append(bd.footprint)


func _hb_central_street() -> void:
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	var brick := Mats.pbr("Bricks097", 0.80, _hb_tex_tint("Bricks097", Color(0.44, 0.17, 0.13), 1.0), 1.5)
	var rail := Mats.metal(0.5, Color(0.22, 0.23, 0.24))
	var wood := Mats.pbr("Planks037A", 0.45, _hb_tex_tint("Planks037A", Color(0.36, 0.25, 0.16), 1.0), 1.3)
	var colors := [
		Color(0.72, 0.52, 0.28), Color(0.54, 0.22, 0.16), Color(0.78, 0.72, 0.58),
		Color(0.28, 0.48, 0.46), Color(0.48, 0.46, 0.30), Color(0.40, 0.46, 0.54),
		Color(0.64, 0.40, 0.34),
	]
	var heights := [12.0, 16.0, 14.0, 18.0, 13.0, 15.0, 17.0]
	# 两侧欧式骑楼立面（临街线：西侧 x=225.0 朝 +X，东侧 x=258.0 朝 -X）
	for k in range(7):
		var zc: float = -532.0 - float(k) * 25.4
		var west_glb := false
		var east_glb := false
		if k == 2:
			# 马迭尔宾馆：西侧，41.0×23.3×17.15m，门廊朝 +X 对街
			_hb_glb_landmark("LM_madier_hotel", 225.0 - 23.3 * 0.5, zc, -90.0, "马迭尔宾馆")
			west_glb = true
		if k == 3:
			# 教育书店（原松浦洋行）：东侧，23.6×23.6×22.05m 红砖转角楼
			_hb_glb_landmark("LM_jiaoyu_bookstore", 258.0 + 23.6 * 0.5, zc, 90.0, "教育书店")
			east_glb = true
		elif k >= 4 and k <= 6:
			# 中央商城：东侧 50.8×36.96×22.0m，宽占 k=4~6 三个开间
			if k == 4:
				_hb_glb_landmark("LM_zhongyang_mall", 258.0 + 36.96 * 0.5, -659.0, 90.0, "中央商城")
			east_glb = true
		if not west_glb:
			_hb_cs_building(-1.0, zc, float(heights[k]), colors[k])
			_flat_strip(Vector3(225.4, 3.4, zc), Vector3(2.4, 0.16, 16.0), Mats.flat(Color(0.62, 0.16, 0.14) if k % 2 == 0 else Color(0.16, 0.34, 0.30), 0.85))
		if not east_glb:
			_hb_cs_building(1.0, zc, float(heights[(k + 3) % 7]), colors[(k + 2) % 7])
			_flat_strip(Vector3(257.8, 3.4, zc), Vector3(2.4, 0.16, 16.0), Mats.flat(Color(0.16, 0.34, 0.30) if k % 2 == 0 else Color(0.62, 0.16, 0.14), 0.85))
	# 街口牌楼：Blender 模型（正面朝南 +Z，给从雅园方向推过来的玩家看）
	_hb_glb_prop("LM_central_street_gate", 241.6, 0.0, -512.0, 180.0)
	_place_label("中央大街", Vector3(241.6, 12.0, -510.55), 0.0, 100, 0.017, Color(0.96, 0.84, 0.50))
	for gx in [226.6, 256.6]:
		var gbody := StaticBody3D.new()
		var gcs := CollisionShape3D.new()
		var gbs := BoxShape3D.new()
		gbs.size = Vector3(1.8, 12.0, 3.0)
		gcs.shape = gbs
		gbody.add_child(gcs)
		gbody.position = Vector3(gx, 6.0, -512.0)
		add_child(gbody)
	# 有轨电车钢轨（装饰）
	_flat_strip(Vector3(239.2, 0.036, -608.0), Vector3(0.12, 0.012, 198.0), rail)
	_flat_strip(Vector3(244.0, 0.036, -608.0), Vector3(0.12, 0.012, 198.0), rail)
	# 石板路拼缝
	var seam := Mats.flat(Color(0.38, 0.34, 0.30), 0.95)
	for k in range(21):
		_flat_strip(Vector3(241.6, 0.032, -514.0 - float(k) * 9.4), Vector3(14.6, 0.010, 0.12), seam)
	# 街心花坛 / 长椅 / 沙袋 / 咖啡棚
	_planter(Vector3(232.0, 0.0, -548.0))
	_planter(Vector3(251.0, 0.0, -582.0))
	_planter(Vector3(232.0, 0.0, -640.0))
	_planter(Vector3(251.0, 0.0, -672.0))
	for bz in [-560.0, -626.0, -690.0]:
		_flat_strip(Vector3(251.6, 0.5, bz), Vector3(0.6, 0.12, 2.6), wood)
		_flat_strip(Vector3(231.6, 0.5, bz - 12.0), Vector3(0.6, 0.12, 2.6), wood)
	# 咖啡伞棚
	for upos in [Vector3(231.4, 0.0, -603.0), Vector3(252.2, 0.0, -618.0), Vector3(231.4, 0.0, -660.0)]:
		_hb_res(upos, 0.07, 2.6, rail)
		var um := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.1
		cm.bottom_radius = 2.3
		cm.height = 0.8
		um.mesh = cm
		um.material_override = Mats.flat(Color(0.84, 0.78, 0.64) if int(absf(upos.z)) % 2 == 0 else Color(0.62, 0.20, 0.16), 0.9)
		um.position = upos + Vector3(0, 2.7, 0)
		add_child(um)
	_sandbag_line(Vector3(236.0, 0.0, -588.0), 2.0, 7, sand)
	_sandbag_line(Vector3(247.6, 0.0, -602.0), 92.0, 6, sand)
	_sandbag_line(Vector3(236.0, 0.0, -618.0), 8.0, 6, sand)
	_hb_car(Vector3(233.0, 0.0, -570.0), 4.0, Color(0.62, 0.58, 0.44))
	_hb_car(Vector3(250.4, 0.0, -648.0), 184.0, Color(0.26, 0.36, 0.46))


func _hb_monument() -> void:
	var stone := Mats.pbr("Concrete034", 0.9, Color(0.66, 0.64, 0.60), 1.5)
	var light_stone := Mats.pbr("Concrete016", 0.9, Color(0.78, 0.76, 0.72), 1.4)
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	var concrete := Mats.pbr("Concrete016", 0.8, Color(0.62, 0.60, 0.56), 1.4)
	var mx := 241.6
	var mz := -866.0
	# 广场铺装与台阶基座
	_flat_strip(Vector3(mx, 0.015, -846.0), Vector3(96.0, 0.02, 158.0), Mats.pbr("PavingStones128", 0.24, _hb_tex_tint("PavingStones128", Color(0.64, 0.62, 0.58), 1.0), 1.5))
	# 防洪纪念塔：Blender 实景模型（三层圆台 + 半圆柱廊 + 浮雕塔身 + 顶部群雕，总高 27.6m）
	_hb_glb_prop("LM_flood_monument", mx, 0.0, mz)
	# 前方喷泉水池
	_flat_strip(Vector3(mx, 0.3, -802.0), Vector3(22.0, 0.6, 11.0), stone)
	var wpool := _flat_strip(Vector3(mx, 0.62, -802.0), Vector3(20.4, 0.06, 9.4), Mats.flat(Color(0.12, 0.40, 0.54), 0.06, 0.5))
	for fx in [-6.0, 0.0, 6.0]:
		var fj := _hb_res(Vector3(mx + fx, 0.62, -802.0), 0.16, 4.4, _hb_mat("jet2", Color(0.66, 0.9, 1.0), true, 2.0))
	# 雕像底座碰撞 + 寻路
	var mbody := StaticBody3D.new()
	var mcs := CollisionShape3D.new()
	var mcyl := CylinderShape3D.new()
	mcyl.radius = 11.4
	mcyl.height = 2.2
	mcs.shape = mcyl
	mcs.position = Vector3(mx, 1.1, mz)
	mbody.add_child(mcs)
	add_child(mbody)
	obstacles.append(Rect2(Vector2(mx, mz), Vector2(28.4, 28.4)))
	var fbody := StaticBody3D.new()
	var fcs := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(22.4, 1.0, 11.4)
	fcs.shape = fbox
	fcs.position = Vector3(mx, 0.5, -802.0)
	fbody.add_child(fcs)
	add_child(fbody)
	obstacles.append(Rect2(Vector2(mx, -802.0), Vector2(22.6, 11.6)))
	_place_label("防洪纪念塔", Vector3(mx, 4.2, -792.6), 0.0, 220, 0.017, Color(0.95, 0.94, 0.88))
	# 旗杆
	for fx in [-24.0, -16.0, 16.0, 24.0]:
		_hb_res(Vector3(mx + fx, 0.0, -778.0), 0.08, 12.0, Mats.metal(1.0, Color(0.74, 0.74, 0.74)))
		var flag := MeshInstance3D.new()
		var fm := QuadMesh.new()
		fm.size = Vector2(2.2, 1.4)
		flag.mesh = fm
		flag.material_override = Mats.flat(Color(0.78, 0.12, 0.10), 0.85)
		flag.position = Vector3(mx + fx + 1.15, 11.3, -778.0)
		add_child(flag)
	# 东侧与北侧楼群（西侧让出敌方停机跑道 x 125..155, z -907..-797）
	_hb_glb_building("BLD_residential_6f", 102.0, -838.0, 0.0, 1.05, "江畔住宅")
	_hb_glb_building("BLD_tower_b", 80.0, -898.0, 0.0, 1.0, "江畔住宅")
	_hb_glb_building("BLD_residential_6f", 338.0, -838.0, 0.0, 1.25, "江畔住宅")
	_hb_glb_building("BLD_residential_6f", 352.0, -900.0, 0.0, 1.1, "江畔住宅")
	_hb_glb_building("BLD_tower_a", 392.0, -846.0, 0.0, 1.0, "江畔高层")
	_hb_glb_building("BLD_tower_c", 190.0, -940.0, 90.0, 1.0, "江畔高层")
	_hb_glb_building("BLD_tower_c", 304.0, -940.0, 90.0, 1.0, "江畔高层")
	# 掩体
	_sandbag_line(Vector3(233.0, 0.0, -820.0), 6.0, 7, sand)
	_sandbag_line(Vector3(250.0, 0.0, -838.0), 94.0, 6, sand)
	_sandbag_line(Vector3(238.0, 0.0, -846.0), 90.0, 6, sand)
	_sandbag_line(Vector3(246.0, 0.0, -780.0), 0.0, 6, sand)
	_barrier(Vector3(225.0, 0.0, -806.0), 0.0, 3.4, 0.6, 1.25, concrete)
	_barrier(Vector3(258.0, 0.0, -806.0), 0.0, 3.4, 0.6, 1.25, concrete)
	_hb_car(Vector3(220.0, 0.0, -786.0), 92.0, Color(0.64, 0.64, 0.62))
	_hb_car(Vector3(262.0, 0.0, -860.0), 2.0, Color(0.30, 0.34, 0.40))


func _hb_airfields() -> void:
	var pad := Mats.pbr("Asphalt033", 0.10, Color(0.42, 0.42, 0.44))
	var white := Mats.flat(Color(0.90, 0.90, 0.86), 0.9)
	var yellow := Mats.flat(Color(0.88, 0.72, 0.18), 0.9)
	# 我方停机坪（东南）
	_flat_strip(Vector3(330.0, 0.016, 862.0), Vector3(40.0, 0.02, 134.0), pad)
	_flat_strip(Vector3(330.0, 0.03, 862.0), Vector3(0.5, 0.012, 110.0), yellow)
	for k in range(9):
		_flat_strip(Vector3(330.0, 0.03, 810.0 + float(k) * 13.0), Vector3(30.0, 0.012, 0.5), white)
	# 敌方停机坪（西北）
	_flat_strip(Vector3(140.0, 0.016, -852.0), Vector3(32.0, 0.02, 112.0), pad)
	_flat_strip(Vector3(140.0, 0.03, -852.0), Vector3(0.5, 0.012, 96.0), yellow)
	for k in range(8):
		_flat_strip(Vector3(140.0, 0.03, -902.0 + float(k) * 13.0), Vector3(24.0, 0.012, 0.5), white)
	# 机库与塔台：Blender 模型（我方机场门朝南 +Z，敌方机场门朝北 -Z）
	_hb_hangar(368.0, 912.0, 180.0, 1.0)
	_hb_glb_prop("LM_air_tower", 356.0, 0.0, 800.0, 180.0)
	_glb_static_box(356.0, 800.0, 9.0, 9.0, 22.3)
	_hb_hangar(172.0, -846.0, 0.0, 1.0)
	_hb_glb_prop("LM_air_tower", 118.0, 0.0, -792.0, 0.0)
	_glb_static_box(118.0, -792.0, 9.0, 9.0, 22.3)


func _hb_cover() -> void:
	var sand := Mats.flat(Color(0.44, 0.40, 0.30), 0.95)
	var concrete := Mats.pbr("Concrete016", 0.8, Color(0.62, 0.60, 0.56), 1.4)
	var sheet := Mats.metal(3.0, Color(0.36, 0.38, 0.36))
	# 沿线的机动掩体：每 40 米左右一组，形成可依托的推进线
	var zs := [930.0, 900.0, 868.0, 804.0, 770.0, 734.0, 700.0, 664.0, 628.0, 584.0]
	for i in range(zs.size()):
		var z: float = float(zs[i])
		for side in [-1.0, 1.0]:
			var px: float = 241.6 + side * (12.6 + float(i % 3) * 2.2)
			if not _spot_free(px, z + side * 4.0, 1.6):
				continue
			if i % 3 == 0:
				_sandbag_line(Vector3(px, 0.0, z + side * 4.0), 90.0 + side * 8.0, 5, sand)
			elif i % 3 == 1:
				_barrier(Vector3(px, 0.0, z + side * 4.0), 0.0, 3.0, 0.55, 1.3, concrete)
			else:
				_barrier(Vector3(px, 0.0, z + side * 4.0), 90.0, 2.6, 0.7, 1.6, sheet)


func _hb_greenery() -> void:
	var mat := Mats.metal(4.0, Color(0.22, 0.24, 0.25))
	# 松北大道沿线行道树与路灯（避开江面、桥面、校园与中央大街）
	var segs := [[940.0, 600.0], [236.0, -246.0], [-424.0, -490.0], [-736.0, -900.0]]
	for sg in segs:
		var z: float = float(sg[0])
		var k := 0
		while z >= float(sg[1]):
			for side in [-1.0, 1.0]:
				var tx: float = 241.6 + side * 13.0
				if k % 2 == 0:
					if _spot_free(tx, z, 1.2):
						_tree(Vector3(tx, 0.0, z))
				else:
					if _spot_free(tx + side * 1.6, z, 1.0):
						_hb_lamp(Vector3(tx + side * 1.6, 0.0, z), -side, mat)
				if k % 3 == 0 and _spot_free(tx + side * 3.2, z + 6.0, 1.2):
					_bush(Vector3(tx + side * 3.2, 0.0, z + 6.0), 0.85)
			z -= 26.0
			k += 1
	# 江边绿化带（南北驳岸）
	for bx in range(70, 420, 30):
		for bz in [238.0, 582.0]:
			if absf(float(bx) - 241.6) < 22.0 or absf(float(bx) - 430.0) < 12.0:
				continue
			if _spot_free(float(bx), bz, 1.5):
				_tree(Vector3(float(bx), 0.0, bz))
	# 江边石柱铁艺栏杆：Blender 模型（6.12m 一段）沿南北驳岸铺设，给两座桥留出开口
	if not river_cfg.is_empty():
		var rz0: float = float(river_cfg.get("z0", 250.0)) - 1.3
		var rz1: float = float(river_cfg.get("z1", 570.0)) + 1.3
		var rmx: float = float(river_cfg.get("main_x", 241.6))
		var rmw: float = float(river_cfg.get("main_w", 26.0))
		var rax: float = float(river_cfg.get("alt_x", 430.0))
		var raw: float = float(river_cfg.get("alt_w", 12.0))
		for bz in [rz0, rz1]:
			var rx: float = 66.0
			while rx <= 416.0:
				if absf(rx - rmx) > rmw * 0.5 + 3.6 and absf(rx - rax) > raw * 0.5 + 3.4:
					_hb_glb_prop("LM_river_railing", rx, 0.0, bz, 0.0, 1.0, false)
				rx += 6.12
	# 红绿灯：主要路口
	var lights := [
		[226.4, 696.0, 0.0], [256.8, 714.0, 180.0],
		[214.0, 236.0, 90.0], [269.2, 236.0, -90.0], [214.0, 164.0, 90.0], [269.2, 164.0, -90.0],
		[225.2, 126.0, 0.0], [258.0, 126.0, 180.0],
		[226.4, -252.0, 0.0], [256.8, -264.0, 180.0],
		[226.4, -490.0, 0.0], [256.8, -502.0, 180.0],
		[226.4, -716.0, 0.0], [256.8, -728.0, 180.0],
		[226.4, -916.0, 0.0], [256.8, -928.0, 180.0],
	]
	for lt in lights:
		_hb_traffic_light(Vector3(float(lt[0]), 0.0, float(lt[1])), float(lt[2]))
	# 关键节点用带实时光的路灯照亮据点
	var steel := Mats.metal(4.0, Color(0.24, 0.25, 0.26))
	for lp in [Vector3(230.0, 0.0, 836.0), Vector3(253.2, 0.0, 644.0), Vector3(229.0, 0.0, 200.0), Vector3(254.2, 0.0, 200.0), Vector3(229.6, 0.0, -330.0), Vector3(253.6, 0.0, -596.0), Vector3(229.6, 0.0, -830.0)]:
		_lamp(lp, 0.0, steel)

func _setup_editor() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_child(layer)
	editor = load("res://scripts/editor.gd").new()
	layer.add_child(editor)
	editor.world = self


func custom_count() -> int:
	return edit_blocks.size()


func editor_place(it: Dictionary, pos: Vector3) -> void:
	var b: Array = [pos.x, pos.z, float(it["w"]), float(it["d"]), float(it["h"]), it["col"]]
	if String(it["tag"]) != "":
		b.append(String(it["tag"]))
	edit_blocks.append(b)
	var before := get_child_count()
	_add_block(b, 500 + edit_blocks.size())
	edit_nodes.append(get_children().slice(before))


func editor_undo() -> bool:
	if edit_blocks.is_empty():
		return false
	edit_blocks.pop_back()
	var nodes: Array = edit_nodes.pop_back()
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	return true


func editor_remove_near(pos: Vector3) -> bool:
	var best := -1
	var bd := 12.0
	for i in range(edit_blocks.size()):
		var b: Array = edit_blocks[i]
		var dd := Vector2(float(b[0]) - pos.x, float(b[1]) - pos.z).length() - minf(float(b[2]), float(b[3])) * 0.5
		if dd < bd:
			bd = dd
			best = i
	if best < 0:
		return false
	edit_blocks.remove_at(best)
	var nodes: Array = edit_nodes[best]
	edit_nodes.remove_at(best)
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	return true


func editor_save() -> String:
	var base := GS.edit_slot
	if base == "" and GS.custom_map != "" and GS.edit_slot == "" and false:
		base = GS.custom_map
	if base == "":
		var k := 1
		while FileAccess.file_exists(GS.maps_dir() + "/我的地图%d.json" % k):
			k += 1
		base = "我的地图%d" % k
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(GS.maps_dir()))
	var blocks_out: Array = []
	for b in edit_blocks:
		var c: Color = b[5]
		blocks_out.append([float(b[0]), float(b[1]), float(b[2]), float(b[3]), float(b[4]), [c.r, c.g, c.b], String(b[6]) if b.size() > 6 else ""])
	var js := {
		"name": base,
		"ally": [ally_spawn.x, ally_spawn.z],
		"enemy": [enemy_spawn.x, enemy_spawn.z],
		"sectors": [[0.0, 0.0, 12.0, "核心据点"]],
		"blocks": blocks_out,
		"props": [],
	}
	var f := FileAccess.open(GS.maps_dir() + "/" + base + ".json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(js))
	GS.edit_slot = base
	GS.save_cfg()
	return base


func _parse_block(b) -> Array:
	var c = b[5]
	var col := Color(float(c[0]), float(c[1]), float(c[2]))
	var out: Array = [float(b[0]), float(b[1]), float(b[2]), float(b[3]), float(b[4]), col]
	if b.size() > 6 and String(b[6]) != "":
		out.append(String(b[6]))
	return out


func _load_custom_def(nm: String) -> Dictionary:
	var path := GS.maps_dir() + "/" + nm + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var js = JSON.parse_string(f.get_as_text())
	if not (js is Dictionary):
		return {}
	var d := Maps.blank()
	d["name"] = String(js.get("name", nm))
	var al = js.get("ally", [0, 60])
	var en = js.get("enemy", [0, -60])
	d["ally"] = Vector3(float(al[0]), 0.2, float(al[1]))
	d["enemy"] = Vector3(float(en[0]), 0.05, float(en[1]))
	var secs: Array = []
	for sd in js.get("sectors", []):
		secs.append([Vector3(float(sd[0]), 0.0, float(sd[1])), float(sd[2]), String(sd[3])])
	if secs.is_empty():
		secs.append([Vector3(0, 0, 0), 10.0, "核心据点"])
	d["sectors"] = secs
	var blocks: Array = []
	for b in js.get("blocks", []):
		blocks.append(_parse_block(b))
	d["blocks"] = blocks
	d["props"] = js.get("props", [])
	return d


func _sector_near(x: float, z: float, r: float) -> bool:
	for sd in sectors:
		if Vector2(x - sd[0].x, z - sd[0].z).length() < r:
			return true
	return false


func _build_oldtown() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261
	var idx := 100
	var cols := [Color(0.42, 0.38, 0.34), Color(0.46, 0.41, 0.36), Color(0.38, 0.36, 0.34), Color(0.48, 0.42, 0.35), Color(0.36, 0.34, 0.32)]
	for gx in range(-7, 8):
		for gz in range(-7, 8):
			var x: float = gx * 80.0
			var z: float = gz * 80.0
			if absf(x) < 18.0 or absf(z) > 565.0 or absf(x) > 565.0:
				continue
			if _sector_near(x, z, 34.0):
				continue
			if Vector2(x - ally_spawn.x, z - ally_spawn.z).length() < 36.0 or Vector2(x - enemy_spawn.x, z - enemy_spawn.z).length() < 36.0:
				continue
			if rng.randf() < 0.14:
				continue
			var w: float = rng.randf_range(38.0, 54.0)
			var d: float = rng.randf_range(38.0, 54.0)
			var h: float = rng.randf_range(12.0, 30.0)
			var b: Array = [x, z, w, d, h, cols[rng.randi() % cols.size()]]
			if rng.randf() < 0.14:
				b[4] = rng.randf_range(46.0, 78.0)
				b.append("tower")
			_add_block(b, idx)
			idx += 1
	var sand_col := Color(0.50, 0.44, 0.32)
	for k in range(12):
		var zz: float = -480.0 + k * 88.0
		if _sector_near(0.0, zz, 16.0):
			continue
		var sx: float = 9.0 if k % 2 == 0 else -9.0
		_add_block([sx, zz, 8.0, 1.7, 1.5, sand_col], idx)
		idx += 1
		_add_prop("concrete_road_barrier", Vector3(-sx * 0.4, 0.0, zz + 30.0), 90.0 if k % 2 == 0 else 0.0)


func _build_harbor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77123
	var idx := 200
	var wh := [
		[-150.0, 430.0, 84.0, 40.0, 17.0], [150.0, 430.0, 84.0, 40.0, 17.0],
		[-160.0, 270.0, 88.0, 40.0, 19.0], [160.0, 270.0, 88.0, 40.0, 19.0],
		[-150.0, 100.0, 84.0, 40.0, 18.0], [150.0, 100.0, 84.0, 40.0, 18.0],
		[-160.0, -70.0, 88.0, 40.0, 19.0], [160.0, -70.0, 88.0, 40.0, 19.0],
		[-150.0, -250.0, 84.0, 40.0, 16.0], [150.0, -250.0, 84.0, 40.0, 16.0],
		[-135.0, -420.0, 70.0, 34.0, 15.0], [135.0, -420.0, 70.0, 34.0, 15.0],
	]
	for w in wh:
		_add_block([w[0], w[1], w[2], w[3], w[4], Color(0.44, 0.47, 0.50)], idx)
		idx += 1
	var cols := [Color(0.62, 0.20, 0.16), Color(0.16, 0.34, 0.58), Color(0.18, 0.46, 0.30), Color(0.72, 0.48, 0.14)]
	for side in [-1.0, 1.0]:
		for row in range(15):
			var zz: float = -500.0 + row * 72.0
			for c in range(2):
				var x: float = side * (24.0 + c * 7.0 + rng.randf_range(-0.6, 0.6))
				if _sector_near(x, zz, 20.0):
					continue
				if Vector2(x - ally_spawn.x, zz - ally_spawn.z).length() < 18.0 or Vector2(x - enemy_spawn.x, zz - enemy_spawn.z).length() < 18.0:
					continue
				var col: Color = cols[rng.randi() % 4]
				var stack: int = 1 + (rng.randi() % 2)
				_add_block([x, zz, 13.0, 3.0, 3.0 * float(stack), col], idx)
				idx += 1
	var sand_col := Color(0.50, 0.44, 0.32)
	for k in range(9):
		var zz2: float = -460.0 + k * 118.0
		if _sector_near(0.0, zz2, 17.0):
			continue
		_add_block([-7.0 if k % 2 == 0 else 7.0, zz2, 9.0, 1.7, 1.5, sand_col], idx)
		idx += 1


func _build_songnan_outskirts() -> void:
	# 校园南北两侧延伸街区：把战场从 268 米拉长到约 910 米
	var road_mat := Mats.pbr("Asphalt033", 0.08, Color(0.85, 0.85, 0.86))
	_flat_strip(Vector3(241.6, 0.012, 286.0), Vector3(16.0, 0.02, 340.0), road_mat)
	_flat_strip(Vector3(241.6, 0.012, -310.0), Vector3(16.0, 0.02, 390.0), road_mat)
	var dash := Mats.flat(Color(0.88, 0.88, 0.84), 0.95)
	for k in range(22):
		_flat_strip(Vector3(241.6, 0.024, 130.0 + k * 15.0), Vector3(0.18, 0.012, 3.0), dash)
		_flat_strip(Vector3(241.6, 0.024, -128.0 - k * 15.0), Vector3(0.18, 0.012, 3.0), dash)
	var cols := [Color(0.44, 0.40, 0.36), Color(0.42, 0.39, 0.35), Color(0.47, 0.43, 0.38), Color(0.38, 0.36, 0.34)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 90417
	var idx := 900
	var spots := [
		[176.0, 394.0], [308.0, 386.0], [176.0, 300.0], [308.0, 292.0],
		[172.0, 218.0], [312.0, 212.0],
		[174.0, -240.0], [310.0, -244.0], [174.0, -332.0], [310.0, -336.0],
		[170.0, -434.0], [314.0, -438.0],
	]
	for sp in spots:
		var x: float = sp[0]
		var z: float = sp[1]
		if _sector_near(x, z, 30.0):
			continue
		if Vector2(x - ally_spawn.x, z - ally_spawn.z).length() < 34.0 or Vector2(x - enemy_spawn.x, z - enemy_spawn.z).length() < 34.0:
			continue
		var w: float = rng.randf_range(34.0, 48.0)
		var d: float = rng.randf_range(30.0, 44.0)
		var h: float = rng.randf_range(10.0, 26.0)
		_add_block([x, z, w, d, h, cols[rng.randi() % cols.size()]], idx)
		idx += 1
	# 行道树
	for k in range(14):
		var zz: float = 168.0 + k * 17.0
		if not _sector_near(256.0, zz, 14.0):
			_tree(Vector3(256.0, 0.0, zz))
		if not _sector_near(227.0, zz, 14.0):
			_tree(Vector3(227.0, 0.0, zz))
	for k in range(18):
		var zz2: float = -146.0 - k * 18.0
		if not _sector_near(256.0, zz2, 14.0):
			_tree(Vector3(256.0, 0.0, zz2))
		if not _sector_near(227.0, zz2, 14.0):
			_tree(Vector3(227.0, 0.0, zz2))


func _paint_zone() -> void:
	var c := Color(0.82, 0.85, 0.88)
	if cap_team == 1:
		c = Color(0.35, 0.85, 0.55)
	elif cap_team == -1:
		c = Color(0.88, 0.32, 0.30)
	ring_mat.albedo_color = c
	ring_mat.emission = c
	beam_mat.emission = c
	beam_mat.albedo_color = Color(c.r, c.g, c.b, 0.14)


func restart() -> void:
	get_tree().reload_current_scene()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and not GS.edit_mode:
			toggle_pause()
		elif game_over and event.keycode == KEY_ENTER:
			restart()
		elif player != null and player.dead and event.keycode == KEY_T:
			_deploy_cycle()


func toggle_pause() -> void:
	if game_over or GS.edit_mode:
		return
	paused_flag = not paused_flag
	get_tree().paused = paused_flag
	if GS.touch != null and is_instance_valid(GS.touch):
		GS.touch.call("reset_all")
		GS.touch.visible = not paused_flag
	if paused_flag:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		pause_layer = CanvasLayer.new()
		pause_layer.layer = 30
		add_child(pause_layer)
		var p: Control = load("res://scripts/pause.gd").new()
		pause_layer.add_child(p)
		p.world = self
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		if pause_layer != null:
			pause_layer.queue_free()
			pause_layer = null


func go_hub() -> void:
	get_tree().paused = false
	GS.edit_mode = false
	get_tree().change_scene_to_file("res://scenes/hub.tscn")


# ---------------- 松南学校实景（Blender 导出 GLB） ----------------
# GLB 坐标已为 Godot 坐标（x 东、y 上、z 南），原点即 Blender 原点。
# 分组：BLD_* 为可摧毁建筑，GATE_校门 / ZF_* 为静态外观（围栏、操场、绿化、周边住宅）。
const SONGNAN_REAL_BUILDINGS := {
	"BLD_北主楼": [-29.0, -81.0, 142.4, 18.2, 20.6, "松南教学楼", 4200.0, Color(0.60, 0.23, 0.15)],
	"BLD_塔楼": [14.0, -79.0, 20.2, 22.2, 32.5, "松南塔楼", 3000.0, Color(0.60, 0.23, 0.15)],
	"BLD_西翼楼": [-91.0, -46.0, 18.4, 52.4, 18.8, "西翼教学楼", 2600.0, Color(0.60, 0.23, 0.15)],
	"BLD_东翼楼": [33.0, -57.0, 18.4, 30.4, 22.7, "东翼教学楼", 2400.0, Color(0.60, 0.23, 0.15)],
	"BLD_东延楼": [85.0, -100.0, 86.4, 16.4, 18.8, "东延教学楼", 2600.0, Color(0.60, 0.23, 0.15)],
	"BLD_东北附楼": [143.0, -100.0, 18.4, 16.4, 9.6, "东北附楼", 1400.0, Color(0.60, 0.23, 0.15)],
	"BLD_体育馆": [-85.0, -16.0, 66.0, 44.0, 13.6, "体育馆", 3000.0, Color(0.38, 0.40, 0.42)],
	"BLD_食堂": [-90.0, 36.0, 28.4, 16.4, 8.8, "食堂", 1600.0, Color(0.64, 0.58, 0.48)],
}

# 周边高层住宅（Blender 坐标 y=北 → Godot z=-y），只做静态碰撞与寻路障碍
const SONGNAN_REAL_TOWERS := [
	[-140.0, -150.0, 28.0, 18.0], [-104.0, -150.0, 28.0, 18.0], [-64.0, -150.0, 28.0, 18.0],
	[-22.0, -150.0, 28.0, 18.0], [26.0, -150.0, 28.0, 18.0], [74.0, -150.0, 28.0, 18.0],
	[122.0, -150.0, 28.0, 18.0], [162.0, -150.0, 28.0, 18.0],
	[-118.0, -196.0, 26.0, 18.0], [-70.0, -196.0, 26.0, 18.0], [-18.0, -196.0, 26.0, 18.0],
	[36.0, -196.0, 26.0, 18.0], [90.0, -196.0, 26.0, 18.0],
	[222.0, 70.0, 22.0, 28.0], [222.0, 18.0, 22.0, 28.0], [222.0, -34.0, 22.0, 28.0],
	[222.0, -88.0, 22.0, 28.0], [222.0, -140.0, 22.0, 28.0],
	[-250.0, 40.0, 24.0, 22.0], [-250.0, -30.0, 24.0, 22.0],
]


# 可进入的教学楼室内分组（campus_interior_game.glb，含走廊、教室、楼梯与楼板）
const SONGNAN_REAL_INTERIOR := {
	"BLD_北主楼": "INT_北主楼室内",
	"BLD_塔楼": "INT_塔楼室内",
	"BLD_西翼楼": "INT_西翼楼室内",
	"BLD_东翼楼": "INT_东翼楼室内",
	"BLD_东延楼": "INT_东延楼室内",
	"BLD_东北附楼": "INT_东北附楼室内",
}


# 用网格本身生成碰撞，挂到可摧毁建筑身上：子弹命中仍由建筑扣血，塌了随建筑一起禁用
# cut_stairs=true 时，把楼梯间上方各层楼板碰撞挖开（模型楼板原本没给楼梯留洞或留偏了）
func _add_mesh_collider(body: StaticBody3D, mi: MeshInstance3D, world_offset: Vector3, cut_stairs := false) -> void:
	if mi == null or mi.mesh == null:
		return
	var shape: ConcavePolygonShape3D
	if cut_stairs:
		shape = _interior_trimesh(mi.mesh)
	else:
		shape = mi.mesh.create_trimesh_shape()
	if shape == null:
		return
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(Basis.IDENTITY, world_offset - body.position)
	body.add_child(cs)


var mi_zone_dbg := ""

func _clip_poly_xz(poly: Array, axis: int, val: float, keep_less: bool) -> Array:
	var out: Array = []
	var n: int = poly.size()
	for i in range(n):
		var pa: Vector3 = poly[i]
		var pb: Vector3 = poly[(i + 1) % n]
		var av: float = pa.x if axis == 0 else pa.z
		var bv: float = pb.x if axis == 0 else pb.z
		var ain: bool = (av <= val) if keep_less else (av >= val)
		var bin: bool = (bv <= val) if keep_less else (bv >= val)
		if ain:
			out.append(pa)
		if ain != bin:
			var t: float = (val - av) / (bv - av)
			out.append(pa.lerp(pb, t))
	return out


# 挖掉水平楼板在楼梯间区块内的部分：大三角面按区块矩形做半平面裁切，保留区块外的碎片
func _cut_zone_from_poly(poly: Array, zr: Rect2) -> Array:
	var res: Array = []
	for mode in [0, 1, 2, 3]:
		var part: Array
		match mode:
			0: part = _clip_poly_xz(poly, 0, zr.position.x, true)
			1: part = _clip_poly_xz(poly, 0, zr.end.x, false)
			2: part = _clip_poly_xz(poly, 1, zr.position.y, true)
			_: part = _clip_poly_xz(poly, 1, zr.end.y, false)
		if part.size() >= 3:
			res.append(part)
	return res


func _poly_xz_aabb(poly: Array) -> Rect2:
	var r := Rect2(Vector2(poly[0].x, poly[0].z), Vector2.ZERO)
	for p in poly:
		r = r.expand(Vector2(p.x, p.z))
	return r


func _interior_trimesh(mesh: Mesh) -> ConcavePolygonShape3D:
	var faces: PackedVector3Array = mesh.get_faces()
	var n_tri: int = faces.size() / 3
	# 1) 找一层里楼梯/楼梯栏杆所在的平面区块（2m 网格聚类）
	var cells := {}
	var tri_y := PackedFloat32Array()
	tri_y.resize(n_tri)
	var tri_kind := PackedByteArray()
	tri_kind.resize(n_tri)
	for i in range(n_tri):
		var a: Vector3 = faces[i * 3]
		var b: Vector3 = faces[i * 3 + 1]
		var c: Vector3 = faces[i * 3 + 2]
		var cy: float = (a.y + b.y + c.y) / 3.0
		tri_y[i] = cy
		var ny: float = absf((b - a).cross(c - a).normalized().y)
		var kind := 0
		if ny > 0.8:
			kind = 1  # 水平面（楼板/踏步）
		elif ny > 0.2 and ny < 0.75:
			kind = 2  # 斜面（梯段斜板、扶手）
		tri_kind[i] = kind
		# 楼梯只在 1F 以上、2F 以下这一段识别（踏步、扶手）
		if cy > 1.05 and cy < 3.0 and kind != 0:
			var hi_x: float = maxf(a.x, maxf(b.x, c.x))
			var hi_z: float = maxf(a.z, maxf(b.z, c.z))
			var lo_x: float = minf(a.x, minf(b.x, c.x))
			var lo_z: float = minf(a.z, minf(b.z, c.z))
			if hi_x - lo_x < 3.0 and hi_z - lo_z < 3.0:
				var k := Vector2i(int(floor((a.x + b.x + c.x) / 6.0)), int(floor((a.z + b.z + c.z) / 6.0)))
				var rr := Rect2(Vector2(lo_x, lo_z), Vector2(hi_x - lo_x, hi_z - lo_z))
				if cells.has(k):
					cells[k] = (cells[k] as Rect2).merge(rr)
				else:
					cells[k] = rr
	# 相邻格子合并成楼梯间区块
	var zones: Array = []
	var seen := {}
	for k in cells.keys():
		if seen.has(k):
			continue
		var grp: Array = [k]
		seen[k] = true
		var qi := 0
		while qi < grp.size():
			var cur: Vector2i = grp[qi]
			qi += 1
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					var nb := Vector2i(cur.x + dx, cur.y + dz)
					if cells.has(nb) and not seen.has(nb):
						seen[nb] = true
						grp.append(nb)
		if grp.size() >= 2:
			var r: Rect2 = cells[grp[0]]
			for g in grp:
				r = r.merge(cells[g])
			if r.size.x >= 1.0 and r.size.y >= 1.0:
				zones.append(r.grow(0.2))
	var out := PackedVector3Array()
	if zones.is_empty():
		return mesh.create_trimesh_shape()
	# 2) 楼板标高（0.86 + 3.9k）的水平三角面：与楼梯间区块相交就裁掉区块内部分
	for i in range(n_tri):
		var a2: Vector3 = faces[i * 3]
		var b2: Vector3 = faces[i * 3 + 1]
		var c2: Vector3 = faces[i * 3 + 2]
		if tri_kind[i] == 1 and tri_y[i] > 4.0:
			var kf: float = round((tri_y[i] - 0.86) / 3.9)
			if kf >= 1.0 and absf(tri_y[i] - (0.86 + kf * 3.9)) < 0.3:
				var polys: Array = [[a2, b2, c2]]
				for zr in zones:
					var nxt: Array = []
					var any_cut := false
					for poly in polys:
						var bb: Rect2 = _poly_xz_aabb(poly)
						if not bb.intersects(zr):
							nxt.append(poly)
						else:
							any_cut = true
							for piece in _cut_zone_from_poly(poly, zr):
								nxt.append(piece)
					polys = nxt
					if any_cut and polys.is_empty():
						break
				for poly in polys:
					var m: int = poly.size()
					for j in range(1, m - 1):
						out.append(poly[0])
						out.append(poly[j])
						out.append(poly[j + 1])
				continue
		out.append(a2)
		out.append(b2)
		out.append(c2)
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(out)
	return sh


func _glb_static_box(cx: float, cz: float, w: float, d: float, h: float) -> void:
	var body := StaticBody3D.new()
	body.add_child(_block_collision(w, h, d))
	body.position = Vector3(cx, h * 0.5, cz)
	add_child(body)
	obstacles.append(Rect2(Vector2(cx, cz), Vector2(w, d)))


func _build_songnan_real() -> void:
	var ps: PackedScene = load("res://assets/models/songnan_campus.glb")
	if ps == null:
		push_warning("songnan_campus.glb 缺失")
		return
	var root_node: Node3D = ps.instantiate()
	root_node.name = "SongnanReal"
	add_child(root_node)
	root_node.position = Vector3(0.0, 0.06, 0.0)
	# Blender 里这三种砖墙用的是程序砖纹节点，glTF 只带出了白色基础色，这里补回砖红
	var brick_fix := {
		"砖红墙": [Color(0.40, 0.105, 0.068), 0.88],
		"深红砖·校门影壁": [Color(0.31, 0.11, 0.075), 0.88],
		"浅砖红·门柱": [Color(0.48, 0.12, 0.076), 0.88],
	}
	for m in find_children("*", "MeshInstance3D", true, false):
		var mm: MeshInstance3D = m
		if mm.mesh == null:
			continue
		for si in range(mm.mesh.get_surface_count()):
			var mat = mm.mesh.surface_get_material(si)
			if mat is StandardMaterial3D and brick_fix.has(mat.resource_name):
				var fx: Array = brick_fix[mat.resource_name]
				mat.albedo_color = fx[0]
				mat.roughness = float(fx[1])
				mat.metallic = 0.0
	var groups := {}
	for c in root_node.get_children():
		if c is MeshInstance3D:
			groups[String(c.name)] = c
	# 教学楼室内：走廊、教室、楼梯、楼板（自带内嵌贴图），与外壳同一坐标
	var int_groups := {}
	var ips: PackedScene = load("res://assets/models/campus_interior_game.glb") as PackedScene
	if ips != null:
		var int_root: Node3D = ips.instantiate() as Node3D
		if int_root != null:
			int_root.name = "SongnanInterior"
			add_child(int_root)
			int_root.position = Vector3(0.0, 0.06, 0.0)
			for c in int_root.get_children():
				if c is MeshInstance3D:
					var imi: MeshInstance3D = c
					imi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					int_groups[String(imi.name)] = imi
	for gname in groups.keys():
		var mi: MeshInstance3D = groups[gname]
		if gname == "ZF_地面道路" or gname == "ZF_操场":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif gname == "ZF_周边" or gname == "ZF_绿化":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if SONGNAN_REAL_BUILDINGS.has(gname):
			var bd_cfg: Array = SONGNAN_REAL_BUILDINGS[gname]
			var cx: float = bd_cfg[0]
			var cz: float = bd_cfg[1]
			var w: float = bd_cfg[2]
			var d: float = bd_cfg[3]
			var h: float = bd_cfg[4]
			var bd = BuildingScript.new()
			bd.world = self
			bd.kind = "block"
			bd.max_hp = float(bd_cfg[6])
			bd.hp = bd.max_hp
			bd.score_award = 300
			bd.feed_name = String(bd_cfg[5])
			bd.footprint = Rect2(Vector2(cx, cz), Vector2(w, d))
			bd.height = h
			bd.tint = bd_cfg[7]
			bd.hollow = false
			bd.visuals.append(mi)
			var inner: MeshInstance3D = null
			if SONGNAN_REAL_INTERIOR.has(gname) and int_groups.has(SONGNAN_REAL_INTERIOR[gname]):
				inner = int_groups[SONGNAN_REAL_INTERIOR[gname]]
			if inner != null:
				# 可进楼：外壳与室内都用真实网格碰撞，整栋盒碰撞拆掉
				bd.visuals.append(inner)
				bd.hollow = true
				bd.position = Vector3(cx, h * 0.5, cz)
				add_child(bd)
				_add_mesh_collider(bd, mi, Vector3(0.0, 0.06, 0.0))
				_add_mesh_collider(bd, inner, Vector3(0.0, 0.06, 0.0), true)
			else:
				bd.add_child(_block_collision(w, h, d))
				bd.position = Vector3(cx, h * 0.5, cz)
				add_child(bd)
			buildings.append(bd)
			obstacles.append(Rect2(Vector2(cx, cz), Vector2(w, d)))
	# 校门内影壁与看台、周边住宅的碰撞和寻路障碍
	_glb_static_box(-72.0, 82.5, 18.6, 1.6, 3.8)
	_glb_static_box(51.0, 0.0, 6.0, 46.0, 4.5)
	for tw in SONGNAN_REAL_TOWERS:
		_glb_static_box(float(tw[0]), float(tw[1]), float(tw[2]), float(tw[3]), 60.0)
