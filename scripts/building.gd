extends StaticBody3D

const Fracture := preload("res://scripts/fracture.gd")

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
# ---- 结构毁伤模型（局部节点失效 → 渐进倒塌）----
# 抗爆等级：brick 砖混 / rc 钢筋混凝土剪力墙
var mat_class := "brick"
const STRUCT_COLS := 4
const STRUCT_ROWS := 3
var _cell_dmg := PackedFloat32Array()
var _cell_breach := PackedByteArray()
var _cell_fail := PackedByteArray()
var _base_fail := 0
var _total_fail := 0
var _breach_root: Node3D = null
var _grade := 0
var _hole_mat: StandardMaterial3D = null
var _rebar_mat: StandardMaterial3D = null
# ---- 粉碎式解体（战地式可破坏物件）：物理碎块池 + 命中记忆 ----
static var _s_shards: Array = []
static var _s_phys_chunks: Array = []
const MAX_PHYS_CHUNKS := 170
static var _s_chunk_mat_cache: Dictionary = {}
var _last_hit_pos := Vector3.ZERO
var _has_hit_pos := false
var _used_fragments := false
var _fracture_rng := RandomNumberGenerator.new()


static func _pick_shard(rng: RandomNumberGenerator) -> Mesh:
	if _s_shards.is_empty():
		_s_shards = Fracture.unit_shards()
	return _s_shards[rng.randi() % _s_shards.size()]


static func _chunk_mat(col: Color) -> StandardMaterial3D:
	var k: String = "%0.2f_%0.2f_%0.2f" % [col.r, col.g, col.b]
	if _s_chunk_mat_cache.has(k):
		return _s_chunk_mat_cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.93
	m.metallic = 0.0
	m.metallic_specular = 0.15
	_s_chunk_mat_cache[k] = m
	return m


# 登记一个物理碎块；超出上限就把最老的碎块回收（避免连炸十几栋楼后 RigidBody 无限堆积）
static func _track_phys(rb: RigidBody3D) -> void:
	var alive: Array = []
	for x in _s_phys_chunks:
		if is_instance_valid(x):
			alive.append(x)
	_s_phys_chunks = alive
	while _s_phys_chunks.size() >= MAX_PHYS_CHUNKS:
		var old = _s_phys_chunks.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	_s_phys_chunks.append(rb)


func _ensure_struct() -> void:
	if _cell_dmg.size() > 0:
		return
	_cell_dmg.resize(4 * STRUCT_COLS * STRUCT_ROWS)
	_cell_breach.resize(4 * STRUCT_COLS * STRUCT_ROWS)
	_cell_fail.resize(4 * STRUCT_COLS * STRUCT_ROWS)


func _ready() -> void:
	add_to_group("buildings")
	set_physics_process(false)
	mat_class = "rc" if (kind == "tower" or height >= 22.0) else "brick"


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
	m.vertex_color_use_as_albedo = true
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
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.96
	_s_rubble_tints[k] = m
	return m


