class_name Soldier
extends CharacterBody3D

const SPEED := 4.2
const SPRINT := 6.6
const GRAVITY := 19.0
const MAX_HP := 100.0
const SIGHT := 64.0
const FIRE_RANGE := 48.0
const DAMAGE := 12.0
const PREF_MIN := 8.0
const PREF_MAX := 22.0

const ST_MOVE := 0
const ST_ENGAGE := 1
const ST_COVER := 2

var team := 1
var hp := MAX_HP
var max_hp := MAX_HP
var nav: NavGrid
var target: Node3D
var path: Array = []
var path_i := 0
var repath_t := 0.0
var think_t := 0.0
var fire_cd := 0.0
var burst := 0
var burst_pause := 0.0
var dead := false
var muzzle_t := 0.0
var flash: MeshInstance3D
var s_shot: AudioStreamPlayer3D

var state := ST_MOVE
var goal := Vector3.ZERO
var has_goal := false
var strafe := 1.0
var strafe_t := 0.0
var react_t := 0.0
var cover_t := 2.0
var hold_t := 0.0
var sees := false
var dist := 999.0
var was_sees := false
var vet := 1.0
var objective := Vector3.ZERO
var slot := Vector3.ZERO
var zone_r := 9.0
var cap_shape: CollisionShape3D
var crouching := false
var threat := Vector3.ZERO
var last_hitter = null
var threat_t := 0.0
var stuck_t := 0.0
var last_pos := Vector3.ZERO

var rig: Node3D
var leg_l: Node3D
var leg_r: Node3D
var knee_l: Node3D
var knee_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var phase := 0.0

static var shots := 0
static var hits := 0
static var rays := 0
static var paths := 0
static var _mat_cache: Dictionary = {}


func setup(p_team: int, p_nav: NavGrid, obj := Vector3.ZERO, r := 9.0) -> void:
	team = p_team
	nav = p_nav
	objective = obj
	zone_r = r
	if team == 1:
		# 守方老兵：更准、伤害更高、反应更快、血量更厚
		vet = 0.95 + randf() * 0.40
		hp = MAX_HP * 1.08
		max_hp = hp
	else:
		vet = 0.70 + randf() * 0.40
		hp = MAX_HP
		max_hp = MAX_HP
	slot = _new_slot()
	goal = objective + slot


func set_objective(p: Vector3, r := 9.0) -> void:
	objective = p
	zone_r = r
	slot = _new_slot()
	goal = objective + slot
	path.clear()
	path_i = 0
	repath_t = randf() * 0.6


func _new_slot() -> Vector3:
	# 据点范围内的随机站位点（落在障碍里就吸到最近可走格）
	var rr: float = sqrt(randf()) * minf(zone_r * 0.7, 8.5)
	var a := randf() * TAU
	var p: Vector3 = objective + Vector3(cos(a) * rr, 0.0, sin(a) * rr)
	if nav != null:
		var c: Vector2i = nav.cell_of(p)
		if not nav.is_free(c, 0):
			var nf: Vector2i = nav.nearest_free(c, 0)
			if nf.x >= 0:
				var w: Vector3 = nav.center(nf, 0)
				p = Vector3(w.x, 0.0, w.z)
	return Vector3(p.x - objective.x, 0.0, p.z - objective.z)


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	add_to_group("soldiers")
	add_to_group("team_%d" % team)

	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.72
	cs.shape = cap
	cs.position.y = 0.86
	add_child(cs)
	cap_shape = cs

	_build_body()
	_build_gun()

	var snd := AudioStreamPlayer3D.new()
	var sp := "res://assets/audio/shot.wav"
	if ResourceLoader.exists(sp):
		snd.stream = load(sp)
	snd.volume_db = -8.0
	snd.unit_size = 14.0
	snd.max_distance = 130.0
	snd.position = Vector3(0.18, 1.36, -0.6)
	add_child(snd)
	s_shot = snd


