class_name Grenade
extends Node3D

var vel := Vector3.ZERO
var fuse := 2.6
var owner_node = null
var exploded := false


func _physics_process(delta: float) -> void:
	if exploded:
		return
	fuse -= delta
	vel.y -= 16.0 * delta
	var space := get_world_3d().direct_space_state
	var from := global_position
	var to := from + vel * delta
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		global_position = hit.position + hit.normal * 0.14
		vel = vel.bounce(hit.normal) * 0.4
		if vel.length() < 1.3:
			vel = Vector3.ZERO
	else:
		global_position = to
	rotation.x += delta * 9.0
	if fuse <= 0.0:
		_explode()


func _explode() -> void:
	exploded = true
	var pos := global_position + Vector3(0, 0.3, 0)
	var root := get_tree().current_scene
	if root != null and root.has_method("spawn_tracer"):
		root.spawn_tracer(pos, pos + Vector3(0, 6, 0))
	var flash := OmniLight3D.new()
	flash.light_color = Color(1.0, 0.7, 0.35)
	flash.light_energy = 9.0
	flash.omni_range = 14.0
	flash.position = Vector3(0, 0.5, 0)
	add_child(flash)
	var ball := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.4
	bm.height = 0.8
	ball.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.albedo_color = Color(1.0, 0.6, 0.25, 0.9)
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material_override = bmat
	add_child(ball)
	var tw := create_tween()
	tw.tween_property(ball, "scale", Vector3.ONE * 3.2, 0.25)
	tw.parallel().tween_property(flash, "light_energy", 0.0, 0.35)
	tw.tween_interval(0.2)
	tw.tween_callback(queue_free)

	for s in get_tree().get_nodes_in_group("soldiers"):
		if not is_instance_valid(s) or s.dead:
			continue
		if owner_node != null and s.team == owner_node.team:
			continue
		var d: float = s.global_position.distance_to(pos)
		if d < 8.5:
			s.take_damage(170.0 * (1.0 - d / 8.5) + 20.0, owner_node)
	for v in get_tree().get_nodes_in_group("vehicles"):
		if is_instance_valid(v) and not v.dead and v.global_position.distance_to(pos) < 7.0:
			v.take_damage(220.0)
	# 手雷对建筑：只有贴墙才炸得动
	var wref = root if root != null else get_parent()
	if wref != null and wref.has_method("damage_buildings_at"):
		wref.damage_buildings_at(pos, 2.5, 170.0, owner_node, 0.25)
