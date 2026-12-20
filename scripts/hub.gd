extends Control

const CY := Color(0.30, 0.86, 0.95)
const DIM := Color(0.56, 0.63, 0.70)
const WH := Color(0.94, 0.97, 1.0)
const AMB := Color(1.0, 0.76, 0.30)
const QNAMES := ["低", "中", "高", "极致"]
const QDESC := ["关闭阴影与泛光，分辨率 85%，最流畅", "开启阴影与泛光，关闭 SSAO，均衡", "SSAO + 2x 抗锯齿 + 300m 阴影（默认）", "4 级级联 430m 阴影 + 4x 抗锯齿 + 强 SSAO"]
const DURS := [30.0, 60.0, 120.0, 180.0]
const NAV := [
	["home", "战备大厅", "HUB"],
	["maps", "战役地图", "THEATERS"],
	["arsenal", "军械库", "ARSENAL"],
	["graphics", "光影与设置", "GRAPHICS"],
	["editor", "地图编辑器", "EDITOR"],
]

var font: Font
var mono: Font
var t := 0.0
var page := "home"
var hover := ""
var hits: Array = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GS.load_cfg()
	GS.edit_mode = false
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


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit_id((event as InputEventMouseMotion).position)
		if h != hover:
			hover = h
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _hit_id(event.position)
		if id != "":
			_activate(id)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if page != "home":
				page = "home"
			else:
				get_tree().quit()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			_deploy()


func _hit_id(p: Vector2) -> String:
	for i in range(hits.size() - 1, -1, -1):
		if (hits[i][1] as Rect2).has_point(p):
			return String(hits[i][0])
	return ""


func _reg(id: String, r: Rect2) -> void:
	hits.append([id, r])


func _activate(id: String) -> void:
	if id.begins_with("nav:"):
		page = id.substr(4)
	elif id == "deploy":
		_deploy()
	elif id == "goto_maps":
		page = "maps"
	elif id == "goto_arsenal":
		page = "arsenal"
	elif id == "goto_editor":
		page = "editor"
	elif id == "quit":
		get_tree().quit()
	elif id.begins_with("map:"):
		var key: String = id.substr(4)
		if key.begins_with("m:"):
			GS.map_id = key.substr(2)
			GS.custom_map = ""
		else:
			GS.custom_map = key.substr(2)
		GS.save_cfg()
	elif id == "deploy_map":
		_deploy()
	elif id.begins_with("weapon:"):
		GS.start_weapon = int(id.substr(7))
		GS.save_cfg()
	elif id.begins_with("q:"):
		GS.quality = int(id.substr(2))
		GS.save_cfg()
	elif id.begins_with("d:"):
		GS.battle_min = DURS[int(id.substr(2))]
		GS.save_cfg()
	elif id == "new_map":
		GS.edit_mode = true
		GS.edit_slot = ""
		GS.custom_map = ""
		GS.save_cfg()
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	elif id.begins_with("edit:"):
		GS.edit_mode = true
		GS.edit_slot = id.substr(5)
		GS.save_cfg()
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	elif id.begins_with("play:"):
		GS.custom_map = id.substr(5)
		GS.edit_mode = false
		GS.save_cfg()
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	elif id.begins_with("del:"):
		var nm: String = id.substr(4)
		var path := GS.maps_dir() + "/" + nm + ".json"
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if GS.custom_map == nm:
			GS.custom_map = ""
			GS.save_cfg()


func _deploy() -> void:
	GS.edit_mode = false
	GS.save_cfg()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _current_map() -> Dictionary:
	if GS.custom_map != "":
		return {"id": "custom", "name": GS.custom_map, "sub": "玩家自建地图", "sectors": [1], "ally": Vector3.ZERO}
	return Maps.def(GS.map_id)


# ======================= 绘制 =======================

