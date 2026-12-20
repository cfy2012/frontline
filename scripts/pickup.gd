class_name Pickup
extends Node3D

var kind := "ammo"  # ammo / med / airdrop
var world_ref = null
var active := true
var respawn_cd := 0.0
var drop_from := 0.0
var mesh_root: Node3D
var beam: MeshInstance3D
var light_node: OmniLight3D
var descend_t := 0.0


func _ready() -> void:
	_build()
	if drop_from > 0.0:
		global_position.y += drop_from
		descend_t = drop_from / 9.0


func _physics_process(delta: float) -> void:
	if drop_from > 0.0:
		global_position.y = maxf(0.0, global_position.y - drop_from * delta / descend_t)
		if global_position.y <= 0.0:
			drop_from = 0.0
	if not active:
		respawn_cd -= delta
		if respawn_cd <= 0.0 and kind != "airdrop":
			active = true
			mesh_root.visible = true
			beam.visible = true
			light_node.visible = true
		return
	var pl := get_tree().get_first_node_in_group("player")
	if pl == null or pl.dead:
		return
	if global_position.distance_to(pl.global_position) < 1.9:
		_collect(pl)


func _collect(pl) -> void:
	match kind:
		"ammo":
			pl.refill_all()
			world_ref.add_score(30)
			world_ref.feed_msg("弹药补给已补充")
		"med":
			pl.heal(100.0)
			world_ref.add_score(30)
			world_ref.feed_msg("医疗补给：生命已恢复")
		"airdrop":
			pl.refill_all()
			pl.heal(100.0)
			pl.grenades = pl.max_grenades
			world_ref.add_score(150)
			world_ref.feed_msg("空投补给已拾取 +150")
	if kind == "airdrop":
		queue_free()
		return
	active = false
	respawn_cd = 28.0
	mesh_root.visible = false
	beam.visible = false
	light_node.visible = false


func _build() -> void:
	var body_col: Color
	var stripe: Color
	var beam_col: Color
	match kind:
		"med":
			body_col = Color(0.86, 0.88, 0.86)
			stripe = Color(0.82, 0.20, 0.18)
			beam_col = Color(0.95, 0.35, 0.30, 0.55)
		"airdrop":
			body_col = Color(0.86, 0.30, 0.12)
			stripe = Color(0.95, 0.92, 0.85)
			beam_col = Color(0.98, 0.62, 0.20, 0.55)
		_:
			body_col = Color(0.36, 0.38, 0.20)
			stripe = Color(0.85, 0.75, 0.25)
			beam_col = Color(0.55, 0.95, 0.65, 0.55)
	mesh_root = Node3D.new()
	add_child(mesh_root)
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 0.55, 0.6)
	box.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = body_col
	bmat.roughness = 0.7
	box.material_override = bmat
	box.position = Vector3(0, 0.30, 0)
	mesh_root.add_child(box)
	var band := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.94, 0.16, 0.64)
	band.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = stripe
	smat.roughness = 0.6
	band.material_override = smat
	band.position = Vector3(0, 0.30, 0)
	mesh_root.add_child(band)
	beam = MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.22
	tm.bottom_radius = 0.22
	tm.height = 8.0
	beam.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = beam_col
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = tmat
	beam.position = Vector3(0, 4.2, 0)
	add_child(beam)
	light_node = OmniLight3D.new()
	light_node.light_color = beam_col
	light_node.light_energy = 1.4
	light_node.omni_range = 7.0
	light_node.position = Vector3(0, 1.0, 0)
	add_child(light_node)
