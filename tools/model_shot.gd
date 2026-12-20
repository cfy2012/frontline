extends SceneTree

var frames := 0
var world
var made := false
var squad: Array = []


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 4:
		var p = get_first_node_in_group("player")
		p.global_position = Vector3(2.0, 0.05, 19.0)
		p.yaw = 0.0
		p.pitch = -0.05
	if frames == 20 and not made:
		made = true
		var spec := [
			[Vector3(-4.6, 0.05, 11.0), 0.15, 1, 2],
			[Vector3(-2.2, 0.05, 13.4), -0.30, 1, 0],
			[Vector3(0.4, 0.05, 10.6), 0.12, 1, 3],
			[Vector3(3.0, 0.05, 12.6), -0.42, 0, 0],
			[Vector3(5.2, 0.05, 9.8), 0.28, 0, 2],
		]
		for q in spec:
			var s := Soldier.new()
			s.setup(int(q[2]), world.nav, Vector3(0, 0, 0))
			world.add_child(s)
			s.global_position = q[0]
			s.rotation.y = PI + float(q[1])
			s.state = int(q[3])
			s.hold_t = 4.0
			squad.append(s)
	if frames == 55:
		var s2 = squad[2]
		if is_instance_valid(s2):
			s2.muzzle.light_energy = 0.0
			if s2.flash:
				s2.flash.visible = false
		root.get_texture().get_image().save_png("res://docs/shot_model.png")
		var p = get_first_node_in_group("player")
		p.global_position = Vector3(1.5, 0.05, 15.4)
		p.yaw = deg_to_rad(-14.0)
		p.pitch = -0.06
	if frames == 85:
		root.get_texture().get_image().save_png("res://docs/shot_model_close.png")
		return true
	return false