func _camo(base: Color, scale := 9.0) -> StandardMaterial3D:
	var key := [base.to_html(), scale]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.035
	n.fractal_octaves = 3
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = n
	m.albedo_texture = t
	m.albedo_color = base
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	_mat_cache[key] = m
	return m


func _build_body() -> void:
	rig = Node3D.new()
	add_child(rig)

	var gear := _camo(Color(0.48, 0.47, 0.37), 11.0)
	var vest_col := Color(0.60, 0.26, 0.20) if team == 1 else Color(0.26, 0.42, 0.64)
	var vest := _camo(vest_col, 13.0)
	var pouch := _camo(Color(0.34, 0.34, 0.27), 16.0)
	var skin := Mats.flat(Color(0.60, 0.45, 0.34), 0.85)
	var helmet := _camo(Color(0.44, 0.45, 0.35), 15.0)
	var boot := Mats.flat(Color(0.09, 0.09, 0.08), 0.95)
	var pad := Mats.flat(Color(0.12, 0.13, 0.11), 0.9)

	leg_l = _pivot(rig, Vector3(-0.105, 0.92, 0.0))
	_part(leg_l, _box(Vector3(0.17, 0.44, 0.19)), Vector3(0, -0.22, 0), gear)
	_part(leg_l, _box(Vector3(0.175, 0.10, 0.21)), Vector3(0, -0.40, 0), vest)
	knee_l = _pivot(leg_l, Vector3(0, -0.45, 0))
	_part(knee_l, _box(Vector3(0.155, 0.13, 0.17)), Vector3(0, -0.02, -0.02), pad)
	_part(knee_l, _box(Vector3(0.145, 0.38, 0.16)), Vector3(0, -0.22, 0.0), gear)
	_part(knee_l, _box(Vector3(0.16, 0.12, 0.28)), Vector3(0, -0.44, -0.05), boot)

	leg_r = _pivot(rig, Vector3(0.105, 0.92, 0.0))
	_part(leg_r, _box(Vector3(0.17, 0.44, 0.19)), Vector3(0, -0.22, 0), gear)
	_part(leg_r, _box(Vector3(0.175, 0.10, 0.21)), Vector3(0, -0.40, 0), vest)
	knee_r = _pivot(leg_r, Vector3(0, -0.45, 0))
	_part(knee_r, _box(Vector3(0.155, 0.13, 0.17)), Vector3(0, -0.02, -0.02), pad)
	_part(knee_r, _box(Vector3(0.145, 0.38, 0.16)), Vector3(0, -0.22, 0.0), gear)
	_part(knee_r, _box(Vector3(0.16, 0.12, 0.28)), Vector3(0, -0.44, -0.05), boot)

	_part(rig, _box(Vector3(0.35, 0.22, 0.25)), Vector3(0, 0.97, 0), gear)
	_part(rig, _box(Vector3(0.44, 0.54, 0.26)), Vector3(0, 1.22, 0), gear)
	_part(rig, _box(Vector3(0.46, 0.40, 0.31)), Vector3(0, 1.24, 0), vest)
	_part(rig, _box(Vector3(0.10, 0.44, 0.33)), Vector3(-0.17, 1.26, 0), pouch)
	_part(rig, _box(Vector3(0.10, 0.44, 0.33)), Vector3(0.17, 1.26, 0), pouch)
	_part(rig, _box(Vector3(0.14, 0.14, 0.07)), Vector3(-0.11, 1.15, -0.18), pouch)
	_part(rig, _box(Vector3(0.14, 0.14, 0.07)), Vector3(0.11, 1.15, -0.18), pouch)
	_part(rig, _box(Vector3(0.32, 0.34, 0.18)), Vector3(0, 1.24, 0.21), pouch)
	_part(rig, _box(Vector3(0.26, 0.11, 0.07)), Vector3(0, 1.44, 0.17), pouch)
	_part(rig, _box(Vector3(0.30, 0.06, 0.30)), Vector3(0, 1.45, 0), vest)

	_part(rig, _box(Vector3(0.13, 0.10, 0.13)), Vector3(0, 1.50, 0), skin)
	var head_mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.125
	sm.height = 0.25
	head_mi.mesh = sm
	head_mi.material_override = skin
	head_mi.position = Vector3(0, 1.60, 0)
	rig.add_child(head_mi)

	var helm_mi := MeshInstance3D.new()
	var hm2 := SphereMesh.new()
	hm2.radius = 0.152
	hm2.height = 0.245
	helm_mi.mesh = hm2
	helm_mi.material_override = helmet
	helm_mi.position = Vector3(0, 1.645, 0)
	helm_mi.scale = Vector3(1.02, 0.88, 1.1)
	rig.add_child(helm_mi)
	_part(rig, _box(Vector3(0.26, 0.06, 0.34)), Vector3(0, 1.575, 0.0), helmet)
	_part(rig, _box(Vector3(0.22, 0.05, 0.035)), Vector3(0, 1.615, -0.132), Mats.flat(Color(0.05, 0.06, 0.06), 0.35))
	_part(rig, _box(Vector3(0.20, 0.055, 0.05)), Vector3(0, 1.665, -0.10), pad)
	_part(rig, _box(Vector3(0.04, 0.26, 0.04)), Vector3(0.11, 1.78, 0.10), pad)

	arm_l = _pivot(rig, Vector3(-0.265, 1.40, 0.0))
	_part(arm_l, _box(Vector3(0.115, 0.16, 0.13)), Vector3(0, -0.06, 0), vest)
	_part(arm_l, _box(Vector3(0.105, 0.26, 0.115)), Vector3(0, -0.20, 0), gear)
	elbow_l = _pivot(arm_l, Vector3(0, -0.33, 0))
	_part(elbow_l, _box(Vector3(0.105, 0.10, 0.115)), Vector3(0, -0.03, 0), pad)
	_part(elbow_l, _box(Vector3(0.095, 0.24, 0.10)), Vector3(0, -0.15, 0), gear)
	_part(elbow_l, _box(Vector3(0.09, 0.10, 0.11)), Vector3(0, -0.28, -0.01), skin)

	arm_r = _pivot(rig, Vector3(0.265, 1.40, 0.0))
	_part(arm_r, _box(Vector3(0.115, 0.16, 0.13)), Vector3(0, -0.06, 0), vest)
	_part(arm_r, _box(Vector3(0.105, 0.26, 0.115)), Vector3(0, -0.20, 0), gear)
	elbow_r = _pivot(arm_r, Vector3(0, -0.33, 0))
	_part(elbow_r, _box(Vector3(0.105, 0.10, 0.115)), Vector3(0, -0.03, 0), pad)
	_part(elbow_r, _box(Vector3(0.095, 0.24, 0.10)), Vector3(0, -0.15, 0), gear)
	_part(elbow_r, _box(Vector3(0.09, 0.10, 0.11)), Vector3(0, -0.28, -0.01), skin)

	arm_l.rotation_degrees = Vector3(14.0, 0.0, 30.0)
	elbow_l.rotation_degrees = Vector3(98.0, 0.0, 0.0)
	arm_r.rotation_degrees = Vector3(12.0, 0.0, -16.0)
	elbow_r.rotation_degrees = Vector3(102.0, 0.0, 0.0)


