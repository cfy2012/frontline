extends Control

const CY := Color(0.30, 0.86, 0.95)
const DIM := Color(0.58, 0.66, 0.72)

const ITEMS := [
	{"name": "教学楼段", "w": 24.0, "d": 14.0, "h": 12.0, "col": Color(0.70, 0.27, 0.15), "tag": "teach"},
	{"name": "住宅塔楼", "w": 18.0, "d": 14.0, "h": 64.0, "col": Color(0.80, 0.74, 0.62), "tag": "tower"},
	{"name": "水泥掩体", "w": 6.0, "d": 4.0, "h": 2.6, "col": Color(0.46, 0.46, 0.45), "tag": ""},
	{"name": "集装箱", "w": 12.0, "d": 2.8, "h": 2.8, "col": Color(0.62, 0.20, 0.16), "tag": ""},
	{"name": "沙袋墙", "w": 6.0, "d": 1.4, "h": 1.4, "col": Color(0.55, 0.48, 0.34), "tag": ""},
	{"name": "木箱补给", "w": 2.2, "d": 2.2, "h": 2.2, "col": Color(0.48, 0.36, 0.22), "tag": ""},
	{"name": "高墙", "w": 16.0, "d": 1.2, "h": 6.0, "col": Color(0.52, 0.50, 0.46), "tag": ""},
]

var world
var font: Font
var mono: Font
var sel := 0
var rotated := false
var h_add := 0.0
var toast := ""
var toast_t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := FontFile.new()
	if f.load_dynamic_font("C:/Windows/Fonts/msyh.ttc") == OK:
		font = f
	else:
		font = ThemeDB.fallback_font
	var m := FontFile.new()
	if m.load_dynamic_font("C:/Windows/Fonts/consola.ttf") == OK:
		mono = m
	else:
		mono = font
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if toast_t > 0.0:
		toast_t -= delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if world != null:
				world.editor_place(_item(), _aim_point())
				_note("已放置：" + String(_item()["name"]))
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			if world != null and world.editor_remove_near(_aim_point()):
				_note("已删除最近的自定义建筑")
			else:
				_note("附近没有可删除的自定义建筑")
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
				sel = clampi(event.keycode - KEY_1, 0, ITEMS.size() - 1)
			KEY_R:
				rotated = not rotated
			KEY_Q:
				h_add = maxf(h_add - 2.0, -float(_item()["h"]) + 1.5)
			KEY_E:
				h_add += 2.0
			KEY_X:
				if world != null and world.editor_undo():
					_note("已撤销上一步")
			KEY_G:
				if world != null:
					var nm: String = world.editor_save()
					_note("已保存为地图：" + nm)
			KEY_B:
				if world != null and world.player != null:
					world.ally_spawn = world.player.global_position
					_note("出生点已设为当前位置")
			KEY_N:
				if world != null and world.player != null:
					world.enemy_spawn = world.player.global_position
					_note("敌方集结点已设为当前位置")
			KEY_ESCAPE:
				GS.edit_mode = false
				GS.edit_slot = ""
				GS.save_cfg()
				get_tree().paused = false
				get_tree().change_scene_to_file("res://scenes/hub.tscn")


func _item() -> Dictionary:
	var it: Dictionary = ITEMS[sel].duplicate()
	if rotated:
		var tw: float = it["w"]
		it["w"] = it["d"]
		it["d"] = tw
	var h: float = maxf(float(it["h"]) + h_add, 0.8)
	it["h"] = h
	if sel == 3:
		# 集装箱换色
		var cols := [Color(0.62, 0.20, 0.16), Color(0.16, 0.34, 0.58), Color(0.18, 0.46, 0.30), Color(0.72, 0.48, 0.14)]
		it["col"] = cols[world.custom_count() % cols.size()] if world != null else it["col"]
	return it


