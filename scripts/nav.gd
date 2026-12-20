class_name NavGrid
extends RefCounted

var size: float
var cell: float
var n: int
var blocked: PackedByteArray
var half: float

const DIRS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)
]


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
		var x1 := int(ceil((r.position.x + r.size.x * 0.5 + pad + half) / cell))
		var z0 := int(floor((r.position.y - r.size.y * 0.5 - pad + half) / cell))
		var z1 := int(ceil((r.position.y + r.size.y * 0.5 + pad + half) / cell))
		for cx in range(max(0, x0), min(n - 1, x1) + 1):
			for cz in range(max(0, z0), min(n - 1, z1) + 1):
				blocked[cz * n + cx] = 1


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

	var open: Array = []
	var came := {}
	var g := {}
	var si := start.y * n + start.x
	g[si] = 0.0
	_heap_push(open, Vector2(_h(start, goal), si))
	var found := -1
	var guard := 0
	while open.size() > 0 and guard < 80000:
		guard += 1
		var top: Vector2 = _heap_pop(open)
		var ci := int(top.y)
		var cx := ci % n
		var cz := ci / n
		if cx == goal.x and cz == goal.y:
			found = ci
			break
		for d: Vector2i in DIRS:
			var nx: int = cx + d.x
			var nz: int = cz + d.y
			if nx < 0 or nz < 0 or nx >= n or nz >= n:
				continue
			var ni := nz * n + nx
			if blocked[ni] == 1:
				continue
			var step: float = 1.0 if d.x == 0 or d.y == 0 else 1.41421356
			var ng: float = g[ci] + step
			if g.has(ni) and ng >= g[ni]:
				continue
			g[ni] = ng
			came[ni] = ci
			_heap_push(open, Vector2(ng + _h(Vector2i(nx, nz), goal), ni))

	if found < 0:
		return []
	var pts: Array = [b]
	var cur := found
	while cur != si:
		var cc := Vector2i(cur % n, cur / n)
		pts.push_front(center(cc))
		if not came.has(cur):
			break
		cur = came[cur]
	return pts


func _h(a: Vector2i, b: Vector2i) -> float:
	var dx: int = absi(a.x - b.x)
	var dz: int = absi(a.y - b.y)
	return float(maxi(dx, dz)) + 0.41421356 * float(mini(dx, dz))


func _heap_push(h: Array, v: Vector2) -> void:
	h.append(v)
	var i := h.size() - 1
	while i > 0:
		var p := (i - 1) / 2
		if h[p].x <= h[i].x:
			break
		var t: Vector2 = h[p]
		h[p] = h[i]
		h[i] = t
		i = p


func _heap_pop(h: Array) -> Vector2:
	var top: Vector2 = h[0]
	var last: Vector2 = h.pop_back()
	if h.size() > 0:
		h[0] = last
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < h.size() and h[l].x < h[m].x:
				m = l
			if r < h.size() and h[r].x < h[m].x:
				m = r
			if m == i:
				break
			var t: Vector2 = h[m]
			h[m] = h[i]
			h[i] = t
			i = m
	return top
