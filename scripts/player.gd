class_name Player
extends CharacterBody3D

const WALK := 5.6
const SPRINT := 8.4
const CROUCH := 3.0
const ACCEL := 14.0
const JUMP_V := 5.2
const GRAVITY := 19.0

const STIFF := 240.0
const DAMP := 22.0

const WEAPONS := [
	{
		"name": "M416 步枪",
		"path": "",
		"len": 0.52,
		"base": Vector3(0.20, -0.155, -0.30),
		"ads": Vector3(0.01, -0.075, -0.30),
		"mag": 30,
		"reserve": 150,
		"dmg": 26.0,
		"interval": 0.095,
		"kick": Vector2(0.010, 0.028),
		"spread": 0.006,
		"ads_fov": 38.0,
		"reload": 1.9,
		"auto": true,
		"ammo_snd": -4.0,
		"pellets": 1,
		"falloff": [60.0, 140.0, 0.55],
		"scale": 1.0,
		"mag_shape": 0,
	},
	{
		"name": "G17 手枪",
		"path": "res://assets/props/service_pistol/service_pistol.gltf",
		"len": 0.22,
		"base": Vector3(0.13, -0.12, -0.34),
		"ads": Vector3(0.0, -0.07, -0.32),
		"hide": ["_b", "magazine", "bullet"],
		"mag": 12,
		"reserve": 60,
		"dmg": 40.0,
		"interval": 0.17,
		"kick": Vector2(0.013, 0.040),
		"spread": 0.008,
		"ads_fov": 50.0,
		"reload": 1.5,
		"auto": false,
		"ammo_snd": -3.0,
		"pellets": 1,
		"falloff": [25.0, 60.0, 0.5],
		"scale": 1.0,
		"mag_shape": 0,
	},
	{
		"name": "UMP45 冲锋枪",
		"path": "",
		"len": 0.42,
		"base": Vector3(0.19, -0.15, -0.28),
		"ads": Vector3(0.01, -0.075, -0.28),
		"mag": 30,
		"reserve": 180,
		"dmg": 21.0,
		"interval": 0.072,
		"kick": Vector2(0.008, 0.019),
		"spread": 0.010,
		"ads_fov": 46.0,
		"reload": 1.6,
		"auto": true,
		"ammo_snd": -5.0,
		"pellets": 1,
		"falloff": [25.0, 70.0, 0.45],
		"scale": 0.74,
		"mag_shape": 1,
	},
	{
		"name": "S686 霰弹枪",
		"path": "",
		"len": 0.56,
		"base": Vector3(0.20, -0.16, -0.30),
		"ads": Vector3(0.01, -0.08, -0.30),
		"mag": 7,
		"reserve": 42,
		"dmg": 16.0,
		"interval": 0.72,
		"kick": Vector2(0.028, 0.085),
		"spread": 0.050,
		"ads_fov": 58.0,
		"reload": 2.6,
		"auto": false,
		"ammo_snd": -2.0,
		"pellets": 9,
		"falloff": [10.0, 34.0, 0.18],
		"scale": 1.0,
		"mag_shape": 2,
	},
	{
		"name": "AWM 狙击枪",
		"path": "",
		"len": 0.72,
		"base": Vector3(0.21, -0.16, -0.32),
		"ads": Vector3(0.0, -0.085, -0.30),
		"mag": 5,
		"reserve": 30,
		"dmg": 96.0,
		"interval": 1.15,
		"kick": Vector2(0.018, 0.095),
		"spread": 0.0014,
		"ads_fov": 16.0,
		"reload": 2.8,
		"auto": false,
		"ammo_snd": 0.0,
		"pellets": 1,
		"falloff": [150.0, 320.0, 0.8],
		"scale": 1.25,
		"mag_shape": 3,
	},
	{
		"name": "M249 轻机枪",
		"path": "",
		"len": 0.62,
		"base": Vector3(0.20, -0.17, -0.30),
		"ads": Vector3(0.01, -0.08, -0.30),
		"mag": 100,
		"reserve": 200,
		"dmg": 24.0,
		"interval": 0.066,
		"kick": Vector2(0.012, 0.026),
		"spread": 0.013,
		"ads_fov": 44.0,
		"reload": 4.6,
		"auto": true,
		"ammo_snd": -3.0,
		"pellets": 1,
		"falloff": [70.0, 170.0, 0.55],
		"scale": 1.1,
		"mag_shape": 1,
	},
]



var head: Node3D
var cam: Camera3D

var yaw := 0.0
var pitch := 0.0
var recoil := Vector2.ZERO
var recoil_vel := Vector2.ZERO

