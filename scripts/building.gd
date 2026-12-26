extends StaticBody3D

# 可摧毁建筑：挂血量 → 受击冒烟 → 塌陷成废墟，同时修改导航网格。
# 由 world 在生成建筑时挂到原来的 StaticBody3D 上（脚本替换），碰撞体保持不变。

static var _s_mesh: SphereMesh
static var _s_chunk: BoxMesh
static var _s_smoke_mat: StandardMaterial3D
static var _s_dust_mat: StandardMaterial3D
static var _s_rubble_mat: StandardMaterial3D
static var _s_scorch_mat: StandardMaterial3D
static var _s_fire_mat: StandardMaterial3D
static var _s_spark_mat: StandardMaterial3D
static var _s_dust_tints: Dictionary = {}
static var _s_debris_mats: Dictionary = {}
static var _s_rubble_tints: Dictionary = {}

var world = null
var kind := "block"
var max_hp := 1600.0
var hp := 1600.0
var score_award := 200
var feed_name := "建筑"
# Rect2(中心 xz, (宽, 深))
var footprint := Rect2()
var height := 10.0
# 该建筑在 world 下的全部视觉子节点（坍塌时一起下沉压扁）
var visuals: Array = []
var tint := Color(0.56, 0.56, 0.56)
var hollow := false
var dead := false
var last_hit_by = null
var _smoke_t := 0.0


func _ready() -> void:
	add_to_group("buildings")
	set_physics_process(false)


static func _ensure_res() -> void:
	if _s_mesh != null:
		return
	_s_mesh = SphereMesh.new()
	_s_mesh.radius = 0.5
	_s_mesh.height = 1.0
	_s_mesh.radial_segments = 10
	_s_mesh.rings = 5
	_s_chunk = BoxMesh.new()
	_s_chunk.size = Vector3.ONE
	_s_smoke_mat = StandardMaterial3D.new()
	_s_smoke_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_s_smoke_mat.albedo_color = Color(0.10, 0.10, 0.10, 0.40)
	_s_smoke_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_s_dust_mat = StandardMaterial3D.new()
	_s_dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_s_dust_mat.albedo_color = Color(0.50, 0.46, 0.40, 0.32)
	_s_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_s_rubble_mat = StandardMaterial3D.new()
	_s_rubble_mat.albedo_color = Color(0.30, 0.28, 0.26)
	_s_rubble_mat.roughness = 0.95
	_s_scorch_mat = StandardMaterial3D.new()
	_s_scorch_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_s_scorch_mat.albedo_color = Color(0.03, 0.03, 0.03, 0.6)
	_s_scorch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_s_fire_mat = StandardMaterial3D.new()
	_s_fire_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_s_fire_mat.albedo_color = Color(1.0, 0.62, 0.22, 0.9)
	_s_fire_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_s_spark_mat = StandardMaterial3D.new()
	_s_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_s_spark_mat.albedo_color = Color(1.0, 0.78, 0.36, 0.95)
	_s_spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _dust_mat_for(col: Color, alpha: float) -> StandardMaterial3D:
	var base: Color = Color(col.r, col.g, col.b).lerp(Color(0.62, 0.58, 0.52), 0.45)
	var k: String = "%0.2f_%0.2f_%0.2f_%0.2f" % [base.r, base.g, base.b, alpha]
	if _s_dust_tints.has(k):
		return _s_dust_tints[k]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(base.r, base.g, base.b, alpha)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_s_dust_tints[k] = m
	return m


func _debris_mat_for(col: Color) -> StandardMaterial3D:
	var base: Color = Color(col.r, col.g, col.b).darkened(0.22).lerp(Color(0.34, 0.31, 0.28), 0.35)
	var k: String = "%0.2f_%0.2f_%0.2f" % [base.r, base.g, base.b]
	if _s_debris_mats.has(k):
		return _s_debris_mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.roughness = 0.92
	_s_debris_mats[k] = m
	return m


