class_name TankUnit
extends StaticBody3D

const MAX_HP := 600.0
const SPEED := 4.4
const SHELL_CD := 2.7
const SHELL_CD_ENEMY := 3.3
const SHELL_RANGE := 88.0
const SHELL_R := 6.2

var hp := MAX_HP
var dead := false
var team := 0
var world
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


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("tanks")
	shell_cd = SHELL_CD_ENEMY if team == 1 else SHELL_CD
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.9, 2.1, 6.0)
	cs.shape = bs
	cs.position = Vector3(0, 1.05, 0)
	add_child(cs)
	_build_visual()


func _build_visual() -> void:
	var base := Color(0.30, 0.36, 0.28) if team == 0 else Color(0.40, 0.31, 0.24)
	var camo := Mats.pbr("Ground037", 4.0, base, 1.6)
	var dark := Mats.metal(2.0, Color(0.10, 0.11, 0.10))
	var steel := Mats.metal(1.2, Color(0.30, 0.32, 0.30))
	hull = Node3D.new()
	add_child(hull)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.9, 1.1, 5.8)
	body.mesh = bm
	body.material_override = camo
	body.position = Vector3(0, 1.05, 0)
	hull.add_child(body)
	var top := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(2.3, 0.5, 3.4)
	top.mesh = tm
	top.material_override = camo
	top.position = Vector3(0, 1.75, -0.2)
	hull.add_child(top)
	for sx in [-1.36, 1.36]:
		var tr := MeshInstance3D.new()
		var tbm := BoxMesh.new()
		tbm.size = Vector3(0.62, 1.2, 6.2)
		tr.mesh = tbm
		tr.material_override = dark
		tr.position = Vector3(sx, 0.62, 0)
		hull.add_child(tr)
		for k in range(5):
			var wh := MeshInstance3D.new()
			var wc := CylinderMesh.new()
			wc.top_radius = 0.42
			wc.bottom_radius = 0.42
			wc.height = 0.68
			wh.mesh = wc
			wh.material_override = steel
			wh.rotation.z = PI * 0.5
			wh.position = Vector3(sx, 0.5, -2.2 + k * 1.1)
			hull.add_child(wh)
	turret = Node3D.new()
	turret.position = Vector3(0, 2.0, -0.1)
	hull.add_child(turret)
	var tt := MeshInstance3D.new()
	var ttm := BoxMesh.new()
	ttm.size = Vector3(1.9, 0.75, 2.5)
	tt.mesh = ttm
	tt.material_override = camo
	tt.position = Vector3(0, 0.35, 0)
	turret.add_child(tt)
	var barrel := MeshInstance3D.new()
	var brm := CylinderMesh.new()
	brm.top_radius = 0.12
	brm.bottom_radius = 0.16
	brm.height = 3.6
	barrel.mesh = brm
	barrel.material_override = steel
	barrel.rotation.x = PI * 0.5
	barrel.position = Vector3(0, 0.42, -2.9)
	turret.add_child(barrel)
	muzzle = Node3D.new()
	muzzle.position = Vector3(0, 0.42, -4.8)
	turret.add_child(muzzle)
	muzzle_light = OmniLight3D.new()
	muzzle_light.light_color = Color(1.0, 0.72, 0.35)
	muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 12.0
	muzzle.add_child(muzzle_light)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if flash_t > 0.0:
		flash_t -= delta
		if muzzle_light != null:
			muzzle_light.light_energy = maxf(flash_t * 40.0, 0.0)
	_move(delta)
	_combat(delta)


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
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s.dead or s.team == team:
			continue
		var d: float = s.global_position.distance_to(tp)
		if d < SHELL_R:
			s.take_damage(100.0 * (1.0 - d / SHELL_R * 0.55), self, dir)
	for v in get_tree().get_nodes_in_group("vehicles"):
		if is_instance_valid(v) and not v.dead and int(v.get("team")) != team:
			var dv: float = v.global_position.distance_to(tp)
			if dv < SHELL_R:
				v.take_damage(140.0 * (1.0 - dv / SHELL_R * 0.5), self)
	for t in get_tree().get_nodes_in_group("tanks"):
		if t != self and is_instance_valid(t) and not t.dead and int(t.get("team")) != team:
			var dt: float = t.global_position.distance_to(tp)
			if dt < SHELL_R + 1.5:
				t.take_damage(160.0 * (1.0 - dt / (SHELL_R + 1.5) * 0.5), self)
	var p = get_tree().get_first_node_in_group("player")
	if p != null and p.team != team and not p.dead and p.in_vehicle == null:
		var dp: float = p.global_position.distance_to(tp)
		if dp < SHELL_R:
			p.take_damage(55.0 * (1.0 - dp / SHELL_R * 0.5), self, dir)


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
	for c in get_children():
		if c is MeshInstance3D:
			c.visible = false
	var tw := create_tween()
	tw.tween_interval(0.15)
	tw.tween_callback(queue_free)