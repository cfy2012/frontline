extends SceneTree

var frames := 0
var scene: Node
var player: Node
var pending := ""


func _initialize() -> void:
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)


func _process(_delta: float) -> bool:
	frames += 1
	if player == null:
		player = get_first_node_in_group("player")
	if player and frames > 2:
		player.health = 100.0

	if frames == 90 and player:
		player.global_position = Vector3(2.0, 0.05, 34.0)
		player.yaw = 0.0
		player.pitch = -0.02

	if frames == 140:
		_save("res://docs/shot_front.png")
		if player:
			player.global_position = Vector3(-6.5, 0.05, -30.0)
			player.yaw = 0.25
			player.pitch = -0.03

	if frames == 210:
		_save("res://docs/shot_fight.png")
		if player:
			player.global_position = Vector3(4.0, 0.05, 18.0)
			player.yaw = 0.0
			player.pitch = -0.10

	if frames == 280:
		_save("res://docs/shot_squad.png")
		if player:
			player.global_position = Vector3(2.0, 0.05, 16.0)
			player.yaw = 0.0
			player.pitch = -0.06

	if frames == 350:
		_save("res://docs/shot_zone.png")
		if player:
			player.switch_weapon(1)
			player.global_position = Vector3(6.0, 0.05, 44.0)
			player.yaw = 0.0
			player.pitch = -0.04

	if frames == 420:
		_save("res://docs/shot_pistol.png")
		if player:
			player.switch_weapon(0)
			player.force_ads = true
			player.global_position = Vector3(2.0, 0.05, 22.0)
			player.yaw = 0.0
			player.pitch = -0.02

	if frames == 500:
		_save("res://docs/shot_ads.png")
		if player:
			player.force_ads = false
			player.switch_weapon(0)
			player.global_position = Vector3(191.6, 0.2, 146.0)
			player.yaw = 0.0
			player.pitch = -0.01

	if frames == 580:
		_save("res://docs/shot_campus.png")
		if player:
			player.global_position = Vector3(325.5, 0.2, 104.0)
			player.yaw = 0.0
			player.pitch = -0.02

	if frames == 660:
		_save("res://docs/shot_map.png")
		return true

	return false


func _save(path: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(path)
