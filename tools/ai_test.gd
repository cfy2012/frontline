extends SceneTree

var frames := 0
var world
var marks := [900, 1800, 2700, 3600]


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world


func _process(_delta: float) -> bool:
	frames += 1
	if frames in marks:
		var allies := 0
		var enemies := 0
		var near := 0
		var spd := 0.0
		var n := 0
		var p = get_first_node_in_group("player")
		for s in get_nodes_in_group("soldiers"):
			if not is_instance_valid(s) or s.dead:
				continue
			if s.team == 1:
				enemies += 1
				if p and s.global_position.distance_to(p.global_position) < 26.0:
					near += 1
			else:
				allies += 1
			spd += Vector2(s.velocity.x, s.velocity.z).length()
			if s.global_position.y < -2.0:
				print("FELL ", s.global_position)
			n += 1
		print("t=%ds allies=%d enemies=%d near=%d avgspd=%.2f hp=%.0f k=%d/%d wl=%d/%d score=%d/%d" % [
			frames / 60, allies, enemies, near, (spd / maxf(n, 1.0)),
			(p.health if p else -1.0), (p.kills if p else -1), (p.deaths if p else -1),
			world.kills, world.losses,
			int(world.score_us), int(world.score_them)])
		print("  shots=%d hits=%d" % [Soldier.shots, Soldier.hits])
		var i := 0
		for s in get_nodes_in_group("soldiers"):
			if s.team != 0:
				continue
			print("  ally pos=(%.1f,%.1f,%.1f) st=%d path=%d/%d sees=%s tgt=%s vel=%.1f" % [
				s.global_position.x, s.global_position.y, s.global_position.z,
				s.state, s.path_i, s.path.size(), str(s.sees),
				("yes" if is_instance_valid(s.target) else "no"),
				Vector2(s.velocity.x, s.velocity.z).length()])
			i += 1
			if i >= 3:
				break
	return frames > 3660