func _rubble_mat_for(col: Color) -> StandardMaterial3D:
	var base: Color = Color(col.r, col.g, col.b).darkened(0.35).lerp(Color(0.30, 0.28, 0.26), 0.4)
	var k: String = "%0.2f_%0.2f_%0.2f" % [base.r, base.g, base.b]
	if _s_rubble_tints.has(k):
		return _s_rubble_tints[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = base
	m.roughness = 0.96
	_s_rubble_tints[k] = m
	return m


func take_damage(dmg: float, from = null, _dir := Vector3.ZERO) -> void:
	if dead:
		return
	# 小口径子弹对混凝土衰减很大，炮弹 / 航弹 / 手雷接近全额
	var k: float = 0.3 if dmg < 60.0 else 0.85
	hp -= dmg * k
	last_hit_by = from
	_smoke_t = minf(_smoke_t, 0.04)
	set_physics_process(true)
	if dmg >= 40.0 and hp > 0.0 and world != null and is_instance_valid(world) and world.is_inside_tree():
		_impact_fx(dmg)
	if hp <= 0.0:
		_collapse(from)


func _physics_process(delta: float) -> void:
	if dead:
		set_physics_process(false)
		return
	var ratio: float = hp / maxf(max_hp, 1.0)
	if ratio > 0.74:
		set_physics_process(false)
		return
	_smoke_t -= delta
	if _smoke_t <= 0.0:
		_smoke_t = 0.3 if ratio < 0.4 else 0.55
		_smoke(0)


func _smoke(burst: int) -> void:
	if world == null or not is_instance_valid(world) or not world.is_inside_tree():
		return
	_ensure_res()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()) + str(Time.get_ticks_msec()))
	var ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	var n: int = burst if burst > 0 else int(rng.randf_range(1.0, 2.0))
	for i in range(n):
		var px: float = footprint.position.x + rng.randf_range(-0.42, 0.42) * footprint.size.x
		var pz: float = footprint.position.y + rng.randf_range(-0.42, 0.42) * footprint.size.y
		var py: float = height * rng.randf_range(0.5, 1.02)
		var p := MeshInstance3D.new()
		p.mesh = _s_mesh
		p.material_override = _s_smoke_mat
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base: float = rng.randf_range(1.8, 3.4) * (1.0 + (1.0 - ratio) * 0.8)
		p.scale = Vector3.ONE * base
		p.position = Vector3(px, py, pz)
		world.add_child(p)
		var tw := p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", Vector3(px + rng.randf_range(-3.0, 3.0), py + rng.randf_range(5.0, 9.0), pz + rng.randf_range(-3.0, 3.0)), 2.3)
		tw.tween_property(p, "scale", p.scale * 2.3, 2.3)
		tw.set_parallel(false)
		tw.tween_interval(0.3)
		tw.tween_callback(p.queue_free)


func _collapse(from = null) -> void:
	if dead:
		return
	dead = true
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	_ensure_res()
	# 1) 建筑整体下沉压扁
	var sink := 0.85
	for v in visuals:
		if not is_instance_valid(v):
			continue
		var vv = v as Node3D
		if vv == null:
			continue
		var sc0: Vector3 = vv.scale
		var y0: float = vv.position.y
		var tw := vv.create_tween()
		tw.set_parallel(true)
		tw.tween_property(vv, "scale", Vector3(sc0.x * 1.05, sc0.y * 0.16, sc0.z * 1.05), sink).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(vv, "position:y", y0 * 0.18, sink).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.set_parallel(false)
		tw.tween_interval(0.15)
		tw.tween_callback(func():
			if is_instance_valid(vv):
				vv.visible = false
		)
	# 2) 冲击波、扬尘、碎块、废墟、火光、浓烟
	_shockwave()
	_dust_cloud()
	_debris_burst()
	_spawn_ruin()
	_blast_fx(from)
	_ruin_fire()
	if world != null and is_instance_valid(world) and world.has_method("play_boom"):
		world.play_boom(Vector3(footprint.position.x, 1.2, footprint.position.y), true)
	# 3) 导航与单位结算
	_apply_gameplay(from)


