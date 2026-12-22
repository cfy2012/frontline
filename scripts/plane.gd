class_name Warplane
extends StaticBody3D

const MAX_HP := 260.0
const SPEED := 27.0
const ORBIT_ALT := 50.0
const ATTACK_ALT := 34.0
const ATTACK_R := 10.0

var hp := MAX_HP
var dead := false
var team := 0
var world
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


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("planes")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(8.8, 1.8, 7.2)
	cs.shape = bs
	add_child(cs)
	_build_visual()
	dir = Vector3(1.0 if team == 0 else -1.0, 0.0, 0.0)


func _build_visual() -> void:
	var col := Color(0.50, 0.55, 0.58) if team == 0 else Color(0.42, 0.35, 0.30)
	var skin := Mats.metal(0.9, col)
	var dark := Mats.metal(2.0, Color(0.12, 0.13, 0.14))
	body = Node3D.new()
	add_child(body)
	var fus := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(1.1, 0.9, 6.8)
	fus.mesh = fm
	fus.material_override = skin
	body.add_child(fus)
	var nose := MeshInstance3D.new()
	var nm := BoxMesh.new()
	nm.size = Vector3(0.7, 0.55, 1.6)
	nose.mesh = nm
	nose.material_override = skin
	nose.position = Vector3(0, 0.02, -4.0)
	body.add_child(nose)
	var wings := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(8.6, 0.16, 1.9)
	wings.mesh = wm
	wings.material_override = skin
	wings.position = Vector3(0, 0.05, 0.2)
	body.add_child(wings)
	var tail := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(3.0, 0.12, 1.0)
	tail.mesh = tm
	tail.material_override = skin
	tail.position = Vector3(0, 0.1, 3.0)
	body.add_child(tail)
	var fin := MeshInstance3D.new()
	var fnm := BoxMesh.new()
	fnm.size = Vector3(0.14, 1.3, 1.2)
	fin.mesh = fnm
	fin.material_override = dark
	fin.position = Vector3(0, 0.75, 3.1)
	body.add_child(fin)
	var cockpit := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.62, 0.34, 1.5)
	cockpit.mesh = cm
	cockpit.material_override = dark
	cockpit.position = Vector3(0, 0.6, -1.0)
	body.add_child(cockpit)
	var ex := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(0.6, 0.42, 0.25)
	ex.mesh = em
	var emm := StandardMaterial3D.new()
	emm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emm.albedo_color = Color(0.45, 0.82, 1.0) if team == 0 else Color(1.0, 0.5, 0.3)
	emm.emission_enabled = true
	emm.emission = Color(0.45, 0.82, 1.0) if team == 0 else Color(1.0, 0.5, 0.3)
	emm.emission_energy_multiplier = 3.0
	ex.material_override = emm
	ex.position = Vector3(0, 0.1, 3.5)
	body.add_child(ex)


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


func _physics_process(delta: float) -> void:
	if dead:
		return
	if world == null:
		return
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
		# 离目标太远时直接转向回来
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
		# 我方战机优先猎杀敌方坦克与载具
		for grp in ["tanks", "vehicles"]:
			for node in get_tree().get_nodes_in_group(grp):
				if is_instance_valid(node) and not bool(node.get("dead")) and int(node.get("team")) != team:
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
	# 选完目标后先绕到目标外侧，再俯冲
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