extends SceneTree

var frames := 0
var world


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 3:
		for we in world.find_children("*", "WorldEnvironment", true, false):
			we.environment.fog_enabled = false
		var cam := Camera3D.new()
		cam.fov = 55.0
		cam.far = 1200.0
		world.add_child(cam)
		cam.global_position = Vector3(345.0, 300.0, 330.0)
		cam.look_at(Vector3(254.0, 0.0, 0.0), Vector3.UP)
		cam.current = true
	if frames == 12:
		root.get_texture().get_image().save_png("res://docs/shot_campus_aerial.png")
		return true
	return false