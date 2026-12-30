class_name FractureKit
extends RefCounted

# 建筑粉碎式解体工具：生成不规则碎片网格（碎块 / 墙皮 / 楼板）和带进深的真实三维破洞（不是平贴黑片）。
# 所有函数都是纯几何生成，随机种子由调用方给，保证同一发炸弹每次崩出来的形状都不同。


class MB:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()

	func tri(a: Vector3, b: Vector3, d: Vector3, col: Color) -> void:
		var nn: Vector3 = (b - a).cross(d - a)
		if nn.length_squared() < 1e-10:
			return
		nn = nn.normalized()
		v.append(a); v.append(b); v.append(d)
		n.append(nn); n.append(nn); n.append(nn)
		c.append(col); c.append(col); c.append(col)

	func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, col: Color) -> void:
		tri(a, b, d, col)
		tri(a, d, e, col)

	func commit() -> ArrayMesh:
		var m := ArrayMesh.new()
		if v.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


static var _unit_shards: Array = []
static var _hole_mat: StandardMaterial3D = null


static func hole_material() -> StandardMaterial3D:
	if _hole_mat == null:
		_hole_mat = StandardMaterial3D.new()
		_hole_mat.vertex_color_use_as_albedo = true
		_hole_mat.roughness = 1.0
		_hole_mat.metallic = 0.0
		_hole_mat.metallic_specular = 0.1
		_hole_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _hole_mat


# 单位碎块（约 1m 见方的不规则棱柱，顶点色用于乘材质色）——共 8 种形状，命中时随机挑一个再拉伸缩放
static func unit_shards() -> Array:
	if _unit_shards.size() > 0:
		return _unit_shards
	for k in range(8):
		var rng := RandomNumberGenerator.new()
		rng.seed = 90210 + k * 7919
		_unit_shards.append(shard_mesh(rng, 1.0, 0.62, 0.86, Color(1, 1, 1)))
	return _unit_shards


# 不规则棱柱碎块：俯视多边形随机半径（5~8 边）+ 上下厚度，逐面平法线，棱角分明
static func shard_mesh(rng: RandomNumberGenerator, sx: float, sy: float, sz: float, col: Color) -> ArrayMesh:
	var mb := MB.new()
	var n: int = rng.randi_range(5, 8)
	var poly := PackedVector2Array()
	for i in n:
		var ang: float = TAU * (float(i) + rng.randf_range(-0.28, 0.28)) / float(n)
		var r: float = rng.randf_range(0.62, 1.0)
		poly.append(Vector2(cos(ang) * sx * 0.5 * r, sin(ang) * sz * 0.5 * r))
	# 顶面稍微错位收缩，看起来像掰断的
	var top_off := Vector2(rng.randf_range(-0.08, 0.08) * sx, rng.randf_range(-0.08, 0.08) * sz)
	var top_k: float = rng.randf_range(0.78, 0.98)
	var yb: float = -sy * 0.5
	var yt: float = sy * 0.5
	var col_d: Color = col.darkened(0.28)
	var col_t: Color = col.lightened(0.06)
	var bot := PackedVector3Array()
	var top := PackedVector3Array()
	for i in n:
		bot.append(Vector3(poly[i].x, yb + rng.randf_range(-0.06, 0.06) * sy, poly[i].y))
		top.append(Vector3(poly[i].x * top_k + top_off.x, yt + rng.randf_range(-0.1, 0.1) * sy, poly[i].y * top_k + top_off.y))
	# 侧面
	for i in n:
		var j: int = (i + 1) % n
		var shade: float = rng.randf_range(0.82, 1.04)
		mb.quad(bot[i], bot[j], top[j], top[i], Color(col.r * shade, col.g * shade, col.b * shade))
	# 顶 / 底面三角化
	var tri := Geometry2D.triangulate_polygon(poly)
	if tri.size() >= 3:
		for k in range(0, tri.size(), 3):
			var i0: int = tri[k]
			var i1: int = tri[k + 1]
			var i2: int = tri[k + 2]
			mb.tri(top[i0], top[i1], top[i2], col_t)
			mb.tri(bot[i2], bot[i1], bot[i0], col_d)
	else:
		for i in range(1, n - 1):
			mb.tri(top[0], top[i], top[i + 1], col_t)
			mb.tri(bot[i + 1], bot[i], bot[0], col_d)
	return mb.commit()


