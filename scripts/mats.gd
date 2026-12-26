class_name Mats

const ROOT := "res://assets/pbr/"


static func tex(dir: String, suffix: String) -> Texture2D:
	var p := ROOT + dir + "/" + dir + "_1K-JPG_" + suffix + ".jpg"
	if not ResourceLoader.exists(p):
		return null
	return load(p)


static func pbr(dir: String, uv: float, tint := Color(1, 1, 1), nscale := 1.0, rough := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var c := tex(dir, "Color")
	if c:
		m.albedo_texture = c
	m.albedo_color = tint
	var n := tex(dir, "NormalGL")
	if n:
		m.normal_enabled = true
		m.normal_texture = n
		m.normal_scale = nscale
	var r := tex(dir, "Roughness")
	if r:
		m.roughness_texture = r
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(uv, uv, uv)
	m.uv1_triplanar_sharpness = 4.0
	return m


static func pbr_metal(dir: String, uv: float, tint := Color(1, 1, 1), metallic := 0.6, nscale := 1.3) -> StandardMaterial3D:
	var m := pbr(dir, uv, tint, nscale)
	var mt := tex(dir, "Metalness")
	if mt:
		m.metallic_texture = mt
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
	m.metallic = metallic
	return m


static func metal(uv := 2.0, tint := Color(1, 1, 1), metallic := 0.45) -> StandardMaterial3D:
	var m := pbr("Metal032", uv, tint)
	m.metallic = metallic
	return m


static func flat(col: Color, rough := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	return m