func _draw() -> void:
	hits.clear()
	var vp := get_viewport_rect().size
	_bg(vp)
	_topbar(vp)
	_sidebar(vp)
	var mx := 330.0
	var mw := vp.x - mx - 40.0
	var my := 120.0
	var mh := vp.y - my - 56.0
	draw_rect(Rect2(mx, my, mw, mh), Color(0.025, 0.045, 0.065, 0.72))
	draw_rect(Rect2(mx, my, mw, mh), Color(CY.r, CY.g, CY.b, 0.18), false, 1.0)
	_brackets(Rect2(mx, my, mw, mh), 22.0, Color(CY.r, CY.g, CY.b, 0.55))
	match page:
		"maps":
			_page_maps(mx, my, mw, mh)
		"arsenal":
			_page_arsenal(mx, my, mw, mh)
		"graphics":
			_page_graphics(mx, my, mw, mh)
		"editor":
			_page_editor(mx, my, mw, mh)
		_:
			_page_home(mx, my, mw, mh)
	_txt(Vector2(40, vp.y - 22), "鼠标左键选择  ·  ENTER 快速部署  ·  ESC 返回上一级", 13, Color(CY.r, CY.g, CY.b, 0.55), font)
	_txt_r(Vector2(vp.x - 40, vp.y - 22), "FRONTLINE TACTICAL SYSTEMS  v2.0", 12, Color(CY.r, CY.g, CY.b, 0.35), mono)


func _bg(vp: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.010, 0.018, 0.028))
	for x in range(0, int(vp.x), 64):
		draw_line(Vector2(x, 0), Vector2(x, vp.y), Color(CY.r, CY.g, CY.b, 0.035), 1.0)
	for y in range(0, int(vp.y), 64):
		draw_line(Vector2(0, y), Vector2(vp.x, y), Color(CY.r, CY.g, CY.b, 0.035), 1.0)
	# 扫描光带
	var sy: float = fposmod(t * 90.0, vp.y + 200.0) - 100.0
	draw_rect(Rect2(0, sy, vp.x, 2), Color(CY.r, CY.g, CY.b, 0.10))
	draw_rect(Rect2(0, sy - 40, vp.x, 40), Color(CY.r, CY.g, CY.b, 0.018))
	# 右下装饰
	draw_arc(Vector2(vp.x - 90, vp.y - 70), 120.0, 0.0, TAU, 48, Color(CY.r, CY.g, CY.b, 0.07), 1.0)
	draw_arc(Vector2(vp.x - 90, vp.y - 70), 160.0, 0.0, TAU, 64, Color(CY.r, CY.g, CY.b, 0.045), 1.0)


func _topbar(vp: Vector2) -> void:
	draw_rect(Rect2(0, 0, vp.x, 84), Color(0.02, 0.04, 0.06, 0.92))
	draw_line(Vector2(0, 84), Vector2(vp.x, 84), Color(CY.r, CY.g, CY.b, 0.45), 1.5)
	draw_rect(Rect2(40, 24, 6, 36), CY)
	_title(Vector2(60, 46), "FRONTLINE", 34)
	_txt(Vector2(62, 68), "战备终端  //  TACTICAL DEPLOYMENT TERMINAL", 12, Color(CY.r, CY.g, CY.b, 0.75), mono)
	var cur := _current_map()
	var status := "当前战场：%s    画质：%s    时长：%d 分钟    " % [String(cur["name"]), QNAMES[clampi(GS.quality, 0, 3)], int(GS.battle_min)]
	_txt_r(Vector2(vp.x - 40, 42), status, 15, Color(0.86, 0.90, 0.94), font)
	_txt_r(Vector2(vp.x - 40, 66), "OPERATOR ONLINE  ·  READY FOR DEPLOYMENT", 11, Color(0.35, 0.9, 0.55, 0.8), mono)


func _sidebar(vp: Vector2) -> void:
	var x := 40.0
	var y := 120.0
	var w := 260.0
	draw_rect(Rect2(x, y, w, vp.y - y - 56), Color(0.025, 0.045, 0.065, 0.72))
	draw_rect(Rect2(x, y, w, vp.y - y - 56), Color(CY.r, CY.g, CY.b, 0.18), false, 1.0)
	_txt(Vector2(x + 18, y + 30), "主菜单  NAVIGATION", 13, Color(CY.r, CY.g, CY.b, 0.75), mono)
	for i in range(NAV.size()):
		var r := Rect2(x + 10, y + 46 + i * 62, w - 20, 52)
		var on: bool = page == String(NAV[i][0])
		var hv: bool = hover == "nav:" + String(NAV[i][0])
		_reg("nav:" + String(NAV[i][0]), r)
		if on:
			draw_rect(r, Color(CY.r, CY.g, CY.b, 0.16))
			draw_rect(Rect2(r.position, Vector2(4, r.size.y)), CY)
		elif hv:
			draw_rect(r, Color(CY.r, CY.g, CY.b, 0.07))
		_txt(Vector2(r.position.x + 18, r.position.y + 25), "%02d" % (i + 1), 13, Color(CY.r, CY.g, CY.b, 0.6), mono)
		_txt(Vector2(r.position.x + 50, r.position.y + 26), String(NAV[i][1]), 20, WH if on else Color(0.80, 0.85, 0.90), font)
		_txt(Vector2(r.position.x + 50, r.position.y + 43), String(NAV[i][2]), 10, Color(CY.r, CY.g, CY.b, 0.55), mono)
	var qr := Rect2(x + 10, vp.y - 112, w - 20, 46)
	_reg("quit", qr)
	if hover == "quit":
		draw_rect(qr, Color(0.95, 0.32, 0.28, 0.14))
		draw_rect(Rect2(qr.position, Vector2(4, qr.size.y)), Color(0.95, 0.32, 0.28))
	_txt(Vector2(qr.position.x + 18, qr.position.y + 30), "退出游戏", 18, Color(0.95, 0.72, 0.70) if hover == "quit" else DIM, font)
	_txt(Vector2(qr.position.x + 150, qr.position.y + 28), "EXIT", 10, Color(CY.r, CY.g, CY.b, 0.45), mono)