# ======================= 爆炸威力场结算 =======================
# 由 world.damage_buildings_at 调用：按 比例距离→峰值超压→分级→朝向/遮挡折减 计算这栋楼吃到的伤害
func apply_blast(bpos: Vector3, w_kg: float, nominal_dmg: float, from = null) -> void:
	if dead:
		return
	var hx: float = footprint.size.x * 0.5
	var hz: float = footprint.size.y * 0.5
	var x0: float = footprint.position.x - hx
	var z0: float = footprint.position.y - hz
	var x1: float = footprint.position.x + hx
	var z1: float = footprint.position.y + hz
	var q := Vector3(clampf(bpos.x, x0, x1), clampf(bpos.y, 0.0, height), clampf(bpos.z, z0, z1))
	var outside_x: bool = bpos.x < x0 or bpos.x > x1
	var outside_z: bool = bpos.z < z0 or bpos.z > z1
	var inside_xz: bool = not outside_x and not outside_z
	# 爆心在建筑正上方/内部：按屋面或最近墙面处理
	if inside_xz and bpos.y > height:
		q = Vector3(bpos.x, height, bpos.z)
	elif inside_xz:
		q = Vector3(bpos.x, clampf(bpos.y, 0.0, height), bpos.z)
	var to_b: Vector3 = bpos - q
	var r: float = maxf(to_b.length(), 0.7)
	# 墙面 / 屋面法线（朝向爆心一侧）
	var nrm := Vector3.ZERO
	if inside_xz:
		nrm = Vector3.UP if bpos.y > height else Vector3(to_b.x, 0.0, to_b.z).normalized() if Vector2(to_b.x, to_b.z).length() > 0.05 else Vector3.UP
	elif outside_x and (not outside_z or absf(bpos.x - clampf(bpos.x, x0, x1)) >= absf(bpos.z - clampf(bpos.z, z0, z1))):
		nrm = Vector3(1.0 if bpos.x > x1 else -1.0, 0.0, 0.0)
	elif outside_z:
		nrm = Vector3(0.0, 0.0, 1.0 if bpos.z > z1 else -1.0)
	if nrm == Vector3.ZERO:
		nrm = Vector3(to_b.x, 0.0, to_b.z).normalized()
	var dirb: Vector3 = (to_b / r) if to_b.length() > 0.001 else nrm
	var z: float = r / pow(maxf(w_kg, 0.02), 1.0 / 3.0)
	var dp: float = Blast.overpressure_mpa(z)
	var tp: float = Blast.duration_s(z, w_kg)
	var imp: float = Blast.impulse_mpa_s(dp, tp)
	var g: int = Blast.grade(dp, imp, mat_class)
	if g <= 0:
		return
	# 朝向系数：正对爆心的墙面 1.0，侧墙/背墙冲击波绕射后明显衰减
	var facing: float = clampf(nrm.dot(dirb), 0.0, 1.0)
	var exposure: float = lerpf(0.16, 1.0, facing)
	# 遮挡视线判定：爆心到墙面的直线上有别的建筑/掩体 → 冲击波被挡住大半
	if world != null and is_instance_valid(world) and world.is_inside_tree():
		var space := get_world_3d().direct_space_state
		if space != null:
			var from_p: Vector3 = bpos + Vector3(0.0, 0.35, 0.0)
			var to_p: Vector3 = q + nrm * 0.4 + Vector3(0.0, 0.25, 0.0)
			if from_p.distance_to(to_p) > 1.0:
				var rq := PhysicsRayQueryParameters3D.create(from_p, to_p)
				rq.collision_mask = 1
				rq.exclude = [get_rid()]
				var hh: Dictionary = space.intersect_ray(rq)
				if not hh.is_empty():
					var col = hh.get("collider")
					if col != self:
						var hd: float = from_p.distance_to(hh.get("position", from_p))
						if hd < from_p.distance_to(to_p) - 0.8:
							exposure *= 0.12
	# 超压越大伤害越高：以 0.18MPa×材料系数 为基准归一，上限 2.4 倍
	var mfac: float = 1.0 if mat_class == "brick" else 2.0
	var f: float = clampf(dp / (0.18 * mfac), 0.0, 2.4)
	# 冲量修正：长脉冲（大当量）累积损伤更重
	f *= clampf(1.0 + (imp - 0.006) * 18.0, 0.75, 1.25)
	var dmg: float = nominal_dmg * f * exposure / mfac
	if dmg < 4.0:
		return
	# 结构易损性：底部承重构件（柱/墙）更重要，高层局部破坏对整体稳定影响小
	var vuln: float = lerpf(1.25, 0.72, clampf(q.y / maxf(height, 1.0), 0.0, 1.0))
	take_damage(dmg * vuln, from, -dirb, q)


func _update_grade(from = null) -> void:
	var ratio: float = hp / maxf(max_hp, 1.0)
	var g: int = 1
	if ratio > 0.82:
		g = 1
	elif ratio > 0.60:
		g = 2
	elif ratio > 0.32:
		g = 3
	else:
		g = 4
	if g <= _grade:
		return
	_grade = g
	# 只有重度以上且是玩家一方造成的才播报，避免刷屏
	if g >= 3 and world != null and is_instance_valid(world) and world.has_method("feed_msg"):
		var ps: bool = false
		if from != null and is_instance_valid(from):
			if from == world.player:
				ps = true
			else:
				var dv = from.get("driver")
				if dv != null and dv == world.player:
					ps = true
			var ft = from.get("team")
			if ft != null and int(ft) == 0:
				ps = true
		if ps:
			world.feed_msg("%s %s" % [feed_name, Blast.grade_name(g)])


