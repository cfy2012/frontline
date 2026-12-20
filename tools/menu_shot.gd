extends SceneTree

var frames := 0
var hub


func _initialize() -> void:
	GS.load_cfg()
	hub = load("res://scenes/hub.tscn").instantiate()
	root.add_child(hub)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 30:
		root.get_texture().get_image().save_png("res://docs/shot_menu.png")
		return true
	return false
