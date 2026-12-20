extends SceneTree

var world
var phase := 0
var wait := 0
var acc := 0.0
var n := 0
var mx := 0.0
var tag := "START"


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
	var cs = current_scene
	var kids := cs.get_child_count() if cs != null else -1
	return "fps=%d avg_ms=%.2f max_ms=%.2f objs=%d draw_calls=%d children=%d" % [Engine.get_frames_per_second(), (acc / maxf(n, 1)) * 1000.0, mx * 1000.0, objs, dc, kids]


func _process(delta: float) -> bool:
	acc += delta
	mx = maxf(mx, delta)
	n += 1
	wait += 1
	if wait >= 70:
		print("[%s] %s" % [tag, _info()])
		acc = 0.0
		n = 0
		mx = 0.0
		wait = 0
		phase += 1
		world = current_scene
		if phase == 1:
			tag = "MID_MATCH"
			world.player.global_position = Vector3(241.6, 0.2, -100)
		elif phase == 2:
			tag = "GAME_OVER"
			world.game_over = true
			world.won = true
		elif phase == 3:
			tag = "NO_INPUT_RUNNING"
			world.game_over = false
		elif phase == 4:
			tag = "RESTARTED"
			world.restart()
			return false
		elif phase == 5:
			tag = "HUB_AFTER_MATCH"
			world.go_hub()
			return false
		elif phase == 6:
			tag = "BACK_TO_MATCH"
			GS.edit_mode = false
			change_scene_to_file("res://scenes/main.tscn")
			return false
		else:
			return true
	return false