func _build_gun() -> void:
	var metal := Mats.metal(4.0, Color(0.14, 0.14, 0.15))
	var poly := Mats.flat(Color(0.11, 0.12, 0.11), 0.85)
	var holder := Node3D.new()
	holder.position = Vector3(0.10, 1.31, -0.34)
	rig.add_child(holder)

	_part(holder, _box(Vector3(0.07, 0.10, 0.34)), Vector3(0, 0, -0.06), metal)
	_part(holder, _box(Vector3(0.075, 0.075, 0.22)), Vector3(0, 0.005, -0.33), poly)
	_part(holder, _box(Vector3(0.032, 0.032, 0.30)), Vector3(0, 0.01, -0.56), metal)
	_part(holder, _box(Vector3(0.05, 0.05, 0.07)), Vector3(0, 0.01, -0.73), metal)
	_part(holder, _box(Vector3(0.055, 0.17, 0.075)), Vector3(0, -0.12, -0.09), poly)
	_part(holder, _box(Vector3(0.05, 0.13, 0.06)), Vector3(0, -0.08, 0.10), poly)
	_part(holder, _box(Vector3(0.06, 0.09, 0.18)), Vector3(0, -0.02, 0.19), poly)
	_part(holder, _box(Vector3(0.045, 0.045, 0.12)), Vector3(0, 0.075, -0.10), metal)
	_part(holder, _box(Vector3(0.02, 0.05, 0.02)), Vector3(0, 0.115, -0.10), metal)

	flash = MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.055
	fm.height = 0.11
	flash.mesh = fm
	var fm2 := StandardMaterial3D.new()
	fm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm2.albedo_color = Color(1.0, 0.85, 0.55)
	fm2.emission_enabled = true
	fm2.emission = Color(1.0, 0.72, 0.35)
	fm2.emission_energy_multiplier = 2.6
	flash.material_override = fm2
	flash.position = Vector3(0.0, 0.01, -0.77)
	flash.visible = false
	holder.add_child(flash)


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	parent.add_child(p)
	return p


