extends SceneTree

var frames := 0
var world


func _initialize() -> void:
	GS.load_cfg()
	GS.edit_mode = false
	GS.custom_map = "test_editor_tmp"
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 10:
		print("custom map=", world.map_def.get("name", "?"), " blocks=", world.map_def.get("blocks", []).size(), " sectors=", world.sectors.size(), " obstacles=", world.obstacles.size(), " menu_ok")
		world.start_match()
		return true
	return false