var health := 100.0
var weapon_i := 0
var ammo := 30
var mag := 30
var reserve := 150
var ammo_list: Array[int] = [30, 12, 30, 7, 5, 100]
var reserve_list: Array[int] = [150, 60, 180, 42, 30, 200]
var in_vehicle = null
var reload_t := 0.0
var fire_cd := 0.0
var trigger_prev := false
var aiming := false
var force_ads := false
var dead := false
var respawn_t := 0.0
var guard_t := 0.0
var hurt_t := 0.0
var hurt_dir := 0.0
var flinch := Vector2.ZERO
var kills := 0
var deaths := 0
var grenades := 3
var max_grenades := 4
var throw_cd := 0.0
var last_killer := ""

var spawn_point := Vector3.ZERO
var spawn_yaw := 0.0
var team := 0
var muzzle: OmniLight3D
var muzzle_t := 0.0
var viewmodel: Node3D
var gun_pivot: Node3D
var cap_shape: CollisionShape3D
var auto_duck := false
var _cap_probe: CapsuleShape3D
var _cap_q: PhysicsShapeQueryParameters3D
var bob_t := 0.0
var hit_t := 0.0
var step_t := 0.0
var s_shot: AudioStreamPlayer
var s_reload: AudioStreamPlayer
var s_hit: AudioStreamPlayer
var s_step: AudioStreamPlayer
var s_empty: AudioStreamPlayer
var shake_t := 0.0
var shake_amp := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	cap_shape = cs

	_cap_probe = CapsuleShape3D.new()
	_cap_probe.radius = 0.3
	_cap_q = PhysicsShapeQueryParameters3D.new()
	_cap_q.shape = _cap_probe
	_cap_q.collision_mask = 1
	_cap_q.exclude = [get_rid()]

	head = Node3D.new()
	head.position.y = 1.62
	add_child(head)

	cam = Camera3D.new()
	cam.fov = 80.0
	cam.near = 0.05
	head.add_child(cam)
	cam.current = true

	muzzle = OmniLight3D.new()
	muzzle.light_color = Color(1.0, 0.78, 0.42)
	muzzle.light_energy = 0.0
	muzzle.omni_range = 7.0
	muzzle.position = Vector3(0.20, 1.45, -0.55)
	add_child(muzzle)

	viewmodel = Node3D.new()
	cam.add_child(viewmodel)

	_build_audio()
	_build_gun()

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func cfg() -> Dictionary:
	return WEAPONS[weapon_i]


func weapon_name() -> String:
	return cfg()["name"]


func _build_audio() -> void:
	s_shot = _make_snd("shot", -4.0)
	s_reload = _make_snd("reload", -6.0)
	s_hit = _make_snd("hit", -8.0)
	s_step = _make_snd("step", -14.0)
	s_empty = _make_snd("empty", -10.0)


