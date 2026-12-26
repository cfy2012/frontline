class_name Vehicle
extends VehicleBody3D

const MAX_HP := 600.0
const ENGINE := 2600.0
const REVERSE := 1500.0
const STEER_MAX := 0.42

var hp := MAX_HP
var dead := false
var driver = null
var world
var fire_cd := 0.0
var ammo := 600
var turret: Node3D
var muzzle: OmniLight3D
var muzzle_t := 0.0
var parts: Array = []
var throttle_override := 0.0
var right_t := 0.0
var team := -1
# AI 驾驶（司机位为空时生效；玩家上车后自动让给玩家）
var ai_on := false
var ai_team := 0
var ai_obj := Vector3.ZERO
var ai_has_obj := false
var ai_think_t := 0.0
var ai_target = null
var ai_fire_t := 0.0
var ai_rev_t := 0.0
var ai_stuck_t := 0.0
var ai_side := 1.0
var ai_path: Array = []
var ai_pi := 0
var ai_repath_t := 0.0
var ai_last_obj := Vector3(99999, 0, 0)
var ai_hop_t := 0.0
var home_pos := Vector3.ZERO
var stuck_t := 0.0
var last_chk_pos := Vector3.ZERO
var recover_n := 0


func _ready() -> void:
	mass = 1500.0
	collision_layer = 1
	collision_mask = 1
	add_to_group("vehicles")
	# 低重心：翻车概率大减
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.18, 0.0)
	# 防侧倾：加大悬挂阻尼与刚度
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.1, 1.3, 4.3)
	cs.shape = bs
	cs.position = Vector3(0.0, 0.95, 0.0)
	add_child(cs)
	# 四个轮子：前两轮转向，四轮驱动，悬挂偏硬（军用越野车手感）
	for w in [
		[-1.02, 0.46, 1.42, true], [1.02, 0.46, 1.42, true],
		[-1.02, 0.46, -1.42, false], [1.02, 0.46, -1.42, false],
	]:
		var wh := VehicleWheel3D.new()
		wh.position = Vector3(w[0], w[1], w[2])
		wh.wheel_radius = 0.44
		wh.wheel_rest_length = 0.22
		wh.suspension_travel = 0.26
		wh.suspension_stiffness = 42.0
		wh.suspension_max_force = 12000.0
		wh.damping_compression = 1.3
		wh.damping_relaxation = 2.1
		wh.wheel_friction_slip = 4.0
		wh.wheel_roll_influence = 0.12
		wh.use_as_steering = w[3]
		wh.use_as_traction = true
		add_child(wh)
	_build_visual()


func _build_visual() -> void:
	# 优先用 Blender 精修过的吉普模型（VEH_jeep.glb，车头朝 -Z，原点在车底中心）
	var jpath := "res://assets/models/VEH_jeep.glb"
	if ResourceLoader.exists(jpath):
		var jsc := load(jpath) as PackedScene
		if jsc != null:
			var model: Node3D = jsc.instantiate() as Node3D
			if model != null:
				model.scale = Vector3(0.88, 0.88, 0.88)
				model.position = Vector3(0.0, 0.05, 0.0)
				add_child(model)
				_turret()
				return
	var camo := Mats.pbr("Ground037", 4.0, Color(0.30, 0.34, 0.24), 1.8)
	var dark := Mats.flat(Color(0.09, 0.10, 0.09), 0.7)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.06, 0.10, 0.12)
	glass.metallic = 0.6
	glass.roughness = 0.08
	_box(self, Vector3(2.05, 0.75, 4.2), Vector3(0, 0.82, 0), camo)
	_box(self, Vector3(1.86, 0.62, 1.85), Vector3(0, 1.45, 0.25), camo)
	_box(self, Vector3(1.88, 0.42, 1.1), Vector3(0, 1.50, -0.78), glass)
	_box(self, Vector3(1.60, 0.40, 0.06), Vector3(0, 1.48, 1.20), dark)
	_box(self, Vector3(1.90, 0.22, 0.34), Vector3(0, 0.72, -2.15), dark)
	_box(self, Vector3(1.90, 0.22, 0.34), Vector3(0, 0.72, 2.15), dark)
	_box(self, Vector3(1.3, 0.28, 1.3), Vector3(0, 1.90, 0.35), dark)
	# 轮毂外观（与物理轮同位）
	var tyre := Mats.flat(Color(0.06, 0.06, 0.06), 0.9)
	for w in [Vector3(-1.02, 0.46, 1.42), Vector3(1.02, 0.46, 1.42), Vector3(-1.02, 0.46, -1.42), Vector3(1.02, 0.46, -1.42)]:
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.44
		cm.bottom_radius = 0.44
		cm.height = 0.30
		cm.radial_segments = 14
		c.mesh = cm
		c.material_override = tyre
		c.rotation_degrees.z = 90.0
		c.position = w
		add_child(c)
	_turret()


