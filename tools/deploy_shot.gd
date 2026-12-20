extends SceneTree

var frames := 0
var w


func _initialize() -> void:
	GS.map_id = "songnan"
	GS.custom_map = ""
	GS.edit_mode = false
	GS.battle_min = 60.0
	w = load("res://scenes/main.tscn").instantiate()
	root.add_child(w)


func _process(_d: float) -> bool:
	frames += 1
	if w.player != null and w.player.cam != null and w.player.cam.current:
		w.player.cam.make_current()
	if frames == 20:
		w.player.enter_vehicle(w.vehicles[0])
	if frames == 50:
		print("in_veh=", w.player.in_vehicle != null, " eye_y=", w.player.cam.global_position.y, " veh_y=", w.vehicles[0].global_position.y)
		root.get_texture().get_image().save_png("res://docs/shot_vehicle.png")
		w.player.exit_vehicle()
		w.captured.append([Vector3(120, 0, 60), "测试据点"])
		w.player.die()
		print("deploy0=", w.deploy_name(), " list=", w.deploy_list().size())
		w._deploy_cycle()
		print("deploy1=", w.deploy_name())
		w.player.respawn_t = 0.01
	if frames == 70:
		var p: Vector3 = w.captured[0][0]
		print("respawned pos=", w.player.global_position, " dist_to_cap=", Vector2(w.player.global_position.x - p.x, w.player.global_position.z - p.z).length())
		return true
	return false
