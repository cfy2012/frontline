extends SceneTree

var world
var frames := 0
var done := false


func _initialize() -> void:
	GS.load_cfg()
	GS.map_id = "songnan"
	GS.custom_map = ""
	GS.edit_mode = false
	GS.battle_min = 180.0
	GS.quality = 2
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world


func _t(nav, a: Vector3, b: Vector3, label: String) -> void:
	var t0 := Time.get_ticks_usec()
	var p: Array = nav.find_path(a, b)
	var t1 := Time.get_ticks_usec()
	print(label, " a=", a, " b=", b, " start_free=", nav.is_free(nav.cell_of(a)), " goal_free=", nav.is_free(nav.cell_of(b)), " pts=", p.size(), " us=", t1 - t0)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 20 and not done:
		done = true
		var nav = world.nav
		var nn: int = nav.n
		var cc: float = nav.cell
		var blocked: PackedByteArray = nav.blocked
		print("n=", nn, " cell=", cc)
		# flood from north gate to see reachable region size
		var goal: Vector2i = nav.cell_of(Vector3(242, 0, -112))
		if not nav.is_free(goal):
			goal = nav.nearest_free(goal)
		print("goal cell=", goal, " free=", nav.is_free(goal))
		var seen := PackedByteArray()
		seen.resize(nn * nn)
		var q: Array = [goal.y * nn + goal.x]
		seen[goal.y * nn + goal.x] = 1
		var head := 0
		var DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
		while head < q.size():
			var ci: int = int(q[head])
			head += 1
			var cx: int = ci % nn
			var cz: int = ci / nn
			for d in DIRS4:
				var nx: int = cx + d.x
				var nz: int = cz + d.y
				if nx < 0 or nz < 0 or nx >= nn or nz >= nn:
					continue
				var ni: int = nz * nn + nx
				if seen[ni] == 1 or blocked[ni] == 1:
					continue
				seen[ni] = 1
				q.append(ni)
		print("reachable from north gate: ", q.size(), " cells")
		_t(nav, Vector3(240, 0, -62), Vector3(242, 0, -112), "teach->north")
		_t(nav, Vector3(242, 0, -80), Vector3(242, 0, -112), "enemy80->north")
		_t(nav, Vector3(242, 0, -174), Vector3(242, 0, -112), "base174->north")
		_t(nav, Vector3(241.6, 0, 136), Vector3(242, 0, -112), "ally->north")
		_t(nav, Vector3(242, 0, -150), Vector3(242, 0, -112), "m150->north")
		_t(nav, Vector3(250, 0, -160), Vector3(242, 0, -112), "m160->north")
		return true
	return false