func _box(size: Vector3) -> BoxMesh:
	var bm := BoxMesh.new()
	bm.size = size
	return bm


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	if dead:
		return

	if muzzle_t > 0.0:
		muzzle_t -= delta
		if muzzle_t <= 0.0 and flash:
			flash.visible = false
	if fire_cd > 0.0:
		fire_cd -= delta
	if burst_pause > 0.0:
		burst_pause -= delta
	if react_t > 0.0:
		react_t -= delta

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	think_t -= delta
	if think_t <= 0.0:
		think_t = 0.3
		_pick_target()
		dist = global_position.distance_to(target.global_position) if is_instance_valid(target) else 999.0
		sees = is_instance_valid(target) and dist < SIGHT and _can_see(target)

	if sees and not was_sees:
		react_t = (0.32 + randf() * 0.22) / vet
	was_sees = sees

	if sees and dist > 24.0:
		# 远处敌人：边推进边还击，不再原地对射耽误占点
		_advance(delta)
		if is_instance_valid(target):
			_face(target.global_position, delta, 5.0)
			if dist < FIRE_RANGE and react_t <= 0.0:
				_try_shoot(dist)
	elif sees:
		_engage(delta)
	else:
		_advance(delta)
		if threat_t > 0.0:
			threat_t -= delta
			_face(threat, delta, 1.2)

	# 人群避让按帧率无关的加速度叠加，并限幅，避免人挤人时被弹飞
	var sep := _separation()
	var sep_k: float = minf(delta * 12.0, 1.0)
	velocity.x += sep.x * sep_k
	velocity.z += sep.z * sep_k
	var hspd: float = Vector2(velocity.x, velocity.z).length()
	if hspd > 7.5:
		var hs: float = 7.5 / hspd
		velocity.x *= hs
		velocity.z *= hs

	move_and_slide()
	# 掉出地图兜底：直接移除，避免继续计入兵力
	if global_position.y < -6.0:
		dead = true
		remove_from_group("soldiers")
		queue_free()
		return
	_animate(delta)
	# 卡住检测：该走却没挪动（被墙角、门框或掩体夹住）就丢掉旧路线马上重算
	if state == ST_MOVE and not path.is_empty() and path_i < path.size():
		stuck_t += delta
		if stuck_t >= 0.9:
			var moved: float = Vector2(global_position.x - last_pos.x, global_position.z - last_pos.z).length()
			if moved < 0.35:
				path.clear()
				path_i = 0
				repath_t = 0.0
				slot = _new_slot()
				goal = objective + slot
				# 真卡死了：往侧面挪一步绕开（只挪到可走格里）
				var mv := Vector3(velocity.x, 0.0, velocity.z)
				if mv.length() > 0.3 and nav != null:
					var sdv: Vector3 = mv.normalized().cross(Vector3.UP)
					for sgn in [1.0, -1.0]:
						var np: Vector3 = global_position + sdv * sgn * 1.1
						if nav.is_free(nav.cell_of(np), nav.floor_at(np.y)):
							global_position = np
							break
			stuck_t = 0.0
			last_pos = global_position
	else:
		stuck_t = 0.0
		last_pos = global_position