# 受击反馈：墙面崩出尘团与火星
func _impact_fx(dmg: float) -> void:
	_ensure_res()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()) + str(Time.get_ticks_msec()))
	var side: float = 1.0 if rng.randf() < 0.5 else -1.0
	var along_x: bool = rng.randf() < 0.5
	var fw: float = footprint.size.x
	var fd: float = footprint.size.y
	var hy: float = clampf(rng.randf_range(1.2, height * 0.9), 1.0, maxf(height - 0.4, 1.2))
	var hp: Vector3
	if along_x:
		hp = Vector3(footprint.position.x + rng.randf_range(-0.48, 0.48) * fw, hy, footprint.position.y + side * (fd * 0.5 + 0.12))
	else:
		hp = Vector3(footprint.position.x + side * (fw * 0.5 + 0.12), hy, footprint.position.y + rng.randf_range(-0.48, 0.48) * fd)
	var p := MeshInstance3D.new()
	p.mesh = _s_mesh
	p.material_override = _dust_mat_for(tint, 0.5)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.scale = Vector3.ONE * 1.2
	p.position = hp
	world.add_child(p)
	var tw := p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "position", hp + Vector3(rng.randf_range(-1.0, 1.0), 1.6, rng.randf_range(-1.0, 1.0)), 0.9)
	tw.tween_property(p, "scale", Vector3.ONE * 3.4, 0.9)
	tw.tween_property(p, "transparency", 1.0, 0.95)
	tw.chain().tween_callback(p.queue_free)
	var sn: int = 4 if dmg >= 60.0 else 2
	for i in range(sn):
		var sp := MeshInstance3D.new()
		sp.mesh = _s_chunk
		sp.material_override = _s_spark_mat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ss: float = rng.randf_range(0.06, 0.15)
		sp.scale = Vector3(ss, ss, ss)
		sp.position = hp
		world.add_child(sp)
		var outv: Vector3 = Vector3(footprint.position.x - hp.x, 0.0, footprint.position.y - hp.z).normalized() * -1.0
		var dv: Vector3 = Vector3(rng.randf_range(-3.0, 3.0), rng.randf_range(2.0, 6.0), rng.randf_range(-3.0, 3.0)) + outv * rng.randf_range(3.0, 7.0)
		var st := sp.create_tween()
		st.tween_property(sp, "position", hp + dv * 0.5, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		st.tween_property(sp, "position", hp + Vector3(dv.x, -1.6, dv.z), 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		st.parallel().tween_property(sp, "transparency", 1.0, 0.34)
		st.tween_callback(sp.queue_free)


# 塌落时的环形冲击波尘环
func _shockwave() -> void:
	if world == null or not is_instance_valid(world):
		return
	var cx: float = footprint.position.x
	var cz: float = footprint.position.y
	var r: float = maxf(footprint.size.x, footprint.size.y)
	var ring := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.5
	cm.radial_segments = 28
	ring.mesh = cm
	ring.material_override = _dust_mat_for(tint, 0.55)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ring)
	ring.global_position = Vector3(cx, 0.35, cz)
	ring.scale = Vector3(1.6, 1.0, 1.6)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(r * 1.55, 1.0, r * 1.55), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(ring, "transparency", 1.0, 0.75)
	tw.chain().tween_callback(ring.queue_free)


# 被炸飞的建筑碎块：抛物线抛射、落地翻滚、停留数秒后消失
func _debris_burst() -> void:
	if world == null or not is_instance_valid(world):
		return
	_ensure_res()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()) + "b")
	var cx: float = footprint.position.x
	var cz: float = footprint.position.y
	var fw: float = footprint.size.x
	var fd: float = footprint.size.y
	var dm := _debris_mat_for(tint)
	var n: int = clampi(int(fw * fd * 0.022), 12, 30)
	for i in range(n):
		var c := MeshInstance3D.new()
		c.mesh = _s_chunk
		var sz := Vector3(rng.randf_range(0.5, 1.9), rng.randf_range(0.22, 0.62), rng.randf_range(0.4, 1.5))
		c.scale = sz
		c.material_override = dm if i % 3 != 0 else _s_rubble_mat
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i % 2 == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var px: float = cx + rng.randf_range(-0.5, 0.5) * fw
		var pz: float = cz + rng.randf_range(-0.5, 0.5) * fd
		var py: float = rng.randf_range(0.8, maxf(height * 0.8, 2.0))
		c.position = Vector3(px, py, pz)
		c.rotation = Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
		world.add_child(c)
		var outd := Vector3(px - cx, 0.0, pz - cz)
		if outd.length() < 0.1:
			outd = Vector3(1.0, 0.0, 0.0)
		outd = outd.normalized().rotated(Vector3.UP, rng.randf_range(-0.7, 0.7))
		var hs: float = rng.randf_range(5.0, 16.0)
		var vs: float = rng.randf_range(5.0, 13.0)
		var g: float = 20.0
		var t_up: float = vs / g
		var apex := Vector3(px + outd.x * hs * t_up, py + vs * t_up - 0.5 * g * t_up * t_up, pz + outd.z * hs * t_up)
		var t_total: float = (vs + sqrt(vs * vs + 2.0 * g * maxf(py - 0.2, 0.1))) / g
		var endp := Vector3(px + outd.x * hs * t_total * 0.72, sz.y * 0.5, pz + outd.z * hs * t_total * 0.72)
		var spin := Vector3(rng.randf_range(-6.0, 6.0), rng.randf_range(-5.0, 5.0), rng.randf_range(-6.0, 6.0))
		var tw := c.create_tween()
		tw.tween_property(c, "position", apex, t_up).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(c, "position", endp, maxf(t_total - t_up, 0.15)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(c, "rotation", c.rotation + spin, maxf(t_total, 0.2))
		tw.tween_interval(rng.randf_range(3.0, 7.0))
		tw.tween_property(c, "scale", Vector3(sz.x, 0.05, sz.z), 0.5)
		tw.tween_callback(c.queue_free)


# 废墟上的持续火场：闪烁火光、跳动的火团、断续飘起的浓烟柱
func _ruin_fire() -> void:
	if world == null or not is_instance_valid(world):
		return
	_ensure_res()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()) + "f")
	var cx: float = footprint.position.x
	var cz: float = footprint.position.y
	var fw: float = footprint.size.x
	var fd: float = footprint.size.y
	var fy: float = maxf(height * 0.08, 0.3)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.55, 0.25)
	fl.light_energy = 0.0
	fl.omni_range = clampf(maxf(fw, fd) * 1.5, 12.0, 32.0)
	world.add_child(fl)
	fl.global_position = Vector3(cx, fy + 1.5, cz)
	var lt := fl.create_tween()
	lt.set_loops(9)
	lt.tween_property(fl, "light_energy", 3.6, 0.22).set_ease(Tween.EASE_OUT)
	lt.tween_property(fl, "light_energy", 1.2, 0.3).set_ease(Tween.EASE_IN_OUT)
	lt.tween_property(fl, "light_energy", 2.9, 0.26).set_ease(Tween.EASE_IN_OUT)
	lt.tween_property(fl, "light_energy", 0.9, 0.34).set_ease(Tween.EASE_IN_OUT)
	lt.finished.connect(fl.queue_free)
	for i in range(5):
		var b := MeshInstance3D.new()
		b.mesh = _s_mesh
		b.material_override = _s_fire_mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(b)
		b.global_position = Vector3(cx + rng.randf_range(-0.32, 0.32) * fw, fy + 0.5, cz + rng.randf_range(-0.32, 0.32) * fd)
		var s0: float = rng.randf_range(0.8, 1.5)
		b.scale = Vector3(s0, s0 * 1.5, s0)
		var bt := b.create_tween().set_loops(10)
		bt.tween_property(b, "scale", Vector3(s0 * 0.8, s0 * 2.5, s0 * 0.8), 0.24).set_ease(Tween.EASE_OUT)
		bt.tween_property(b, "scale", Vector3(s0 * 0.62, s0 * 1.15, s0 * 0.62), 0.26).set_ease(Tween.EASE_IN)
		bt.finished.connect(b.queue_free)
	for i in range(7):
		var d: float = float(i) * 0.5
		var tw: Tween = world.create_tween()
		tw.tween_interval(d)
		tw.tween_callback(func(): _smoke_puff(cx, cz, fy, fw, fd, rng))