func _page_home(mx: float, my: float, mw: float, mh: float) -> void:
	_txt(Vector2(mx + 36, my + 52), "战备大厅", 30, WH, font)
	_txt(Vector2(mx + 180, my + 50), "DEPLOYMENT HUB", 13, Color(CY.r, CY.g, CY.b, 0.65), mono)
	var cur := _current_map()
	# 左：当前战场大卡片
	var card := Rect2(mx + 36, my + 80, mw * 0.56, 330)
	_glass(card)
	_txt(Vector2(card.position.x + 26, card.position.y + 36), "当前选定战场  ACTIVE THEATER", 13, Color(CY.r, CY.g, CY.b, 0.75), mono)
	_title(Vector2(card.position.x + 26, card.position.y + 96), String(cur["name"]), 48)
	_txt(Vector2(card.position.x + 28, card.position.y + 130), String(cur["sub"]), 16, DIM, font)
	var n_sec: int = (cur.get("sectors", []) as Array).size()
	if GS.custom_map != "":
		n_sec = 1
	var chips := [["据点链", "%d 段推进" % n_sec], ["我方兵力", "300"], ["守方", "无限补充"], ["载具", "装甲车 ×2"]]
	for i in range(chips.size()):
		var cx: float = card.position.x + 26 + i * 150
		var cy: float = card.position.y + 168
		draw_rect(Rect2(cx, cy, 138, 62), Color(CY.r, CY.g, CY.b, 0.06))
		draw_rect(Rect2(cx, cy, 138, 62), Color(CY.r, CY.g, CY.b, 0.22), false, 1.0)
		_txt_c(Vector2(cx + 69, cy + 24), String(chips[i][0]), 11, DIM, font)
		_txt_c(Vector2(cx + 69, cy + 48), String(chips[i][1]), 16, WH, font)
	# 部署按钮
	var br := Rect2(card.position.x + 26, card.position.y + 252, 300, 56)
	_btn("deploy", br, "开 始 部 署", "DEPLOY  ENTER", true)
	var br2 := Rect2(card.position.x + 346, card.position.y + 252, 190, 56)
	_btn("goto_maps", br2, "更换战场", "MAPS", false)
	# 右侧：快捷入口
	var rx := mx + 36 + mw * 0.56 + 24
	var rw := mw - 72 - mw * 0.56 - 24
	var q1 := Rect2(rx, my + 80, rw, 158)
	_glass(q1)
	_txt(Vector2(q1.position.x + 22, q1.position.y + 34), "军械库  ARSENAL", 13, Color(CY.r, CY.g, CY.b, 0.75), mono)
	var wcur: Dictionary = Player.WEAPONS[clampi(GS.start_weapon, 0, Player.WEAPONS.size() - 1)]
	_txt(Vector2(q1.position.x + 22, q1.position.y + 72), String(wcur["name"]), 26, WH, font)
	_txt(Vector2(q1.position.x + 22, q1.position.y + 100), "初始武器 · 伤害 %d · 弹匣 %d" % [int(wcur["dmg"]), int(wcur["mag"])], 14, DIM, font)
	_btn("goto_arsenal", Rect2(q1.position.x + 22, q1.position.y + 112, 150, 34), "更换武器", "", false)
	var q2 := Rect2(rx, my + 254, rw, 156)
	_glass(q2)
	_txt(Vector2(q2.position.x + 22, q2.position.y + 34), "地图编辑器  EDITOR", 13, Color(CY.r, CY.g, CY.b, 0.75), mono)
	_txt(Vector2(q2.position.x + 22, q2.position.y + 68), "自己建一张图", 22, WH, font)
	_txt(Vector2(q2.position.x + 22, q2.position.y + 94), "已保存自建地图：%d 张" % GS.list_custom_maps().size(), 13, DIM, font)
	_btn("goto_editor", Rect2(q2.position.x + 22, q2.position.y + 110, 150, 34), "进入编辑器", "", false)
	# 下方：作战要点
	var tip := Rect2(mx + 36, my + 430, mw - 72, mh - 430 - 30)
	_glass(tip)
	_txt(Vector2(tip.position.x + 24, tip.position.y + 34), "作战要点  FIELD NOTES", 13, Color(CY.r, CY.g, CY.b, 0.75), mono)
	var tips := [
		"① 攻防推进：按顺序攻占全部据点即获胜，阵亡一人消耗 1 点攻方兵力，兵力归零或超时即失守。",
		"② 武器：1-6 或滚轮切换，R 换弹，右键开镜；G 键投掷手雷，抛物线落地爆炸，可伤敌与载具。",
		"③ 补给：战场散落弹药箱与医疗箱，走近自动拾取；空投定时伞降，内含弹药、回血与手雷。",
		"④ 积分：亲手击杀 +100，攻占据点 +300，拾取补给 +30；载具 F 上下车，W/S 油门倒车，A/D 转向，Space 手刹。",
		"⑤ 阵亡等待时按 T 切换部署点（前线集结点 / 已攻占据点）；ESC 暂停返回大厅，可在地图编辑器自建战场。",
	]
	for i in range(tips.size()):
		_txt(Vector2(tip.position.x + 24, tip.position.y + 66 + i * 26), tips[i], 14, Color(0.84, 0.88, 0.92), font)