func _animate(delta: float) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	var amp := clampf(spd / 4.0, 0.0, 1.0)
	phase += delta * (3.0 + spd * 1.7)

	var want_crouch: bool = state == ST_COVER and path_i >= path.size() and hold_t > 0.85
	if want_crouch != crouching:
		crouching = want_crouch
		if cap_shape != null:
			var cap: CapsuleShape3D = cap_shape.shape
			cap.height = 1.18 if crouching else 1.72
			cap_shape.position.y = cap.height * 0.5

	if crouching:
		leg_l.rotation.x = lerp(leg_l.rotation.x, 0.95, delta * 8.0)
		leg_r.rotation.x = lerp(leg_r.rotation.x, 0.55, delta * 8.0)
		knee_l.rotation.x = lerp(knee_l.rotation.x, -1.75, delta * 8.0)
		knee_r.rotation.x = lerp(knee_r.rotation.x, -1.45, delta * 8.0)
	else:
		var swing := sin(phase) * 0.46 * amp
		leg_l.rotation.x = lerp(leg_l.rotation.x, swing, delta * 12.0)
		leg_r.rotation.x = lerp(leg_r.rotation.x, -swing, delta * 12.0)
		knee_l.rotation.x = lerp(knee_l.rotation.x, -maxf(0.0, -sin(phase)) * 0.9 * amp, delta * 12.0)
		knee_r.rotation.x = lerp(knee_r.rotation.x, -maxf(0.0, sin(phase)) * 0.9 * amp, delta * 12.0)

	if sees:
		arm_l.rotation.x = lerp(arm_l.rotation.x, deg_to_rad(16.0), delta * 8.0)
		arm_r.rotation.x = lerp(arm_r.rotation.x, deg_to_rad(13.0), delta * 8.0)
		elbow_l.rotation.x = lerp(elbow_l.rotation.x, deg_to_rad(100.0), delta * 8.0)
		elbow_r.rotation.x = lerp(elbow_r.rotation.x, deg_to_rad(104.0), delta * 8.0)
	else:
		arm_l.rotation.x = lerp(arm_l.rotation.x, deg_to_rad(16.0) - sin(phase) * 0.20 * amp, delta * 8.0)
		arm_r.rotation.x = lerp(arm_r.rotation.x, deg_to_rad(13.0) + sin(phase) * 0.16 * amp, delta * 8.0)
		elbow_l.rotation.x = lerp(elbow_l.rotation.x, deg_to_rad(96.0), delta * 8.0)
		elbow_r.rotation.x = lerp(elbow_r.rotation.x, deg_to_rad(100.0), delta * 8.0)

	var bob: float = absf(sin(phase)) * 0.04 * amp
	var body_y := -0.32 if crouching else bob
	rig.position.y = lerp(rig.position.y, body_y, delta * 10.0)
	rig.rotation.x = lerp(rig.rotation.x, deg_to_rad(7.0) if crouching else 0.0, delta * 6.0)