func _smoke_puff(cx: float, cz: float, fy: float, fw: float, fd: float, rng: RandomNumberGenerator) -> void:
	if world == null or not is_instance_valid(world) or not world.is_inside_tree():
		return
	var p := MeshInstance3D.new()
	p.mesh = _s_mesh
	p.material_override = _dust_mat_for(tint.darkened(0.65), 0.5)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var px: float = cx + rng.randf_range(-0.28, 0.28) * fw
	var pz: float = cz + rng.randf_range(-0.28, 0.28) * fd
	p.position = Vector3(px, fy + 0.8, pz)
	p.scale = Vector3.ONE * rng.randf_range(1.6, 2.6)
	world.add_child(p)
	var tw := p.create_tween()
	tw.set_parallel(true)
	tw.tween_property(p, "position", Vector3(px + rng.randf_range(-2.5, 2.5), fy + rng.randf_range(9.0, 15.0), pz + rng.randf_range(-2.5, 2.5)), 3.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "scale", Vector3.ONE * rng.randf_range(5.0, 7.5), 3.6)
	tw.tween_property(p, "transparency", 1.0, 3.8)
	tw.chain().tween_callback(p.queue_free)


func _dust_cloud() -> void:
	if world == null or not is_instance_valid(world):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()) + "d")
	var cx: float = footprint.position.x
	var cz: float = footprint.position.y
	var dm := _dust_mat_for(tint, 0.46)
	var n: int = clampi(int(footprint.size.x * footprint.size.y * 0.016), 8, 22)
	for i in range(n):
		var px: float = cx + rng.randf_range(-0.5, 0.5) * footprint.size.x
		var pz: float = cz + rng.randf_range(-0.5, 0.5) * footprint.size.y
		var py: float = rng.randf_range(0.5, maxf(height * 0.7, 2.0))
		var p := MeshInstance3D.new()
		p.mesh = _s_mesh
		p.material_override = dm
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base: float = rng.randf_range(2.4, 4.4)
		p.scale = Vector3.ONE * base
		p.position = Vector3(px, py, pz)
		world.add_child(p)
		var tw := p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", Vector3(px + rng.randf_range(-7.0, 7.0), py + rng.randf_range(4.0, 12.0), pz + rng.randf_range(-7.0, 7.0)), 2.6)
		tw.tween_property(p, "scale", p.scale * 2.4, 2.6)
		tw.tween_property(p, "transparency", 1.0, 2.8)
		tw.set_parallel(false)
		tw.tween_interval(0.1)
		tw.tween_callback(p.queue_free)
	# 贴地向外翻卷的低层尘浪
	for i in range(8):
		var a: float = float(i) / 8.0 * TAU + rng.randf_range(-0.25, 0.25)
		var r0: float = maxf(footprint.size.x, footprint.size.y) * 0.42
		var sx: float = cx + cos(a) * r0
		var sz: float = cz + sin(a) * r0
		var q := MeshInstance3D.new()
		q.mesh = _s_mesh
		q.material_override = dm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var qs: float = rng.randf_range(1.8, 2.8)
		q.scale = Vector3(qs, qs * 0.55, qs)
		q.position = Vector3(sx, 0.8, sz)
		world.add_child(q)
		var qt := q.create_tween()
		qt.set_parallel(true)
		qt.tween_property(q, "position", Vector3(cx + cos(a) * (r0 + rng.randf_range(11.0, 17.0)), rng.randf_range(1.4, 2.6), cz + sin(a) * (r0 + rng.randf_range(11.0, 17.0))), 2.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		qt.tween_property(q, "scale", Vector3(qs * 2.8, qs * 1.1, qs * 2.8), 2.2)
		qt.tween_property(q, "transparency", 1.0, 2.4)
		qt.set_parallel(false)
		qt.tween_callback(q.queue_free)


func _spawn_ruin() -> void:
	if world == null or not is_instance_valid(world):
		return
	var root := Node3D.new()
	root.name = "Ruin"
	world.add_child(root)
	var cx: float = footprint.position.x
	var cz: float = footprint.position.y
	var fw: float = footprint.size.x
	var fd: float = footprint.size.y
	# 焦痕
	var scorch := MeshInstance3D.new()
	var qm := PlaneMesh.new()
	qm.size = Vector2(fw * 1.08, fd * 1.08)
	scorch.mesh = qm
	scorch.material_override = _s_scorch_mat
	scorch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scorch.position = Vector3(cx, 0.07, cz)
	root.add_child(scorch)
	# 中央废墟堆
	var rmat := _rubble_mat_for(tint)
	var m := MeshInstance3D.new()
	m.mesh = _s_mesh
	m.material_override = rmat
	var rr: float = minf(fw, fd) * 0.88
	m.scale = Vector3(rr, maxf(height * 0.14, 0.8) * 2.0, rr)
	m.position = Vector3(cx, maxf(height * 0.08, 0.25), cz)
	root.add_child(m)
	# 残存的断墙：让废墟看得出是塌了的楼而不是土包
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()))
	var stubs: int = clampi(int((fw + fd) * 0.14), 4, 9)
	for i in range(stubs):
		var sw: float = rng.randf_range(1.8, 4.2)
		var sh: float = rng.randf_range(0.16, 0.42) * height
		var s := MeshInstance3D.new()
		s.mesh = _s_chunk
		var along: bool = rng.randf() < 0.5
		s.scale = Vector3(sw, sh, rng.randf_range(0.45, 0.9)) if along else Vector3(rng.randf_range(0.45, 0.9), sh, sw)
		s.material_override = _debris_mat_for(tint)
		var edge: float = rng.randf_range(0.30, 0.46)
		var px2: float = cx + rng.randf_range(-edge, edge) * fw
		var pz2: float = cz + rng.randf_range(-edge, edge) * fd
		if rng.randf() < 0.5:
			pz2 = cz + (1.0 if rng.randf() < 0.5 else -1.0) * edge * fd
		else:
			px2 = cx + (1.0 if rng.randf() < 0.5 else -1.0) * edge * fw
		s.position = Vector3(px2 + rng.randf_range(-0.15, 0.15) * fw, sh * 0.42, pz2 + rng.randf_range(-0.15, 0.15) * fd)
		s.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.14, 0.14))
		root.add_child(s)
	# 碎块
	var chunks: int = clampi(int(fw * fd * 0.012), 8, 22)
	for i in range(chunks):
		var c := MeshInstance3D.new()
		c.mesh = _s_chunk
		c.material_override = rmat if i % 2 == 0 else _s_rubble_mat
		var sz := Vector3(rng.randf_range(0.9, 2.8), rng.randf_range(0.32, 1.15), rng.randf_range(0.9, 2.4))
		c.scale = sz
		var px: float = cx + rng.randf_range(-0.46, 0.46) * fw
		var pz: float = cz + rng.randf_range(-0.46, 0.46) * fd
		c.position = Vector3(px, sz.y * 0.42, pz)
		c.rotation = Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(0.0, TAU), rng.randf_range(-0.35, 0.35))
		root.add_child(c)


