extends SceneTree

var frames := 0
var world
var made := false
var p


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 5:
		p = get_first_node_in_group("player")
		p.global_position = Vector3(-46.0, 0.2, -30.0)
		p.spawn_point = p.global_position
		for s in get_nodes_in_group("soldiers"):
			s.global_position = Vector3(randf_range(-16, -12), 0.1, randf_range(-34, -26))
	if frames % 60 == 0 and frames <= 600:
		print("t=%d hp=%.0f shots=%d hits=%d" % [frames / 60, p.health, Soldier.shots, Soldier.hits])
	return frames > 620