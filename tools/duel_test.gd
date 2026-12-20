extends SceneTree

var frames := 0
var world
var a
var b
var made := false


func _initialize() -> void:
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 30 and not made:
		made = true
		a = Soldier.new()
		a.setup(0, world.nav, Vector3(0, 0, 0))
		root.add_child(a)
		a.global_position = Vector3(-2, 0.2, 30)
		b = Soldier.new()
		b.setup(1, world.nav, Vector3(0, 0, 0))
		root.add_child(b)
		b.global_position = Vector3(-2, 0.2, 18)
		print("spawned")
	if frames == 330:
		print("duel a.hp=", a.hp, " b.hp=", b.hp, " a.vel=", a.velocity, " a.burst=", a.burst)
		return true
	return false
