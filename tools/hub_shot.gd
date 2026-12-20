extends SceneTree

var frames := 0
var hub


func _initialize() -> void:
	GS.load_cfg()
	GS.edit_mode = false
	hub = load("res://scenes/hub.tscn").instantiate()
	root.add_child(hub)
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		hub.page = String(a[0])


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 30:
		var nm := "home" if hub.page == "home" else String(hub.page)
		root.get_texture().get_image().save_png("res://docs/shot_hub_%s.png" % nm)
		if nm == "home":
			print("hits=", hub.hits.size(), " first=", hub.hits[0][0] if hub.hits.size() > 0 else "-")
		return true
	return false
