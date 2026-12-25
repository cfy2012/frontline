extends Control

const CY := Color(0.32, 0.86, 0.95)

var player
var world
var font: Font
var mono: Font

var move := Vector2.ZERO
var look := Vector2.ZERO
var held: Dictionary = {}
var taps: Dictionary = {}
var btn_fingers: Dictionary = {}
var joy_finger := -1
var look_finger := -1
var joy_origin := Vector2.ZERO
var joy_off := Vector2.ZERO
var joy_active := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = GS.ui_font()
	mono = GS.mono_font()
	GS.touch = self


func _exit_tree() -> void:
	if GS.touch == self:
		GS.touch = null


func take_look() -> Vector2:
	var v := look
	look = Vector2.ZERO
	return v


func is_held(id: String) -> bool:
	return bool(held.get(id, false))


func take_tap(id: String) -> bool:
	var n: int = int(taps.get(id, 0))
	if n > 0:
		taps[id] = n - 1
		return true
	return false


func reset_all() -> void:
	move = Vector2.ZERO
	look = Vector2.ZERO
	held.clear()
	taps.clear()
	btn_fingers.clear()
	joy_finger = -1
	look_finger = -1
	joy_active = false
	joy_off = Vector2.ZERO


func _joy_r() -> float:
	var vp := get_viewport_rect().size
	return clampf(minf(vp.x, vp.y) * 0.165, 90.0, 150.0)


func _joy_center() -> Vector2:
	var vp := get_viewport_rect().size
	var r := _joy_r()
	return Vector2(r + 100.0, vp.y - r - 110.0)


func _btn_list() -> Array:
	var vp := get_viewport_rect().size
	# 统一缩放：所有机型同一套网格，按钮尺寸/间距按屏幕等比缩放
	var s: float = clampf(minf(vp.x / 1200.0, vp.y / 640.0), 0.72, 1.18)
	var in_veh: bool = player != null and player.in_vehicle != null and is_instance_valid(player.in_vehicle)
	var out: Array = []
	# 右下方三列固定槽位（右列 / 中列 / 左列），进出载具位置不变，只换标签
	out.append({"id": "fire", "c": Vector2(vp.x - 92.0 * s, vp.y - 96.0 * s), "r": 84.0 * s, "label": "开火"})
	out.append({"id": "ads", "c": Vector2(vp.x - 230.0 * s, vp.y - 140.0 * s), "r": 54.0 * s, "label": "瞄准"})
	out.append({"id": "reload", "c": Vector2(vp.x - 230.0 * s, vp.y - 270.0 * s), "r": 50.0 * s, "label": "换弹"})
	out.append({"id": "switch", "c": Vector2(vp.x - 92.0 * s, vp.y - 262.0 * s), "r": 50.0 * s, "label": "换枪"})
	out.append({"id": "grenade", "c": Vector2(vp.x - 230.0 * s, vp.y - 394.0 * s), "r": 50.0 * s, "label": "手雷"})
	out.append({"id": "mark", "c": Vector2(vp.x - 92.0 * s, vp.y - 382.0 * s), "r": 50.0 * s, "label": "标记"})
	out.append({"id": "interact", "c": Vector2(vp.x - 352.0 * s, vp.y - 96.0 * s), "r": 52.0 * s, "label": "下车" if in_veh else "上车"})
	out.append({"id": "jump", "c": Vector2(vp.x - 352.0 * s, vp.y - 222.0 * s), "r": 52.0 * s, "label": "跳"})
	out.append({"id": "pause", "c": Vector2(vp.x - 54.0, 112.0), "r": 36.0, "label": "II"})
	if in_veh:
		var v = player.in_vehicle
		var is_air: bool = v.has_method("is_aircraft")
		var is_tk: bool = v.has_method("is_tank")
		var keep: Array = []
		for b in out:
			var bid := String(b["id"])
			if bid == "fire" or bid == "interact" or bid == "pause" or bid == "mark":
				keep.append(b)
			elif bid == "ads" and (is_air or is_tk):
				b["label"] = "投弹" if is_air else "机枪"
				keep.append(b)
			elif bid == "jump" and is_tk:
				b["label"] = "刹车"
				keep.append(b)
		return keep
	return out


