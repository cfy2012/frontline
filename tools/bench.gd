extends SceneTree

var frames := 0
var t := 0.0


func _initialize() -> void:
	root.add_child(load("res://scenes/main.tscn").instantiate())


func _process(delta: float) -> bool:
	frames += 1
	if frames > 60:
		t += delta
	if frames == 660:
		print("avg_fps=", round(600.0 / t))
		return true
	return false