# ======================= 局部侵爆 / 节点失效 =======================
# 把每面墙按 4 跨 × 3 层分成结构节点；同一节点累计伤害到阈值先破洞、再局部垮塌，
# 底层承重节点失效足够多时触发整栋连续倒塌（连续倒塌机理）。
func _face_of(p: Vector3) -> Dictionary:
	var hx: float = footprint.size.x * 0.5
	var hz: float = footprint.size.y * 0.5
	var x0: float = footprint.position.x - hx
	var z0: float = footprint.position.y - hz
	var x1: float = footprint.position.x + hx
	var z1: float = footprint.position.y + hz
	var dl: float = absf(p.x - x0)
	var dr: float = absf(p.x - x1)
	var dn: float = absf(p.z - z0)
	var df: float = absf(p.z - z1)
	var best: float = dl
	var face: int = 0
	if dr < best:
		best = dr
		face = 1
	if dn < best:
		best = dn
		face = 2
	if df < best:
		best = df
		face = 3
	var nrm := Vector3.ZERO
	var along: float = 0.0
	var base: float = 0.0
	if face == 0:
		nrm = Vector3(-1, 0, 0)
		along = p.z - z0
		base = z0
	elif face == 1:
		nrm = Vector3(1, 0, 0)
		along = p.z - z0
		base = z0
	elif face == 2:
		nrm = Vector3(0, 0, -1)
		along = p.x - x0
		base = x0
	else:
		nrm = Vector3(0, 0, 1)
		along = p.x - x0
		base = x0
	var wlen: float = footprint.size.y if face < 2 else footprint.size.x
	return {"face": face, "nrm": nrm, "along": along, "wlen": wlen, "base": base}


func _register_hit(hit: Vector3, actual: float, from = null) -> void:
	_ensure_struct()
	var p: Vector3 = hit
	if p.y > height:
		p.y = height - 0.4
	if p.y < 0.0:
		p.y = 0.2
	var fi: Dictionary = _face_of(p)
	var face: int = int(fi.face)
	var wlen: float = float(fi.wlen)
	var col: int = clampi(int(clampf(float(fi.along) / maxf(wlen, 0.1), 0.0, 0.999) * float(STRUCT_COLS)), 0, STRUCT_COLS - 1)
	var row: int = clampi(int(clampf(p.y / maxf(height, 1.0), 0.0, 0.999) * float(STRUCT_ROWS)), 0, STRUCT_ROWS - 1)
	var idx: int = (face * STRUCT_COLS + col) * STRUCT_ROWS + row
	_cell_dmg[idx] += actual
	var breach_th: float = maxf(max_hp, 1.0) * 0.05
	var fail_th: float = maxf(max_hp, 1.0) * 0.2
	if _cell_fail[idx] == 0 and _cell_dmg[idx] >= fail_th:
		_cell_fail[idx] = 1
		_total_fail += 1
		if row == 0:
			_base_fail += 1
		_local_collapse(fi, col, row, from)
		# 底层承重节点在同面失效 ≥2 跨 或 全楼失效节点 ≥4 → 连续倒塌
		if (row == 0 and _base_fail >= 3) or _total_fail >= 5:
			_collapse(from)
		return
	if _cell_breach[idx] == 0 and _cell_dmg[idx] >= breach_th:
		_cell_breach[idx] = 1
		_local_collapse(fi, col, row, from, true)
	else:
		_impact_fx(actual)


func _ensure_breach_mats() -> void:
	if _hole_mat != null:
		return
	_hole_mat = StandardMaterial3D.new()
	_hole_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hole_mat.albedo_color = Color(0.035, 0.033, 0.03, 0.94)
	_hole_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rebar_mat = StandardMaterial3D.new()
	_rebar_mat.albedo_color = Color(0.26, 0.15, 0.09)
	_rebar_mat.roughness = 0.8