func _blast_fx(from) -> void:
	if world == null or not is_instance_valid(world):
		return
	var cx: float = footprint.position.x
	var cz: float = footprint.position.y
	var cy: float = clampf(height * 0.5, 2.0, 12.0)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.62, 0.3)
	fl.light_energy = 10.0
	fl.omni_range = clampf(maxf(footprint.size.x, footprint.size.y) * 1.3, 18.0, 60.0)
	world.add_child(fl)
	fl.global_position = Vector3(cx, cy, cz)
	var tw := fl.create_tween()
	tw.tween_property(fl, "light_energy", 0.0, 1.1)
	tw.tween_callback(fl.queue_free)
	for i in range(3):
		var b := MeshInstance3D.new()
		b.mesh = _s_mesh
		b.material_override = _s_fire_mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world.add_child(b)
		b.global_position = Vector3(
			cx + randf_range(-0.3, 0.3) * footprint.size.x,
			cy + randf_range(-1.0, 1.5),
			cz + randf_range(-0.3, 0.3) * footprint.size.y
		)
		var s0: float = randf_range(1.6, 2.6)
		b.scale = Vector3.ONE * s0
		var bt := b.create_tween()
		bt.set_parallel(true)
		bt.tween_property(b, "scale", Vector3.ONE * randf_range(5.0, 8.0), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		bt.tween_property(b, "position:y", b.position.y + 2.6, 0.45)
		bt.set_parallel(false)
		bt.tween_interval(0.15)
		bt.tween_callback(b.queue_free)
	# 积分与播报：玩家本人 / 玩家驾驶的载具打的才算
	var player_src: bool = false
	if from != null and is_instance_valid(from):
		if from == world.player:
			player_src = true
		else:
			var dv = from.get("driver")
			if dv != null and dv == world.player:
				player_src = true
	if player_src:
		if world.has_method("add_score"):
			world.add_score(score_award)
		if world.has_method("feed_msg"):
			world.feed_msg("摧毁%s  +%d" % [feed_name, score_award])
	elif world.has_method("feed_msg"):
		world.feed_msg("%s被摧毁" % feed_name)


func _apply_gameplay(from) -> void:
	if world == null or not is_instance_valid(world):
		return
	var rect: Rect2 = footprint.grow(2.0)
	# 导航：底层废墟可通行，整栋楼从 1 层起彻底封死
	if world.nav != null:
		world.nav.open_rect(0, footprint, 0.2)
		if hollow or height >= 8.0:
			world.nav.seal_above(1)
		world.nav.invalidate_nav()
	var from_team: int = -1
	var has_from: bool = false
	if from != null and is_instance_valid(from):
		has_from = true
		var ft = from.get("team")
		if ft != null:
			from_team = int(ft)
	# 范围内的敌方步兵
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s.dead:
			continue
		if s.global_position.y > height + 2.0:
			continue
		if not rect.has_point(Vector2(s.global_position.x, s.global_position.z)):
			continue
		if has_from and from_team >= 0 and int(s.get("team")) == from_team:
			continue
		s.take_damage(220.0 if has_from else 120.0, from)
	# 敌方载具 / 坦克
	for node in get_tree().get_nodes_in_group("vehicles"):
		var v = node
		if not is_instance_valid(v) or bool(v.get("dead")):
			continue
		if not rect.has_point(Vector2(v.global_position.x, v.global_position.z)):
			continue
		if has_from and from_team >= 0 and int(v.get("team")) == from_team:
			continue
		v.take_damage(520.0, from)
	for node in get_tree().get_nodes_in_group("tanks"):
		var t = node
		if not is_instance_valid(t) or t.dead:
			continue
		if not rect.has_point(Vector2(t.global_position.x, t.global_position.z)):
			continue
		if has_from and from_team >= 0 and int(t.get("team")) == from_team:
			continue
		t.take_damage(520.0, from)
	# 玩家（步行）：推出废墟范围并掉一点血
	var pl = world.player
	if pl != null and is_instance_valid(pl) and not pl.dead and pl.in_vehicle == null:
		var p: Vector3 = pl.global_position
		if p.y < height + 1.0 and rect.has_point(Vector2(p.x, p.z)):
			var c: Vector2 = footprint.get_center()
			var d: Vector2 = Vector2(p.x - c.x, p.z - c.y)
			if d.length() < 0.05:
				d = Vector2(0.0, 1.0)
			var hx: float = footprint.size.x * 0.5 + 3.2
			var hz: float = footprint.size.y * 0.5 + 3.2
			var k: float = minf(hx / maxf(absf(d.x), 0.01), hz / maxf(absf(d.y), 0.01))
			var np: Vector2 = c + d * k
			pl.global_position = Vector3(np.x, 0.2, np.y)
			pl.take_damage(45.0, null)