func _hit_btn(p: Vector2) -> String:
	for b in _btn_list():
		var c: Vector2 = b["c"]
		var r: float = float(b["r"]) * 1.12
		if c.distance_to(p) <= r:
			return String(b["id"])
	return ""


func _input(event: InputEvent) -> void:
	if not visible or player == null:
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		_drag(d.index, d.position, d.relative)


func _down(index: int, p: Vector2) -> void:
	if world != null and world.game_over:
		reset_all()
		world.restart()
		return
	if player.dead:
		player.respawn_t = 0.0
		return
	var id := _hit_btn(p)
	if id != "":
		if id == "pause":
			if world != null:
				world.toggle_pause()
			return
		btn_fingers[index] = id
		held[id] = true
		taps[id] = int(taps.get(id, 0)) + 1
		return
	var vp := get_viewport_rect().size
	if joy_finger == -1 and p.x < vp.x * 0.42 and p.y > vp.y * 0.28 and look_finger != index:
		joy_finger = index
		joy_active = true
		joy_origin = p
		joy_off = Vector2.ZERO
		move = Vector2.ZERO
		return
	if look_finger == -1:
		look_finger = index


func _up(index: int) -> void:
	if joy_finger == index:
		joy_finger = -1
		joy_active = false
		joy_off = Vector2.ZERO
		move = Vector2.ZERO
	if look_finger == index:
		look_finger = -1
	if btn_fingers.has(index):
		var id := String(btn_fingers[index])
		btn_fingers.erase(index)
		var still: bool = false
		for k in btn_fingers.keys():
			if String(btn_fingers[k]) == id:
				still = true
		held[id] = still


func _drag(index: int, p: Vector2, rel: Vector2) -> void:
	if index == joy_finger:
		var r := _joy_r()
		var off := p - joy_origin
		if off.length() > r:
			off = off.normalized() * r
		joy_off = off
		var v := off / r
		if v.length() < 0.16:
			v = Vector2.ZERO
		move = Vector2(v.x, -v.y)
	elif index == look_finger:
		look += rel


func _process(_delta: float) -> void:
	if not visible:
		return
	if player != null and (player.dead or (world != null and world.game_over)):
		if move != Vector2.ZERO or not held.is_empty() or not btn_fingers.is_empty():
			reset_all()
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	if player.dead or (world != null and world.game_over):
		return
	var vp := get_viewport_rect().size
	var r := _joy_r()
	var jc := joy_origin if joy_active else _joy_center()
	# 摇杆底座
	draw_circle(jc, r, Color(0.04, 0.08, 0.11, 0.30))
	draw_arc(jc, r, 0.0, TAU, 48, Color(CY.r, CY.g, CY.b, 0.42), 3.0, true)
	for i in range(4):
		var a := float(i) * PI * 0.5
		var dv := Vector2(cos(a), sin(a))
		draw_line(jc + dv * (r - 16.0), jc + dv * (r - 4.0), Color(CY.r, CY.g, CY.b, 0.45), 2.0, true)
	# 摇杆拇指
	var tc := jc + joy_off
	draw_circle(tc, 54.0, Color(0.10, 0.16, 0.20, 0.55))
	draw_arc(tc, 54.0, 0.0, TAU, 36, Color(CY.r, CY.g, CY.b, 0.75), 3.0, true)
	# 按钮
	for b in _btn_list():
		var c: Vector2 = b["c"]
		var br: float = float(b["r"])
		var id := String(b["id"])
		var on: bool = is_held(id)
		draw_circle(c, br, Color(0.04, 0.08, 0.11, 0.44) if not on else Color(CY.r, CY.g, CY.b, 0.34))
		draw_arc(c, br, 0.0, TAU, 48, Color(CY.r, CY.g, CY.b, 0.85 if on else 0.48), 3.0, true)
		var label := String(b["label"])
		var fs := int(br * 0.52) if label != "II" else int(br * 0.85)
		var f: Font = mono if label == "II" else font
		var tw: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(c.x - tw * 0.5, c.y + fs * 0.36), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.94, 0.97, 1.0, 0.92 if on else 0.78))