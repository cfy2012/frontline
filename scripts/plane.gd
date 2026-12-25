class_name Warplane
extends StaticBody3D

const MAX_HP := 260.0
const SPEED := 27.0
const ORBIT_ALT := 50.0
const ATTACK_ALT := 34.0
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
	return parked or global_position.y < 9.0


func on_enter_driver(d) -> void:
	parked = false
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
	fly_speed = 0.0
	global_transform = Transform3D(Basis(Vector3.UP, rotation.y), Vector3(global_position.x, 0.02, global_position.z))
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
	# 触地保护：贴地自动拉起
	if np.y < 1.6:
		np.y = 1.6
		if drv.pitch < 0.03:
			drv.pitch = 0.03
	# 出界折返
	var over: bool = absf(np.x) > 570.0 or absf(np.z) > 570.0
	if over:
		np.x = clampf(np.x, -570.0, 570.0)
		np.z = clampf(np.z, -570.0, 570.0)
		drv.yaw = lerp_angle(drv.yaw, atan2(np.x, np.z), clampf(delta * 2.0, 0.0, 1.0))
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
		world.damage_buildings_at(tp, ATTACK_R + 4.5, 480.0, self)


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


func _ai_fly(delta: float) -> void:
	if obj == Vector3.ZERO:
		obj = Vector3(world.cap_pos.x, 0.0, world.cap_pos.z)
	attack_cd -= delta
	if not attacking and attack_cd <= 0.0:
		_begin_attack()
	var desired := Vector3.ZERO
	var want_alt := ORBIT_ALT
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
	dir = dir.slerp(desired, k)
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(0.0, 0.0, -1.0)
	dir = dir.normalized()
	var ny: float = move_toward(global_position.y, want_alt, 14.0 * delta)
	global_position += dir * SPEED * delta
	global_position.y = ny
	if global_position.distance_to(obj) > 260.0 and not attacking:
		var back: Vector3 = obj - global_position
		back.y = 0.0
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
	if world != null and randf() < 0.5:
		var rel: Vector3 = global_position - target_pos
		rel.y = 0.0
		if rel.length() < 40.0:
			global_position += rel.normalized() * 30.0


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