func _make_snd(n: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var path := "res://assets/audio/%s.wav" % n
	if ResourceLoader.exists(path):
		p.stream = load(path)
	p.volume_db = db
	add_child(p)
	return p


func _build_gun() -> void:
	if gun_pivot != null:
		gun_pivot.queue_free()
	gun_pivot = null

	var w := cfg()
	var path: String = w["path"]
	viewmodel.position = w["base"]

	if path == "":
		_build_rifle(w)
		return
	if not ResourceLoader.exists(path):
		_build_box_gun()
		return
	var sc := load(path) as PackedScene
	if sc == null:
		_build_box_gun()
		return

	var inst := sc.instantiate() as Node3D
	var hide: Array = w.get("hide", [])
	if hide.size() > 0:
		for n in inst.find_children("*", "Node3D", true, false):
			for pat in hide:
				if String(n.name).contains(String(pat)):
					(n as Node3D).visible = false
	var box := _aabb(inst, Transform3D.IDENTITY)
	var longest: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	var s: float = float(w["len"]) / maxf(longest, 0.001)
	inst.scale = Vector3(s, s, s)
	inst.position = -box.get_center() * s

	gun_pivot = Node3D.new()
	gun_pivot.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	gun_pivot.add_child(inst)
	viewmodel.add_child(gun_pivot)

	for m in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var mat := mi.get_active_material(0)
		if mat is StandardMaterial3D:
			var dm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			dm.albedo_color = Color(0.56, 0.54, 0.52)
			mi.material_override = dm


func _build_rifle(w: Dictionary = {}) -> void:
	var gun := Node3D.new()
	var sc: float = float(w.get("scale", 1.0))
	gun.scale = Vector3(0.40 * (0.84 + 0.16 * sc), 0.40 * (0.9 + 0.1 * sc), 0.40 * sc)
	gun.rotation_degrees.y = -4.0
	viewmodel.add_child(gun)
	var mag_shape: int = int(w.get("mag_shape", 0))

	var metal := Mats.metal(7.0, Color(0.17, 0.175, 0.18))
	var dark := Mats.flat(Color(0.085, 0.09, 0.095), 0.55)
	var poly := Mats.flat(Color(0.115, 0.12, 0.125), 0.72)
	var tan := Mats.flat(Color(0.19, 0.185, 0.17), 0.82)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.10, 0.22, 0.26)
	glass.metallic = 0.6
	glass.roughness = 0.08

	_gbox(gun, Vector3(0.058, 0.074, 0.30), Vector3(0, 0, 0), metal)
	_gbox(gun, Vector3(0.062, 0.020, 0.20), Vector3(0, 0.020, 0.03), dark)
	_gbox(gun, Vector3(0.044, 0.014, 0.28), Vector3(0, 0.046, -0.02), metal)
	for i in range(7):
		_gbox(gun, Vector3(0.046, 0.006, 0.010), Vector3(0, 0.055, 0.08 - i * 0.033), metal)
	_gbox(gun, Vector3(0.052, 0.054, 0.215), Vector3(0, -0.004, -0.265), tan)
	for i in range(5):
		_gbox(gun, Vector3(0.056, 0.008, 0.020), Vector3(0, -0.004, -0.18 - i * 0.042), poly)
	_gbox(gun, Vector3(0.030, 0.030, 0.055), Vector3(0, 0.062, -0.02), metal)
	_gbox(gun, Vector3(0.026, 0.045, 0.045), Vector3(0, 0.085, -0.03), dark)
	_gbox(gun, Vector3(0.022, 0.022, 0.012), Vector3(0, 0.085, -0.006), glass)

	_gcyl(gun, 0.0105, 0.26, Vector3(0, 0.006, -0.50), metal)
	_gcyl(gun, 0.0165, 0.060, Vector3(0, 0.006, -0.635), metal)
	_gcyl(gun, 0.0135, 0.030, Vector3(0, 0.006, -0.672), dark)
	_gbox(gun, Vector3(0.020, 0.030, 0.070), Vector3(0, 0.006, -0.44), metal)

	var mag := _gbox(gun, Vector3(0.030, 0.115, 0.058), Vector3(0, -0.085, -0.055), poly)
	mag.rotation_degrees.x = 10.0
	var mag2 := _gbox(gun, Vector3(0.026, 0.060, 0.050), Vector3(0, -0.145, -0.078), poly)
	mag2.rotation_degrees.x = 18.0
	var grip := _gbox(gun, Vector3(0.034, 0.098, 0.048), Vector3(0, -0.090, 0.105), poly)
	grip.rotation_degrees.x = -16.0
	_gbox(gun, Vector3(0.040, 0.020, 0.10), Vector3(0, 0.046, 0.10), metal)
	_gbox(gun, Vector3(0.036, 0.070, 0.14), Vector3(0, 0.004, 0.225), poly)
	_gbox(gun, Vector3(0.040, 0.052, 0.05), Vector3(0, 0.012, 0.305), dark)
	var guard := _gbox(gun, Vector3(0.010, 0.010, 0.060), Vector3(0, -0.052, -0.13), metal)
	guard.rotation_degrees.z = 90.0
	_gbox(gun, Vector3(0.028, 0.018, 0.030), Vector3(0.034, -0.004, -0.03), metal)
	if mag_shape == 1:
		# 大容量弹鼓/弹箱
		_gbox(gun, Vector3(0.075, 0.115, 0.105), Vector3(0, -0.105, -0.055), poly)
		_gbox(gun, Vector3(0.030, 0.030, 0.06), Vector3(0, -0.045, -0.055), metal)
	elif mag_shape == 2:
		# 霰弹枪管与护木
		_gcyl(gun, 0.0155, 0.34, Vector3(0, 0.028, -0.52), metal)
		_gbox(gun, Vector3(0.062, 0.050, 0.18), Vector3(0, -0.012, -0.34), dark)
		_gbox(gun, Vector3(0.052, 0.070, 0.20), Vector3(0, -0.012, 0.20), poly)
	elif mag_shape == 3:
		# 高倍狙击镜
		_gcyl(gun, 0.034, 0.30, Vector3(0, 0.105, -0.06), metal)
		_gcyl(gun, 0.040, 0.045, Vector3(0, 0.105, -0.21), dark)
		_gcyl(gun, 0.040, 0.045, Vector3(0, 0.105, 0.09), dark)
		_gbox(gun, Vector3(0.020, 0.040, 0.030), Vector3(0, 0.070, -0.12), metal)
		_gbox(gun, Vector3(0.020, 0.040, 0.030), Vector3(0, 0.070, 0.02), metal)
		_gcyl(gun, 0.012, 0.42, Vector3(0, 0.006, -0.60), metal)


