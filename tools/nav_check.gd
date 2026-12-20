extends SceneTree

var maps := ["songnan", "oldtown", "harbor"]
var mi := 0
var world
var frames := 0
var t_reload := 0


func _initialize() -> void:
	GS.load_cfg()
	GS.edit_mode = false
	GS.custom_map = ""
	GS.battle_min = 60.0
	GS.quality = 0
	_next()


func _next() -> void:
	if world != null:
		world.queue_free()
		world = null
	if mi >= maps.size():
		print("NAV CHECK DONE")
		quit()
		return
	GS.map_id = maps[mi]
	t_reload = Time.get_ticks_msec()
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	frames = 0
	mi += 1


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 15:
		var t0 := Time.get_ticks_usec()
		var nav = world.nav
		var load_ms: int = Time.get_ticks_msec() - t_reload
		print("== ", GS.map_id, " build_ms=", load_ms, " comps=", _comp_count(nav), " obstacles=", world.obstacles.size())
		var a: Vector3 = world.ally_spawn
		var ac: Vector2i = nav.cell_of(a)
		print("ally_free=", nav.is_free(ac), " ally_comp=", nav.comp[ac.y * nav.n + ac.x])
		for i in range(world.sectors.size()):
			var sd: Array = world.sectors[i]
			var c: Vector3 = sd[0]
			var cc: Vector2i = nav.cell_of(c)
			var free: bool = nav.is_free(cc)
			var gc: Vector2i = cc if free else nav.nearest_free(cc)
			var same := false
			var gcomp := -1
			if gc.x >= 0:
				gcomp = nav.comp[gc.y * nav.n + gc.x]
				same = gcomp == nav.comp[ac.y * nav.n + ac.x]
			var t1 := Time.get_ticks_usec()
			var p1: Array = nav.find_path(a, c)
			var t2 := Time.get_ticks_usec()
			var p2: Array = nav.find_path(c, a)
			var t3 := Time.get_ticks_usec()
			print("  sector[%d] %s free=%s comp=%d ally_same=%s ally->sec pts=%d us=%d sec->ally pts=%d us=%d" % [i, sd[2], free, gcomp, same, p1.size(), t2 - t1, p2.size(), t3 - t2])
		# 模拟占领后敌人刷新点与集结
		world.sector_i = world.sectors.size() - 1
		world._apply_sector(world.sectors.size() - 1)
		var eb: Vector3 = world._enemy_base()
		var ab: Vector3 = world._ally_base()
		var ec: Vector2i = nav.cell_of(eb)
		var bc: Vector2i = nav.cell_of(ab)
		print("  last sector: enemy_base=", eb, " free=", nav.is_free(ec), " ally_base=", ab, " free=", nav.is_free(bc))
		var t4 := Time.get_ticks_usec()
		var p3: Array = nav.find_path(eb, world.cap_pos)
		var t5 := Time.get_ticks_usec()
		var p4: Array = nav.find_path(ab, world.cap_pos)
		var t6 := Time.get_ticks_usec()
		print("  enemy_base->cap pts=", p3.size(), " us=", t5 - t4, " | ally_base->cap pts=", p4.size(), " us=", t6 - t5)
		var t7 := Time.get_ticks_usec()
		var p5: Array = nav.find_path(Vector3(240, 0, -62), world.cap_pos)
		var t8 := Time.get_ticks_usec()
		print("  teach_center->cap pts=", p5.size(), " us=", t8 - t7, " pops=", nav.last_expansions, " first=", (p5[1] if p5.size() > 1 else "-"), " mid=", (p5[p5.size() / 2] if p5.size() > 2 else "-"))
		_next()
	return false


func _comp_count(nav) -> int:
	var mx := -1
	for i in range(nav.comp.size()):
		if nav.comp[i] > mx:
			mx = nav.comp[i]
	return mx + 1