func _turret() -> void:
	turret = Node3D.new()
	turret.position = Vector3(0, 2.02, 0.35)
	add_child(turret)
	var metal := Mats.metal(5.0, Color(0.14, 0.15, 0.15))
	_box(turret, Vector3(0.30, 0.22, 0.75), Vector3(0, 0.12, -0.25), metal)
	var barrel := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.045
	bc.bottom_radius = 0.045
	bc.height = 0.95
	bc.radial_segments = 10
	barrel.mesh = bc
	barrel.material_override = metal
	barrel.rotation_degrees.x = 90.0
	barrel.position = Vector3(0, 0.14, -1.05)
	turret.add_child(barrel)
	_box(turret, Vector3(0.46, 0.30, 0.50), Vector3(0, 0.30, -0.05), Mats.flat(Color(0.12, 0.13, 0.12), 0.8))
	muzzle = OmniLight3D.new()
	muzzle.light_color = Color(1.0, 0.78, 0.42)
	muzzle.light_energy = 0.0
	muzzle.omni_range = 12.0
	muzzle.position = Vector3(0, 0.14, -1.5)
	turret.add_child(muzzle)


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	if fire_cd > 0.0:
		fire_cd -= delta
	if muzzle_t > 0.0:
		muzzle_t -= delta
		if muzzle != null:
			muzzle.light_energy = lerp(muzzle.light_energy, 0.0, delta * 16.0)
	if dead:
		engine_force = 0.0
		brake = 20.0
		return
	_track_stuck(delta)
	_crush_check()
	if driver == null:
		if ai_on:
			_ai_drive(delta)
			return
		engine_force = 0.0
		brake = 6.0
		steering = move_toward(steering, 0.0, delta * 2.0)
		return
	var th := 0.0
	if Input.is_physical_key_pressed(KEY_W):
		th += 1.0
	if Input.is_physical_key_pressed(KEY_S):
		th -= 1.0
	if throttle_override != 0.0:
		th = throttle_override
	var st := 0.0
	if Input.is_physical_key_pressed(KEY_A):
		st -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		st += 1.0
	if driver is Player and GS.touch != null and is_instance_valid(GS.touch):
		th = clampf(th + GS.touch.move.y, -1.0, 1.0)
		st = clampf(st + GS.touch.move.x, -1.0, 1.0)
	var fwd := linear_velocity.dot(-global_transform.basis.z)
	var steer_lim: float = STEER_MAX * clampf(1.0 - absf(fwd) / 20.0, 0.14, 1.0)
	steering = move_toward(steering, st * steer_lim, delta * 1.9)
	# 车身倾斜时施加回正力矩；彻底翻过来就自动扶正
	var up := global_transform.basis.y
	if up.y < 0.96 and up.y > 0.15:
		var axis := up.cross(Vector3.UP)
		if axis.length() > 0.001:
			apply_torque(axis.normalized() * mass * 40.0 * (1.0 - up.y))
		right_t = 0.0
	elif up.y <= 0.15:
		right_t += delta
		if right_t > 0.7:
			right_t = 0.0
			_flip_upright()
	else:
		right_t = 0.0
	if Input.is_physical_key_pressed(KEY_SPACE):
		engine_force = 0.0
		brake = 45.0
		return
	if absf(th) > 0.01:
		# 上坡/重载时强制力衰减：速度越高推力越小（拟真功率限制）
		var limit: float = 30.0 if th > 0.0 else -10.0
		var ratio: float = clampf(1.0 - absf(fwd) / absf(limit), 0.0, 1.0)
		engine_force = -th * (ENGINE if th > 0.0 else REVERSE) * (0.35 + 0.65 * ratio)
		brake = 0.0
	else:
		engine_force = 0.0
		brake = 2.4
	if driver != null and driver.is_inside_tree():
		var ydiff: float = wrapf(driver.yaw - rotation.y, -PI, PI)
		if turret != null:
			turret.rotation.y = lerp(turret.rotation.y, ydiff, delta * 10.0)