func _page_maps(mx: float, my: float, mw: float, mh: float) -> void:
	_txt(Vector2(mx + 36, my + 52), "战役地图", 30, WH, font)
	_txt(Vector2(mx + 180, my + 50), "SELECT THEATER", 13, Color(CY.r, CY.g, CY.b, 0.65), mono)
	var entries: Array = []
	for id in Maps.ORDER:
		entries.append(["m:" + id, Maps.def(id)])
	for nm in GS.list_custom_maps():
		entries.append(["c:" + nm, {"name": nm, "sub": "玩家自建地图", "sectors": []}])
	var cw := 385.0
	var ch := 200.0
	for i in range(entries.size()):
		var col_i: int = i % 3
		var row_i: int = i / 3
		var r := Rect2(mx + 36 + col_i * (cw + 20), my + 86 + row_i * (ch + 20), cw, ch)
		var key: String = entries[i][0]
		var d: Dictionary = entries[i][1]
		var sel: bool = (key == "m:" + GS.map_id and GS.custom_map == "") or (key == "c:" + GS.custom_map)
		var hv: bool = hover == "map:" + key
		_reg("map:" + key, r)
		draw_rect(r, Color(0.04, 0.08, 0.11, 0.9))
		if sel:
			draw_rect(r, Color(CY.r, CY.g, CY.b, 0.13))
		elif hv:
			draw_rect(r, Color(CY.r, CY.g, CY.b, 0.07))
		draw_rect(r, CY if sel else Color(CY.r, CY.g, CY.b, 0.22), false, 2.0 if sel else 1.0)
		if sel:
			draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), CY)
		# 顶部编号
		_txt(Vector2(r.position.x + 20, r.position.y + 30), "THEATER %02d" % (i + 1), 11, Color(CY.r, CY.g, CY.b, 0.65), mono)
		if sel:
			_txt_r(Vector2(r.position.x + r.size.x - 20, r.position.y + 30), "● 已选定", 12, CY, font)
		_txt(Vector2(r.position.x + 20, r.position.y + 78), String(d.get("name", "?")), 32, WH, font)
		_txt(Vector2(r.position.x + 20, r.position.y + 108), String(d.get("sub", "")), 14, DIM, font)
		draw_line(Vector2(r.position.x + 20, r.position.y + 126), Vector2(r.position.x + r.size.x - 20, r.position.y + 126), Color(CY.r, CY.g, CY.b, 0.18), 1.0)
		var secs: Array = d.get("sectors", [])
		var info := "推进据点 %d 段" % (secs.size() if secs.size() > 0 else 1)
		if key.begins_with("c:"):
			info = "玩家自建地图"
		_txt(Vector2(r.position.x + 20, r.position.y + 154), info, 14, Color(0.86, 0.90, 0.94), font)
		_txt(Vector2(r.position.x + 20, r.position.y + 178), "攻方 300 兵力 · 装甲车", 12, DIM, font)
		if key.begins_with("c:"):
			var pr := Rect2(r.position.x + r.size.x - 140, r.position.y + 150, 120, 32)
			_reg("play:" + key.substr(2), pr)
			draw_rect(pr, Color(CY.r, CY.g, CY.b, 0.16 if hover == "play:" + key.substr(2) else 0.08))
			draw_rect(pr, Color(CY.r, CY.g, CY.b, 0.5), false, 1.0)
			_txt_c(Vector2(pr.position.x + 60, pr.position.y + 21), "直接试玩", 13, WH, font)
	var fy := my + mh - 78
	var cur := _current_map()
	_txt(Vector2(mx + 36, fy + 32), "已选：%s" % String(cur["name"]), 18, Color(0.86, 0.90, 0.94), font)
	_btn("deploy_map", Rect2(mx + mw - 356, fy, 320, 54), "部署到该战场", "DEPLOY", true)


