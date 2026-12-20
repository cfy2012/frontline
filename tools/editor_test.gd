extends SceneTree

var frames := 0
var world
var saved := ""


func _initialize() -> void:
	GS.load_cfg()
	GS.edit_mode = true
	GS.edit_slot = "test_editor_tmp"
	GS.custom_map = ""
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 8:
		world.editor_place({"name": "a", "w": 10.0, "d": 8.0, "h": 6.0, "col": Color(0.5, 0.3, 0.2), "tag": ""}, Vector3(5, 0, -10))
		world.editor_place({"name": "b", "w": 12.0, "d": 3.0, "h": 3.0, "col": Color(0.2, 0.4, 0.6), "tag": "tower"}, Vector3(-8, 0, -14))
		print("placed blocks=", world.custom_count())
		saved = world.editor_save()
		print("saved=", saved, " exists=", FileAccess.file_exists(GS.maps_dir() + "/" + saved + ".json"))
		var d = world._load_custom_def(saved)
		print("reload name=", d.get("name", "?"), " blocks=", d.get("blocks", []).size(), " ally=", d.get("ally"))
		world.editor_undo()
		print("after undo blocks=", world.custom_count())
		return true
	return false