func _engage(delta: float) -> void:
	if state == ST_COVER:
		if sees:
			_face(target.global_position, delta)
		if _follow_path(delta, SPEED):
			hold_t -= delta
			if hold_t <= 0.0:
				state = ST_ENGAGE
				has_goal = false
			elif dist < FIRE_RANGE and react_t <= 0.0:
				_try_shoot(dist)
		return

	if dist > PREF_MAX * 1.4 and hp < 20.0 and _seek_cover():
		return

	# 还没进圈：边打边往据点里压，不围着圈外对射
	var d_obj: float = Vector2(global_position.x - objective.x, global_position.z - objective.z).length()
	if d_obj > zone_r * 0.55 and absf(global_position.y - objective.y) < 2.5:
		repath_t -= delta
		if repath_t <= 0.0 or path.is_empty():
			repath_t = 1.0 + randf() * 0.8
			path = nav.find_path(global_position, goal)
			path_i = 0
			paths += 1
		_follow_path(delta, SPEED)
		if is_instance_valid(target):
			_face(target.global_position, delta, 5.0)
		if react_t <= 0.0 and dist < FIRE_RANGE:
			_try_shoot(dist)
		return

	if dist > FIRE_RANGE * 0.85:
		repath_t -= delta
		if repath_t <= 0.0:
			repath_t = 1.2 + randf() * 0.4
			var tt := target.global_position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
			path = nav.find_path(global_position, tt)
			paths += 1
			path_i = 0
		_follow_path(delta, SPRINT if dist > 26.0 else SPEED)
		if dist < FIRE_RANGE and react_t <= 0.0:
			_try_shoot(dist)
		return

	_face(target.global_position, delta)

	var flat := target.global_position - global_position
	flat.y = 0.0
	if flat.length() < 0.01:
		return
	flat = flat.normalized()
	var right := flat.cross(Vector3.UP).normalized()

	strafe_t -= delta
	if strafe_t <= 0.0:
		strafe_t = 1.1 + randf() * 1.7
		strafe = -strafe if randf() < 0.75 else strafe

	var want := Vector3.ZERO
	if dist > PREF_MAX:
		want += flat * 3.2
	elif dist < PREF_MIN:
		want -= flat * 3.6
	want += right * strafe * 2.3

	velocity.x = lerp(velocity.x, want.x, delta * 7.0)
	velocity.z = lerp(velocity.z, want.z, delta * 7.0)

	cover_t -= delta
	if cover_t <= 0.0:
		cover_t = 2.2 + randf() * 2.6
		var urge := 0.55 if dist > 26.0 else 0.3
		if hp < 55.0:
			urge += 0.35
		if randf() < urge:
			_seek_cover()

	if react_t <= 0.0 and dist < FIRE_RANGE:
		_try_shoot(dist)


func _advance(delta: float) -> void:
	# 目标丢失/脱离交战后要从交战状态切回行军，否则会沿着最后一帧的速度一直滑出去
	if state == ST_ENGAGE:
		state = ST_MOVE
		path.clear()
		path_i = 0
		repath_t = 0.0
	if state == ST_COVER:
		if _follow_path(delta, SPEED):
			hold_t -= delta
			if hold_t <= 0.0:
				state = ST_MOVE
				has_goal = false

	if state == ST_MOVE:
		repath_t -= delta
		if path_i >= path.size() and not path.is_empty() and repath_t > 0.25 and not sees:
			# 走到路径尽头，短延迟后重新规划
			repath_t = 0.12 + randf() * 0.2
		if repath_t <= 0.0:
			var chase := sees and is_instance_valid(target) and global_position.distance_to(target.global_position) < (16.0 if team == 0 else 26.0)
			var d_obj: float = Vector2(global_position.x - objective.x, global_position.z - objective.z).length()
			var arrived: bool = d_obj < zone_r * 0.85 and absf(global_position.y - objective.y) < 2.5
			if chase:
				repath_t = 0.9 + randf() * 0.5
				var p := target.global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
				path = nav.find_path(global_position, p)
				path_i = 0
				if path.is_empty():
					repath_t = 0.7 + randf() * 0.4
			else:
				if arrived and (path_i >= path.size() or randf() < 0.35):
					# 已进据点：换个站位继续在圈里游动，不站桩
					slot = _new_slot()
				elif path_i >= path.size() and not path.is_empty() and randf() < 0.4:
					slot = _new_slot()
				goal = objective + slot
				repath_t = (1.2 + randf() * 1.4) if arrived else (3.0 + randf() * 2.0)
				path = nav.find_path(global_position, goal)
				path_i = 0
				if path.is_empty():
					repath_t = 0.6 + randf() * 0.5
			paths += 1
		_follow_path(delta, SPRINT if hp > 40.0 and not is_instance_valid(target) else SPEED)


