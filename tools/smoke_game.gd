extends SceneTree

var frames := 0
var world
var phase := 0


func _initialize() -> void:
	GS.load_cfg()
	GS.map_id = "songnan"
	GS.custom_map = ""
	GS.edit_mode = false
	GS.battle_min = 60.0
	world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 10:
		var p = world.player
		print("map=", world.map_def.get("name", "?"), " sectors=", world.sectors.size(), " vehicles=", world.vehicles.size(),
			" weapons=", Player.WEAPONS.size(), " quality=", GS.quality, " tickets=", world.tickets_us)
		# 武器切换
		for i in range(Player.WEAPONS.size()):
			p.switch_weapon(i)
			print("  w", i, "=", p.weapon_name(), " mag=", p.mag, " ammo=", p.ammo)
		p.switch_weapon(3)
		p.try_fire()
		print("  shotgun ammo after fire=", p.ammo)
		p.switch_weapon(0)
		p.throw_grenade()
		var gn := root.find_children("*", "Grenade", true, false)
		print("  grenade nodes=", gn.size(), " grenades=", p.grenades, " pickups=", world.pickups.size(), " score=", world.p_score)
	if frames == 20 and world.vehicles.size() > 0:
		var v = world.vehicles[0]
		world.player.global_position = v.global_position + Vector3(3.0, 0.2, 0.0)
	if frames == 25 and world.vehicles.size() > 0:
		world.player.toggle_vehicle()
		print("entered vehicle=", world.player.in_vehicle != null)
		if world.player.in_vehicle != null:
			world.player.in_vehicle.throttle_override = 1.0
	if frames == 150 and world.vehicles.size() > 0:
		var v = world.vehicles[0]
		print("vehicle pos=", world.player.global_position, " veh=", v.global_position, " hp=", v.hp)
		world.player.toggle_vehicle()
		print("exited vehicle=", world.player.in_vehicle == null, " player=", world.player.global_position)
	if frames == 100:
		# 站点推进：把玩家瞬移到据点里模拟占领加速
		world.player.dead = false
		world.player.global_position = world.cap_pos + Vector3(0, 0.3, 0)
		world.cap_prog = 0.90
	if frames > 100 and frames < 185:
		world.player.global_position = world.cap_pos + Vector3(0, 0.3, 0)
	if frames > 100 and frames < 190 and frames % 10 == 0:
		print("  dbg f=", frames, " prog=", snappedf(world.cap_prog,0.01), " ours=", world._count_in_zone(0), " theirs=", world._count_in_zone(1), " ppos=", world.player.global_position, " dead=", world.player.dead, " sec=", world.sector_i)
	if frames == 190:
		print("after capture: sector_i=", world.sector_i, " cap_pos=", world.cap_pos, " feed=", world.feed)
		world.apply_quality(0)
		print("quality0 ssao=", world.env_res.ssao_enabled, " shadow=", world.sun_node.shadow_enabled)
		world.apply_quality(3)
		print("quality3 ssao=", world.env_res.ssao_enabled, " shadow_dist=", world.sun_node.directional_shadow_max_distance)
		return true
	return false