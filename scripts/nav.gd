class_name NavGrid
extends RefCounted

var size: float
var cell: float
var n: int
var blocked: PackedByteArray
var comp: PackedInt32Array
var half: float
var last_expansions := 0
var _cache_goal := -1
var _cache_t := 0
var _cache_path: Array = []

const DIRS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)
]
const H_W := 4.0


func _init(map_size: float, cell_size: float, obstacles: Array) -> void:
	size = map_size
	cell = cell_size
	half = map_size * 0.5
	n = int(ceil(map_size / cell_size))
	blocked = PackedByteArray()
	blocked.resize(n * n)
	for i in range(n * n):
		blocked[i] = 0
	var pad := 0.6
	for r in obstacles:
		var x0 := int(floor((r.position.x - r.size.x * 0.5 - pad + half) / cell))
		var x1 := int(ceil((r.position.x + r.size.x * 0.5 + pad + half) / cell)) - 1
		var z0 := int(floor((r.position.y - r.size.y * 0.5 - pad + half) / cell))
		var z1 := int(ceil((r.position.y + r.size.y * 0.5 + pad + half) / cell)) - 1
		for cx in range(max(0, x0), min(n - 1, x1) + 1):
			for cz in range(max(0, z0), min(n - 1, z1) + 1):
				blocked[cz * n + cx] = 1
	_build_components()


# 预先把可通行格子按连通区域编号；寻路时先比较区域号，
# 目标不可达就地返回，不会让 A* 把整张图翻一遍。
func _build_components() -> void:
	comp = PackedInt32Array()
	comp.resize(n * n)
	comp.fill(-1)
	var stack := PackedInt32Array()
	var cid := 0
	for i in range(n * n):
		if blocked[i] == 1 or comp[i] != -1:
			continue
		comp[i] = cid
		stack.append(i)
		while stack.size() > 0:
			var ci: int = stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			var cx: int = ci % n
			var cz: int = ci / n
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
					var ni: int = nz * n + nx
					if blocked[ni] == 1 or comp[ni] != -1:
						continue
					comp[ni] = cid
					stack.append(ni)
		cid += 1


func cell_of(p: Vector3) -> Vector2i:
	return Vector2i(
		int(clamp(floor((p.x + half) / cell), 0.0, n - 1.0)),
		int(clamp(floor((p.z + half) / cell), 0.0, n - 1.0))
	)


func center(c: Vector2i) -> Vector3:
	return Vector3((c.x + 0.5) * cell - half, 0.0, (c.y + 0.5) * cell - half)


func is_free(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= n or c.y >= n:
		return false
	return blocked[c.y * n + c.x] == 0


func nearest_free(c: Vector2i) -> Vector2i:
	if is_free(c):
		return c
	for r in range(1, 14):
		for dx in range(-r, r + 1):
			for dz in range(-r, r + 1):
				if abs(dx) != r and abs(dz) != r:
					continue
				var q := Vector2i(c.x + dx, c.y + dz)
				if is_free(q):
					return q
	return Vector2i(-1, -1)


func find_path(a: Vector3, b: Vector3) -> Array:
	var start := cell_of(a)
	var goal := cell_of(b)
	if not is_free(goal):
		goal = nearest_free(goal)
	if goal.x < 0 or not is_free(start):
		return []
	if start == goal:
		return [b]
	var si := start.y * n + start.x
	var gi := goal.y * n + goal.x
	if comp.size() == n * n and comp[si] != comp[gi]:
		return []

	# 同目标短时间缓存：一群士兵去同一个据点时，第一个算完，后面的直接接驳
	if _cache_goal == gi and Time.get_ticks_msec() - _cache_t < 6000 and _cache_path.size() > 1:
		var cands: Array = []
		for i in range(_cache_path.size()):
			var wp: Vector3 = _cache_path[i]
			var dd: float = absf(wp.x - a.x) + absf(wp.z - a.z)
			if dd <= 14.0:
				cands.append(Vector2(dd, float(i)))
		cands.sort()
		var tries: int = mini(cands.size(), 8)
		for k in range(tries):
			var idx: int = int(cands[k].y)
			if _line_free(a, _cache_path[idx]):
				var spliced: Array = []
				for i in range(idx, _cache_path.size()):
					spliced.append(_cache_path[i])
				if spliced.size() > 0:
					return spliced

	var open: Array = []
	var came := PackedInt32Array()
	came.resize(n * n)
	came.fill(-1)
	var gs := PackedFloat32Array()
	gs.resize(n * n)
	gs.fill(1e20)
	gs[si] = 0.0
	var closed := PackedByteArray()
	closed.resize(n * n)
	_heap_push(open, Vector3(_h(start, goal), 0.0, float(si)))
	var found := -1
	var guard := 0
	while open.size() > 0 and guard < 150000:
		guard += 1
		var top: Vector3 = _heap_pop(open)
		var ci := int(top.z)
		if closed[ci] == 1:
			continue
		closed[ci] = 1
		if ci == gi:
			found = ci
			break
		var cx: int = ci % n
		var cz: int = ci / n
		var gci: float = gs[ci]
		for d: Vector2i in DIRS:
			var nx: int = cx + d.x
			var nz: int = cz + d.y
			if nx < 0 or nz < 0 or nx >= n or nz >= n:
				continue
			var ni: int = nz * n + nx
			if blocked[ni] == 1 or closed[ni] == 1:
				continue
			var step: float = 1.0 if d.x == 0 or d.y == 0 else 1.41421356
			var ng: float = gci + step
			if ng >= gs[ni]:
				continue
			gs[ni] = ng
			came[ni] = ci
			_heap_push(open, Vector3(ng + _h(Vector2i(nx, nz), goal) * H_W, -ng, float(ni)))

	if found < 0:
		last_expansions = guard
		return []
	last_expansions = guard
	var pts: Array = [b]
	var cur := found
	while cur != si:
		var cc := Vector2i(cur % n, cur / n)
		pts.push_front(center(cc))
		if came[cur] < 0:
			break
		cur = came[cur]
	_cache_goal = gi
	_cache_t = Time.get_ticks_msec()
	_cache_path = pts
	return pts


func _line_free(a: Vector3, b: Vector3) -> bool:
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
		if not is_free(c):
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
