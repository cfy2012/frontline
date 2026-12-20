extends SceneTree

var frames := 0
var world: Node
var player: Node


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _process(_delta: float) -> bool:
	frames += 1
	if player == null:
		player = get_first_node_in_group("player")
	if player and frames > 2:
		player.health = 100.0
		player.global_position = Vector3(2.0, 0.2, 6.0)

	if frames == 30:
		for i in range(10):
			world._process(1.0)
		print("step1 cap_prog=", snappedf(world.cap_prog, 0.01), " cap_team=", world.cap_team,
			" score_us=", snappedf(world.score_us, 0.1))
		for i in range(60):
			world._process(1.0)
		print("step2 score_us=", snappedf(world.score_us, 0.1), " game_over=", world.game_over, " won=", world.won)
		return true
	return false
