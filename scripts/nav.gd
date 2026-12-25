class_name NavGrid
extends RefCounted

var size: float
var cell: float
var n: int
var n2: int
var floors := 1
var floor_y: Array = [0.0]
var floor_h := 1.0
var blocked: PackedByteArray
var comp: PackedInt32Array
var half: float
var last_expansions := 0
var _cache_goal := -1
var _cache_t := 0
var _cache_path: Array = []
var _stairs: Dictionary = {}

const DIRS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)
]
const H_W := 4.0
const STAIR_COST := 7.0


# obstacles: Rect2(中心, 尺寸)，只挡地面层
# obstacles3: [Rect2(中心, 尺寸), y0, y1, pad]，按高度区间挡对应楼层
# stairs_spec: [下层楼层号, 下端点 Vector3, 上端点 Vector3]
# holes_spec: [Rect2(中心, 尺寸), [楼层号...]]，这些楼层在该矩形里的格子直接封死（楼梯井）
# floor_regions: [Rect2(中心, 尺寸), 楼层号]，高层只有这些楼板范围内才可走
func _init(map_size: float, cell_size: float, obstacles: Array, obstacles3: Array = [], stairs_spec: Array = [], holes_spec: Array = [], p_floors := 1, p_floor_y: Array = [0.0], floor_regions: Array = [], p_comps := true) -> void:
	size = map_size
	cell = cell_size
	half = map_size * 0.5
	n = int(ceil(map_size / cell_size))
	n2 = n * n
	floors = maxi(1, p_floors)
	floor_y = p_floor_y
	if floor_y.size() < floors:
		floor_y = [0.0]
		floors = 1
	floor_h = float(floor_y[1]) if floors > 1 else 1.0
	blocked = PackedByteArray()
	blocked.resize(floors * n2)
	blocked.fill(0)
	# 高层默认全是空的，只在楼板范围内放行
	for f in range(1, floors):
		for i in range(f * n2, (f + 1) * n2):
			blocked[i] = 1
	# 地面障碍：只挡一层
	for r in obstacles:
		_fill_rect(0, r, 0.6, 1)
	for fr in floor_regions:
		var ff: int = int(fr[1])
		if ff >= 1 and ff < floors:
			_fill_rect(ff, fr[0], 0.0, 0)
	for o in obstacles3:
		var r3: Rect2 = o[0]
		var oy0: float = float(o[1])
		var oy1: float = float(o[2])
		var pd: float = float(o[3]) if o.size() > 3 else 0.6
		for f in range(floors):
			var lo: float = float(floor_y[f]) + 0.15
			var hi: float = float(floor_y[f]) + 1.9
			if oy1 <= lo or oy0 >= hi:
				continue
			_fill_rect(f, r3, pd, 1)
	for hl in holes_spec:
		var rh: Rect2 = hl[0]
		for fh in hl[1]:
			_fill_rect(int(fh), rh, 0.0, 1)
	for st in stairs_spec:
		var f: int = int(st[0])
		if f + 1 >= floors:
			continue
		var cb: Vector2i = cell_of(st[1])
		var ct: Vector2i = cell_of(st[2])
		if not is_free(cb, f):
			cb = nearest_free(cb, f)
		if not is_free(ct, f + 1):
			ct = nearest_free(ct, f + 1)
		if cb.x < 0 or ct.x < 0:
			continue
		var b_id: int = f * n2 + cb.y * n + cb.x
		var t_id: int = (f + 1) * n2 + ct.y * n + ct.x
		if not _stairs.has(b_id):
			_stairs[b_id] = []
		_stairs[b_id].append(t_id)
		if not _stairs.has(t_id):
			_stairs[t_id] = []
		_stairs[t_id].append(b_id)
	if p_comps:
		_build_components()
	else:
		comp = PackedInt32Array()


func _fill_rect(f: int, r: Rect2, pad: float, val := 1) -> void:
	var x0: float = r.position.x - r.size.x * 0.5 - pad
	var x1: float = r.position.x + r.size.x * 0.5 + pad
	var z0: float = r.position.y - r.size.y * 0.5 - pad
	var z1: float = r.position.y + r.size.y * 0.5 + pad
	var i0: int = int(ceil((x0 + half) / cell - 0.5))
	var i1: int = int(floor((x1 + half) / cell - 0.5))
	var j0: int = int(ceil((z0 + half) / cell - 0.5))
	var j1: int = int(floor((z1 + half) / cell - 0.5))
	i0 = maxi(0, i0)
	j0 = maxi(0, j0)
	i1 = mini(n - 1, i1)
	j1 = mini(n - 1, j1)
	var base: int = f * n2
	for cz in range(j0, j1 + 1):
		var row: int = base + cz * n
		for cx in range(i0, i1 + 1):
			blocked[row + cx] = val


