extends SceneTree

const NORTH := Vector3(242, 0.2, -112)
const GATE := Vector3(241.6, 0.2, 120)

var frames := 0
var world
var phase := 0
var acc := 0.0
var max_d := 0.0
var n := 0
var rays0 := 0
var paths0 := 0


func _initialize() -> void:
	GS.load_cfg()
	GS.map_id = "songnan"
	GS.custom_map = ""
	GS.edit_mode = false
	GS.battle_min = 60.0
	GS.quality = 2
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _spawn_enemies(pos: Vector3, count: int) -> void:
	for i in range(count):
		world._spawn_soldier(1, pos + Vector3(randf_range(-6, 6), 0.0, randf_range(-6, 6)))


func _proc_info(tag: String) -> void:
	var rs := RenderingServer
	var objs: int = rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var dc: int = rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	print(tag, " fps=", Engine.get_frames_per_second(), " objs=", objs, " draw_calls=", dc)


func _process(delta: float) -> bool:
	frames += 1
	if frames == 12:
		world.player.global_position = NORTH
		world.player.yaw = PI
		world.player.rotation.y = PI
		_spawn_enemies(NORTH, 5)
		Soldier.rays = 0
		Soldier.paths = 0
	if frames > 25 and frames <= 135:
		acc += delta
		max_d = maxf(max_d, delta)
		n += 1
		if frames == 135:
			var sol: int = world.get_tree().get_nodes_in_group("soldiers").size()
			var sol_meshes: int = 0
			for s in world.get_tree().get_nodes_in_group("soldiers"):
				sol_meshes += s.find_children("*", "MeshInstance3D", true, false).size()
			var meshes: int = world.find_children("*", "MeshInstance3D", true, false).size()
			var lights: int = world.find_children("*", "OmniLight3D", true, false).size()
			print("NORTH avg_ms=", roundf(acc / n * 1000.0) / 100,
				" max=", roundf(max_d * 1000.0) / 100,
				" soldiers=", sol, " sol_meshes=", sol_meshes, " world_meshes=", meshes - sol_meshes,
				" rays/f=", roundf(Soldier.rays / n),
				" paths/f=", roundf(Soldier.paths / n), " lights=", lights)
			_proc_info("NORTH")
			world.player.global_position = GATE
			Soldier.rays = 0
			Soldier.paths = 0
			acc = 0.0
			max_d = 0.0
			n = 0
	if frames > 135 and frames <= 240:
		acc += delta
		max_d = maxf(max_d, delta)
		n += 1
		if frames == 240:
			print("GATE avg_ms=", roundf(acc / n * 1000.0) / 100,
				" max=", roundf(max_d * 1000.0) / 100,
				" soldiers=", world.get_tree().get_nodes_in_group("soldiers").size(),
				" rays/f=", roundf(Soldier.rays / n), " paths/f=", roundf(Soldier.paths / n))
			_proc_info("GATE")
			return true
	return false