func _gbox(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _gcyl(parent: Node3D, radius: float, length: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.x = 90.0
	parent.add_child(mi)
	return mi


func _aabb(node: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var has := false
	if node is Node3D:
		if not (node as Node3D).visible:
			return out
		xf = xf * (node as Node3D).transform
	if node is MeshInstance3D:
		out = xf * (node as MeshInstance3D).get_aabb()
		has = true
	for c in node.get_children():
		var a := _aabb(c, xf)
		if a.size != Vector3.ZERO:
			out = a if not has else out.merge(a)
			has = true
	return out


func _build_box_gun() -> void:
	var metal := Mats.flat(Color(0.16, 0.16, 0.17), 0.55, 0.2)
	var dark := Mats.flat(Color(0.22, 0.19, 0.15), 0.85)
	var body := MeshInstance3D.new()
	var bb := BoxMesh.new()
	bb.size = Vector3(0.075, 0.105, 0.42)
	body.mesh = bb
	body.material_override = metal
	viewmodel.add_child(body)
	var stock := MeshInstance3D.new()
	var sb := BoxMesh.new()
	sb.size = Vector3(0.058, 0.088, 0.2)
	stock.mesh = sb
	stock.material_override = dark
	stock.position = Vector3(0.0, -0.018, 0.17)
	viewmodel.add_child(stock)


func switch_weapon(i: int) -> void:
	if in_vehicle != null:
		return
	if i < 0 or i >= WEAPONS.size() or i == weapon_i:
		return
	ammo_list[weapon_i] = ammo
	reserve_list[weapon_i] = reserve
	weapon_i = i
	ammo = ammo_list[i]
	reserve = reserve_list[i]
	mag = int(cfg()["mag"])
	reload_t = 0.0
	fire_cd = 0.35
	_build_gun()



func _unhandled_input(event: InputEvent) -> void:
	if GS.touch != null:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not dead:
		var s := 0.0022 * (0.42 if aiming else 1.0)
		yaw -= event.relative.x * s
		pitch = clamp(pitch - event.relative.y * s, -1.45, 1.45)
	elif event is InputEventMouseButton and event.pressed and not dead:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			switch_weapon((weapon_i + 1) % WEAPONS.size())
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			switch_weapon((weapon_i + WEAPONS.size() - 1) % WEAPONS.size())
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			ping_marker()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			pass
		elif event.keycode >= KEY_1 and event.keycode <= KEY_6:
			switch_weapon(event.keycode - KEY_1)
		elif event.keycode == KEY_Q:
			switch_weapon(1)
		elif event.keycode == KEY_F:
			toggle_vehicle()
		elif event.keycode == KEY_G:
			throw_grenade()
		elif event.keycode == KEY_V:
			ping_marker()


func ping_marker() -> void:
	if dead:
		return
	var w = get_tree().current_scene
	if w != null and w.has_method("ping_from_player"):
		w.ping_from_player()


func toggle_vehicle() -> void:
	if in_vehicle != null:
		var cur = in_vehicle
		if is_instance_valid(cur) and cur.has_method("can_exit") and not cur.can_exit():
			var w0 = get_tree().current_scene
			if w0 != null and w0.has_method("feed_msg"):
				w0.feed_msg("降落到低空后再按 F 下机")
			return
		exit_vehicle(false)
		return
	if dead:
		return
	var best = null
	var bd := 7.5
	for v in get_tree().get_nodes_in_group("vehicles"):
		if not is_instance_valid(v) or v.dead or v.driver != null:
			continue
		var d: float = global_position.distance_to(v.global_position)
		if d < bd:
			bd = d
			best = v
	for t in get_tree().get_nodes_in_group("tanks"):
		if not is_instance_valid(t) or t.dead or t.team != team or t.driver != null:
			continue
		var d2: float = global_position.distance_to(t.global_position)
		if d2 < bd - 0.5:
			bd = d2
			best = t
	for p in get_tree().get_nodes_in_group("planes"):
		if not is_instance_valid(p) or p.dead or p.team != team or p.driver != null or not p.parked:
			continue
		var d3: float = global_position.distance_to(p.global_position)
		if d3 < bd + 2.0:
			bd = d3
			best = p
	if best != null:
		enter_vehicle(best)


func enter_vehicle(v) -> void:
	in_vehicle = v
	v.driver = self
	if cap_shape != null:
		cap_shape.set_deferred("disabled", true)
	visible = false
	aiming = false
	reload_t = 0.0
	yaw = v.rotation.y
	pitch = 0.0
	if v.has_method("on_enter_driver"):
		v.on_enter_driver(self)


func exit_vehicle(force: bool = false) -> void:
	if in_vehicle == null:
		return
	var v = in_vehicle
	in_vehicle = null
	if is_instance_valid(v):
		v.driver = null
		if v.get("engine_force") != null:
			v.set("engine_force", 0.0)
		if v.has_method("on_exit_driver"):
			v.on_exit_driver()
		if v.has_method("is_aircraft") and force and v.global_position.y > 9.0:
			global_position = v.global_position
		elif v.has_method("is_tank"):
			global_position = v.global_position + v.global_transform.basis.x * -3.6 + Vector3(0.0, 0.45, 0.0)
		elif v.has_method("is_aircraft"):
			global_position = v.global_position + v.global_transform.basis.x * 5.5 + Vector3(0.0, 0.3, 0.0)
		else:
			global_position = v.global_position + v.global_transform.basis.x * -2.8 + Vector3(0.0, 0.4, 0.0)
	if cam != null:
		cam.position = Vector3.ZERO
		cam.rotation = Vector3.ZERO
		cam.fov = 80.0
	visible = true
	if cap_shape != null:
		cap_shape.set_deferred("disabled", false)
	velocity = Vector3.ZERO
	if force:
		dead = false


func add_shake(amp: float, dur: float) -> void:
	shake_amp = maxf(shake_amp if shake_t > 0.0 else 0.0, amp)
	shake_t = maxf(shake_t, dur)


func _process(delta: float) -> void:
	var sh := Vector3.ZERO
	if shake_t > 0.0:
		shake_t -= delta
		var k: float = clampf(shake_t / 0.5, 0.0, 1.0) * shake_amp
		sh = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * k
		if shake_t <= 0.0:
			shake_amp = 0.0
	if dead:
		if viewmodel:
			viewmodel.visible = false
		respawn_t -= delta
		if respawn_t <= 0.0:
			_respawn()
		return
	var touch_on: bool = GS.touch != null and is_instance_valid(GS.touch)
	if touch_on:
		var ld: Vector2 = GS.touch.take_look()
		if ld != Vector2.ZERO:
			var ts := 0.0042 * (0.45 if aiming else 1.0)
			yaw -= ld.x * ts
			pitch = clamp(pitch - ld.y * ts, -1.45, 1.45)
		if GS.touch.take_tap("reload"):
			start_reload()
		if GS.touch.take_tap("switch"):
			switch_weapon((weapon_i + 1) % WEAPONS.size())
		if GS.touch.take_tap("grenade"):
			throw_grenade()
		if GS.touch.take_tap("mark"):
			ping_marker()
		if GS.touch.take_tap("interact"):
			toggle_vehicle()
	if in_vehicle != null:
		if viewmodel:
			viewmodel.visible = false
		if not is_instance_valid(in_vehicle):
			in_vehicle = null
			return
		var v = in_vehicle
		aiming = false
		if guard_t > 0.0:
			guard_t -= delta
		if hurt_t > 0.0:
			hurt_t -= delta
		flinch = flinch.lerp(Vector2.ZERO, delta * 6.0)
		rotation.y = yaw + flinch.x
		head.rotation.x = 0.0
		# 第三人称追尾相机：围绕载具，按准星方向俯仰
		var dir3 := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
		var anchor: Vector3 = v.global_position + Vector3(0.0, 2.2, 0.0)
		var dist_back := 10.0
		var up_h := 3.4
		var want_fov := 82.0
		if v.has_method("is_aircraft"):
			anchor = v.global_position + Vector3(0.0, 2.3, 0.0)
			dist_back = 14.5
			up_h = 5.2
			want_fov = 90.0
		elif v.has_method("is_tank"):
			anchor = v.global_position + Vector3(0.0, 2.5, 0.0)
			dist_back = 12.0
			up_h = 3.6
			want_fov = 80.0
		var cam_pos: Vector3 = anchor - dir3 * dist_back + Vector3(0.0, up_h, 0.0)
		if cam_pos.y < 0.5:
			cam_pos.y = 0.5
		cam_pos += sh
		cam.global_transform = Transform3D(Basis.IDENTITY, cam_pos)
		var look_pt: Vector3 = anchor + dir3 * 40.0
		if cam_pos.distance_to(look_pt) > 0.2:
			cam.look_at(look_pt, Vector3.UP)
		cam.fov = lerp(cam.fov, want_fov, delta * 8.0)
		if ((touch_on and GS.touch.is_held("fire")) or (not touch_on and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))):
			if not v.has_method("is_tank") and not v.has_method("is_aircraft"):
				v.try_fire(cam.global_position, -cam.global_transform.basis.z, get_rid(), get_tree().current_scene)
		return
	if viewmodel:
		viewmodel.visible = true

	var w := cfg()
	aiming = force_ads or (not touch_on and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)) or (touch_on and GS.touch.is_held("ads"))
	var sprinting_now: bool = ((Input.is_physical_key_pressed(KEY_SHIFT) and Input.is_physical_key_pressed(KEY_W)) or (touch_on and GS.touch.move.y > 0.86)) and velocity.length() > 6.0
	var target_fov: float = float(w["ads_fov"]) if aiming else (88.0 if sprinting_now else 80.0)
	cam.fov = lerp(cam.fov, target_fov, delta * (15.0 if aiming else 8.0))
	if cam != null:
		cam.position = sh
	if guard_t > 0.0:
		guard_t -= delta
	if hurt_t > 0.0:
		hurt_t -= delta
	flinch = flinch.lerp(Vector2.ZERO, delta * 6.0)

	recoil_vel += (-STIFF * recoil - DAMP * recoil_vel) * delta
	recoil += recoil_vel * delta

	rotation.y = yaw + recoil.x + flinch.x
	head.rotation.x = clamp(pitch + recoil.y + flinch.y, -1.5, 1.5)

	if fire_cd > 0.0:
		fire_cd -= delta
	if throw_cd > 0.0:
		throw_cd -= delta
	if muzzle_t > 0.0:
		muzzle_t -= delta
		muzzle.light_energy = lerp(muzzle.light_energy, 0.0, delta * 18.0)

	if reload_t > 0.0:
		reload_t -= delta
		if reload_t <= 0.0:
			var need := mag - ammo
			var take: int = mini(need, reserve)
			ammo += take
			reserve -= take

	if Input.is_key_pressed(KEY_R):
		start_reload()

	var trigger: bool = (touch_on and GS.touch.is_held("fire")) or (not touch_on and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	var fire_now: bool = trigger if bool(w["auto"]) else (trigger and not trigger_prev)
	trigger_prev = trigger
	if fire_now and fire_cd <= 0.0:
		try_fire()

	if viewmodel:
		var spd := Vector2(velocity.x, velocity.z).length()
		bob_t += delta * (2.2 + spd * 1.5)
		var amp: float = minf(spd, 6.0) / 6.0
		var bx: float = sin(bob_t) * 0.008 * amp
		var by: float = absf(cos(bob_t)) * 0.007 * amp
		var want: Vector3 = w["ads"] if aiming else w["base"]
		var breath := Vector3(sin(bob_t * 0.6) * 0.0016, cos(bob_t * 0.45) * 0.0012, 0.0) if aiming else Vector3.ZERO
		var tgt := want + Vector3(bx, by - recoil.y * 0.35, recoil.y * 0.5) + breath
		viewmodel.position = viewmodel.position.lerp(tgt, delta * 14.0)
		viewmodel.visible = not aiming

	if hit_t > 0.0:
		hit_t -= delta

	if is_on_floor() and Vector2(velocity.x, velocity.z).length() > 1.2:
		step_t -= delta
		if step_t <= 0.0:
			step_t = 0.30 if velocity.length() > 6.0 else 0.44
			if s_step:
				s_step.play()


func _physics_process(delta: float) -> void:
	if dead:
		velocity = Vector3.ZERO
		return
	if in_vehicle != null:
		if is_instance_valid(in_vehicle):
			global_position = in_vehicle.global_position + Vector3(0.0, 0.42, 0.0)
		velocity = Vector3.ZERO
		return

	var touch_on: bool = GS.touch != null and is_instance_valid(GS.touch)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_physical_key_pressed(KEY_SPACE) or (touch_on and GS.touch.is_held("jump")):
		velocity.y = JUMP_V

	var dir := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		dir.z -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		dir.z += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		dir.x += 1.0
	if touch_on:
		var mv: Vector2 = GS.touch.move
		dir.x += mv.x
		dir.z -= mv.y
	dir = dir.normalized().rotated(Vector3.UP, yaw)

	var crouching := Input.is_physical_key_pressed(KEY_CTRL)
	var sprinting: bool = (Input.is_physical_key_pressed(KEY_SHIFT) and Input.is_physical_key_pressed(KEY_W)) or (touch_on and GS.touch.move.y > 0.86)
	var speed := CROUCH if crouching else (SPRINT if sprinting else WALK)
	if aiming:
		speed = minf(speed, 3.4)

	var wish := dir * speed
	velocity.x = lerp(velocity.x, wish.x, ACCEL * delta)
	velocity.z = lerp(velocity.z, wish.z, ACCEL * delta)

	# 楼梯间等低矮处自动低头通过
	auto_duck = false
	if not crouching and is_on_floor():
		_cap_probe.height = 1.84
		_cap_q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0.0, 1.0, 0.0))
		auto_duck = not get_world_3d().direct_space_state.intersect_shape(_cap_q, 1).is_empty()
	var ducked := crouching or auto_duck
	head.position.y = lerp(head.position.y, 1.02 if ducked else 1.62, delta * 10.0)
	if cap_shape != null:
		var cap: CapsuleShape3D = cap_shape.shape
		var want_h := 1.16 if ducked else 1.8
		if absf(cap.height - want_h) > 0.01:
			if auto_duck or (ducked and cap.height > want_h):
				cap.height = want_h
			else:
				cap.height = lerp(cap.height, want_h, delta * 12.0)
			cap_shape.position.y = cap.height * 0.5
	if is_on_floor():
		_try_step_up(Vector3(velocity.x, 0.0, velocity.z) * delta)
	move_and_slide()


