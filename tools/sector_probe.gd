extends SceneTree

var world
var phase := 0
var wait := 0
var acc := 0.0
var n := 0
var mx := 0.0
var tag := "BOOT"
var t_start := 0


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


func _info() -> String:
	var rs := RenderingServer
	var objs: int = rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME)
	var dc: int = rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var sol := get_nodes_in_group("soldiers").size()
	return "fps=%d avg_ms=%.2f max_ms=%.2f objs=%d draw=%d soldiers=%d paths=%d" % [
		Engine.get_frames_per_second(), (acc / maxf(n, 1)) * 1000.0, mx * 1000.0, objs, dc, sol, Soldier.paths]


func _process(delta: float) -> bool:
	acc += delta
	mx = maxf(mx, delta)
	n += 1
	wait += 1
	if phase >= 2 and wait <= 6:
		print("  frame ", Engine.get_process_frames(), " delta_ms=", roundf(delta * 1000.0), " t=", Time.get_ticks_msec())
	if wait >= 80:
		print("[%s] %s" % [tag, _info()])
		acc = 0.0
		n = 0
		mx = 0.0
		wait = 0
		phase += 1
		if phase == 1:
			tag = "SECT3_TEACH"
			world.sector_i = 3
			world._apply_sector(3)
			world.player.global_position = Vector3(240, 0.3, -45)
			world.player.yaw = PI
			world.player.velocity = Vector3.ZERO
		elif phase == 2:
			tag = "CAPTURED_TO_NORTH"
			print("  apply_sector start t=", Time.get_ticks_msec())
			world.sector_i = 4
			world._apply_sector(4)
			print("  apply_sector done t=", Time.get_ticks_msec(), " enemy_base=", world._enemy_base())
			world._spawn_wave(5)
			print("  spawn_wave done t=", Time.get_ticks_msec(), " soldiers=", get_nodes_in_group("soldiers").size())
			world.player.global_position = Vector3(240, 0.3, -62)
			world.player.yaw = PI
		elif phase == 3:
			tag = "AT_NORTH_GATE"
			world.player.global_position = Vector3(242, 0.3, -112)
			world.player.yaw = PI
		elif phase >= 5:
			return true
	return false