func _page_arsenal(mx: float, my: float, mw: float, mh: float) -> void:
	_txt(Vector2(mx + 36, my + 52), "军械库", 30, WH, font)
	_txt(Vector2(mx + 132, my + 50), "ARSENAL  ·  选中的武器将作为开局武器", 13, Color(CY.r, CY.g, CY.b, 0.65), mono)
	var cw := (mw - 72 - 40) / 3.0
	var ch := (mh - 110 - 30 - 20) / 2.0
	for i in range(Player.WEAPONS.size()):
		var w: Dictionary = Player.WEAPONS[i]
		var col_i: int = i % 3
		var row_i: int = i / 3
		var r := Rect2(mx + 36 + col_i * (cw + 20), my + 80 + row_i * (ch + 20), cw, ch)
		var sel: bool = GS.start_weapon == i
		var id := "weapon:%d" % i
		_reg(id, r)
		draw_rect(r, Color(0.04, 0.08, 0.11, 0.9))
		if sel:
			draw_rect(r, Color(CY.r, CY.g, CY.b, 0.13))
		elif hover == id:
			draw_rect(r, Color(CY.r, CY.g, CY.b, 0.07))
		draw_rect(r, CY if sel else Color(CY.r, CY.g, CY.b, 0.22), false, 2.0 if sel else 1.0)
		_txt(Vector2(r.position.x + 22, r.position.y + 32), "SLOT %02d" % (i + 1), 11, Color(CY.r, CY.g, CY.b, 0.65), mono)
		if sel:
			_txt_r(Vector2(r.position.x + r.size.x - 22, r.position.y + 32), "● 开局武器", 12, CY, font)
		_txt(Vector2(r.position.x + 22, r.position.y + 78), String(w["name"]), 28, WH, font)
		var kind := "全自动" if bool(w["auto"]) else "半自动"
		if int(w["pellets"]) > 1:
			kind = "霰弹 %d 发/枪" % int(w["pellets"])
		_txt(Vector2(r.position.x + 22, r.position.y + 104), "%s · 弹匣 %d · 备弹 %d · 开镜 %d°" % [kind, int(w["mag"]), int(w["reserve"]), int(w["ads_fov"])], 13, DIM, font)
		var bars := [
			["伤害", clampf(float(w["dmg"]) * int(w["pellets"]) / 110.0, 0.0, 1.0)],
			["射速", clampf(1.0 - float(w["interval"]) / 1.2, 0.0, 1.0)],
			["精度", clampf(1.0 - float(w["spread"]) * 18.0, 0.0, 1.0)],
		]
		for b in range(bars.size()):
			var by: float = r.position.y + 134 + b * 26
			_txt(Vector2(r.position.x + 22, by + 5), String(bars[b][0]), 12, DIM, font)
			draw_rect(Rect2(r.position.x + 76, by - 5, cw - 100, 6), Color(1, 1, 1, 0.08))
			draw_rect(Rect2(r.position.x + 76, by - 5, (cw - 100) * float(bars[b][1]), 6), CY if sel else Color(CY.r, CY.g, CY.b, 0.65))