# 碾压判定：车身范围/车头前有活人且车速够快就撞死（士兵与车体不做物理碰撞，避免被弹飞）
func _crush_check() -> void:
	var spd: float = linear_velocity.length()
	if spd < 2.2:
		return
	var inv: Transform3D = global_transform.affine_inverse()
	var killer = driver if driver != null else self
	var dirv: Vector3 = linear_velocity.normalized() if spd > 0.01 else Vector3.FORWARD
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s.dead:
			continue
		if team >= 0 and s.team == team:
			continue
		var lp: Vector3 = inv * s.global_position
		if absf(lp.x) < 1.6 and absf(lp.z) < 3.15 and lp.y > -1.5 and lp.y < 2.8:
			if world != null:
				world.feed_msg("载具碾压" if driver != null else "我方载具碾压敌方")
			var was_dead: bool = s.dead
			s.take_damage(260.0 + spd * 14.0, killer, dirv)
			if not was_dead and s.dead and driver != null and world != null:
				world.add_score(50)
	var p = get_tree().get_first_node_in_group("player")
	if p != null and not p.dead and p != driver and p.in_vehicle != self and p.team != team:
		var lp2: Vector3 = inv * p.global_position
		if absf(lp2.x) < 1.6 and absf(lp2.z) < 3.15 and lp2.y > -1.5 and lp2.y < 2.8:
			p.take_damage(45.0, killer, dirv)


func _ai_ray(space: PhysicsDirectSpaceState3D, dir: Vector3, length: float) -> float:
	var from: Vector3 = global_position + Vector3.UP * 1.15
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * length)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return length
	var col = hit.get("collider")
	if col != null and col.is_in_group("soldiers"):
		return length
	return from.distance_to(hit.get("position"))


func _ai_los(t) -> bool:
	var tp: Vector3 = t.global_position + Vector3(0, 1.2, 0)
	var from: Vector3 = turret.global_position + Vector3(0, 0.3, 0)
	var q := PhysicsRayQueryParameters3D.create(from, tp)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	return hit.get("collider") == t


func _ai_find_target():
	var best = null
	var best_d := 92.0
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s.dead or s.team == ai_team:
			continue
		var d: float = global_position.distance_to(s.global_position)
		if d >= best_d:
			continue
		if not _ai_los(s):
			continue
		best_d = d
		best = s
	var p = get_tree().get_first_node_in_group("player")
	if p != null and p.team != ai_team and not p.dead and p.in_vehicle == null:
		var d2: float = global_position.distance_to(p.global_position)
		if d2 < best_d and _ai_los(p):
			best = p
	return best


