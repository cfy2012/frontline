class_name Warplane
extends StaticBody3D

const MAX_HP := 260.0
const SPEED := 27.0
const ORBIT_ALT := 82.0
const ATTACK_ALT := 48.0
const ATTACK_R := 10.0
const FLY_MIN := 19.0
const FLY_MAX := 48.0

var hp := MAX_HP
var dead := false
var team := 0
var world
var driver = null
var parked := false
var bombs := 6
var fly_speed := 26.0
var mg_t := 0.0
var bomb_t := 0.0
var bomb_prev := false
var roll_vis := 0.0
var home_pos := Vector3.ZERO
var obj := Vector3.ZERO
var orbit_r := 120.0
var alt := ORBIT_ALT
var attack_cd := 6.0
var attacking := false
var target_pos := Vector3.ZERO
var has_target := false
var dropped := false
var dir := Vector3(0, 0, -1)
var body: Node3D
var last_hitter = null
var ai_state := "sortie"      # parked / takeoff / sortie / return
var auto_t := 0.0             # 停放多久后自动起飞
var sortie_t := 64.0          # 巡航多久后返航
const MODEL_PATH := "res://assets/models/fighter.glb"
var _prop_anim: AnimationPlayer = null


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("planes")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8.6, 2.4, 8.4)
	cs.shape = bs
	cs.position = Vector3(0.0, 1.2, 0.0)
	add_child(cs)
	_build_visual()
	dir = Vector3(1.0 if team == 0 else -1.0, 0.0, 0.0)


func is_aircraft() -> bool:
	return true


func can_exit() -> bool:
	if parked:
		return true
	if global_position.y >= 7.0:
		return false
	if world != null and world.has_method("is_water_point") and world.is_water_point(global_position):
		return false
	return true


func on_enter_driver(d) -> void:
	parked = false
	ai_state = "sortie"
	fly_speed = 24.0
	mg_t = 0.0
	bomb_t = 0.0
	bomb_prev = true
	roll_vis = 0.0
	attacking = false
	if d is Player:
		d.pitch = 0.12
		d.yaw = rotation.y


func on_exit_driver() -> void:
	parked = true
	ai_state = "parked"
	auto_t = 22.0
	fly_speed = 0.0
	var gy: float = 0.02
	if world != null and world.has_method("ground_height_at") and not (world.has_method("is_water_point") and world.is_water_point(global_position)):
		gy = world.ground_height_at(global_position) + 0.02
	global_transform = Transform3D(Basis(Vector3.UP, rotation.y), Vector3(global_position.x, gy, global_position.z))
	if body != null:
		body.rotation.z = 0.0
	roll_vis = 0.0


func _build_visual() -> void:
	var scene: PackedScene = load(MODEL_PATH) as PackedScene
	if scene == null:
		return
	body = Node3D.new()
	add_child(body)
	var model: Node3D = scene.instantiate() as Node3D
	# 原始机头朝 +Z，转 180° 对齐飞行方向（-Z）；模型长 11.8m，缩到翼展约 9m
	model.scale = Vector3(0.72, 0.72, 0.72)
	model.rotation.y = PI
	body.add_child(model)
	_tint_model(model)
	_prop_anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _prop_anim != null and _prop_anim.has_animation("prop-spin"):
		var an := _prop_anim.get_animation("prop-spin")
		an.loop_mode = Animation.LOOP_LINEAR
		_prop_anim.play("prop-spin")
		_prop_anim.speed_scale = 0.0


# 阵营涂装：只改机身漆面
func _tint_model(root: Node) -> void:
	var paint := Color(0.46, 0.52, 0.55) if team == 0 else Color(0.42, 0.34, 0.28)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for si in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(si)
			if mat is BaseMaterial3D:
				var mn := String(mat.resource_name).to_lower()
				if mn == "grass" or mn == "paint":
					var dm := mat.duplicate() as BaseMaterial3D
					dm.albedo_color = Color(paint.r, paint.g, paint.b, dm.albedo_color.a)
					dm.roughness = 0.62
					dm.metallic = 0.35
					mi.set_surface_override_material(si, dm)


