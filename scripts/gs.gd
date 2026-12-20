class_name GS


static var map_id := "songnan"
static var quality := 2
static var battle_min := 60.0
static var custom_map := ""
static var edit_mode := false
static var edit_slot := ""
static var start_weapon := 0

const FONT_RES := "res://assets/fonts/NotoSansSC-UI.ttf"
static var _ui_font: Font = null
static var _mono_font: Font = null
static var touch = null
static var touch_mode := 0
static var touch_force := false


static func touch_enabled() -> bool:
	if touch_force or touch_mode == 1:
		return true
	if touch_mode == 2:
		return false
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	return DisplayServer.is_touchscreen_available()


static func ui_font() -> Font:
	if _ui_font != null:
		return _ui_font
	if not OS.has_feature("web"):
		var f := FontFile.new()
		if f.load_dynamic_font("C:/Windows/Fonts/msyh.ttc") == OK:
			_ui_font = f
			return _ui_font
	var res = load(FONT_RES)
	if res is Font:
		_ui_font = res
	else:
		_ui_font = ThemeDB.fallback_font
	return _ui_font


static func mono_font() -> Font:
	if _mono_font != null:
		return _mono_font
	if not OS.has_feature("web"):
		var m := FontFile.new()
		if m.load_dynamic_font("C:/Windows/Fonts/consola.ttf") == OK:
			_mono_font = m
			return _mono_font
	_mono_font = ui_font()
	return _mono_font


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
	touch_mode = int(cf.get_value("game", "touch_mode", touch_mode))


static func save_cfg() -> void:
	var cf := ConfigFile.new()
	cf.set_value("game", "map_id", map_id)
	cf.set_value("game", "quality", quality)
	cf.set_value("game", "battle_min", battle_min)
	cf.set_value("game", "custom_map", custom_map)
	cf.set_value("game", "start_weapon", start_weapon)
	cf.set_value("game", "touch_mode", touch_mode)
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