func _ai_drive(delta: float) -> void:
	ai_think_t -= delta
	if ai_think_t <= 0.0:
		ai_think_t = 0.3
		ai_target = _ai_find_target()

	var up := global_transform.basis.y
	if up.y < 0.90 and up.y > 0.15:
		var axis := up.cross(Vector3.UP)
		if axis.length() > 0.001:
			apply_torque(axis.normalized() * mass * 40.0 * (1.0 - up.y))
		right_t = 0.0
	elif up.y <= 0.15:
		right_t += delta
		if right_t > 0.7:
			right_t = 0.0
			_flip_upright()
	else:
		right_t = 0.0

	# 炮塔索敌
	if is_instance_valid(ai_target) and not ai_target.dead:
		var tp: Vector3 = ai_target.global_position + Vector3(0, 1.2, 0)
		var mp: Vector3 = turret.global_position + Vector3(0, 0.14, 0)
		var dir: Vector3 = (tp - mp).normalized()
		var want_y: float = atan2(-dir.x, -dir.z)
		turret.rotation.y = lerp_angle(turret.rotation.y, want_y - rotation.y, delta * 3.2)
		var world_y: float = rotation.y + turret.rotation.y
		var err_y: float = absf(wrapf(want_y - world_y, -PI, PI))
		ai_fire_t -= delta
		var flat: Vector3 = tp - mp
		flat.y = 0.0
		if ai_fire_t <= 0.0 and flat.length() < 88.0 and err_y < 0.22:
			ai_fire_t = 0.4
			try_fire(mp + dir * 1.5, dir, get_rid(), world)
	else:
		ai_fire_t = maxf(ai_fire_t - delta, 0.0)

	if not ai_has_obj:
		engine_force = 0.0
		brake = 8.0
		return

	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		fwd = Vector3(0, 0, -1)
	fwd = fwd.normalized()
	var fwd_spd: float = linear_velocity.dot(fwd)

	var to: Vector3 = ai_obj - global_position
	to.y = 0.0
	var dist: float = to.length()
	# 远距离按导航路径走，避免撞进花坛围栏出不来
	if world != null and world.nav != null:
		ai_repath_t -= delta
		if ai_repath_t <= 0.0 or not ai_last_obj.is_equal_approx(ai_obj):
			ai_repath_t = 3.0
			ai_last_obj = ai_obj
			ai_path = world.nav.find_path(global_position, Vector3(ai_obj.x, 0.0, ai_obj.z))
			ai_pi = 0
		while ai_pi < ai_path.size():
			var wp: Vector3 = ai_path[ai_pi]
			var wd: float = Vector2(wp.x - global_position.x, wp.z - global_position.z).length()
			# 取稍前一个路点做转向目标，太贴近就跳过
			if wd < 5.5 and ai_pi < ai_path.size() - 1:
				ai_pi += 1
				continue
			to = Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
			break
		if ai_pi >= ai_path.size():
			to = ai_obj - global_position
			to.y = 0.0
	var desired: Vector3 = to.normalized() if to.length() > 0.01 else Vector3(0, 0, -1)
	var space := get_world_3d().direct_space_state
	var slow := false
	if dist > 8.0:
		var ahead: float = _ai_ray(space, desired, 9.0)
		if ahead < 8.0:
			slow = true
			var ld: Vector3 = desired.rotated(Vector3.UP, 0.62)
			var rd: Vector3 = desired.rotated(Vector3.UP, -0.62)
			var lf: float = _ai_ray(space, ld, 13.0)
			var rf: float = _ai_ray(space, rd, 13.0)
			if lf > rf:
				desired = ld
			else:
				desired = rd
		elif ahead < 12.0:
			slow = true
	var yaw_t: float = atan2(-desired.x, -desired.z)
	var err: float = wrapf(yaw_t - rotation.y, -PI, PI)
	var steer_lim: float = STEER_MAX * clampf(1.0 - absf(fwd_spd) / 20.0, 0.14, 1.0)
	var th := 0.0
	if ai_rev_t > 0.0:
		ai_rev_t -= delta
		th = -1.0
		steering = move_toward(steering, ai_side * steer_lim * 0.9, delta * 3.0)
	elif dist < 8.0 and not slow:
		# 到据点附近：慢速原地小范围巡弋
		steering = move_toward(steering, clampf(-err * 2.0, -1.0, 1.0) * steer_lim, delta * 2.2)
		th = 0.4 if absf(err) > 0.45 else 0.0
	else:
		steering = move_toward(steering, clampf(-err * 2.4, -1.0, 1.0) * steer_lim, delta * 2.6)
		th = 1.0 if absf(err) < 0.7 else (0.5 if absf(err) < 1.4 else 0.25)
		if slow:
			th = minf(th, 0.45)
		if th > 0.05 and fwd_spd < 0.7:
			ai_stuck_t += delta
			if ai_stuck_t > 1.8:
				ai_stuck_t = 0.0
				ai_rev_t = 1.1
				ai_side = -ai_side
				ai_repath_t = 0.0
				ai_path.clear()
				ai_pi = 0
		else:
			ai_stuck_t = 0.0
	if absf(th) > 0.01:
		var limit: float = 30.0 if th > 0.0 else -10.0
		var ratio: float = clampf(1.0 - absf(fwd_spd) / absf(limit), 0.0, 1.0)
		engine_force = -th * (ENGINE if th > 0.0 else REVERSE) * (0.35 + 0.65 * ratio)
		brake = 0.0
	else:
		engine_force = 0.0
		brake = 8.0


