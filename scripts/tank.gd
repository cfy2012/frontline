class_name TankUnit
extends StaticBody3D

const MAX_HP := 600.0
const SPEED := 4.4
const SHELL_CD := 2.7
const SHELL_CD_ENEMY := 3.3
const SHELL_CD_PLAYER := 2.8
const SHELL_RANGE := 88.0
const SHELL_R := 6.2
const MG_CD := 0.085

var hp := MAX_HP
var dead := false
var team := 0
var world
var driver = null
var objective := Vector3.ZERO
var has_obj := false
var path: Array = []
var pi := 0
var repath_t := 0.0
var last_obj := Vector3(99999, 0, 0)
var target = null
var think_t := 0.0
var fire_t := 1.2
var hull: Node3D
var turret: Node3D
var muzzle: Node3D
var muzzle_light: OmniLight3D
var flash_t := 0.0
var shell_cd := SHELL_CD
var last_hitter = null
# 玩家驾驶
var drive_spd := 0.0
var shell_t := 0.0
var mg_t := 0.0
const MODEL_PATH := "res://assets/models/tank.glb"
var _smoke_t := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("tanks")
	shell_cd = SHELL_CD_ENEMY if team == 1 else SHELL_CD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.2, 2.2, 6.6)
	cs.shape = bs
	cs.position = Vector3(0, 1.08, 0)
	add_child(cs)
	_build_visual()


func is_tank() -> bool:
	return true


func on_enter_driver(_d) -> void:
	drive_spd = 0.0
	shell_t = 0.6
	mg_t = 0.0
	target = null


func on_exit_driver() -> void:
	drive_spd = 0.0
	repath_t = 0.0
	target = null


func _build_visual() -> void:
	var scene: PackedScene = load(MODEL_PATH) as PackedScene
	if scene == null:
		return
	var model: Node3D = scene.instantiate() as Node3D
	# 模型原始车头与炮管朝 +Z，转 180° 对齐游戏前进方向（-Z），并横向居中
	model.rotation.y = PI
	model.position = Vector3(-0.15, 0.0, 0.0)
	hull = Node3D.new()
	add_child(hull)
	hull.add_child(model)
	_tint_model(model)
	# 炮塔枢轴：把 turret / turret2 从模型里摘出来，挂到独立枢轴上绕竖轴旋转
	var pivot_local := Vector3(0.0, 1.62, 0.03)
	var pivot_pos: Vector3 = model.transform * pivot_local
	turret = Node3D.new()
	hull.add_child(turret)
	turret.position = pivot_pos
	var src_parent: Node = model.find_child("light-tank", true, false)
	if src_parent != null:
		for nm in ["turret", "turret2"]:
			var mi := src_parent.find_child(nm, false, false) as Node3D
			if mi == null:
				continue
			var gt: Transform3D = model.transform * mi.transform
			src_parent.remove_child(mi)
			turret.add_child(mi)
			mi.transform = turret.transform.affine_inverse() * gt
	muzzle = Node3D.new()
	# 炮口相对炮塔枢轴的偏移（模型炮管尖端换算后）
	muzzle.position = Vector3(0.0, 0.20, -3.86)
	turret.add_child(muzzle)
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.72, 0.35)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 14.0
	muzzle.add_child(muzzle_light)
	_dress_tank(model)