# small_only=true 只破洞（侵彻局部毁伤），false 为整格局部垮塌（大洞 + 残板 + 瓦砾 + 扬尘）
func _local_collapse(fi: Dictionary, col: int, row: int, from = null, small_only := false) -> void:
	if world == null or not is_instance_valid(world) or not world.is_inside_tree():
		return
	_ensure_res()
	_ensure_breach_mats()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()) + "_b" + str(col) + "_" + str(row))
	var nrm: Vector3 = fi.nrm
	var face: int = int(fi.face)
	var wlen: float = float(fi.wlen)
	var cell_w: float = wlen / float(STRUCT_COLS)
	var cell_h: float = height / float(STRUCT_ROWS)
	var sw: float = cell_w * (rng.randf_range(0.45, 0.68) if small_only else rng.randf_range(0.82, 0.96))
	var sh: float = cell_h * (rng.randf_range(0.32, 0.52) if small_only else rng.randf_range(0.78, 0.94))
	var along_c: float = float(fi.base) + (float(col) + 0.5) * cell_w
	var yc: float = (float(row) + 0.5) * cell_h
	var wp := Vector3.ZERO
	var hx: float = footprint.size.x * 0.5
	var hz: float = footprint.size.y * 0.5
	if face == 0:
		wp = Vector3(footprint.position.x - hx, yc, along_c)
	elif face == 1:
		wp = Vector3(footprint.position.x + hx, yc, along_c)
	elif face == 2:
		wp = Vector3(along_c, yc, footprint.position.y - hz)
	else:
		wp = Vector3(along_c, yc, footprint.position.y + hz)
	if _breach_root == null or not is_instance_valid(_breach_root):
		_breach_root = Node3D.new()
		_breach_root.name = "Breach_" + str(get_instance_id())
		world.add_child(_breach_root)
	# 真实三维破洞：随机撕裂轮廓 + 向内凹陷的洞壁 + 暗底（不再是贴墙一块黑平面）
	var h := MeshInstance3D.new()
	var hole_depth: float = 0.62 if small_only else 1.45
	rng.seed = hash(str(get_instance_id()) + "_h" + str(Time.get_ticks_usec()) + "_" + str(col) + "_" + str(row))
	h.mesh = Fracture.hole_mesh(rng, sw, sh, hole_depth, tint)
	h.material_override = Fracture.hole_material()
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.position = wp + nrm * 0.02
	match face:
		0: h.rotation.y = -PI * 0.5
		1: h.rotation.y = PI * 0.5
		2: h.rotation.y = PI
		_: h.rotation.y = 0.0
	_breach_root.add_child(h)
	# 洞口四周崩裂的砖块/混凝土碎块
	var along_dir := Vector3(1, 0, 0) if face < 2 else Vector3(0, 0, 1)
	var dm := _debris_mat_for(tint)
	var n_edge: int = 8 if small_only else 14
	for i in range(n_edge):
		var c := MeshInstance3D.new()
		c.mesh = _pick_shard(rng)
		c.material_override = dm if i % 3 != 0 else _s_rubble_mat
		var t: float = rng.randf_range(-0.5, 0.5)
		var on_v: bool = i % 2 == 0
		var ex: float = (sw * 0.5 + rng.randf_range(0.05, 0.5)) if on_v else t * sw
		var ey: float = t * sh if on_v else (sh * 0.5 + rng.randf_range(0.05, 0.45))
		if rng.randf() < 0.5:
			ey = -ey
		c.scale = Vector3(rng.randf_range(0.28, 0.85), rng.randf_range(0.18, 0.5), rng.randf_range(0.25, 0.7))
		c.position = wp + along_dir * ex + Vector3(0, ey, 0) + nrm * rng.randf_range(0.08, 0.3)
		c.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.6, 0.6), rng.randf_range(-0.5, 0.5))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_breach_root.add_child(c)
	# 外露钢筋（侵爆后典型破坏形貌）
	for i in range(3 if small_only else 6):
		var rb := MeshInstance3D.new()
		rb.mesh = _s_chunk
		rb.material_override = _rebar_mat
		rb.scale = Vector3(0.035, 0.035, rng.randf_range(0.5, 1.3))
		rb.position = wp + along_dir * rng.randf_range(-0.42, 0.42) * sw + Vector3(0, rng.randf_range(-0.4, 0.4) * sh, 0) + nrm * 0.35
		rb.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.9, 0.9), rng.randf_range(-0.4, 0.4))
		rb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_breach_root.add_child(rb)
	if not small_only:
		# 残留的楼板 / 梁（压在洞口下沿）
		for i in range(2):
			var sl := MeshInstance3D.new()
			sl.mesh = _pick_shard(rng)
			sl.material_override = dm
			sl.scale = Vector3(sw * rng.randf_range(0.7, 1.0), 0.22, rng.randf_range(0.7, 1.3))
			sl.position = wp + Vector3(0, -sh * 0.5 + 0.12 + float(i) * 0.3, 0) - nrm * rng.randf_range(0.1, 0.5)
			sl.rotation = Vector3(rng.randf_range(-0.15, 0.15), 0.0, rng.randf_range(-0.2, 0.2))
			sl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_breach_root.add_child(sl)
		# 墙脚瓦砾堆（沿墙根散开的碎块）
		for i in range(7):
			var rb2 := MeshInstance3D.new()
			rb2.mesh = _pick_shard(rng)
			rb2.material_override = _rubble_mat_for(tint) if i % 2 == 0 else dm
			rb2.scale = Vector3(rng.randf_range(0.6, 1.8), rng.randf_range(0.3, 0.8), rng.randf_range(0.5, 1.5))
			var off: float = rng.randf_range(-0.6, 0.6) * cell_w
			rb2.position = Vector3(wp.x, rb2.scale.y * 0.42, wp.z) + along_dir * off + nrm * rng.randf_range(0.4, 1.6)
			rb2.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, TAU), rng.randf_range(-0.3, 0.3))
			_breach_root.add_child(rb2)
	# 局部塌落碎块抛射 + 尘团
	var cnt: int = 4 if small_only else 12
	for i in range(cnt):
		var c2 := MeshInstance3D.new()
		c2.mesh = _pick_shard(rng)
		c2.material_override = dm
		c2.scale = Vector3(rng.randf_range(0.25, 0.7), rng.randf_range(0.15, 0.4), rng.randf_range(0.25, 0.6))
		var p0: Vector3 = wp + along_dir * rng.randf_range(-0.4, 0.4) * sw + Vector3(0, rng.randf_range(-0.4, 0.4) * sh, 0) + nrm * 0.25
		c2.position = p0
		world.add_child(c2)
		var outv: Vector3 = nrm * rng.randf_range(1.5, 4.5) + Vector3(0, rng.randf_range(0.5, 2.5), 0)
		var ground_y: float = 0.18
		var tw := c2.create_tween()
		tw.tween_property(c2, "position", p0 + outv, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(c2, "position", Vector3(p0.x + outv.x * 1.4, ground_y, p0.z + outv.z * 1.4), 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_interval(4.0)
		tw.tween_callback(c2.queue_free)
	for i in range(2 if small_only else 4):
		var p := MeshInstance3D.new()
		p.mesh = _s_mesh
		p.material_override = _dust_mat_for(tint, 0.5)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pp: Vector3 = wp + nrm * 0.5 + along_dir * rng.randf_range(-0.3, 0.3) * sw
		p.position = pp
		p.scale = Vector3.ONE * rng.randf_range(1.0, 1.8)
		world.add_child(p)
		var tw2 := p.create_tween()
		tw2.set_parallel(true)
		tw2.tween_property(p, "position", pp + nrm * rng.randf_range(1.0, 2.5) + Vector3(0, rng.randf_range(1.0, 2.5), 0), 1.1)
		tw2.tween_property(p, "scale", Vector3.ONE * rng.randf_range(3.0, 4.4), 1.1)
		tw2.tween_property(p, "transparency", 1.0, 1.2)
		tw2.set_parallel(false)
		tw2.tween_callback(p.queue_free)


# ======================= 粉碎式解体（物理碎块） =======================
# 生成一个真正受重力的物理碎块：初始冻结在楼体原位 → 延迟后解冻获得初速度 → 落地碰撞翻滚 → 静止冻结保留成废墟。
func _spawn_phys_chunk(mesh: Mesh, mat: Material, pos: Vector3, size: Vector3, rot: Vector3, vel: Vector3, spin: Vector3, delay: float, settle := 8.5) -> RigidBody3D:
	if world == null or not is_instance_valid(world) or not world.is_inside_tree():
		return null
	var rb := RigidBody3D.new()
	rb.mass = clampf(size.x * size.y * size.z * 2.2, 12.0, 1200.0)
	rb.freeze = true
	rb.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	rb.linear_damp = 0.06
	rb.angular_damp = 0.3
	var pm := PhysicsMaterial.new()
	pm.friction = 0.88
	pm.bounce = 0.06
	rb.physics_material_override = pm
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.scale = size
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	rb.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(maxf(size.x * 0.86, 0.1), maxf(size.y * 0.86, 0.1), maxf(size.z * 0.86, 0.1))
	cs.shape = bs
	rb.add_child(cs)
	world.add_child(rb)
	rb.global_position = pos
	rb.rotation = rot
	_track_phys(rb)
	var tw := rb.create_tween()
	tw.tween_interval(maxf(delay, 0.02))
	tw.tween_callback(func():
		if is_instance_valid(rb):
			rb.freeze = false
			rb.linear_velocity = vel
			rb.angular_velocity = spin
	)
	tw.tween_interval(settle)
	tw.tween_callback(func():
		if is_instance_valid(rb):
			rb.freeze = true
			rb.linear_velocity = Vector3.ZERO
			rb.angular_velocity = Vector3.ZERO
	)
	return rb


# 整栋解体：把楼按 楼层×开间 预切成真实碎块（墙板 + 楼板），自下而上逐层脱开坠落，
# 受爆炸方向推动向反方向倾倒，落地碰撞后堆成锯齿废墟——每块形状/速度/翻滚都随机，每次塌法不一样。
func _collapse_fragments(from = null) -> void:
	if world == null or not is_instance_valid(world) or not world.is_inside_tree():
		return
	_used_fragments = true
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()) + "_frag" + str(Time.get_ticks_usec()))
	var cx: float = footprint.position.x
	var cz: float = footprint.position.y
	var fw: float = footprint.size.x
	var fd: float = footprint.size.y
	var H: float = height
	# 立刻隐藏原来的整块楼体（不再让它整体压扁缩放）
	for v in visuals:
		if is_instance_valid(v) and v is Node3D:
			(v as Node3D).visible = false
	# 爆炸推力方向：从爆心指向楼中心，上方楼层倒得更远
	var push := Vector3.ZERO
	if _has_hit_pos:
		push = Vector3(cx - _last_hit_pos.x, 0.0, cz - _last_hit_pos.z)
	if push.length() < 1.5:
		var a: float = rng.randf_range(0.0, TAU)
		push = Vector3(cos(a), 0.0, sin(a))
	push = push.normalized()
	# 开间：每面最多 2 跨；层数按目标碎块数 ≈40 切
	var nbx: int = clampi(int(round(fw / 6.5)), 1, 2)
	var nbz: int = clampi(int(round(fd / 6.5)), 1, 2)
	var per_floor: int = 2 * nbx + 2 * nbz + 1
	var nf: int = clampi(int(round(H / 3.3)), 2, 8)
	nf = clampi(nf, 2, maxi(2, int(44.0 / float(per_floor))))
	var fh: float = H / float(nf)
	var wall_t: float = 0.34
	var slab_t: float = 0.30
	var base_col: Color = tint.lerp(Color(0.60, 0.58, 0.54), 0.35)
	var wall_mat_a: StandardMaterial3D = _chunk_mat(base_col)
	var wall_mat_b: StandardMaterial3D = _chunk_mat(base_col.darkened(0.14))
	var slab_mat: StandardMaterial3D = _chunk_mat(Color(0.44, 0.43, 0.41).lerp(base_col, 0.22))
	var shards: Array = Fracture.unit_shards()
	if _s_shards.is_empty():
		_s_shards = shards
	# 先按层收集，底层的先建（先落地形成堆，上层再砸上去）
	for fi in range(nf):
		var yc: float = (float(fi) + 0.5) * fh
		var y0: float = float(fi) * fh
		var delay0: float = float(fi) * 0.085 + rng.randf_range(0.0, 0.035)
		var lean: float = lerpf(0.30, 1.0, float(fi) / float(maxf(nf - 1, 1)))
		var hvel: Vector3 = push * rng.randf_range(0.9, 3.0) * lean
		# 前后墙（±Z）
		var bay_wx: float = fw / float(nbx)
		for bx in range(nbx):
			for sgn in [-1.0, 1.0]:
				var sz := Vector3(bay_wx * rng.randf_range(0.84, 0.99), fh * rng.randf_range(0.80, 0.97), wall_t)
				var p := Vector3(cx - fw * 0.5 + (float(bx) + 0.5) * bay_wx + rng.randf_range(-0.15, 0.15) * bay_wx, yc, cz + sgn * (fd * 0.5 - wall_t * 0.5))
				var outv := Vector3(0.0, 0.0, sgn * rng.randf_range(0.5, 3.0))
				var v: Vector3 = hvel + outv + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.5, 0.4), 0.0)
				var w := Vector3(sgn * rng.randf_range(0.3, 1.5), rng.randf_range(-0.7, 0.7), rng.randf_range(-1.7, 1.7))
				_spawn_phys_chunk(shards[rng.randi() % shards.size()], wall_mat_a if rng.randf() < 0.62 else wall_mat_b, p, sz, Vector3.ZERO, v, w, delay0 + rng.randf_range(0.0, 0.06))
		# 左右墙（±X）
		var bay_wz: float = fd / float(nbz)
		for bz in range(nbz):
			for sgn in [-1.0, 1.0]:
				var sz2 := Vector3(wall_t, fh * rng.randf_range(0.80, 0.97), bay_wz * rng.randf_range(0.84, 0.99))
				var p2 := Vector3(cx + sgn * (fw * 0.5 - wall_t * 0.5), yc, cz - fd * 0.5 + (float(bz) + 0.5) * bay_wz + rng.randf_range(-0.15, 0.15) * bay_wz)
				var outv2 := Vector3(sgn * rng.randf_range(0.5, 3.0), 0.0, 0.0)
				var v2: Vector3 = hvel + outv2 + Vector3(0.0, rng.randf_range(-0.5, 0.4), rng.randf_range(-0.4, 0.4))
				var w2 := Vector3(rng.randf_range(-1.7, 1.7), rng.randf_range(-0.7, 0.7), sgn * rng.randf_range(0.3, 1.5))
				_spawn_phys_chunk(shards[rng.randi() % shards.size()], wall_mat_a if rng.randf() < 0.62 else wall_mat_b, p2, sz2, Vector3.ZERO, v2, w2, delay0 + rng.randf_range(0.0, 0.06))
		# 本层楼板整块（砸下来压在碎墙堆上）
		var slab_sz := Vector3(fw * rng.randf_range(0.86, 0.96), slab_t, fd * rng.randf_range(0.86, 0.96))
		var slab_p := Vector3(cx + rng.randf_range(-0.25, 0.25), y0 + slab_t * 0.55, cz + rng.randf_range(-0.25, 0.25))
		var sv: Vector3 = hvel * 0.35 + Vector3(0.0, rng.randf_range(-1.2, 0.2), 0.0)
		var sw2 := Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(-0.4, 0.4), rng.randf_range(-0.7, 0.7))
		_spawn_phys_chunk(shards[rng.randi() % shards.size()], slab_mat, slab_p, slab_sz, Vector3.ZERO, sv, sw2, delay0 + 0.02)
		# 这一层塌落时扬起的楼层尘团
		_floor_dust(yc, fh, delay0)


