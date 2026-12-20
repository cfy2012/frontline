extends SceneTree

var frames := 0
var p
var shot := false


func _initialize() -> void:
	root.add_child(load("res://scenes/main.tscn").instantiate())


func _process(delta: float) -> bool:
	frames += 1
	if p == null:
		p = get_first_node_in_group("player")
		if p:
			p.global_position = Vector3(6, 0.2, 40)
	if p and not shot:
		shot = true
		p.take_damage(200.0, null)
		print("after dmg dead=", p.dead, " hp=", p.health, " t=", p.respawn_t, " pos=", p.global_position)
	if p and frames == 200:
		print("t+3s dead=", p.dead, " hp=", p.health, " pos=", p.global_position, " ammo=", p.ammo)
		return true
	return false