# 外观精修：侧裙板、附加装甲、备用履带、储物架、天线、车灯、炮口制退器与迷彩块
func _dress_tank(root: Node3D) -> void:
	var paint := Color(0.27, 0.34, 0.26) if team == 0 else Color(0.42, 0.33, 0.24)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = paint.darkened(0.28)
	dark.roughness = 0.82
	dark.metallic = 0.2
	var patch := StandardMaterial3D.new()
	patch.albedo_color = paint.lightened(0.12) if team == 0 else Color(0.30, 0.26, 0.20)
	patch.roughness = 0.88
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.16, 0.17, 0.17)
	steel.roughness = 0.55
	steel.metallic = 0.55
	var add := func(size: Vector3, pos: Vector3, mat: Material, zrot := 0.0) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		mi.position = pos
		mi.rotation.z = zrot
		hull.add_child(mi)
		return mi
	# 两侧侧裙板（分三块，留出间隙）
	for sx in [-1.0, 1.0]:
		for seg in [-1.55, 0.0, 1.55]:
			add.call(Vector3(0.10, 0.56, 1.38), Vector3(sx * 1.70, 0.62, seg + 0.05), dark)
		# 侧裙板上的迷彩块
		add.call(Vector3(0.12, 0.30, 0.9), Vector3(sx * 1.72, 0.66, -0.9), patch)
		add.call(Vector3(0.12, 0.24, 0.7), Vector3(sx * 1.72, 0.60, 1.2), patch)
	# 车体首上附加装甲块
	add.call(Vector3(2.55, 0.10, 1.05), Vector3(0.0, 1.06, -2.28), dark, 0.0).rotation.x = deg_to_rad(-18.0)
	add.call(Vector3(1.15, 0.10, 0.72), Vector3(-0.62, 1.10, -2.34), patch, 0.0).rotation.x = deg_to_rad(-18.0)
	add.call(Vector3(0.85, 0.10, 0.72), Vector3(0.55, 1.09, -2.36), dark, 0.0).rotation.x = deg_to_rad(-18.0)
	# 车首备用履带块
	for k in range(4):
		add.call(Vector3(0.42, 0.10, 0.16), Vector3(-0.55 - k * 0.5, 1.14, -2.02), steel)
	# 车尾储物篮与油桶
	add.call(Vector3(2.35, 0.12, 0.62), Vector3(0.0, 1.26, 2.72), dark)
	add.call(Vector3(0.52, 0.72, 0.52), Vector3(-0.72, 1.62, 2.62), steel)
	add.call(Vector3(0.52, 0.72, 0.52), Vector3(-0.1, 1.62, 2.62), steel)
	add.call(Vector3(1.3, 0.34, 0.46), Vector3(0.52, 1.48, 2.62), patch)
	# 车灯
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(0.95, 0.92, 0.78)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.90, 0.62)
	lamp_mat.emission_energy_multiplier = 1.6
	for sx in [-1.05, 1.05]:
		var lm := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		lm.mesh = sm
		lm.material_override = lamp_mat
		lm.position = Vector3(sx, 1.36, -2.78)
		hull.add_child(lm)
	# 炮塔附件：天线、炮口制退器、炮塔顶部伪装网卷
	for sx in [-0.62, 0.66]:
		var ant := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.012
		cm.bottom_radius = 0.028
		cm.height = 2.6
		ant.mesh = cm
		ant.material_override = steel
		ant.position = Vector3(sx, 1.15, 1.05)
		ant.rotation.z = sx * 0.06
		turret.add_child(ant)
	var brake := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.14
	bc.bottom_radius = 0.17
	bc.height = 0.62
	bc.radial_segments = 10
	brake.mesh = bc
	brake.material_override = dark
	brake.rotation.x = PI * 0.5
	brake.position = Vector3(0.0, 0.20, -3.70)
	turret.add_child(brake)
	var roll := MeshInstance3D.new()
	var rc := CylinderMesh.new()
	rc.top_radius = 0.20
	rc.bottom_radius = 0.20
	rc.height = 1.6
	rc.radial_segments = 10
	roll.mesh = rc
	roll.material_override = patch
	roll.rotation.z = PI * 0.5
	roll.position = Vector3(0.0, 0.52, 0.95)
	turret.add_child(roll)


# 阵营涂装：只改车体漆面材质，钢件 / 履带保持原色
func _tint_model(root: Node) -> void:
	var paint := Color(0.27, 0.34, 0.26) if team == 0 else Color(0.42, 0.33, 0.24)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for si in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(si)
			if mat is BaseMaterial3D:
				var mn := String(mat.resource_name).to_lower()
				if mn.find("sand") >= 0 or mn == "paint" or mn == "grass":
					var dm := mat.duplicate() as BaseMaterial3D
					dm.albedo_color = Color(paint.r, paint.g, paint.b, dm.albedo_color.a)
					dm.roughness = 0.78
					dm.metallic = 0.12
					mi.set_surface_override_material(si, dm)


func _spawn_smoke() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var p := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 8
	sm.rings = 4
	p.mesh = sm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.08, 0.08, 0.08, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = m
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.scale = Vector3.ONE * randf_range(0.7, 1.2)
	parent.add_child(p)
	p.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 1.9, randf_range(0.6, 1.5))
	var tw := p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "position", p.position + Vector3(randf_range(-0.8, 0.8), 3.4, randf_range(0.8, 2.0)), 1.1)
	tw.tween_property(p, "scale", Vector3.ONE * 2.6, 1.1)
	tw.set_parallel(false)
	tw.tween_interval(0.1)
	tw.tween_callback(p.queue_free)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if flash_t > 0.0:
		flash_t -= delta
		if muzzle_light != null:
			muzzle_light.light_energy = maxf(flash_t * 40.0, 0.0)
	# 战损冒烟：血量低于一半开始拖烟，越低越浓
	if hp < MAX_HP * 0.5:
		_smoke_t -= delta
		if _smoke_t <= 0.0:
			_smoke_t = 0.2 if hp < MAX_HP * 0.25 else 0.42
			_spawn_smoke()
	if driver != null and is_instance_valid(driver):
		_pilot(delta)
		return
	_move(delta)
	_combat(delta)