func _page_graphics(mx: float, my: float, mw: float, mh: float) -> void:
	_txt(Vector2(mx + 36, my + 52), "光影与设置", 30, WH, font)
	_txt(Vector2(mx + 232, my + 50), "GRAPHICS  &  BATTLE SETTINGS", 13, Color(CY.r, CY.g, CY.b, 0.65), mono)
	_txt(Vector2(mx + 40, my + 96), "画质预设  GRAPHICS PRESET", 14, Color(CY.r, CY.g, CY.b, 0.8), mono)
	var cw := (mw - 72 - 60) / 4.0
	for i in range(4):
		var r := Rect2(mx + 36 + i * (cw + 20), my + 110, cw, 170)
		var id := "q:%d" % i
		_reg(id, r)
		var sel: bool = GS.quality == i
		draw_rect(r, Color(0.04, 0.08, 0.11, 0.9))
		if sel:
			draw_rect(r, Color(CY.r, CY.g, CY.b, 0.13))
		elif hover == id:
			draw_rect(r, Color(CY.r, CY.g, CY.b, 0.07))
		draw_rect(r, CY if sel else Color(CY.r, CY.g, CY.b, 0.22), false, 2.0 if sel else 1.0)
		_txt(Vector2(r.position.x + 20, r.position.y + 34), "TIER %d" % i, 11, Color(CY.r, CY.g, CY.b, 0.65), mono)
		_txt(Vector2(r.position.x + 20, r.position.y + 76), QNAMES[i], 34, WH, font)
		_txt(Vector2(r.position.x + 20, r.position.y + 104), QDESC[i], 12, DIM, font)
	_txt(Vector2(mx + 40, my + 326), "战役时长  BATTLE DURATION", 14, Color(CY.r, CY.g, CY.b, 0.8), mono)
	for i in range(4):
		var r2 := Rect2(mx + 36 + i * (cw + 20), my + 340, cw, 78)
		var id2 := "d:%d" % i
		_reg(id2, r2)
		var sel2: bool = is_equal_approx(GS.battle_min, DURS[i])
		draw_rect(r2, Color(0.04, 0.08, 0.11, 0.9))
		if sel2:
			draw_rect(r2, Color(CY.r, CY.g, CY.b, 0.13))
		elif hover == id2:
			draw_rect(r2, Color(CY.r, CY.g, CY.b, 0.07))
		draw_rect(r2, CY if sel2 else Color(CY.r, CY.g, CY.b, 0.22), false, 2.0 if sel2 else 1.0)
		_txt_c(Vector2(r2.position.x + r2.size.x * 0.5, r2.position.y + 46), "%d 分钟" % int(DURS[i]), 24, WH, font)
	var note := Rect2(mx + 36, my + 446, mw - 72, mh - 446 - 30)
	_glass(note)
	_txt(Vector2(note.position.x + 24, note.position.y + 34), "说明  NOTES", 13, Color(CY.r, CY.g, CY.b, 0.75), mono)
	var lines := [
		"· 画质在进入战场时立即生效；低档关闭实时阴影，适合核显或想冲高帧率时使用。",
		"· 战役时长最长 180 分钟；超时未攻下全部据点即判定失守。",
		"· 不同战场自带独立光影氛围：松南校园傍晚暖光、老城街区黄昏橙光、江畔码头阴天冷雾。",
	]
	for i in range(lines.size()):
		_txt(Vector2(note.position.x + 24, note.position.y + 66 + i * 26), lines[i], 14, Color(0.84, 0.88, 0.92), font)


