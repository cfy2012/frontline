extends SceneTree

var world
var frames := 0
var done := false


func _initialize() -> void:
	GS.load_cfg()
	GS.map_id = "songnan"
	GS.custom_map = ""
	GS.edit_mode = false
	GS.battle_min = 180.0
	GS.quality = 1
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 20 and not done:
		done = true
		var nav = world.nav
		var nn: int = nav.n
		var blocked: PackedByteArray = nav.blocked
		var ai: int = nav.comp[nav.cell_of(world.ally_spawn).y * nn + nav.cell_of(world.ally_spawn).x]
		print("ASCII x=216..264 (col 385..415) z=-136..-96 (row 165..190) '#'=blocked '.'=allycomp '1'=othercomp  cols: 385..415")
		for cz in range(165, 190):
			var line := ""
			for cx in range(385, 416):
				var ci: int = cz * nn + cx
				if blocked[ci] == 1:
					line += "#"
				elif nav.comp[ci] == ai:
					line += "."
				else:
					line += "o"
			print("%4d %s" % [cz, line])
		return true
	return false