# 真实三维破洞（局部坐标：X 沿墙宽、Y 沿墙高、Z 朝墙外；墙外皮在 z=0）
# 结构：外层崩裂圈（浅色新鲜断面）→ 撕裂洞缘向内凹陷的洞壁（越深越黑）→ 深处的室内暗底；
# 每次随机 11~15 边形撕裂轮廓 + 随机进深 + 随机椭圆度，不会有两个一样的洞。
static func hole_mesh(rng: RandomNumberGenerator, sw: float, sh: float, depth: float, tint: Color) -> ArrayMesh:
	var mb := MB.new()
	var n: int = rng.randi_range(11, 15)
	var rx: float = sw * rng.randf_range(0.17, 0.25)
	var ry: float = sh * rng.randf_range(0.24, 0.34)
	var rim_rx: float = minf(sw * 0.44, rx * rng.randf_range(1.32, 1.58))
	var rim_ry: float = minf(sh * 0.44, ry * rng.randf_range(1.32, 1.58))
	var rot0: float = rng.randf_range(0.0, TAU)
	var fresh: Color = tint.lerp(Color(0.82, 0.79, 0.74), 0.55).lightened(0.30)
	var mid: Color = tint.darkened(0.25).lerp(Color(0.20, 0.19, 0.18), 0.45)
	var deep: Color = Color(0.05, 0.047, 0.043)
	var r_open := PackedVector3Array()
	var r_mid := PackedVector3Array()
	var r_deep := PackedVector3Array()
	var r_rim := PackedVector3Array()
	for i in n:
		var ang: float = TAU * float(i) / float(n) + rot0
		var jit: float = rng.randf_range(0.66, 1.22)
		var c: float = cos(ang)
		var s: float = sin(ang)
		# 洞口：椭圆 + 尖齿
		r_open.append(Vector3(c * rx * jit, s * ry * (1.0 + rng.randf_range(-0.16, 0.22)), 0.0))
		# 崩裂圈外沿（在墙皮上，比洞口大 1.4~1.7 倍，锯齿更狠）
		var j2: float = rng.randf_range(0.82, 1.28)
		r_rim.append(Vector3(c * rim_rx * j2, s * rim_ry * (1.0 + rng.randf_range(-0.2, 0.25)), 0.045))
		# 洞壁中段（内收）
		r_mid.append(Vector3(c * rx * jit * rng.randf_range(0.66, 0.86), s * ry * rng.randf_range(0.64, 0.86), -depth * rng.randf_range(0.45, 0.62)))
		# 洞壁深处（更黑）
		r_deep.append(Vector3(c * rx * rng.randf_range(0.30, 0.46), s * ry * rng.randf_range(0.28, 0.46), -depth + rng.randf_range(-0.08, 0.12) * depth))
	# 墙皮崩裂圈（朝外，亮色新鲜断面）
	for i in n:
		var j: int = (i + 1) % n
		mb.quad(r_rim[i], r_rim[j], r_open[j], r_open[i], fresh.darkened(rng.randf_range(0.0, 0.10)))
	# 洞壁两段 + 暗底
	var cap_c := Vector3(rng.randf_range(-0.08, 0.08) * rx, rng.randf_range(-0.08, 0.08) * ry, -depth * 1.06)
	for i in n:
		var j: int = (i + 1) % n
		mb.quad(r_open[i], r_open[j], r_mid[j], r_mid[i], mid.lerp(fresh, 0.25))
		mb.quad(r_mid[i], r_mid[j], r_deep[j], r_deep[i], deep.lightened(0.06).lerp(mid, 0.35))
		mb.tri(r_deep[i], r_deep[j], cap_c, deep)
	# 洞底露出的一点室内楼板/断梁（浅灰，增加纵深层次）
	if depth > 0.7:
		var fy: float = -ry * rng.randf_range(0.35, 0.6)
		var fw2: float = rx * rng.randf_range(0.35, 0.55)
		var z0: float = -depth * 0.55
		var z1: float = -depth * 0.95
		var slab_col := Color(0.26, 0.25, 0.24)
		mb.quad(Vector3(-fw2, fy, z0), Vector3(fw2, fy, z0), Vector3(fw2 * 0.85, fy - ry * 0.06, z1), Vector3(-fw2 * 0.85, fy - ry * 0.08, z1), slab_col)
	return mb.commit()
