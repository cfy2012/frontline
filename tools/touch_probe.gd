extends SceneTree

var world
var fr := 0
var yaw0 := 0.0
var st0 := Vector3.ZERO


func _initialize() -> void:
	GS.load_cfg()
	GS.map_id = "songnan"
	GS.custom_map = ""
	GS.edit_mode = false
	GS.battle_min = 999.0
	GS.touch_force = true
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _win_scale() -> float:
	var ws: Vector2 = Vector2(world.get_window().size)
	return minf(ws.x / 1600.0, ws.y / 900.0)


func _to_win(p: Vector2) -> Vector2:
	var ws: Vector2 = Vector2(world.get_window().size)
	var s := _win_scale()
	return p * s + Vector2((ws.x - 1600.0 * s) * 0.5, (ws.y - 900.0 * s) * 0.5)


func _touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = _to_win(p)
	e.pressed = down
	Input.parse_input_event(e)


func _drag(i: int, p: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = _to_win(p)
	e.relative = rel * _win_scale()
	Input.parse_input_event(e)


func _physics_process(_d: float) -> bool:
	fr += 1
	if fr < 20:
		return false
	var p = world.player
	var T = GS.touch
	var vp: Vector2 = world.get_viewport().get_visible_rect().size
	if fr == 20:
		print("touch node=", T, " vp=", vp)
		st0 = p.global_position
		_touch(0, Vector2(240.0, vp.y - 110.0 - 100.0), true)
	elif fr == 22:
		_drag(0, Vector2(240.0, vp.y - 110.0 - 240.0), Vector2(0, -140))
	elif fr == 90:
		print("MOVE move=", T.move, " dist=", snappedf(p.global_position.distance_to(st0), 0.1), " vel=", snappedf(p.velocity.length(), 0.1))
		_touch(0, Vector2(240.0, vp.y - 110.0 - 240.0), false)
		yaw0 = p.yaw
		_touch(1, Vector2(1000.0, 320.0), true)
	elif fr == 92:
		_drag(1, Vector2(1100.0, 320.0), Vector2(100.0, 0.0))
	elif fr == 96:
		print("LOOK dyaw=", snappedf(p.yaw - yaw0, 0.001))
		_touch(1, Vector2(1100.0, 320.0), false)
		_touch(2, Vector2(vp.x - 140.0, vp.y - 210.0), true)
	elif fr == 112:
		print("FIRE ammo=", p.ammo, " mag=", p.mag, " fire_cd=", snappedf(p.fire_cd, 0.01))
		_touch(2, Vector2(vp.x - 140.0, vp.y - 210.0), false)
		_touch(3, Vector2(vp.x - 305.0, vp.y - 138.0), true)
	elif fr == 114:
		_touch(3, Vector2(vp.x - 305.0, vp.y - 138.0), false)
	elif fr == 118:
		print("RELOAD reload_t=", snappedf(p.reload_t, 0.01))
		_touch(4, Vector2(vp.x - 305.0, vp.y - 292.0), true)
	elif fr == 124:
		print("ADS aiming=", p.aiming)
		_touch(4, Vector2(vp.x - 305.0, vp.y - 292.0), false)
		var w0: int = p.weapon_i
		_touch(5, Vector2(vp.x - 140.0, vp.y - 388.0), true)
		if w0 < 0:
			print("x")
	elif fr == 126:
		_touch(5, Vector2(vp.x - 140.0, vp.y - 388.0), false)
	elif fr == 130:
		print("SWITCH weapon_i=", p.weapon_i)
		var g0: int = p.grenades
		_touch(6, Vector2(vp.x - 305.0, vp.y - 432.0), true)
		T.set_meta("g0", g0)
	elif fr == 132:
		_touch(6, Vector2(vp.x - 305.0, vp.y - 432.0), false)
	elif fr == 136:
		print("GRENADE grenades=", p.grenades, " (was ", T.get_meta("g0"), ")")
		p.die()
	elif fr == 140:
		print("DEAD dead=", p.dead, " respawn_t=", snappedf(p.respawn_t, 0.01))
		_touch(7, Vector2(800.0, 450.0), true)
	elif fr == 142:
		_touch(7, Vector2(800.0, 450.0), false)
	elif fr == 146:
		print("RESPAWN dead=", p.dead, " hp=", p.health)
		# 上车 / 下车
		var v = world.vehicles[1]
		v.ai_on = false
		v.global_position = p.global_position + Vector3(2.5, 0.5, 0.0)
		_touch(8, Vector2(vp.x - 470.0, vp.y - 350.0), true)
	elif fr == 148:
		_touch(8, Vector2(vp.x - 470.0, vp.y - 350.0), false)
	elif fr == 152:
		print("VEHICLE in_vehicle=", p.in_vehicle != null)
		if p.in_vehicle != null:
			_touch(9, Vector2(240.0, vp.y - 110.0 - 100.0), true)
	elif fr == 154:
		_drag(9, Vector2(260.0, vp.y - 110.0 - 260.0), Vector2(20.0, -160.0))
	elif fr == 190:
		if p.in_vehicle != null:
			print("DRIVE speed=", snappedf(p.in_vehicle.linear_velocity.length(), 0.1), " th=", snappedf(p.in_vehicle.engine_force, 1.0))
		_touch(9, Vector2(260.0, vp.y - 110.0 - 260.0), false)
		return true
	return false