func _page_editor(mx: float, my: float, mw: float, mh: float) -> void:
	_txt(Vector2(mx + 36, my + 52), "地图编辑器", 30, WH, font)
	_txt(Vector2(mx + 210, my + 50), "MAP EDITOR  ·  自己动手建战场", 13, Color(CY.r, CY.g, CY.b, 0.65), mono)
	var nr := Rect2(mx + 36, my + 82, 300, 96)
	_btn("new_map", nr, "＋ 新建空白地图", "NEW MAP", true)
	_txt(Vector2(mx + 360, my + 122), "进入后以第一人称在空地上自由摆放建筑和掩体，按 G 保存即可出现在地图列表里。", 15, DIM, font)
	_txt(Vector2(mx + 360, my + 148), "左键放置 / 右键删除 / 1-7 换物件 / R 旋转 / Q E 调高 / X 撤销 / B 设出生点 / G 保存 / ESC 返回", 13, Color(CY.r, CY.g, CY.b, 0.7), font)
	var list := GS.list_custom_maps()
	_txt(Vector2(mx + 40, my + 226), "已保存的自建地图  MY MAPS  (%d)" % list.size(), 14, Color(CY.r, CY.g, CY.b, 0.8), mono)
	if list.is_empty():
		_txt(Vector2(mx + 40, my + 274), "还没有自建地图，点击左上角「新建空白地图」开始。", 16, DIM, font)
		return
	for i in range(list.size()):
		var nm: String = String(list[i])
		var r := Rect2(mx + 36, my + 244 + i * 62, mw - 72, 52)
		draw_rect(r, Color(0.04, 0.08, 0.11, 0.9))
		draw_rect(r, Color(CY.r, CY.g, CY.b, 0.22), false, 1.0)
		_txt(Vector2(r.position.x + 20, r.position.y + 33), nm, 20, WH, font)
		var bx: float = r.position.x + r.size.x - 400
		_btn("play:" + nm, Rect2(bx, r.position.y + 8, 120, 36), "试 玩", "", false)
		_btn("edit:" + nm, Rect2(bx + 136, r.position.y + 8, 120, 36), "继 续 编 辑", "", false)
		_btn("del:" + nm, Rect2(bx + 272, r.position.y + 8, 110, 36), "删 除", "", false)


# ======================= 基础绘制 =======================

func _glass(r: Rect2) -> void:
	draw_rect(r, Color(0.035, 0.065, 0.09, 0.88))
	draw_rect(r, Color(CY.r, CY.g, CY.b, 0.20), false, 1.0)
	_brackets(r, 12.0, Color(CY.r, CY.g, CY.b, 0.5))


func _btn(id: String, r: Rect2, label: String, sub: String, primary: bool) -> void:
	_reg(id, r)
	var hv: bool = hover == id
	var base := Color(CY.r, CY.g, CY.b, 0.30 if primary else 0.08)
	if hv:
		base = Color(CY.r, CY.g, CY.b, 0.55 if primary else 0.22)
	draw_rect(r, base)
	draw_rect(r, Color(CY.r, CY.g, CY.b, 0.95 if (hv or primary) else 0.35), false, 1.5)
	var fsize: int = 22 if r.size.y >= 50 else 15
	var tw: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	if sub == "":
		_txt_c(Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + fsize * 0.36), label, fsize, Color(1, 1, 1) if (hv or primary) else Color(0.85, 0.89, 0.93), font)
	else:
		_txt(Vector2(r.position.x + 22, r.position.y + r.size.y * 0.5 + 8), label, fsize, Color(1, 1, 1) if (hv or primary) else Color(0.85, 0.89, 0.93), font)
		_txt(Vector2(r.position.x + 22 + tw + 14, r.position.y + r.size.y * 0.5 + 6), sub, 11, Color(CY.r, CY.g, CY.b, 0.75), mono)


func _brackets(r: Rect2, l: float, col: Color) -> void:
	var a := r.position
	var b := r.position + r.size
	draw_line(a, a + Vector2(l, 0), col, 2.0)
	draw_line(a, a + Vector2(0, l), col, 2.0)
	draw_line(Vector2(b.x, a.y), Vector2(b.x - l, a.y), col, 2.0)
	draw_line(Vector2(b.x, a.y), Vector2(b.x, a.y + l), col, 2.0)
	draw_line(Vector2(a.x, b.y), Vector2(a.x + l, b.y), col, 2.0)
	draw_line(Vector2(a.x, b.y), Vector2(a.x, b.y - l), col, 2.0)
	draw_line(b, b - Vector2(l, 0), col, 2.0)
	draw_line(b, b - Vector2(0, l), col, 2.0)


func _title(pos: Vector2, s: String, size: int) -> void:
	var x := pos.x
	for i in range(s.length()):
		var ch := s[i]
		draw_string(font, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, WH)
		x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 6.0


func _txt(pos: Vector2, s: String, size: int, col: Color, f: Font) -> void:
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_c(pos: Vector2, s: String, size: int, col: Color, f: Font) -> void:
	var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(f, Vector2(pos.x - w * 0.5, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_r(pos: Vector2, s: String, size: int, col: Color, f: Font) -> void:
	var w: float = f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(f, Vector2(pos.x - w, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)