# 台阶 / 楼梯踏步自动抬升：抬高 0.45m 能过去、落下来踩着实地就迈上去
func _try_step_up(motion: Vector3) -> void:
	if Vector2(motion.x, motion.z).length() < 0.002:
		return
	if not is_on_floor():
		return
	var fwd := Vector3(motion.x, 0.0, motion.z)
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, fwd, hit):
		return
	if hit.get_normal().y > 0.65:
		return
	var max_rise := 0.40
	var dirn := fwd.normalized()
	var space := get_world_3d().direct_space_state
	# 1) 直接探前方落脚面：适合楼梯踏步、门口台阶，头顶有楼板也不影响
	for dist in [0.46, 0.56, 0.66]:
		var pp: Vector3 = global_position + dirn * dist
		var rq := PhysicsRayQueryParameters3D.create(pp + Vector3.UP * (max_rise + 0.06), pp + Vector3.DOWN * 0.05)
		rq.collision_mask = 1
		rq.exclude = [get_rid()]
		var rh: Dictionary = space.intersect_ray(rq)
		if rh.is_empty():
			continue
		if rh.normal.y < 0.7:
			continue
		var ny: float = rh.position.y
		var rise: float = ny - global_position.y
		if rise <= 0.06 or rise > max_rise:
			continue
		var np: Vector3 = rh.position + Vector3(0.0, 0.02, 0.0)
		var slim_h: float = 1.2 if auto_duck else 1.76
		var cap := CapsuleShape3D.new()
		cap.radius = 0.38
		cap.height = slim_h
		var pq := PhysicsShapeQueryParameters3D.new()
		pq.shape = cap
		pq.transform = Transform3D(Basis.IDENTITY, np + Vector3(0.0, slim_h * 0.5 + 0.01, 0.0))
		pq.collision_mask = 1
		pq.exclude = [get_rid()]
		if space.intersect_shape(pq, 1).size() > 0:
			continue
		global_position = np
		velocity.y = 0.0
		return
	# 2) 兜底：抬高胶囊再落下（台阶边缘不规则时）
	var hn := Vector2(fwd.x, fwd.z).normalized()
	var probe := fwd + Vector3(hn.x, 0.0, hn.y) * 0.3
	for lift in [0.12, 0.2, 0.28, 0.36, 0.44, 0.52, 0.58]:
		var up_t := Transform3D(global_transform.basis, global_position + Vector3.UP * lift)
		if test_move(up_t, probe):
			continue
		var ahead := Transform3D(global_transform.basis, up_t.origin + probe)
		var land := KinematicCollision3D.new()
		if not test_move(ahead, Vector3.DOWN * (lift + 0.08), land):
			continue
		if land.get_normal().y < 0.35:
			continue
		var ny2: float = ahead.origin.y + land.get_travel().y
		var rise2: float = ny2 - global_position.y
		if rise2 > 0.06 and rise2 <= max_rise:
			var np2: Vector3 = ahead.origin + land.get_travel()
			np2.y = ny2
			global_position = np2
			velocity.y = 0.0
			return


