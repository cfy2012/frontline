extends SceneTree

var frames := 0
var world


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 4:
		var p = world.player
		var cam = p.get_viewport().get_camera_3d()
		print("player=", p.global_position, " yaw=", p.yaw, " cam=", cam.global_position if cam else Vector3.ZERO)
	if frames == 10:
		root.get_texture().get_image().save_png("res://docs/shot_spawn.png")
		return true
	return false