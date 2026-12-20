extends SceneTree

var frames := 0
var p


func _initialize() -> void:
	root.add_child(load("res://scenes/main.tscn").instantiate())


func _process(_delta: float) -> bool:
	frames += 1
	if p == null:
		p = get_first_node_in_group("player")
	if frames == 40 and p != null:
		print("w0=", p.weapon_name(), " ammo=", p.ammo, "/", p.reserve)
		p.switch_weapon(1)
		p.fire_cd = 0.0
		p.try_fire()
		p.fire_cd = 0.0
		p.try_fire()
		print("w1=", p.weapon_name(), " ammo=", p.ammo, "/", p.reserve)
		p.switch_weapon(0)
		print("back=", p.weapon_name(), " ammo=", p.ammo, "/", p.reserve)
		return true
	return false