# ---------------- 玩家驾驶 ----------------
func _pilot(delta: float) -> void:
	var drv = driver
	var touch_on: bool = GS.touch != null and is_instance_valid(GS.touch)
	var th := 0.0
	var st := 0.0
	if touch_on:
		th = GS.touch.move.y
		st = GS.touch.move.x
	else:
		if Input.is_physical_key_pressed(KEY_W):
			th += 1.0
		if Input.is_physical_key_pressed(KEY_S):
			th -= 1.0
		if Input.is_physical_key_pressed(KEY_A):
			st -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			st += 1.0
	var target_spd: float = th * 6.5 if th > 0.0 else th * 3.4
	drive_spd = move_toward(drive_spd, target_spd, delta * (4.5 if absf(th) > 0.05 else 6.5))
	if (not touch_on and Input.is_physical_key_pressed(KEY_SPACE)) or (touch_on and GS.touch.is_held("jump")):
		drive_spd = move_toward(drive_spd, 0.0, delta * 20.0)
	if absf(drive_spd) > 0.05:
		var turn_rate: float = 0.85 * clampf(1.0 - absf(drive_spd) / 14.0, 0.35, 1.0)
		rotation.y += st * turn_rate * delta * (1.0 if drive_spd > 0.0 else -1.0)
		var fwd := Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))
		var step: Vector3 = fwd * drive_spd * delta
		if _pilot_can_move(step):
			global_position += step
			_pilot_crush()
		else:
			drive_spd = 0.0
	global_position.y = 0.0
	if turret != null:
		var want: float = wrapf(drv.yaw - rotation.y, -PI, PI)
		turret.rotation.y = lerp_angle(turret.rotation.y, want, clampf(delta * 9.0, 0.0, 1.0))
	# 主炮
	shell_t -= delta
	var fire_held: bool = (touch_on and GS.touch.is_held("fire")) or (not touch_on and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if fire_held and shell_t <= 0.0:
		shell_t = SHELL_CD_PLAYER
		_pilot_main(drv)
	# 同轴机枪
	mg_t -= delta
	var mg_held: bool = (touch_on and GS.touch.is_held("ads")) or (not touch_on and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	if mg_held and mg_t <= 0.0:
		mg_t = MG_CD
		_pilot_mg(drv)


func _aim_dir(yaw_v: float, pitch_v: float) -> Vector3:
	return Vector3(-sin(yaw_v) * cos(pitch_v), sin(pitch_v), -cos(yaw_v) * cos(pitch_v)).normalized()


func _pilot_can_move(step: Vector3) -> bool:
	var want: Vector3 = Vector3(global_position.x + step.x, 0.0, global_position.z + step.z)
	var lim: float = 560.0
	if world != null and world.get("map_half") != null:
		lim = float(world.map_half) - 16.0
	if absf(want.x) > lim or absf(want.z) > lim:
		return false
	if world != null and world.has_method("is_water_point") and world.is_water_point(want):
		return false
	var dirv: Vector3 = step.normalized()
	var from: Vector3 = global_position + Vector3(0.0, 1.2, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + dirv * (step.length() + 3.0))
	q.exclude = [get_rid()]
	if driver is Player:
		q.exclude.append(driver.get_rid())
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return true
	var col = hit.get("collider")
	if col != null and col.is_in_group("soldiers"):
		return true
	return false


func _pilot_crush() -> void:
	var inv: Transform3D = global_transform.affine_inverse()
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s.dead or s.team == team:
			continue
		var lp: Vector3 = inv * s.global_position
		if absf(lp.x) < 1.8 and absf(lp.z) < 3.5 and lp.y > -1.5 and lp.y < 2.8:
			var was_dead: bool = s.dead
			s.take_damage(320.0, driver)
			if not was_dead and s.dead and world != null:
				world.add_score(50)
				world.feed_msg("坦克碾压  +50")


func _pilot_main(drv) -> void:
	var dir3: Vector3 = _aim_dir(drv.yaw, clampf(drv.pitch, -0.6, 0.6))
	var mp: Vector3 = muzzle.global_position
	flash_t = 0.14
	var q := PhysicsRayQueryParameters3D.create(mp, mp + dir3 * 260.0)
	q.exclude = [get_rid()]
	if drv is Node3D:
		q.exclude.append(drv.get_rid())
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var tp: Vector3
	if not hit.is_empty():
		tp = hit.get("position")
		var col = hit.get("collider")
		if col != null and col != self and col.has_method("take_damage"):
			var friendly: bool = col.get("team") == team
			if not friendly:
				col.take_damage(200.0, drv)
	else:
		tp = mp + dir3 * 130.0
	if world != null:
		world.spawn_tracer(mp, tp)
	_blast(tp)
	_splash(tp, dir3, drv)


func _pilot_mg(drv) -> void:
	var dir3: Vector3 = _aim_dir(drv.yaw, clampf(drv.pitch, -0.5, 0.5))
	var mp: Vector3 = muzzle.global_position + Vector3(0.0, -0.25, 0.0)
	var spread := 0.012
	var d: Vector3 = (dir3 + Vector3(randf_range(-spread, spread), randf_range(-spread, spread), randf_range(-spread, spread))).normalized()
	flash_t = maxf(flash_t, 0.035)
	var q := PhysicsRayQueryParameters3D.create(mp, mp + d * 240.0)
	q.exclude = [get_rid()]
	if drv is Node3D:
		q.exclude.append(drv.get_rid())
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var endp: Vector3 = mp + d * 180.0
	if not hit.is_empty():
		endp = hit.get("position")
		var col = hit.get("collider")
		if col != null and col != self and col.has_method("take_damage"):
			var friendly: bool = col.get("team") == team
			if not friendly:
				col.take_damage(18.0, drv, d)
	if world != null:
		world.spawn_tracer(mp, endp)


# ---------------- AI ----------------
func _move(delta: float) -> void:
	if not has_obj or world == null or world.nav == null:
		return
	var to: Vector3 = objective - global_position
	to.y = 0.0
	var dist: float = to.length()
	if dist < 24.0:
		return
	repath_t -= delta
	if repath_t <= 0.0 or not last_obj.is_equal_approx(objective):
		repath_t = 3.5
		last_obj = objective
		path = world.nav.find_path(global_position, Vector3(objective.x, 0.0, objective.z))
		pi = 0
	var aim := to
	while pi < path.size():
		var wp: Vector3 = path[pi]
		var wd: float = Vector2(wp.x - global_position.x, wp.z - global_position.z).length()
		if wd < 6.0 and pi < path.size() - 1:
			pi += 1
			continue
		aim = Vector3(wp.x - global_position.x, 0.0, wp.z - global_position.z)
		break
	if aim.length() < 0.5:
		return
	var want_y: float = atan2(-aim.x, -aim.z)
	rotation.y = lerp_angle(rotation.y, want_y, delta * 1.3)
	var fwd := Vector3(-sin(rotation.y), 0.0, -cos(rotation.y))
	var align: float = fwd.dot(aim.normalized())
	var spd: float = SPEED * clampf(align, 0.0, 1.0)
	global_position += fwd * spd * delta
	global_position.y = 0.0
	if spd > 1.0:
		for node in get_tree().get_nodes_in_group("soldiers"):
			var s = node
			if not is_instance_valid(s) or s.dead or s.team == team:
				continue
			if Vector2(s.global_position.x - global_position.x, s.global_position.z - global_position.z).length() < 3.2:
				s.take_damage(320.0, self)
				if world != null:
					world.feed_msg("坦克碾压" if team == 0 else "我方士兵被坦克碾压")


func _los(t) -> bool:
	var tp: Vector3 = t.global_position + Vector3(0.0, 1.0, 0.0)
	var from: Vector3 = turret.global_position + Vector3(0.0, 0.5, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, tp)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	return hit.get("collider") == t


func _pick_target():
	var best = null
	var best_d := SHELL_RANGE
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s.dead or s.team == team:
			continue
		var d: float = global_position.distance_to(s.global_position)
		if d >= best_d or absf(s.global_position.y - global_position.y) > 4.0:
			continue
		if not _los(s):
			continue
		best_d = d
		best = s
	for grp in ["vehicles", "tanks"]:
		for node in get_tree().get_nodes_in_group(grp):
			if node == self or not is_instance_valid(node) or bool(node.get("dead")):
				continue
			if int(node.get("team")) == team:
				continue
			if node.get("driver") != null:
				continue
			var d2: float = global_position.distance_to(node.global_position)
			if d2 < best_d and _los(node):
				best_d = d2
				best = node
	var p = get_tree().get_first_node_in_group("player")
	if p != null and p.team != team and not p.dead and p.in_vehicle == null:
		var d3: float = global_position.distance_to(p.global_position)
		if d3 < best_d and _los(p):
			best = p
	return best


func _combat(delta: float) -> void:
	think_t -= delta
	if think_t <= 0.0:
		think_t = 0.35
		target = _pick_target()
	if target == null or not is_instance_valid(target) or bool(target.get("dead")):
		target = null
		turret.rotation.y = lerp_angle(turret.rotation.y, 0.0, delta * 1.2)
		return
	var tp: Vector3 = target.global_position + Vector3(0.0, 1.0, 0.0)
	var want_y: float = atan2(-(tp.x - global_position.x), -(tp.z - global_position.z))
	turret.rotation.y = lerp_angle(turret.rotation.y, wrapf(want_y - rotation.y, -PI, PI), delta * 2.6)
	fire_t -= delta
	if fire_t <= 0.0:
		var world_yaw: float = rotation.y + turret.rotation.y
		if absf(wrapf(want_y - world_yaw, -PI, PI)) < 0.16:
			fire_t = shell_cd
			_fire(tp)


func _fire(tp: Vector3) -> void:
	var mp: Vector3 = muzzle.global_position
	var dir: Vector3 = (tp - mp).normalized()
	flash_t = 0.12
	if world != null:
		world.spawn_tracer(mp, tp)
	_blast(tp)
	_splash(tp, dir, self)


func _splash(tp: Vector3, dir: Vector3, killer) -> void:
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s.dead or s.team == team:
			continue
		var d: float = s.global_position.distance_to(tp)
		if d < SHELL_R:
			s.take_damage(100.0 * (1.0 - d / SHELL_R * 0.55), killer, dir)
	for v in get_tree().get_nodes_in_group("vehicles"):
		if is_instance_valid(v) and not v.dead and int(v.get("team")) != team:
			if v.get("driver") != null:
				continue
			var dv: float = v.global_position.distance_to(tp)
			if dv < SHELL_R:
				v.take_damage(140.0 * (1.0 - dv / SHELL_R * 0.5), killer)
	for t in get_tree().get_nodes_in_group("tanks"):
		if t != self and is_instance_valid(t) and not t.dead and int(t.get("team")) != team:
			if t.get("driver") != null:
				continue
			var dt: float = t.global_position.distance_to(tp)
			if dt < SHELL_R + 1.5:
				t.take_damage(160.0 * (1.0 - dt / (SHELL_R + 1.5) * 0.5), killer)
	var p = get_tree().get_first_node_in_group("player")
	if p != null and p.team != team and not p.dead and p.in_vehicle == null:
		var dp: float = p.global_position.distance_to(tp)
		if dp < SHELL_R:
			p.take_damage(55.0 * (1.0 - dp / SHELL_R * 0.5), killer, dir)
	if world != null and world.has_method("damage_buildings_at"):
		world.damage_buildings_at(tp, SHELL_R + 1.2, 180.0, killer, 4.0)


func _blast(pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var n := Node3D.new()
	parent.add_child(n)
	n.global_position = pos
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.6
	sm.height = 3.2
	mi.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1.0, 0.62, 0.25, 0.85)
	mm.emission_enabled = true
	mm.emission = Color(1.0, 0.5, 0.15)
	mi.material_override = mm
	mi.position = Vector3(0, 0.8, 0)
	n.add_child(mi)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.65, 0.3)
	li.light_energy = 12.0
	li.omni_range = 16.0
	li.position = Vector3(0, 1.2, 0)
	n.add_child(li)
	var tw := n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(3.2, 3.2, 3.2), 0.35)
	tw.tween_property(li, "light_energy", 0.0, 0.35)
	tw.chain().tween_callback(n.queue_free)


func take_damage(dmg: float, from = null, _dir := Vector3.ZERO) -> void:
	if dead:
		return
	if from != null and from.team == team:
		return
	hp -= dmg
	last_hitter = from
	if hp <= 0.0:
		_explode()


func _explode() -> void:
	dead = true
	collision_layer = 0
	remove_from_group("tanks")
	if driver != null:
		var d = driver
		driver = null
		if is_instance_valid(d) and d.has_method("exit_vehicle"):
			d.exit_vehicle(true)
			d.take_damage(45.0, null)
	_blast(global_position + Vector3(0, 1.0, 0))
	if world != null:
		if team == 1:
			if last_hitter == world.player:
				world.add_score(150)
				world.feed_msg("击毁敌方坦克  +150")
			else:
				world.feed_msg("敌方坦克被摧毁")
		else:
			world.feed_msg("我方坦克被摧毁")
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_callback(queue_free)