func try_fire() -> void:
	if reload_t > 0.0:
		return
	if ammo <= 0:
		if s_empty:
			s_empty.play()
		start_reload()
		return
	var w := cfg()
	ammo -= 1
	fire_cd = float(w["interval"])
	muzzle_t = 0.05
	muzzle.light_energy = 3.2
	if s_shot:
		s_shot.volume_db = float(w["ammo_snd"])
		s_shot.play()

	var kick: Vector2 = w["kick"]
	var k := Vector2(randf_range(-1.0, 1.0) * kick.x * 0.35, kick.y + randf() * kick.y * 0.3)
	var mul := 0.75 if aiming else 1.0
	recoil_vel += k * mul * 60.0

	var spread: float = float(w["spread"])
	if aiming:
		spread *= (0.72 if int(w.get("pellets", 1)) > 1 else 0.45)
	if velocity.length() > 1.0:
		spread += 0.012
	if Input.is_physical_key_pressed(KEY_SHIFT) and velocity.length() > 5.0:
		spread += 0.014

	var pellets: int = int(w.get("pellets", 1))
	var dmg0: float = float(w["dmg"])
	for i in range(pellets):
		_cast_bullet(cam.global_position, -cam.global_transform.basis.z, spread, dmg0, w)


func _cast_bullet(origin: Vector3, dir: Vector3, spread: float, dmg: float, w: Dictionary = {}) -> void:
	var b: Basis = cam.global_transform.basis
	var d := (dir + b.x * randf_range(-spread, spread) + b.y * randf_range(-spread, spread)).normalized()
	var q := PhysicsRayQueryParameters3D.create(origin, origin + d * 320.0)
	q.exclude = [get_rid()]
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var col = hit.get("collider")
	if col != null and col.has_method("take_damage"):
		var fo: Array = w.get("falloff", [999.0, 1000.0, 1.0])
		var dist: float = origin.distance_to(hit.position)
		var f: float = clampf((dist - float(fo[0])) / maxf(float(fo[1]) - float(fo[0]), 0.01), 0.0, 1.0)
		col.take_damage(dmg * lerp(1.0, float(fo[2]), f), self)
		hit_t = 0.18
		if s_hit:
			s_hit.play()
	else:
		_spawn_impact(hit.position, hit.normal)