# 卡死检测：AI 想走却走不动 / 玩家踩油门不动 / 掉出地图 → 召回出发点，多次卡死直接销毁等待重生
func _track_stuck(delta: float) -> void:
	if world == null:
		return
	if global_position.y < -2.5:
		_recover_or_scrap()
		return
	var busy := false
	if driver == null:
		if ai_on and ai_has_obj and ai_obj.distance_to(global_position) > 12.0:
			busy = true
	elif driver is Player:
		var pushing := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_S)
		if GS.touch != null and is_instance_valid(GS.touch):
			pushing = pushing or absf(GS.touch.move.y) > 0.4
		if pushing:
			busy = true
	if not busy:
		stuck_t = 0.0
		last_chk_pos = global_position
		return
	var moved: float = Vector2(global_position.x - last_chk_pos.x, global_position.z - last_chk_pos.z).length()
	last_chk_pos = global_position
	if moved < 0.05 * delta * 6.0:
		stuck_t += delta
	else:
		stuck_t = maxf(0.0, stuck_t - delta * 2.0)
	if stuck_t > 8.0:
		stuck_t = 0.0
		_recover_or_scrap()


func _recover_or_scrap() -> void:
	recover_n += 1
	if recover_n >= 4:
		_scrap()
		return
	if driver != null:
		var d = driver
		if is_instance_valid(d) and d.has_method("exit_vehicle"):
			d.exit_vehicle(true)
	global_transform = Transform3D(Basis(Vector3.UP, 0.0), home_pos + Vector3(0.0, 0.8, 0.0))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = 4.0
	stuck_t = 0.0
	last_chk_pos = global_position
	ai_path.clear()
	ai_pi = 0
	ai_repath_t = 0.0
	ai_stuck_t = 0.0
	ai_rev_t = 0.0
	if world != null:
		world.feed_msg("载具卡死，已召回出发点")


func _scrap() -> void:
	dead = true
	engine_force = 0.0
	if driver != null:
		var d = driver
		if is_instance_valid(d) and d.has_method("exit_vehicle"):
			d.exit_vehicle(true)
	if world != null:
		world.feed_msg("载具损毁，等待重新部署")
	queue_free()


func _flip_upright() -> void:
	var yw := rotation.y
	global_transform = Transform3D(Basis(Vector3.UP, yw), global_position + Vector3(0, 1.1, 0))
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	if world != null:
		world.feed.append("载具已自动扶正")


func try_fire(origin: Vector3, dir: Vector3, exclude_rid: RID, world_ref) -> void:
	if dead or fire_cd > 0.0:
		return
	fire_cd = 0.07
	muzzle_t = 0.05
	if muzzle != null:
		muzzle.light_energy = 4.0
	if world_ref != null:
		world_ref.spawn_tracer(origin + dir * 1.2, origin + dir * 120.0)
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * 320.0)
	q.exclude = [exclude_rid, get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var col = hit.get("collider")
	if col != null and col != self and col.has_method("take_damage"):
		var friendly: bool = team >= 0 and col.has_method("add_kill") and col.get("team") == team
		if not friendly:
			col.take_damage(75.0, self)
	# 机炮弹片溅射
	var hp: Vector3 = hit.get("position")
	if world_ref != null and world_ref.has_method("damage_buildings_at"):
		world_ref.damage_buildings_at(hp, 1.5, 70.0, self, 0.4)
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if is_instance_valid(s) and not s.dead and s != col:
			if team >= 0 and s.team == team:
				continue
			var d: float = s.global_position.distance_to(hp)
			if d < 2.6:
				s.take_damage(55.0 * (1.0 - d / 2.6), self)


func take_damage(dmg: float, from = null, _dir := Vector3.ZERO) -> void:
	if dead:
		return
	hp -= dmg
	if hp <= 0.0:
		_explode()


func _explode() -> void:
	dead = true
	engine_force = 0.0
	if driver != null:
		var d = driver
		d.exit_vehicle(true)
		d.take_damage(55.0, null)
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = false
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.2)
	fire.light_energy = 8.0
	fire.omni_range = 16.0
	fire.position = Vector3(0, 1.6, 0)
	add_child(fire)
	if world != null:
		world.feed.append("载具被摧毁")
	var tw := create_tween()
	tw.tween_property(fire, "light_energy", 0.0, 2.2)
	tw.tween_callback(queue_free)