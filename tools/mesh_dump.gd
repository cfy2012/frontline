extends SceneTree
var world
var groups := {}


func _init() -> void:
	GS.load_cfg()
	GS.map_id = "songnan"
	GS.custom_map = ""
	GS.edit_mode = false
	GS.battle_min = 60.0
	GS.quality = 2
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	await process_frame
	for n: Node in world.find_children("*", "MeshInstance3D", true, false):
		var top: Node = n
		while top.get_parent() != world and top.get_parent() != null:
			top = top.get_parent()
		var key: String = top.name if top != null else "?"
		groups[key] = groups.get(key, 0) + 1
	var arr: Array = groups.keys()
	arr.sort_custom(func(a, b): return groups[a] > groups[b])
	for k in arr:
		print(k, "=", groups[k])
	quit()