# 螺旋桨：停放时静止，飞行时按空速转
func _tick_prop() -> void:
	if _prop_anim == null:
		return
	if parked or dead:
		_prop_anim.speed_scale = 0.0
		return
	if not _prop_anim.is_playing():
		_prop_anim.play("prop-spin")
	var spd: float = fly_speed if (driver != null and is_instance_valid(driver)) else SPEED
	_prop_anim.speed_scale = clampf(spd / 22.0, 0.55, 2.1)


func _physics_process(delta: float) -> void:
	if dead:
		return
	_tick_prop()
	if world == null:
		return
	if driver != null and is_instance_valid(driver):
		_pilot(delta)
		return
	if parked:
		if driver == null:
			_ai_fly(delta)
		return
	_ai_fly(delta)


# ---------------- 玩家驾驶 ----------------
func _pilot(delta: float) -> void:
	var drv = driver
	var touch_on: bool = GS.touch != null and is_instance_valid(GS.touch)
	var thr := 0.0
	var roll_in := 0.0
	if touch_on:
		thr = GS.touch.move.y
		roll_in = GS.touch.move.x
	else:
		if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_SHIFT):
			thr += 1.0
		if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_CTRL):
			thr -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			roll_in += 1.0
		if Input.is_physical_key_pressed(KEY_A):
			roll_in -= 1.0
	fly_speed = clampf(fly_speed + thr * 12.0 * delta, FLY_MIN, FLY_MAX)
	# A/D 辅助压坡度转向（鼠标仍可自由控制机头）
	if absf(roll_in) > 0.05:
		drv.yaw -= roll_in * 1.05 * delta
		drv.pitch = clampf(drv.pitch + 0.0, -1.15, 0.95)
	else:
		drv.pitch = clampf(drv.pitch, -1.15, 0.95)
	var fwd: Vector3 = _aim_dir(drv.yaw, drv.pitch)
	var np: Vector3 = global_position + fwd * fly_speed * delta
	var lim: float = 560.0
	if world != null and world.get("map_half") != null:
		lim = float(world.map_half) - 40.0
	# 出界折返
	var over: bool = absf(np.x) > lim or absf(np.z) > lim
	if over:
		np.x = clampf(np.x, -lim, lim)
		np.z = clampf(np.z, -lim, lim)
		drv.yaw = lerp_angle(drv.yaw, atan2(np.x, np.z), clampf(delta * 2.0, 0.0, 1.0))
	# 撞楼检测：机头前向射线，碰到建筑/地形直接坠毁
	var ray_from: Vector3 = global_position + Vector3(0.0, 1.3, 0.0)
	var ray_to: Vector3 = np + Vector3(0.0, 1.3, 0.0)
	var rq := PhysicsRayQueryParameters3D.create(ray_from, ray_to)
	rq.exclude = [get_rid(), drv.get_rid() if drv is CollisionObject3D else get_rid()]
	rq.collision_mask = 1
	var rhit := get_world_3d().direct_space_state.intersect_ray(rq)
	if not rhit.is_empty():
		var hcol = rhit.get("collider")
		if hcol != null and not hcol.is_in_group("soldiers") and not (hcol.has_method("is_aircraft")):
			_crash(rhit.get("position"))
			return
	# 接地判断：可缓降着陆，否则坠毁
	var gy: float = 0.0
	var over_water := false
	if world != null and world.has_method("ground_height_at"):
		gy = world.ground_height_at(np)
		over_water = world.is_water_point(np)
	if np.y <= gy + 1.32:
		if over_water:
			global_position = np
			_crash(np)
			return
		# 抬头离地：从地面/低空滑跑抬轮爬升，不再误判为撞地
		if drv.pitch > 0.06:
			np.y = maxf(np.y, gy + 0.02)
			if np.y < gy + 0.06 and fly_speed < 26.0:
				np.y = gy + 0.02
			global_position = np
		elif drv.pitch >= -0.34 and fly_speed <= 42.0:
			# 准星压平/略低：缓降着陆停车
			np.y = gy + 0.02
			global_position = np
			rotation = Vector3(0.0, drv.yaw, 0.0)
			_land_parked()
			return
		else:
			# 俯冲撞地或速度过快贴地：坠毁
			global_position = np
			_crash(Vector3(np.x, gy, np.z))
			return
	global_position = np
	# 机身姿态
	var look_p: Vector3 = global_position + _aim_dir(drv.yaw, drv.pitch)
	if look_p.distance_to(global_position) > 0.1:
		look_at(look_p, Vector3.UP)
	roll_vis = lerp(roll_vis, -roll_in * 0.55, clampf(delta * 3.0, 0.0, 1.0))
	if body != null:
		body.rotation.z = roll_vis
	# 机炮
	mg_t -= delta
	var fire_held: bool = (touch_on and GS.touch.is_held("fire")) or (not touch_on and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if fire_held and mg_t <= 0.0:
		mg_t = 0.07
		_pilot_guns(drv)
	# 投弹
	bomb_t -= delta
	var bomb_held := false
	if touch_on:
		bomb_held = GS.touch.is_held("ads")
		if GS.touch.take_tap("ads") or GS.touch.take_tap("grenade"):
			bomb_held = true
	else:
		bomb_held = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_key_pressed(KEY_SPACE)
	var bomb_now: bool = bomb_held and not bomb_prev
	bomb_prev = bomb_held
	if bomb_now and bomb_t <= 0.0:
		if bombs > 0:
			bombs -= 1
			bomb_t = 1.6
			_pilot_bomb(drv)
		elif world != null:
			world.feed_msg("炸弹已用尽")

func _land_parked() -> void:
	parked = true
	ai_state = "parked"
	auto_t = 26.0
	fly_speed = 0.0
	roll_vis = 0.0
	if body != null:
		body.rotation.z = 0.0
	if bombs < 6:
		bombs = 6
	if driver is Player:
		driver.pitch = 0.0
	if world != null:
		world.feed_msg("战机已降落  按 F 下机")


func _crash(pos: Vector3) -> void:
	if dead:
		return
	dead = true
	collision_layer = 0
	remove_from_group("planes")
	var drv = driver
	driver = null
	if drv != null and is_instance_valid(drv):
		if drv.has_method("exit_vehicle"):
			drv.exit_vehicle(true)
		if drv.has_method("take_damage"):
			drv.take_damage(9999.0, null, Vector3.DOWN)
	_blast(pos)
	if world != null:
		if world.has_method("_boom"):
			world._boom(pos, 22.0)
			world._boom(pos + Vector3(5, 0, 3), 14.0)
			world._boom(pos + Vector3(-5, 0, -3), 14.0)
		for node in get_tree().get_nodes_in_group("soldiers"):
			var s = node
			if is_instance_valid(s) and not s.dead and s.global_position.distance_to(pos) < 15.0:
				s.take_damage(220.0 * (1.0 - s.global_position.distance_to(pos) / 22.0), self, Vector3.DOWN)
		for grp in ["vehicles", "tanks"]:
			for v in get_tree().get_nodes_in_group(grp):
				if is_instance_valid(v) and not v.dead and v.global_position.distance_to(pos) < 14.0:
					v.take_damage(260.0, self)
		if world.has_method("damage_buildings_at"):
			world.damage_buildings_at(pos, 16.0, 900.0, self, 160.0)
		world.feed_msg("我方战机坠毁" if team == 0 else "敌方战机坠毁")
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_callback(queue_free)


func _aim_dir(yaw_v: float, pitch_v: float) -> Vector3:
	return Vector3(-sin(yaw_v) * cos(pitch_v), sin(pitch_v), -cos(yaw_v) * cos(pitch_v)).normalized()


func _pilot_guns(drv) -> void:
	var fwd: Vector3 = _aim_dir(drv.yaw, drv.pitch)
	var sp := 0.008
	var d: Vector3 = (fwd + Vector3(randf_range(-sp, sp), randf_range(-sp, sp), randf_range(-sp, sp))).normalized()
	var origin: Vector3 = global_position + Vector3(0.0, 1.25, 0.0) + fwd * 4.3
	var q := PhysicsRayQueryParameters3D.create(origin, origin + d * 280.0)
	q.exclude = [get_rid(), drv.get_rid() if drv is CollisionObject3D else get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var endp: Vector3 = origin + d * 220.0
	if not hit.is_empty():
		endp = hit.get("position")
		var col = hit.get("collider")
		if col != null and col != self and col.has_method("take_damage"):
			if col.get("team") != team:
				col.take_damage(30.0, drv, d)
	var right: Vector3 = global_transform.basis.x
	if world != null:
		world.spawn_tracer(origin - right * 1.9, endp)
		world.spawn_tracer(origin + right * 1.9, endp)


func _pilot_bomb(drv) -> void:
	var fwd: Vector3 = _aim_dir(drv.yaw, drv.pitch)
	var tp: Vector3
	var b_start: Vector3 = global_position + Vector3(0.0, 1.3, 0.0) + fwd * 4.2
	var q := PhysicsRayQueryParameters3D.create(b_start, b_start + fwd * 280.0)
	q.exclude = [get_rid(), drv.get_rid() if drv is CollisionObject3D else get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		tp = hit.get("position")
	elif fwd.y < -0.03:
		var t: float = clampf((global_position.y - 0.4) / (-fwd.y), 20.0, 190.0)
		tp = global_position + fwd * t
	else:
		var flat: Vector3 = Vector3(fwd.x, 0.0, fwd.z).normalized()
		tp = global_position + flat * 90.0
	tp.y = 0.0
	if world != null:
		world.spawn_tracer(global_position, tp + Vector3(0, 0.6, 0))
		world.feed_msg("我方战机投弹" if team == 0 else "敌方战机空袭")
	_blast(tp)
	_strike_at(tp)


func _strike_at(tp: Vector3) -> void:
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s.dead or s.team == team:
			continue
		var d: float = s.global_position.distance_to(tp)
		if d < ATTACK_R:
			s.take_damage(105.0 * (1.0 - d / ATTACK_R * 0.5), self, Vector3.DOWN)
	for v in get_tree().get_nodes_in_group("vehicles"):
		if is_instance_valid(v) and not v.dead and int(v.get("team")) != team:
			var dv: float = v.global_position.distance_to(tp)
			if dv < ATTACK_R:
				v.take_damage(160.0 * (1.0 - dv / ATTACK_R * 0.5), self)
	for t in get_tree().get_nodes_in_group("tanks"):
		if is_instance_valid(t) and not t.dead and int(t.get("team")) != team:
			var dt: float = t.global_position.distance_to(tp)
			if dt < ATTACK_R + 1.5:
				t.take_damage(170.0 * (1.0 - dt / (ATTACK_R + 1.5) * 0.5), self)
	var p = get_tree().get_first_node_in_group("player")
	if p != null and p.team != team and not p.dead and p.in_vehicle == null:
		var dp: float = p.global_position.distance_to(tp)
		if dp < ATTACK_R:
			p.take_damage(42.0 * (1.0 - dp / ATTACK_R * 0.5), self, Vector3.DOWN)
	if world != null and world.has_method("damage_buildings_at"):
		world.damage_buildings_at(tp, ATTACK_R + 4.5, 480.0, self, 35.0)


# ---------------- AI ----------------
func _orbit_dir() -> Vector3:
	var orbit_sign: float = 1.0 if team == 0 else -1.0
	var rel: Vector3 = global_position - obj
	rel.y = 0.0
	var r: float = rel.length()
	if r < 1.0:
		rel = Vector3(orbit_r, 0.0, 0.0)
		r = orbit_r
	var tangent: Vector3 = Vector3(-rel.z, 0.0, rel.x).normalized() * orbit_sign
	var radial: Vector3 = rel.normalized()
	var corr: float = (orbit_r - r) / orbit_r
	return (tangent + radial * corr * 1.4).normalized()


func _ai_forward_hit(dist: float) -> float:
	var f: Vector3 = dir.normalized()
	var from: Vector3 = global_position + Vector3(0.0, 0.6, 0.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + f * dist)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return 0.0
	var col = hit.get("collider")
	if col == null or col.is_in_group("soldiers"):
		return 0.0
	return global_position.distance_to(hit.get("position"))


func _turn_to(t: Vector3, k: float) -> Vector3:
	if Vector2(t.x, t.z).length() < 0.001:
		return dir
	var ty: float = atan2(t.x, t.z)
	var cy: float = atan2(dir.x, dir.z)
	cy = cy + wrapf(ty - cy, -PI, PI) * clampf(k, 0.0, 1.0)
	return Vector3(sin(cy), 0.0, cos(cy))


func _ai_land() -> void:
	parked = true
	ai_state = "parked"
	auto_t = 18.0 + randf() * 12.0
	fly_speed = 0.0
	if bombs < 6:
		bombs = 6
	if world != null:
		world.feed_msg("我方战机降落机场休整" if team == 0 else "敌方战机返场降落")


func _ai_fly(delta: float) -> void:
	if world == null:
		return
	if obj == Vector3.ZERO:
		obj = Vector3(world.cap_pos.x, 0.0, world.cap_pos.z)
	var home: Vector3 = home_pos
	if ai_state == "parked":
		parked = true
		auto_t -= delta
		if world.get("cap_pos") != null:
			obj = Vector3(world.cap_pos.x, 0.0, world.cap_pos.z)
		if auto_t <= 0.0:
			parked = false
			ai_state = "takeoff"
			dir = Vector3(0.0, 0.0, -1.0 if team == 0 else 1.0)
			rotation = Vector3(0.0, atan2(-dir.x, -dir.z), 0.0)
			fly_speed = 18.0
			bombs = 6
			if world != null:
				world.feed_msg("我方战机起飞巡逻" if team == 0 else "敌方战机起飞")
		return
	if ai_state == "takeoff":
		fly_speed = minf(FLY_MAX, fly_speed + 15.0 * delta)
		var hh: float = _ai_forward_hit(26.0)
		if hh > 0.0 and hh < 24.0:
			# 滑跑方向被挡：提前拉起
			global_position.y = minf(40.0, global_position.y + 12.0 * delta)
		var nxt: Vector3 = global_position + dir * fly_speed * delta
		nxt.y = minf(46.0, global_position.y + (4.0 + fly_speed * 0.22) * delta)
		global_position = nxt
		look_at(global_position + dir, Vector3.UP)
		if global_position.y >= 30.0:
			ai_state = "sortie"
			sortie_t = 58.0 + randf() * 16.0
		return
	if ai_state == "return":
		sortie_t = 58.0 + randf() * 10.0
		var to_h: Vector3 = Vector3(home.x - global_position.x, 0.0, home.z - global_position.z)
		var dist_h: float = to_h.length()
		# 先飞到跑道外端对准，再沿跑道进近
		var app: Vector3 = Vector3(home.x, 0.0, home.z - 62.0) if team == 0 else Vector3(home.x, 0.0, home.z + 62.0)
		var to_app: Vector3 = Vector3(app.x - global_position.x, 0.0, app.z - global_position.z)
		var approach: bool = to_app.length() > 24.0 and dist_h > 44.0
		var want_alt: float = 0.0
		if approach:
			dir = _turn_to(to_app, delta * 1.7)
			want_alt = clampf(global_position.y, 34.0, ORBIT_ALT)
		else:
			dir = _turn_to(to_h, delta * 2.6)
			want_alt = clampf((dist_h - 8.0) * 0.55, 0.0, ORBIT_ALT)
		global_position.y = move_toward(global_position.y, want_alt, 12.0 * delta)
		if global_position.y < 22.0:
			fly_speed = maxf(FLY_MIN * 0.72, fly_speed - 5.0 * delta)
		else:
			fly_speed = clampf(fly_speed, FLY_MIN, 32.0)
		var np2: Vector3 = global_position + dir * fly_speed * delta
		np2.y = global_position.y
		var gy: float = 0.0
		if world.has_method("ground_height_at"):
			gy = world.ground_height_at(np2)
		if np2.y <= gy + 0.9:
			var on_rwy: bool = Vector2(np2.x - home.x, np2.z - home.z).length() < 34.0 and not (world.has_method("is_water_point") and world.is_water_point(np2))
			if on_rwy:
				np2.y = gy + 0.02
				global_position = np2
				rotation = Vector3(0.0, atan2(-dir.x, -dir.z), 0.0)
				_ai_land()
				return
			np2.y = gy + 0.35
		var fh: float = _ai_forward_hit(18.0)
		if fh > 0.0 and fh < 12.0:
			np2.y += 8.0 * delta
		global_position = np2
		look_at(global_position + dir, Vector3.UP)
		return
	# ---------- sortie：巡逻 + 对地攻击 ----------
	sortie_t -= delta
	if sortie_t <= 0.0 and not attacking:
		attacking = false
		ai_state = "return"
		fly_speed = maxf(fly_speed, FLY_MIN)
		if world != null:
			world.feed_msg("我方战机返航" if team == 0 else "敌方战机返航")
		return
	attack_cd -= delta
	if not attacking and attack_cd <= 0.0:
		_begin_attack()
	var desired := Vector3.ZERO
	var want_alt: float = ORBIT_ALT
	if attacking and has_target:
		var to: Vector3 = target_pos - global_position
		to.y = 0.0
		var hd: float = to.length()
		want_alt = ATTACK_ALT
		if hd < 26.0 and not dropped:
			dropped = true
			_strike()
		if hd < 16.0 or dropped:
			attacking = false
			attack_cd = 9.0 if team == 0 else 10.0
			desired = _orbit_dir()
			want_alt = ORBIT_ALT
		else:
			desired = to.normalized()
	else:
		desired = _orbit_dir()
	var k: float = clampf(delta * 1.6, 0.0, 1.0)
	dir = _turn_to(desired, k)
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(0.0, 0.0, -1.0)
	dir = dir.normalized()
	# 前方楼群避障：提前爬升，太近来不及就直接撞毁
	var fh2: float = _ai_forward_hit(34.0)
	if fh2 > 0.0:
		if fh2 < 13.0 and global_position.y < 58.0:
			_crash(Vector3(global_position.x + dir.x * fh2, global_position.y, global_position.z + dir.z * fh2))
			return
		want_alt = maxf(want_alt, global_position.y + 16.0)
		# 同时也向侧向让开
		dir = dir.rotated(Vector3.UP, (0.9 if team == 0 else -0.9) * delta)
	var ny: float = move_toward(global_position.y, want_alt, 16.0 * delta)
	global_position += dir * SPEED * delta
	global_position.y = ny
	# 出界拉回据点方向
	var lim2: float = 560.0
	if world.get("map_half") != null:
		lim2 = float(world.map_half) - 50.0
	global_position.x = clampf(global_position.x, -lim2, lim2)
	global_position.z = clampf(global_position.z, -lim2, lim2)
	if global_position.distance_to(Vector3(obj.x, global_position.y, obj.z)) > 240.0 and not attacking:
		var back: Vector3 = Vector3(obj.x - global_position.x, 0.0, obj.z - global_position.z)
		if back.length() > 0.5:
			dir = (dir + back.normalized() * 0.6).normalized()
	look_at(global_position + dir, Vector3.UP)


func _begin_attack() -> void:
	var center: Vector3 = obj
	var best_pos := Vector3.ZERO
	var best_d := 1e9
	var found := false
	var p = get_tree().get_first_node_in_group("player")
	if team == 1 and p != null and not p.dead and p.in_vehicle == null and randf() < 0.45:
		best_pos = p.global_position
		found = true
	elif team == 0:
		for grp in ["tanks", "vehicles"]:
			for node in get_tree().get_nodes_in_group(grp):
				if is_instance_valid(node) and not bool(node.get("dead")) and int(node.get("team")) != team:
					if node.get("driver") != null:
						continue
					var d0: float = node.global_position.distance_to(center)
					if d0 < best_d:
						best_d = d0
						best_pos = node.global_position
						found = true
		if not found:
			for node in get_tree().get_nodes_in_group("soldiers"):
				var s0 = node
				if not is_instance_valid(s0) or s0.dead or s0.team == team:
					continue
				var d1: float = s0.global_position.distance_to(center)
				if d1 < best_d:
					best_d = d1
					best_pos = s0.global_position
					found = true
	else:
		for node in get_tree().get_nodes_in_group("soldiers"):
			var s = node
			if not is_instance_valid(s) or s.dead or s.team == team:
				continue
			var d: float = s.global_position.distance_to(center)
			if d < best_d:
				best_d = d
				best_pos = s.global_position
				found = true
		if not found and team == 1:
			for v in get_tree().get_nodes_in_group("vehicles"):
				if is_instance_valid(v) and not v.dead and int(v.get("team")) != team:
					best_pos = v.global_position
					found = true
					break
	if not found:
		attack_cd = 2.0
		return
	target_pos = Vector3(best_pos.x, 0.0, best_pos.z)
	has_target = true
	dropped = false
	attacking = true


func _strike() -> void:
	var tp: Vector3 = target_pos
	if world != null:
		world.spawn_tracer(global_position, tp + Vector3(0, 0.5, 0))
		world.feed_msg("我方战机投弹" if team == 0 else "敌方战机空袭")
	_blast(tp)
	_strike_at(tp)


func _blast(pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var n := Node3D.new()
	parent.add_child(n)
	n.global_position = pos
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.2
	sm.height = 4.4
	mi.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(1.0, 0.55, 0.2, 0.85)
	mm.emission_enabled = true
	mm.emission = Color(1.0, 0.45, 0.12)
	mi.material_override = mm
	mi.position = Vector3(0, 1.2, 0)
	n.add_child(mi)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.6, 0.28)
	li.light_energy = 16.0
	li.omni_range = 22.0
	li.position = Vector3(0, 1.6, 0)
	n.add_child(li)
	var tw := n.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(3.6, 3.6, 3.6), 0.45)
	tw.tween_property(li, "light_energy", 0.0, 0.45)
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
	remove_from_group("planes")
	if driver != null:
		var d = driver
		driver = null
		if is_instance_valid(d) and d.has_method("exit_vehicle"):
			d.exit_vehicle(true)
			d.take_damage(60.0, null)
	_blast(global_position)
	if world != null:
		if team == 1:
			if last_hitter == world.player:
				world.add_score(120)
				world.feed_msg("击落敌方战机  +120")
			else:
				world.feed_msg("敌方战机被击落")
		else:
			world.feed_msg("我方战机被击落")
	var tw := create_tween()
	tw.tween_interval(0.1)
	tw.tween_callback(queue_free)