# 建筑被摧毁后动态开路：把矩形覆盖到的第 f 层格子恢复为可通行
func open_rect(f: int, r: Rect2, pad: float = 0.0) -> void:
	if f < 0 or f >= floors:
		return
	_fill_rect(f, r, pad, 0)


# 整栋楼塌成废墟：从第 f 层起全部封死（不复存在）
func seal_above(f: int) -> void:
	var all := Rect2(0.0, 0.0, float(size) * 2.0, float(size) * 2.0)
	for fl in range(maxi(f, 0), floors):
		_fill_rect(fl, all, 0.0, 1)


# 地形改动后清掉缓存：comp 清空后 find_path 会跳过多连通区比较，直接走格子搜索
func invalidate_nav() -> void:
	comp = PackedInt32Array()
	_cache_goal = -1
	_cache_path.clear()


func floor_at(y: float) -> int:
	if floors <= 1:
		return 0
	return clampi(int(round(y / floor_h)), 0, floors - 1)


# 预先把可通行格子按连通区域编号（含楼梯上下连通）；
# 寻路时先比较区域号，目标不可达就地返回。
func _build_components() -> void:
	comp = PackedInt32Array()
	comp.resize(floors * n2)
	comp.fill(-1)
	var stack := PackedInt32Array()
	var cid := 0
	for i in range(floors * n2):
		if blocked[i] == 1 or comp[i] != -1:
			continue
		comp[i] = cid
		stack.append(i)
		while stack.size() > 0:
			var ci: int = stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			var f: int = ci / n2
			var li: int = ci - f * n2
			var cx: int = li % n
			var cz: int = li / n
			var fbase: int = f * n2
			for dz in range(-1, 2):
				var nz: int = cz + dz
				if nz < 0 or nz >= n:
					continue
				for dx in range(-1, 2):
					if dx == 0 and dz == 0:
						continue
					var nx: int = cx + dx
					if nx < 0 or nx >= n:
						continue
					var ni: int = fbase + nz * n + nx
					if blocked[ni] == 1 or comp[ni] != -1:
						continue
					comp[ni] = cid
					stack.append(ni)
			if _stairs.has(ci):
				for tj in _stairs[ci]:
					if comp[tj] == -1:
						comp[tj] = cid
						stack.append(tj)
		cid += 1


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(
		int(clamp(floor((p.x + half) / cell), 0.0, n - 1.0)),
		int(clamp(floor((p.z + half) / cell), 0.0, n - 1.0))
	)


func center(c: Vector2i, f := 0) -> Vector3:
	return Vector3((c.x + 0.5) * cell - half, float(floor_y[clampi(f, 0, floors - 1)]), (c.y + 0.5) * cell - half)


func is_free(c: Vector2i, f := 0) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= n or c.y >= n:
		return false
	if f < 0 or f >= floors:
		return false
	return blocked[f * n2 + c.y * n + c.x] == 0


func nearest_free(c: Vector2i, f := 0) -> Vector2i:
	if is_free(c, f):
		return c
	for r in range(1, 14):
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if abs(dx) != r and abs(dz) != r:
					continue
				var q := Vector2i(c.x + dx, c.y + dz)
				if is_free(q, f):
					return q
	return Vector2i(-1, -1)


