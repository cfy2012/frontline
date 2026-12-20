class_name GS


static var map_id := "songnan"
static var quality := 2
static var battle_min := 60.0
static var custom_map := ""
static var edit_mode := false
static var edit_slot := ""
static var start_weapon := 0

const CFG := "user://frontline.cfg"


static func maps_dir() -> String:
	return "user://maps"


static func load_cfg() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG) != OK:
		return
	map_id = String(cf.get_value("game", "map_id", map_id))
	quality = int(cf.get_value("game", "quality", quality))
	battle_min = float(cf.get_value("game", "battle_min", battle_min))
	custom_map = String(cf.get_value("game", "custom_map", custom_map))
	start_weapon = int(cf.get_value("game", "start_weapon", start_weapon))


static func save_cfg() -> void:
	var cf := ConfigFile.new()
	cf.set_value("game", "map_id", map_id)
	cf.set_value("game", "quality", quality)
	cf.set_value("game", "battle_min", battle_min)
	cf.set_value("game", "custom_map", custom_map)
	cf.set_value("game", "start_weapon", start_weapon)
	cf.save(CFG)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(maps_dir()))


static func list_custom_maps() -> Array:
	var out: Array = []
	var d := DirAccess.open(maps_dir())
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json"):
			out.append(f.get_basename())
	return out