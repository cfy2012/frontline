extends SceneTree

var frames := 0
var world
var tag := "oldtown"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		tag = String(a[0])
	GS.load_cfg()
	GS.edit_slot = ""
	GS.custom_map = ""
	if tag == "editor":
		GS.edit_mode = true
	else:
		GS.edit_mode = false
		GS.map_id = tag
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 20 and tag == "editor":
		# 自动放几块建筑展示编辑器效果
		world.editor_place({"name": "教学楼段", "w": 24.0, "d": 14.0, "h": 12.0, "col": Color(0.70, 0.27, 0.15), "tag": "teach"}, world.editor._aim_point() if world.editor != null else Vector3(0, 0, 20))
	if frames == 40:
		root.get_texture().get_image().save_png("res://docs/shot_%s.png" % tag)
		return true
	return false