func _follow_path(delta: float, spd: float) -> bool:
	if path_i >= path.size():
		velocity.x = lerp(velocity.x, 0.0, delta * 6.0)
		velocity.z = lerp(velocity.z, 0.0, delta * 6.0)
		return true
	var pt: Vector3 = path[path_i]
	var flat := Vector3(pt.x - global_position.x, 0.0, pt.z - global_position.z)
	if flat.length() < 1.0:
		path_i += 1
		return false
	flat = flat.normalized()
	velocity.x = lerp(velocity.x, flat.x * spd, delta * 7.0)
	velocity.z = lerp(velocity.z, flat.z * spd, delta * 7.0)
	_face(global_position + flat, delta)
	return false


func _separation() -> Vector3:
	var push := Vector3.ZERO
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if s == self or not is_instance_valid(s) or s.dead:
			continue
		var d: Vector3 = global_position - s.global_position
		d.y = 0.0
		var l := d.length()
		if l < 2.2 and l > 0.01:
			push += d / l * (2.2 - l) * 2.2
	var p = get_tree().get_first_node_in_group("player")
	if p != null and not p.dead:
		var d2: Vector3 = global_position - p.global_position
		d2.y = 0.0
		var l2 := d2.length()
		if l2 < 1.6 and l2 > 0.01:
			push += d2 / l2 * (1.6 - l2) * 2.6
	return push.limit_length(3.0)


func _seek_cover() -> bool:
	if not is_instance_valid(target):
		return false
	var best := Vector3.ZERO
	var best_s := -1e9
	var fl: int = nav.floor_at(global_position.y)
	for i in range(10):
		var a := randf() * TAU
		var r := 5.0 + randf() * 8.0
		var p := global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)
		var c := nav.nearest_free(nav.cell_of(p), fl)
		if c.x < 0 or not nav.is_free(c, fl):
			continue
		var w := nav.center(c, fl)
		if not _covered_from(w, target):
			continue
		var d := w.distance_to(global_position)
		if d < 2.0:
			continue
		var score := -d * 0.35
		score += clampf(w.distance_to(target.global_position) / 30.0, 0.0, 1.0) * 3.0
		if score > best_s:
			best_s = score
			best = w
	if best_s < -1e8:
		return false
	goal = best
	has_goal = true
	state = ST_COVER
	hold_t = 1.4 + randf() * 1.4
	path = nav.find_path(global_position, best)
	paths += 1
	path_i = 0
	repath_t = 1.0
	return true