func _spawn_impact(pos: Vector3, normal: Vector3) -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.06
	s.height = 0.12
	m.mesh = s
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.72, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.6, 0.2)
	mat.emission_energy_multiplier = 2.0
	m.material_override = mat
	root.add_child(m)
	m.global_position = pos + normal * 0.03
	var tw := m.create_tween()
	tw.tween_interval(2.5)
	tw.tween_callback(m.queue_free)


func start_reload() -> void:
	if reload_t > 0.0 or ammo == mag or reserve <= 0:
		return
	reload_t = float(cfg()["reload"])
	if s_reload:
		s_reload.play()


func take_damage(dmg: float, from, dir := Vector3.ZERO) -> void:
	if dead or guard_t > 0.0:
		return
	if from != null and from.team == team:
		return
	health -= dmg
	if from != null and from is Node3D:
		hurt_feedback(dir, (from as Node3D).global_position)
	if from is Soldier:
		last_killer = "敌方士兵"
	if health <= 0.0:
		die()


func hurt_feedback(dir: Vector3, from_pos: Vector3) -> void:
	var d := from_pos - global_position
	d.y = 0.0
	if d.length() < 0.01:
		return
	hurt_dir = wrapf(atan2(d.x, -d.z) - yaw, -PI, PI)
	hurt_t = 1.0
	flinch += Vector2(randf_range(-0.012, 0.012), 0.014)


