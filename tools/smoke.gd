extends SceneTree

var maps := ["songnan", "oldtown", "harbor"]
var mi := 0
var world
var frames := 0


func _initialize() -> void:
	GS.load_cfg()
	GS.edit_mode = false
	GS.custom_map = ""
	GS.battle_min = 60.0
	GS.quality = 1
	_next()


func _next() -> void:
	if world != null:
		world.queue_free()
		world = null
	if mi >= maps.size():
		print("SMOKE OK")
		quit()
		return
	GS.map_id = maps[mi]
	print("BOOT ", maps[mi])
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	frames = 0
	mi += 1


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 25:
		_next()
	return false