func _covered_from(p: Vector3, t: Node3D) -> bool:
	var from := p + Vector3(0, 1.1, 0)
	var to := t.global_position + Vector3(0, 1.2, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	rays += 1
	return not hit.is_empty() and hit.get("collider") != t


func _face(p: Vector3, delta: float, rate := 7.0) -> void:
	var d := p - global_position
	d.y = 0.0
	if d.length() < 0.05:
		return
	var want := atan2(-d.x, -d.z)
	rotation.y = lerp_angle(rotation.y, want, delta * rate)


func _can_see(t: Node3D) -> bool:
	var from := global_position + Vector3(0, 1.5, 0)
	var to := t.global_position + Vector3(0, 1.3, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	rays += 1
	return not hit.is_empty() and hit.get("collider") == t


func _pick_target() -> void:
	# 只锁定看得见的目标：前面有墙/掩体就完全看不到，不会穿墙锁人
	var best: Node3D = null
	var best_d := 1e9
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s == self or s.dead or s.team == team:
			continue
		var d: float = global_position.distance_to(s.global_position)
		if d > 57.0:
			continue
		if not _can_see(s):
			continue
		if d < best_d:
			best_d = d
			best = s
	var p = get_tree().get_first_node_in_group("player")
	if p != null and p.team != team and not p.dead and p.in_vehicle == null:
		var d2: float = global_position.distance_to(p.global_position)
		if d2 < 57.0 and _can_see(p) and d2 < best_d:
			best_d = d2
			best = p
	if best != target:
		target = best
		path.clear()
		repath_t = 0.0
		was_sees = false


func _try_shoot(d: float) -> void:
	if crouching:
		return
	if fire_cd > 0.0 or burst_pause > 0.0:
		return
	if not is_instance_valid(target):
		return
	if not _can_see(target):
		sees = false
		return
	if burst >= 3 + int(randf() * 3.0):
		burst = 0
		burst_pause = 0.45 + randf() * 0.7
		fire_cd = 0.12
		return
	fire_cd = 0.1 + randf() * 0.05
	burst += 1
	muzzle_t = 0.055
	if flash:
		flash.visible = true
		flash.rotation.z = randf() * TAU
		flash.scale = Vector3.ONE * randf_range(0.85, 1.25)
	if s_shot:
		s_shot.pitch_scale = randf_range(0.92, 1.06)
		s_shot.play()

	var origin := global_position + Vector3(0, 1.36, 0)
	var muzzle_pos := global_position + Vector3(0.18, 1.36, -0.62).rotated(Vector3.UP, rotation.y)
	var to := target.global_position + Vector3(0, 1.2, 0)
	var dir := (to - origin).normalized()
	var move_pen := clampf(Vector2(velocity.x, velocity.z).length() / 5.0, 0.0, 1.0) * 0.014
	var spread: float = (0.008 + clampf(d / FIRE_RANGE, 0.0, 1.0) * 0.020 + move_pen) / vet
	if burst == 1:
		spread *= 1.6
	dir = (dir + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()

	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * (FIRE_RANGE + 12.0))
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var end: Vector3 = (hit.get("position") as Vector3) if not hit.is_empty() else origin + dir * (FIRE_RANGE + 12.0)
	var root := get_tree().current_scene
	if root != null and root.has_method("spawn_tracer"):
		root.spawn_tracer(muzzle_pos, end)
	if hit.is_empty():
		return
	var col = hit.get("collider")
	if col != null and col.has_method("take_damage"):
		shots += 1
		col.take_damage(DAMAGE * vet, self, dir)


func take_damage(dmg: float, from, dir := Vector3.ZERO) -> void:
	if dead:
		return
	if from != null and from.team == team:
		return
	hp -= dmg
	last_hitter = from
	hits += 1
	var visible_from: bool = from is Node3D and _can_see(from as Node3D)
	think_t = 0.0
	state = ST_ENGAGE
	cover_t = minf(cover_t, 0.4)
	if visible_from:
		react_t = minf(react_t, 0.10)
		_face((from as Node3D).global_position, 1.0)
	else:
		react_t = maxf(react_t, 0.55 / vet)
		if from is Node3D:
			var jitter := Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
			threat = (from as Node3D).global_position + jitter
			threat_t = 2.2
	if hp <= 0.0:
		_die(from)


func _die(from) -> void:
	dead = true
	remove_from_group("soldiers")
	if from != null and from.has_method("add_kill"):
		from.add_kill()
	var root := get_tree().current_scene
	if root != null and root.has_method("on_soldier_died"):
		root.on_soldier_died(self)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(1.0, 0.12, 1.0), 0.3)
	tw.parallel().tween_property(self, "rotation_degrees:z", 82.0, 0.35)
	tw.tween_interval(2.5)
	tw.tween_callback(queue_free)


func add_kill() -> void:
	pass