func find_path(a: Vector3, b: Vector3) -> Array:
	var sf: int = floor_at(a.y)
	var gf: int = floor_at(b.y)
	var start := cell_of(a)
	var goal := cell_of(b)
	if not is_free(goal, gf):
		goal = nearest_free(goal, gf)
	if goal.x < 0:
		return []
	if not is_free(start, sf):
		start = nearest_free(start, sf)
		if start.x < 0:
			return []
	if start == goal and sf == gf:
		return [b]
	# 首尾都在地面层时只搜索地面网格，大地图上省掉大量楼层内存与时间
	var ground_only: bool = floors > 1 and sf == 0 and gf == 0
	var si: int = start.y * n + start.x if ground_only else sf * n2 + start.y * n + start.x
	var gi: int = goal.y * n + goal.x if ground_only else gf * n2 + goal.y * n + goal.x
	if comp.size() == floors * n2:
		var csi: int = sf * n2 + start.y * n + start.x
		var cgi: int = gf * n2 + goal.y * n + goal.x
		if comp[csi] != comp[cgi]:
			return []

	# 同目标短时间缓存：一群士兵去同一个去处时，第一个算完，后面的直接接驳
	if _cache_goal == gi and Time.get_ticks_msec() - _cache_t < 6000 and _cache_path.size() > 0:
		var cands: Array = []
		for i in range(_cache_path.size()):
			var wp: Vector3 = _cache_path[i]
			if floor_at(wp.y) != sf:
				continue
			var dd: float = absf(wp.x - a.x) + absf(wp.z - a.z)
			if dd <= 14.0:
				cands.append(Vector2(dd, float(i)))
		cands.sort()
		var tries: int = mini(cands.size(), 8)
		for k in range(tries):
			var idx: int = int(cands[k].y)
			if _line_free(a, _cache_path[idx], sf):
				var spliced: Array = []
				for i in range(idx, _cache_path.size()):
					spliced.append(_cache_path[i])
				if spliced.size() > 0:
					return spliced

	var total: int = n2 if ground_only else floors * n2
	var open: Array = []
	var came := PackedInt32Array()
	came.resize(total)
	came.fill(-1)
	var gs := PackedFloat32Array()
	gs.resize(total)
	gs.fill(1e20)
	gs[si] = 0.0
	var closed := PackedByteArray()
	closed.resize(total)
	_heap_push(open, Vector3(_h(start, goal), 0.0, float(si)))
	var found := -1
	var guard := 0
	while open.size() > 0 and guard < 300000:
		guard += 1
		var top: Vector3 = _heap_pop(open)
		var ci := int(top.z)
		if closed[ci] == 1:
			continue
		closed[ci] = 1
		if ci == gi:
			found = ci
			break
		var cf: int = 0 if ground_only else ci / n2
		var li: int = ci if ground_only else ci - cf * n2
		var cx: int = li % n
		var cz: int = li / n
		var fbase: int = 0 if ground_only else cf * n2
		var gci: float = gs[ci]
		for d: Vector2i in DIRS:
			var nx: int = cx + d.x
			var nz: int = cz + d.y
			if nx < 0 or nz < 0 or nx >= n or nz >= n:
				continue
			var ni: int = fbase + nz * n + nx
			if blocked[ni] == 1 or closed[ni] == 1:
				continue
			var step: float = 1.0 if d.x == 0 or d.y == 0 else 1.41421356
			var ng: float = gci + step
			if ng >= gs[ni]:
				continue
			gs[ni] = ng
			came[ni] = ci
			_heap_push(open, Vector3(ng + _h(Vector2i(nx, nz), goal) * H_W, -ng, float(ni)))
		if not ground_only and _stairs.has(ci):
			for tj in _stairs[ci]:
				if closed[tj] == 1:
					continue
				var ngs: float = gci + STAIR_COST
				if ngs >= gs[tj]:
					continue
				gs[tj] = ngs
				came[tj] = ci
				var tli: int = tj % n2
				_heap_push(open, Vector3(ngs + _h(Vector2i(tli % n, tli / n), goal) * H_W, -ngs, float(tj)))

	if found < 0:
		last_expansions = guard
		return []
	last_expansions = guard
	var pts: Array = [b]
	var cur := found
	while cur != si:
		var cf2: int = cur / n2
		var li2: int = cur - cf2 * n2
		pts.push_front(center(Vector2i(li2 % n, li2 / n), cf2))
		if came[cur] < 0:
			break
		cur = came[cur]
	_cache_goal = gi
	_cache_t = Time.get_ticks_msec()
	_cache_path = pts
	return pts


func _line_free(a: Vector3, b: Vector3, f: int) -> bool:
	var d := Vector2(b.x - a.x, b.z - a.z)
	var dist := d.length()
	if dist < 0.1:
		return true
	var steps: int = int(ceil(dist / 0.8))
	var last := Vector2i(-1, -1)
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var p := Vector3(a.x + d.x * t, 0.0, a.z + d.y * t)
		var c := cell_of(p)
		if c == last:
			continue
		last = c
		if not is_free(c, f):
			return false
	return true


func _h(a: Vector2i, b: Vector2i) -> float:
	var dx: int = absi(a.x - b.x)
	var dz: int = absi(a.y - b.y)
	return float(maxi(dx, dz)) + 0.41421356 * float(mini(dx, dz))


func _lt(a: Vector3, b: Vector3) -> bool:
	if a.x != b.x:
		return a.x < b.x
	return a.y < b.y


func _heap_push(h: Array, v: Vector3) -> void:
	h.append(v)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if not _lt(h[i], h[p]):
			break
		var t: Vector3 = h[p]
		h[p] = h[i]
		h[i] = t
		i = p


func _heap_pop(h: Array) -> Vector3:
	var top: Vector3 = h[0]
	var last: Vector3 = h.pop_back()
	if h.size() > 0:
		h[0] = last
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < h.size() and _lt(h[l], h[m]):
				m = l
			if r < h.size() and _lt(h[r], h[m]):
				m = r
			if m == i:
				break
			var t: Vector3 = h[m]
			h[m] = h[i]
			h[i] = t
			i = m
	return top