func _aim_point() -> Vector3:
	if world == null or world.player == null or world.player.cam == null:
		return Vector3.ZERO
	var cam: Camera3D = world.player.cam
	var o: Vector3 = cam.global_position
	var d: Vector3 = -cam.global_transform.basis.z
	var p := o + d * 24.0
	if d.y < -0.02:
		var t: float = -o.y / d.y
		p = o + d * t
	p.y = 0.0
	p.x = clampf(p.x, -380.0, 380.0)
	p.z = clampf(p.z, -380.0, 380.0)
	return p


func _note(s: String) -> void:
	toast = s
	toast_t = 2.4


func _draw() -> void:
	var vp := get_viewport_rect().size
	var c := vp * 0.5
	# 准星
	draw_arc(c, 6.0, 0.0, TAU, 16, Color(CY.r, CY.g, CY.b, 0.9), 1.5)
	draw_line(c + Vector2(-16, 0), c + Vector2(-8, 0), Color(CY.r, CY.g, CY.b, 0.7), 1.5)
	draw_line(c + Vector2(16, 0), c + Vector2(8, 0), Color(CY.r, CY.g, CY.b, 0.7), 1.5)
	draw_line(c + Vector2(0, -16), c + Vector2(0, -8), Color(CY.r, CY.g, CY.b, 0.7), 1.5)
	draw_line(c + Vector2(0, 16), c + Vector2(0, 8), Color(CY.r, CY.g, CY.b, 0.7), 1.5)
	# 左上：标题与物件列表
	draw_rect(Rect2(24, 24, 330, 46 + ITEMS.size() * 34), Color(0.02, 0.05, 0.07, 0.82))
	draw_rect(Rect2(24, 24, 330, 46 + ITEMS.size() * 34), Color(CY.r, CY.g, CY.b, 0.30), false, 1.0)
	_txt(Vector2(40, 52), "地图编辑器  MAP EDITOR", 18, Color(0.95, 0.98, 1.0), font)
	for i in range(ITEMS.size()):
		var y := 84 + i * 34
		var on := i == sel
		if on:
			draw_rect(Rect2(32, y - 22, 314, 30), Color(CY.r, CY.g, CY.b, 0.16))
			draw_rect(Rect2(32, y - 22, 3, 30), CY)
		_txt(Vector2(44, y), "%d  %s" % [i + 1, ITEMS[i]["name"]], 16, Color(1, 1, 1) if on else Color(0.80, 0.85, 0.90), font)
		_txt(Vector2(220, y), "%s x %s x %s%s" % [str(ITEMS[i]["w"]), str(ITEMS[i]["d"]), str(float(ITEMS[i]["h"]) + (h_add if on else 0.0)), " 旋转" if (on and rotated) else ""], 11, DIM, mono)
	# 左下：操作提示
	var hy := vp.y - 238
	draw_rect(Rect2(24, hy - 30, 470, 232), Color(0.02, 0.05, 0.07, 0.78))
	draw_rect(Rect2(24, hy - 30, 470, 232), Color(CY.r, CY.g, CY.b, 0.25), false, 1.0)
	var lines := [
		"左键 放置当前物件（放在准星指向的地面）",
		"右键 删除准星附近的自定义建筑",
		"1-7 切换物件   R 旋转 90°",
		"Q / E 降低 / 升高 2 米",
		"X 撤销上一个   G 保存地图",
		"B 把当前站位设为出生点   N 设为敌方集结点",
		"WASD 走动   Shift 跑   Space 跳   ESC 返回大厅",
	]
	for i in range(lines.size()):
		_txt(Vector2(40, hy + i * 26), lines[i], 14, Color(0.86, 0.90, 0.94), font)
	if toast_t > 0.0:
		var a: float = clampf(toast_t / 0.5, 0.0, 1.0)
		_txt_center(Vector2(c.x, vp.y - 70), toast, 20, Color(CY.r, CY.g, CY.b, a), font)


func _txt(pos: Vector2, s: String, size: int, col: Color, f: Font) -> void:
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_center(pos: Vector2, s: String, size: int, col: Color, f: Font) -> void:
	var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(f, Vector2(pos.x - w * 0.5, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)