# 每层塌落时的一圈尘团（带 0.3~0.6s 延迟，配合楼层碎块落地）
func _floor_dust(yc: float, fh: float, delay: float) -> void:
	if world == null or not is_instance_valid(world):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()) + "_fd" + str(Time.get_ticks_usec()) + str(int(yc * 10.0)))
	var cx: float = footprint.position.x
	var cz: float = footprint.position.y
	var fw: float = footprint.size.x
	var fd: float = footprint.size.y
	var puffs: int = 5
	for i in range(puffs):
		var p := MeshInstance3D.new()
		p.mesh = _s_mesh
		p.material_override = _dust_mat_for(tint, 0.42)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var px: float = cx + rng.randf_range(-0.55, 0.55) * fw
		var pz: float = cz + rng.randf_range(-0.55, 0.55) * fd
		var py: float = clampf(yc + rng.randf_range(-0.4, 0.4) * fh, 0.6, height)
		p.position = Vector3(px, py, pz)
		p.scale = Vector3.ONE * 0.05
		p.visible = false
		world.add_child(p)
		var s0: float = rng.randf_range(1.6, 2.6) * clampf(fh / 3.2, 0.8, 1.8)
		var tw := p.create_tween()
		tw.tween_interval(delay + rng.randf_range(0.0, 0.12))
		tw.tween_callback(func():
			if is_instance_valid(p):
				p.visible = true
				p.scale = Vector3.ONE * s0
		)
		tw.set_parallel(true)
		tw.tween_property(p, "scale", Vector3.ONE * s0 * rng.randf_range(2.0, 3.0), 1.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(p, "position", Vector3(px + rng.randf_range(-2.5, 2.5), py + rng.randf_range(0.8, 2.6), pz + rng.randf_range(-2.5, 2.5)), 1.9)
		tw.tween_property(p, "transparency", 1.0, 2.0)
		tw.set_parallel(false)
		tw.tween_callback(p.queue_free)


func take_damage(dmg: float, from = null, _dir := Vector3.ZERO, hit: Variant = null) -> void:
	if dead:
		return
	# 小口径子弹对混凝土衰减很大，炮弹 / 航弹 / 手雷接近全额
	var k: float = 0.3 if dmg < 60.0 else 0.85
	var actual: float = dmg * k
	hp -= actual
	last_hit_by = from
	_smoke_t = minf(_smoke_t, 0.04)
	set_physics_process(true)
	if dmg >= 40.0 and hp > 0.0 and world != null and is_instance_valid(world) and world.is_inside_tree():
		if hit is Vector3:
			_last_hit_pos = hit
			_has_hit_pos = true
			_register_hit(hit, actual, from)
		else:
			_impact_fx(dmg)
	else:
		if hit is Vector3:
			_last_hit_pos = hit
			_has_hit_pos = true
	if hp <= 0.0:
		_collapse(from)
	else:
		_update_grade(from)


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
	_grade = 4
	# 整栋塌了：之前炸出的局部破洞由整体废墟接管
	if _breach_root != null and is_instance_valid(_breach_root):
		_breach_root.queue_free()
		_breach_root = null
	collision_layer = 0
	collision_mask = 0
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	_ensure_res()
	# 1) 粉碎式解体：整栋楼切成物理碎块逐层脱开坠落（不再是整块楼体一起缩小压扁）
	_collapse_fragments(from)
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
	if _used_fragments:
		n = clampi(n / 2, 5, 12)
	for i in range(n):
		var c := MeshInstance3D.new()
		c.mesh = _pick_shard(rng)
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
	# 中央废墟堆（粉碎式解体时物理碎块自己会堆成废墟，这里只垫一层矮土包填缝）
	var rmat := _rubble_mat_for(tint)
	var m := MeshInstance3D.new()
	m.mesh = _s_mesh
	m.material_override = rmat
	var rr: float = minf(fw, fd) * (0.78 if _used_fragments else 0.88)
	m.scale = Vector3(rr, maxf(height * (0.045 if _used_fragments else 0.14), 0.5) * 2.0, rr)
	m.position = Vector3(cx, maxf(height * (0.02 if _used_fragments else 0.08), 0.2), cz)
	root.add_child(m)
	# 残存的断墙：让废墟看得出是塌了的楼而不是土包
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(get_instance_id()))
	var stubs: int = clampi(int((fw + fd) * 0.14), 4, 9)
	if _used_fragments:
		stubs = clampi(stubs / 2, 2, 4)
	for i in range(stubs):
		var sw: float = rng.randf_range(1.8, 4.2)
		var sh: float = rng.randf_range(0.16, 0.42) * height
		var s := MeshInstance3D.new()
		s.mesh = _pick_shard(rng) if _used_fragments else _s_chunk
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
	# 碎块（粉碎式解体已有物理碎块，这里只补充少量小碎渣）
	var chunks: int = clampi(int(fw * fd * 0.012), 8, 22)
	if _used_fragments:
		chunks = clampi(chunks / 3, 3, 7)
	for i in range(chunks):
		var c := MeshInstance3D.new()
		c.mesh = _pick_shard(rng) if _used_fragments else _s_chunk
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