func add_kill() -> void:
	kills += 1


func throw_grenade() -> void:
	if dead or in_vehicle != null or grenades <= 0 or throw_cd > 0.0:
		return
	grenades -= 1
	throw_cd = 0.9
	var g := Grenade.new()
	var root := get_tree().current_scene
	if root == null:
		root = get_parent()
	root.add_child(g)
	g.global_position = cam.global_position - cam.global_transform.basis.z * 0.7 + Vector3(0, -0.1, 0)
	g.vel = -cam.global_transform.basis.z * 18.0 + Vector3(0, 5.2, 0) + Vector3(velocity.x, 0.0, velocity.z) * 0.5
	g.owner_node = self


func refill_all() -> void:
	for i in range(WEAPONS.size()):
		ammo_list[i] = int(WEAPONS[i]["mag"])
		reserve_list[i] = int(WEAPONS[i]["reserve"])
	ammo = ammo_list[weapon_i]
	reserve = reserve_list[weapon_i]
	grenades = max_grenades


func heal(v: float) -> void:
	health = minf(100.0, health + v)


func die() -> void:
	if in_vehicle != null:
		exit_vehicle(false)
	dead = true
	deaths += 1
	respawn_t = 2.6
	velocity = Vector3.ZERO
	aiming = false
	visible = true


func _respawn() -> void:
	dead = false
	health = 100.0
	for i in range(WEAPONS.size()):
		ammo_list[i] = int(WEAPONS[i]["mag"])
		reserve_list[i] = int(WEAPONS[i]["reserve"])
	ammo = ammo_list[weapon_i]
	reserve = reserve_list[weapon_i]
	grenades = 3
	mag = int(cfg()["mag"])
	reload_t = 0.0
	fire_cd = 0.2
	trigger_prev = false
	aiming = false
	hurt_t = 0.0
	flinch = Vector2.ZERO
	guard_t = 1.5
	last_killer = ""
	if viewmodel:
		viewmodel.visible = true
	recoil = Vector2.ZERO
	recoil_vel = Vector2.ZERO
	global_position = spawn_point + Vector3(randf_range(-3, 3), 0.1, randf_range(-3, 3))
	velocity = Vector3.ZERO
	yaw = spawn_yaw
	pitch = 0.0
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
