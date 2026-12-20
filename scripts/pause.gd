extends Control

var world
var font: Font
var mono: Font
var hover := ""
var hits: Array = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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


func _process(_delta: float) -> void:
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover = _hit((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _hit(event.position)
		if id == "resume":
			world.toggle_pause()
		elif id == "hub":
			world.go_hub()
		elif id == "quit":
			get_tree().quit()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		world.toggle_pause()


func _hit(p: Vector2) -> String:
	for i in range(hits.size() - 1, -1, -1):
		if (hits[i][1] as Rect2).has_point(p):
			return String(hits[i][0])
	return ""


func _draw() -> void:
	hits.clear()
	var vp := get_viewport_rect().size
	var c := vp * 0.5
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.01, 0.02, 0.03, 0.68))
	var pw := 520.0
	var ph := 470.0
	var pr := Rect2(c.x - pw * 0.5, c.y - ph * 0.5, pw, ph)
	draw_rect(pr, Color(0.03, 0.06, 0.085, 0.95))
	draw_rect(pr, Color(0.30, 0.86, 0.95, 0.45), false, 1.5)
	draw_rect(Rect2(pr.position.x, pr.position.y, pr.size.x, 4), Color(0.30, 0.86, 0.95, 0.9))
	_txt_c(Vector2(c.x, pr.position.y + 66), "战 斗 暂 停", 34, Color(0.95, 0.98, 1.0), font)
	_txt_c(Vector2(c.x, pr.position.y + 94), "OPERATION PAUSED", 12, Color(0.30, 0.86, 0.95, 0.75), mono)
	if world != null:
		var info := "当前据点 %d/%d  ·  攻方兵力 %d  ·  剩余 %d 分钟" % [mini(world.sector_i + 1, world.sectors.size()), world.sectors.size(), int(ceil(world.tickets_us)), int(world.time_left / 60.0)]
		_txt_c(Vector2(c.x, pr.position.y + 128), info, 14, Color(0.62, 0.70, 0.78), font)
	var items := [["resume", "继续战斗", "RESUME  ESC"], ["hub", "返回战备大厅", "BACK TO HUB"], ["quit", "退出游戏", "QUIT"]]
	for i in range(items.size()):
		var r := Rect2(pr.position.x + 70, pr.position.y + 158 + i * 88, pw - 140, 66)
		var id: String = items[i][0]
		var hv: bool = hover == id
		hits.append([id, r])
		draw_rect(r, Color(0.30, 0.86, 0.95, 0.30 if (hv or i == 0) else 0.06))
		draw_rect(r, Color(0.30, 0.86, 0.95, 0.95 if hv else 0.35), false, 1.5)
		_txt(Vector2(r.position.x + 24, r.position.y + 41), String(items[i][1]), 24, Color(1, 1, 1) if (hv or i == 0) else Color(0.82, 0.87, 0.92), font)
		_txt_r(Vector2(r.position.x + r.size.x - 20, r.position.y + 39), String(items[i][2]), 11, Color(0.30, 0.86, 0.95, 0.7), mono)


func _txt(pos: Vector2, s: String, size: int, col: Color, f: Font) -> void:
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_c(pos: Vector2, s: String, size: int, col: Color, f: Font) -> void:
	var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(f, Vector2(pos.x - w * 0.5, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_r(pos: Vector2, s: String, size: int, col: Color, f: Font) -> void:
	var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(f, Vector2(pos.x - w, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)