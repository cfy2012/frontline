extends Control

const CY := Color(0.42, 0.80, 0.98)
const WH := Color(0.94, 0.97, 1.0)
const DIM := Color(0.60, 0.68, 0.75)
const RED := Color(0.96, 0.36, 0.30)
const AMB := Color(1.0, 0.76, 0.30)
const BG := Color(0.025, 0.04, 0.055, 0.62)
const EDGE := Color(0.72, 0.84, 0.92, 0.24)

var player
var world
var font: Font
var mono: Font
var zh := false
var prev_kills := 0
var kill_pop := 0.0
var pulse := 0.0
var mm_ready := false
var mm_c := Vector2.ZERO
var mm_span := 200.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = GS.ui_font()
	zh = true
	mono = GS.mono_font()


func _process(delta: float) -> void:
	pulse += delta
	if player != null:
		if player.kills > prev_kills:
			prev_kills = player.kills
			kill_pop = 1.0
		if kill_pop > 0.0:
			kill_pop -= delta
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	var vp := get_viewport_rect().size
	var c := vp * 0.5
	var in_veh: bool = player.in_vehicle != null and is_instance_valid(player.in_vehicle)

	_frame(vp)

	if player.dead:
		if world:
			_draw_minimap(vp)
			_draw_topbar(vp, c)
			_draw_feed(vp)
		_draw_dead(vp, c)
		if world and world.game_over:
			_draw_result(vp, c)
		return

	if in_veh:
		_draw_vehicle_cross(c, player.in_vehicle)
	else:
		if player.aiming:
			_draw_scope(vp, c)
		else:
			_draw_cross(c)

	if player.hurt_t > 0.0:
		_draw_hurt(c)

	var low: float = clampf(1.0 - player.health / 45.0, 0.0, 1.0)
	if low > 0.0 and not in_veh:
		var a: float = 0.22 + 0.10 * sin(pulse * 6.0)
		_draw_vignette(Color(0.55, 0.05, 0.05, a * low))

	if in_veh:
		_draw_vehicle_hud(vp)
	else:
		_draw_vitals(vp)
		_draw_ammo(vp)
	_draw_compass(c)
	if world:
		_draw_topbar(vp, c)
		_draw_minimap(vp)
		_draw_feed(vp)
		_draw_score(vp)

	if player.hit_t > 0.0 and not in_veh:
		var a2: float = clampf(player.hit_t / 0.18, 0.0, 1.0)
		var hc := Color(0.85, 1.0, 1.0, a2)
		for d in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(c + d * 8.0, c + d * 17.0, hc, 2.0)

	if kill_pop > 0.0:
		var kc := Color(AMB.r, AMB.g, AMB.b, clampf(kill_pop, 0.0, 1.0))
		_txt(Vector2(c.x, c.y - 68), "击杀目标  +100" if zh else "TARGET DOWN  +100", 18, kc, true, font)

	if world and world.game_over:
		_draw_result(vp, c)


func _panel(r: Rect2, bg: Color = BG, edge: Color = EDGE) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var k := 8.0
	var pts := PackedVector2Array([
		Vector2(x + k, y), Vector2(x + w, y), Vector2(x + w, y + h - k),
		Vector2(x + w - k, y + h), Vector2(x, y + h), Vector2(x, y + k),
	])
	draw_colored_polygon(pts, bg)
	var outline := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[4], pts[5], pts[0]])
	draw_polyline(outline, edge, 1.2)
	# 左上角高亮
	draw_line(Vector2(x + k, y), Vector2(x + k + 26.0, y), Color(CY.r, CY.g, CY.b, 0.75), 1.6)
	draw_line(Vector2(x, y + k), Vector2(x, y + k + 16.0), Color(CY.r, CY.g, CY.b, 0.75), 1.6)


func _bar(r: Rect2, f: float, col: Color) -> void:
	draw_rect(r, Color(1, 1, 1, 0.10))
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x * clampf(f, 0.0, 1.0), r.size.y), col)


func _frame(vp: Vector2) -> void:
	var m := 14.0
	var l := 34.0
	var col := Color(CY.r, CY.g, CY.b, 0.30)
	var corners := [
		[Vector2(m, m), Vector2(m + l, m), Vector2(m, m + l)],
		[Vector2(vp.x - m, m), Vector2(vp.x - m - l, m), Vector2(vp.x - m, m + l)],
		[Vector2(m, vp.y - m), Vector2(m + l, vp.y - m), Vector2(m, vp.y - m - l)],
		[Vector2(vp.x - m, vp.y - m), Vector2(vp.x - m - l, vp.y - m), Vector2(vp.x - m, vp.y - m - l)],
	]
	for q in corners:
		draw_line(q[0], q[1], col, 1.5)
		draw_line(q[0], q[2], col, 1.5)


func _draw_cross(c: Vector2) -> void:
	var gap: float = 6.0 + minf(player.recoil.length() * 900.0, 16.0)
	var col := Color(0.92, 0.97, 1.0, 0.88)
	draw_line(c + Vector2(-gap, 0), c + Vector2(-gap - 8, 0), Color(0, 0, 0, 0.35), 3.2)
	draw_line(c + Vector2(gap, 0), c + Vector2(gap + 8, 0), Color(0, 0, 0, 0.35), 3.2)
	draw_line(c + Vector2(-gap, 0), c + Vector2(-gap - 8, 0), col, 1.6)
	draw_line(c + Vector2(gap, 0), c + Vector2(gap + 8, 0), col, 1.6)
	draw_line(c + Vector2(0, -gap), c + Vector2(0, -gap - 8), col, 1.6)
	draw_line(c + Vector2(0, gap), c + Vector2(0, gap + 8), col, 1.6)
	draw_circle(c, 1.5, Color(CY.r, CY.g, CY.b, 0.95))


func _draw_vehicle_cross(c: Vector2, v) -> void:
	if v.has_method("is_aircraft"):
		draw_arc(c, 24.0, 0.0, TAU, 36, Color(0.92, 0.97, 1.0, 0.55), 1.4)
		draw_circle(c, 1.8, Color(0.92, 0.97, 1.0, 0.92))
		for k in range(4):
			var a: float = k * PI * 0.5
			draw_line(c + Vector2(cos(a), sin(a)) * 28.0, c + Vector2(cos(a), sin(a)) * 38.0, Color(0.92, 0.97, 1.0, 0.45), 1.2)
		# 机头指向
		draw_line(c + Vector2(0, -46.0), c + Vector2(0, -60.0), Color(CY.r, CY.g, CY.b, 0.8), 1.6)
	elif v.has_method("is_tank"):
		draw_arc(c, 30.0, 0.0, TAU, 36, Color(0.92, 0.97, 1.0, 0.45), 1.3)
		var cd: float = float(v.get("shell_t"))
		var frac: float = clampf(cd / 2.8, 0.0, 1.0)
		if frac > 0.002:
			draw_arc(c, 37.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - frac), 36, Color(1.0, 0.72, 0.25, 0.9), 2.6)
		else:
			draw_arc(c, 37.0, 0.0, TAU, 36, Color(CY.r, CY.g, CY.b, 0.40), 1.4)
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			draw_line(c + d * 14.0, c + d * 44.0, Color(0.92, 0.97, 1.0, 0.8), 1.6)
		draw_circle(c, 2.0, Color(0.92, 0.97, 1.0, 0.95))
		for i in range(-3, 4):
			if i == 0:
				continue
			draw_line(c + Vector2(i * 10.0, 48.0), c + Vector2(i * 10.0, 54.0), Color(0.92, 0.97, 1.0, 0.35), 1.2)
	else:
		_draw_cross(c)


func _draw_scope(vp: Vector2, c: Vector2) -> void:
	var r := minf(vp.x, vp.y) * 0.40
	draw_arc(c, r + 300.0, 0.0, TAU, 96, Color(0.01, 0.012, 0.016, 0.96), 600.0)
	draw_arc(c, r, 0.0, TAU, 96, Color(0.0, 0.0, 0.0, 0.85), 6.0)
	draw_arc(c, r + 8.0, 0.0, TAU, 96, Color(CY.r, CY.g, CY.b, 0.5), 2.0)
	for i in range(24):
		var a := float(i) / 24.0 * TAU
		var p1 := c + Vector2(cos(a), sin(a)) * (r - 14.0)
		var p2 := c + Vector2(cos(a), sin(a)) * (r - 4.0)
		draw_line(p1, p2, Color(CY.r, CY.g, CY.b, 0.30), 1.0)
	var rc := Color(CY.r, CY.g, CY.b, 0.85)
	draw_line(c + Vector2(-r * 0.55, 0), c + Vector2(-8, 0), rc, 1.4)
	draw_line(c + Vector2(8, 0), c + Vector2(r * 0.55, 0), rc, 1.4)
	draw_line(c + Vector2(0, -r * 0.55), c + Vector2(0, -8), rc, 1.4)
	draw_line(c + Vector2(0, 8), c + Vector2(0, r * 0.55), rc, 1.4)
	draw_circle(c, 1.8, Color(1.0, 0.36, 0.30))
	for i in range(5):
		var x: float = -r * 0.28 + i * (r * 0.14)
		draw_line(c + Vector2(x, 0), c + Vector2(x, 5.0), rc, 1.2)
		draw_line(c + Vector2(x, 0), c + Vector2(x, -5.0), rc, 1.2)


func _draw_vitals(vp: Vector2) -> void:
	var w := 292.0
	var h := 74.0
	var r := Rect2(28.0, vp.y - h - 24.0, w, h)
	_panel(r)
	var hp: float = clampf(player.health / 100.0, 0.0, 1.0)
	var col: Color = CY if hp > 0.35 else RED
	var ix := r.position.x + 26.0
	var iy := r.position.y + 26.0
	draw_rect(Rect2(ix - 9.0, iy - 3.0, 18.0, 6.0), Color(col.r, col.g, col.b, 0.9))
	draw_rect(Rect2(ix - 3.0, iy - 9.0, 6.0, 18.0), Color(col.r, col.g, col.b, 0.9))
	_txt(Vector2(r.position.x + 48.0, r.position.y + 33.0), "%03d" % int(ceil(maxf(player.health, 0.0))), 30, WH if hp > 0.35 else RED, false, mono)
	_txt(Vector2(r.position.x + 124.0, r.position.y + 33.0), "/ 100", 12, DIM, false, mono)
	_txt_right(Vector2(r.position.x + w - 12.0, r.position.y + 22.0), "步兵 · 突击手" if zh else "INFANTRY", 11, DIM, font)
	var bx := r.position.x + 48.0
	var by := r.position.y + 45.0
	var bw := w - 64.0
	draw_rect(Rect2(bx, by, bw, 7.0), Color(1, 1, 1, 0.09))
	var segs := 24
	for i in range(segs):
		if float(i) / float(segs) < hp:
			draw_rect(Rect2(bx + i * (bw / segs) + 0.6, by, bw / segs - 1.2, 7.0), Color(col.r, col.g, col.b, 0.92))
	_txt(Vector2(bx, by + 22.0), "生命值" if zh else "HEALTH", 10, DIM, false, font)


func _draw_ammo(vp: Vector2) -> void:
	var w := 292.0
	var h := 74.0
	var touch_on: bool = GS.touch != null and is_instance_valid(GS.touch)
	# 触屏模式：弹药条放到底部中央，避开右下角按钮区
	var r := Rect2(vp.x * 0.5 - w * 0.5, vp.y - h - 16.0, w, h) if touch_on else Rect2(vp.x - w - 28.0, vp.y - h - 24.0, w, h)
	_panel(r)
	var wcfg: Dictionary = player.cfg()
	_txt(Vector2(r.position.x + 14.0, r.position.y + 24.0), player.weapon_name(), 14, Color(0.88, 0.93, 0.98), false, font)
	var big := "%02d" % player.ammo
	var bw2 := mono.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	var bx := r.position.x + 14.0
	draw_string(mono, Vector2(bx, r.position.y + 66.0), big, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, WH if player.ammo > 0 else RED)
	draw_string(mono, Vector2(bx + bw2 + 8.0, r.position.y + 64.0), "/ %03d" % player.reserve, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, DIM)
	var rx := r.position.x + w - 14.0
	var mode := "AUTO" if bool(wcfg["auto"]) else "SEMI"
	_txt_right(Vector2(rx, r.position.y + 26.0), mode, 12, CY, mono)
	_txt_right(Vector2(rx, r.position.y + 48.0), "手雷 ×%d" % player.grenades, 12, WH, font)
	_txt_right(Vector2(rx, r.position.y + 66.0), "[G]", 10, DIM, mono)
	if player.reload_t > 0.0:
		var f: float = 1.0 - player.reload_t / float(wcfg["reload"])
		draw_rect(Rect2(r.position.x + 12.0, r.position.y + h - 8.0, w - 24.0, 3.0), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(r.position.x + 12.0, r.position.y + h - 8.0, (w - 24.0) * clampf(f, 0.0, 1.0), 3.0), CY)
		_txt(Vector2(bx + bw2 + 8.0, r.position.y + 46.0), "换弹中", 11, CY, false, font)
	for i in range(6):
		var sx: float = r.position.x + 14.0 + i * 11.0
		var on_i: bool = i == player.weapon_i
		draw_rect(Rect2(sx, r.position.y + 30.0, 7.0, 3.0), Color(CY.r, CY.g, CY.b, 0.95) if on_i else Color(1, 1, 1, 0.18))


func _draw_vehicle_hud(vp: Vector2) -> void:
	var v = player.in_vehicle
	if not is_instance_valid(v):
		return
	var w := 540.0
	var h := 92.0
	var touch_on: bool = GS.touch != null and is_instance_valid(GS.touch)
	# 触屏模式：载具面板移到顶部（进度点下方），把底部让给按钮
	var r := Rect2(vp.x * 0.5 - w * 0.5, 166.0, w, h) if touch_on else Rect2(vp.x * 0.5 - w * 0.5, vp.y - h - 26.0, w, h)
	_panel(r)
	var title := "装甲车" if zh else "APC"
	var maxhp := 600.0
	if v.has_method("is_tank"):
		title = "主战坦克" if zh else "MBT"
		maxhp = 600.0
	elif v.has_method("is_aircraft"):
		title = "战机" if zh else "FIGHTER"
		maxhp = 260.0
	var hp_ratio: float = clampf(float(v.get("hp")) / maxhp, 0.0, 1.0)
	var hc := Color(0.36, 0.86, 0.98)
	if hp_ratio < 0.5:
		hc = AMB
	if hp_ratio < 0.25:
		hc = RED
	_txt(Vector2(r.position.x + 16.0, r.position.y + 25.0), title, 16, WH, false, font)
	_txt(Vector2(r.position.x + 16.0, r.position.y + 48.0), "车体" if zh else "HULL", 11, DIM, false, font)
	var bw := 150.0
	draw_rect(Rect2(r.position.x + 16.0, r.position.y + 56.0, bw, 6.0), Color(1, 1, 1, 0.10))
	draw_rect(Rect2(r.position.x + 16.0, r.position.y + 56.0, bw * hp_ratio, 6.0), hc)
	_txt(Vector2(r.position.x + 174.0, r.position.y + 63.0), "%d%%" % int(hp_ratio * 100.0), 13, hc, false, mono)
	if v.has_method("is_aircraft"):
		var spd_k: int = int(float(v.get("fly_speed")) * 3.6)
		var alt_m: int = int(v.global_position.y)
		_txt_right(Vector2(r.position.x + w - 16.0, r.position.y + 26.0), "速度 %d km/h   高度 %d m" % [spd_k, alt_m], 14, WH, font)
		_txt_right(Vector2(r.position.x + w - 16.0, r.position.y + 48.0), "机炮 就绪   炸弹 ×%d" % int(v.get("bombs")), 14, AMB, font)
		_txt(Vector2(r.position.x + w * 0.5, r.position.y + 78.0), "摇杆 油门/转向   开火 机炮   投弹 炸弹   下车 降落" if touch_on else "W/S 油门   A/D 转向   鼠标 机头   左键 机炮   右键/空格 投弹   F 降落下车", 11, DIM, true, font)
	elif v.has_method("is_tank"):
		var spd2: float = float(v.get("drive_spd")) * 3.6
		_txt_right(Vector2(r.position.x + w - 16.0, r.position.y + 26.0), "速度 %d km/h" % int(spd2), 14, WH, font)
		var shell_t: float = float(v.get("shell_t"))
		var gun_txt := "主炮 就绪" if shell_t <= 0.0 else "主炮 装填 %.1fs" % shell_t
		_txt_right(Vector2(r.position.x + w - 16.0, r.position.y + 48.0), gun_txt, 14, AMB if shell_t <= 0.0 else DIM, font)
		_txt(Vector2(r.position.x + w * 0.5, r.position.y + 78.0), "摇杆 行驶/转向   开火 主炮   机枪 同轴   刹车 停下   下车 离车" if touch_on else "W/S 行驶   A/D 转向   鼠标 瞄准   左键 主炮   右键 机枪   F 下车", 11, DIM, true, font)
	else:
		var spd3: float = v.linear_velocity.length() * 3.6
		_txt_right(Vector2(r.position.x + w - 16.0, r.position.y + 26.0), "速度 %d km/h" % int(spd3), 14, WH, font)
		_txt_right(Vector2(r.position.x + w - 16.0, r.position.y + 48.0), "机枪 就绪", 14, AMB, font)
		_txt(Vector2(r.position.x + w * 0.5, r.position.y + 78.0), "摇杆 油门/转向   开火 机枪   下车 离车" if touch_on else "W/S 油门   A/D 转向   鼠标 炮塔   左键 机枪   Space 手刹   F 下车", 11, DIM, true, font)


func _draw_compass(c: Vector2) -> void:
	var deg: float = fposmod(-rad_to_deg(player.yaw), 360.0)
	var y := 144.0
	var half := 170.0
	draw_line(Vector2(c.x - half, y), Vector2(c.x + half, y), Color(1, 1, 1, 0.12), 1.0)
	for i in range(-5, 6):
		var x := c.x + i * 28.0
		draw_line(Vector2(x, y), Vector2(x, y - (6.0 if i % 2 == 0 else 3.0)), Color(1, 1, 1, 0.25), 1.0)
	var marks := [["N", 0.0], ["E", 90.0], ["S", 180.0], ["W", 270.0]]
	for m in marks:
		var a: float = wrapf(float(m[1]) - deg, -180.0, 180.0)
		if absf(a) < 52.0:
			var x2 := c.x + a / 52.0 * half
			var is_n: bool = String(m[0]) == "N"
			_txt(Vector2(x2, y - 10.0), String(m[0]), 11, AMB if is_n else DIM, true, mono)
	draw_line(Vector2(c.x, y - 9.0), Vector2(c.x, y + 5.0), Color(CY.r, CY.g, CY.b, 0.85), 1.6)


func _draw_topbar(vp: Vector2, c: Vector2) -> void:
	if world == null:
		return
	var panel := Rect2(c.x - 310.0, 12.0, 620.0, 78.0)
	_panel(panel)
	# 我方兵力
	var left_x := c.x - 294.0
	_txt(Vector2(left_x, 32.0), "我方兵力" if zh else "ALLIED TICKETS", 11, DIM, false, font)
	_txt(Vector2(left_x, 59.0), "%03d" % int(ceil(world.tickets_us)), 25, CY, false, mono)
	_bar(Rect2(left_x, 68.0, 150.0, 4.0), clampf(world.tickets_us / 300.0, 0.0, 1.0), CY)
	# 敌方要点
	var rx := c.x + 294.0
	var n_sec: int = world.sectors.size()
	var en_left: int = maxi(n_sec - world.sector_i, 0)
	_txt_right(Vector2(rx, 32.0), "敌方据点" if zh else "ENEMY POINTS", 11, DIM, font)
	_txt(Vector2(rx - 150.0, 59.0), "%02d/%02d" % [en_left, n_sec], 25, RED, false, mono)
	_bar(Rect2(rx - 150.0, 68.0, 150.0, 4.0), float(en_left) / maxf(float(n_sec), 1.0), RED)
	# 时间
	var tms: int = int(maxf(world.time_left, 0.0))
	var tstr := "%02d:%02d" % [tms / 60, tms % 60] if GS.battle_min > 0.0 else "∞"
	_txt(Vector2(c.x, 34.0), tstr, 20, WH, true, mono)
	# 当前据点
	var sname := ""
	var letter := "-"
	if world.sector_i < n_sec:
		sname = String(world.sectors[world.sector_i][2])
		letter = char(65 + world.sector_i)
	var title := "%s  %s" % [letter, sname] if zh else sname
	_txt(Vector2(c.x, 56.0), title, 16, WH, true, font)
	# 占领进度
	var cw := 300.0
	var bx := c.x - cw * 0.5
	var by := 64.0
	var prog: float = clampf(world.cap_prog, -1.0, 1.0)
	draw_rect(Rect2(bx, by, cw, 6.0), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(bx, by, cw * 0.5, 6.0), Color(CY.r, CY.g, CY.b, 0.24))
	draw_rect(Rect2(c.x, by, cw * 0.5, 6.0), Color(RED.r, RED.g, RED.b, 0.24))
	if prog >= 0.0:
		draw_rect(Rect2(c.x, by, cw * 0.5 * prog, 6.0), CY)
	else:
		draw_rect(Rect2(c.x + cw * 0.5 * prog, by, cw * 0.5 * -prog, 6.0), RED)
	draw_line(Vector2(c.x, by - 3.0), Vector2(c.x, by + 9.0), Color(1, 1, 1, 0.65), 1.4)
	# 状态
	var state := ""
	var st_col := Color(0.86, 0.92, 0.97)
	if prog >= 0.999:
		state = "据点已控制" if zh else "POINT SECURED"
		st_col = CY
	elif prog <= -0.999:
		state = "敌方控制中" if zh else "ENEMY HELD"
		st_col = RED
	elif prog > 0.001:
		state = "攻占中 %d%%" % int(prog * 50.0 + 50.0)
		st_col = Color(0.55, 0.95, 0.85)
	elif prog < -0.001:
		state = "被压制 %d%%" % int(-prog * 50.0)
		st_col = RED
	else:
		state = "前往下一个据点" if zh else "ADVANCE TO NEXT POINT"
	_txt(Vector2(c.x, 107.0), state, 13, st_col, true, font)
	# 据点编号条
	var pip_w := 22.0
	var total_w: float = n_sec * pip_w
	for i in range(n_sec):
		var px: float = c.x - total_w * 0.5 + i * pip_w + 4.0
		var pr := Rect2(px, 118.0, 14.0, 14.0)
		var ch := char(65 + i)
		if i < world.captured.size():
			draw_rect(pr, Color(CY.r, CY.g, CY.b, 0.88))
			_txt(Vector2(px + 7.0, 129.0), ch, 10, Color(0.02, 0.06, 0.09), true, mono)
		elif i == world.sector_i:
			var blink: float = 0.55 + 0.45 * sin(pulse * 5.0)
			draw_rect(pr, Color(AMB.r, AMB.g, AMB.b, 0.22))
			draw_rect(pr, Color(AMB.r, AMB.g, AMB.b, blink), false, 1.6)
			_txt(Vector2(px + 7.0, 129.0), ch, 10, AMB, true, mono)
		else:
			draw_rect(pr, Color(1, 1, 1, 0.07))
			draw_rect(pr, Color(1, 1, 1, 0.18), false, 1.0)
			_txt(Vector2(px + 7.0, 129.0), ch, 10, DIM, true, mono)


func _draw_score(vp: Vector2) -> void:
	if world == null:
		return
	var r := Rect2(vp.x - 186.0, 16.0, 160.0, 62.0)
	_panel(r)
	_txt(Vector2(r.position.x + 12.0, r.position.y + 22.0), "积分" if zh else "SCORE", 10, DIM, false, font)
	_txt(Vector2(r.position.x + 12.0, r.position.y + 50.0), "%d" % world.p_score, 24, AMB, false, mono)
	_txt_right(Vector2(r.position.x + r.size.x - 12.0, r.position.y + 26.0), "击杀 %d" % player.kills, 12, WH, font)
	_txt_right(Vector2(r.position.x + r.size.x - 12.0, r.position.y + 48.0), "阵亡 %d" % player.deaths, 12, DIM, font)


func _draw_feed(vp: Vector2) -> void:
	if world == null or world.feed.size() <= 0:
		return
	var x := 34.0
	var y0 := 278.0
	var n: int = mini(5, world.feed.size())
	for i in range(n):
		var txt: String = world.feed[world.feed.size() - 1 - i]
		var col := Color(0.86, 0.92, 0.97, 0.95 - i * 0.15)
		if i == 0:
			draw_rect(Rect2(x - 9.0, y0 + i * 19.0 - 11.0, 2.4, 13.0), Color(CY.r, CY.g, CY.b, 0.9))
		_txt(Vector2(x, y0 + i * 19.0), txt, 12, col, false, font)


func _draw_dead(vp: Vector2, c: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.12, 0.015, 0.02, 0.58))
	_panel(Rect2(c.x - 280.0, c.y - 96.0, 560.0, 190.0), Color(0.05, 0.03, 0.03, 0.82), Color(0.96, 0.36, 0.30, 0.55))
	_txt(Vector2(c.x, c.y - 42.0), "信号中断" if zh else "SIGNAL LOST", 42, WH, true, font)
	var touch_on: bool = GS.touch != null
	var hint := "%.1f 秒后重新部署" % maxf(player.respawn_t, 0.0) if zh else "REDEPLOY IN %.1f S" % maxf(player.respawn_t, 0.0)
	if touch_on:
		hint = "点击屏幕立即部署"
	_txt(Vector2(c.x, c.y + 0.0), hint, 18, Color(CY.r, CY.g, CY.b, 0.9), true, font)
	if zh and player.last_killer != "":
		_txt(Vector2(c.x, c.y + 28.0), "被 %s 击杀" % player.last_killer, 14, DIM, true, font)
	if world != null and world.has_method("deploy_name"):
		if touch_on:
			_txt(Vector2(c.x, c.y + 64.0), "部署点：%s" % world.deploy_name(), 15, Color(0.85, 0.95, 1.0, 0.9), true, font)
		else:
			_txt(Vector2(c.x, c.y + 64.0), "部署点：%s   [T] 切换" % world.deploy_name(), 15, Color(0.85, 0.95, 1.0, 0.9), true, font)


func _draw_result(vp: Vector2, c: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0.01, 0.02, 0.03, 0.72))
	_panel(Rect2(c.x - 350.0, c.y - 120.0, 700.0, 250.0), Color(0.03, 0.05, 0.07, 0.85), Color(CY.r, CY.g, CY.b, 0.45))
	var big := "攻防胜利" if world.won else "防线失守"
	if not zh:
		big = "VICTORY" if world.won else "DEFEAT"
	var col2 := CY if world.won else RED
	_txt(Vector2(c.x, c.y - 52.0), big, 58, col2, true, font)
	_txt(Vector2(c.x, c.y + 10.0), "剩余兵力 %d  ·  攻占 %d/%d  ·  积分 %d" % [int(ceil(world.tickets_us)), mini(world.sector_i, world.sectors.size()), world.sectors.size(), world.p_score], 24, WH, true, font)
	_txt(Vector2(c.x, c.y + 56.0), ("点击屏幕重新开始" if GS.touch != null else "按 ENTER 重新部署") if zh else "PRESS ENTER TO REDEPLOY", 16, Color(CY.r, CY.g, CY.b, 0.85), true, font)


func _ensure_mm() -> void:
	if mm_ready or world == null:
		return
	var pts: Array = []
	for sd in world.sectors:
		var sp: Vector3 = sd[0]
		pts.append(Vector2(sp.x, sp.z))
	pts.append(Vector2(world.ally_spawn.x, world.ally_spawn.z))
	pts.append(Vector2(world.enemy_spawn.x, world.enemy_spawn.z))
	for vp in world.map_def.get("vehicles", []):
		pts.append(Vector2(vp.x, vp.z))
	if pts.is_empty():
		return
	var mn: Vector2 = pts[0]
	var mx: Vector2 = pts[0]
	for q in pts:
		mn.x = minf(mn.x, q.x)
		mn.y = minf(mn.y, q.y)
		mx.x = maxf(mx.x, q.x)
		mx.y = maxf(mx.y, q.y)
	mm_c = (mn + mx) * 0.5
	mm_span = maxf(maxf(mx.x - mn.x, mx.y - mn.y) + 30.0, 120.0)
	mm_ready = true


func _mm_pt(wp: Vector3, origin: Vector2, size: float) -> Vector2:
	return origin + Vector2(size * 0.5, size * 0.5) + (Vector2(wp.x, wp.z) - mm_c) / mm_span * size


func _draw_minimap(vp: Vector2) -> void:
	_ensure_mm()
	if mm_span <= 0.0:
		return
	var size := 198.0
	var origin := Vector2(40.0, 34.0)
	_panel(Rect2(origin - Vector2(12.0, 10.0), Vector2(size + 24.0, size + 38.0)), Color(0.02, 0.035, 0.05, 0.62))
	draw_rect(Rect2(origin, Vector2(size, size)), Color(0.02, 0.04, 0.06, 0.72))
	for i in range(1, 6):
		var t := float(i) / 6.0 * size
		draw_line(origin + Vector2(t, 0), origin + Vector2(t, size), Color(1, 1, 1, 0.05), 1.0)
		draw_line(origin + Vector2(0, t), origin + Vector2(size, t), Color(1, 1, 1, 0.05), 1.0)
	for i in range(0, 10):
		var tt := float(i) / 9.0 * size
		draw_line(origin + Vector2(tt, 0), origin + Vector2(tt, 4), Color(1, 1, 1, 0.22), 1.0)
		draw_line(origin + Vector2(0, tt), origin + Vector2(4, tt), Color(1, 1, 1, 0.22), 1.0)
	# 据点
	for i in range(world.sectors.size()):
		var sd = world.sectors[i]
		var sp: Vector3 = sd[0]
		var rr: float = maxf(float(sd[1]) / mm_span * size, 4.0)
		var q := _mm_pt(sp, origin, size)
		var col := Color(0.58, 0.65, 0.72, 0.55)
		if i < world.captured.size():
			col = Color(CY.r, CY.g, CY.b, 0.85)
		elif i == world.sector_i:
			col = Color(AMB.r, AMB.g, AMB.b, 0.95)
		draw_circle(q, rr, Color(col.r, col.g, col.b, 0.10))
		draw_arc(q, rr, 0.0, TAU, 28, col, 1.5)
		_txt(Vector2(q.x + rr + 3.0, q.y - rr + 2.0), char(65 + i), 10, col, false, mono)
	# 载具
	for v in world.vehicles:
		if is_instance_valid(v) and not v.dead:
			var mp := _mm_pt(v.global_position, origin, size)
			draw_rect(Rect2(mp - Vector2(3.5, 3.5), Vector2(7, 7)), Color(0.42, 0.95, 0.62, 0.92))
	# 坦克
	for tk in world.tanks:
		if is_instance_valid(tk) and not tk.dead:
			var tp := _mm_pt(tk.global_position, origin, size)
			var tc := Color(0.42, 0.95, 0.62, 0.95) if tk.team == 0 else Color(0.96, 0.36, 0.30, 0.95)
			draw_rect(Rect2(tp - Vector2(4.5, 4.5), Vector2(9, 9)), Color(0.02, 0.05, 0.08, 0.85))
			draw_rect(Rect2(tp - Vector2(4.5, 4.5), Vector2(9, 9)), tc, false, 1.8)
			draw_line(tp - Vector2(3, 0), tp + Vector2(3, 0), tc, 1.6)
	# 飞机
	for pl in world.planes:
		if is_instance_valid(pl) and not pl.dead:
			var pq := _mm_pt(pl.global_position, origin, size)
			var pc := Color(0.50, 0.95, 1.0, 0.95) if pl.team == 0 else Color(1.0, 0.48, 0.36, 0.95)
			draw_polyline(PackedVector2Array([pq + Vector2(0, -5), pq + Vector2(4.5, 3.5), pq + Vector2(0, 1.5), pq + Vector2(-4.5, 3.5), pq + Vector2(0, -5)]), pc, 1.6)
	# 士兵
	var ppos: Vector3 = player.global_position
	var cur_sp: Vector3 = world.sectors[world.sector_i][0] if world.sector_i < world.sectors.size() else Vector3.ZERO
	for node in get_tree().get_nodes_in_group("soldiers"):
		var s = node
		if not is_instance_valid(s) or s.dead:
			continue
		if s.team == 1:
			var dn: float = Vector2(s.global_position.x - ppos.x, s.global_position.z - ppos.z).length()
			var dc: float = Vector2(s.global_position.x - cur_sp.x, s.global_position.z - cur_sp.z).length()
			if dn > 60.0 and (world.sector_i >= world.sectors.size() or dc > world.cap_r + 6.0):
				continue
			draw_circle(_mm_pt(s.global_position, origin, size), 2.3, Color(0.96, 0.35, 0.30, 0.92))
		else:
			draw_circle(_mm_pt(s.global_position, origin, size), 2.0, Color(0.35, 0.88, 0.98, 0.92))
	# 玩家箭头
	var pp := _mm_pt(ppos, origin, size)
	var dirv := Vector2(-sin(player.yaw), -cos(player.yaw))
	draw_line(pp, pp + dirv * 10.0, Color(1, 1, 1, 0.95), 2.4)
	draw_circle(pp, 3.0, Color(1, 1, 1, 0.95))
	# 标记进攻点
	if world.ping_active:
		var mq := _mm_pt(world.ping_pos, origin, size)
		var pr: float = 4.0 + 2.0 * sin(pulse * 6.0)
		draw_arc(mq, pr, 0.0, TAU, 18, Color(1.0, 0.62, 0.15, 0.95), 2.0)
		draw_circle(mq, 2.2, Color(1.0, 0.62, 0.15, 0.95))
		var pd: float = Vector2(world.ping_pos.x - ppos.x, world.ping_pos.z - ppos.z).length()
		_txt(Vector2(origin.x + size + 14.0, origin.y + 22.0), "进攻点 %dm" % int(pd), 13, Color(1.0, 0.72, 0.3, 0.95), false, font)
		_txt(Vector2(origin.x + size + 14.0, origin.y + 40.0), "%d秒" % int(ceil(world.ping_t)), 11, Color(1.0, 0.72, 0.3, 0.7), false, font)
	# 标题与提示
	var mname := String(world.map_def.get("name", ""))
	_txt(Vector2(origin.x + 2.0, origin.y + size + 18.0), mname, 11, Color(0.78, 0.86, 0.92, 0.9), false, font)
	_txt_right(Vector2(origin.x + size - 2.0, origin.y + size + 18.0), "V / 中键 标记" if GS.touch == null else "标记键 进攻点", 10, DIM, font)


func _draw_hurt(c: Vector2) -> void:
	var a: float = clampf(player.hurt_t, 0.0, 1.0)
	var ang: float = player.hurt_dir
	var dir := Vector2(sin(ang), -cos(ang))
	draw_arc(c, 124.0, ang - PI * 0.5 + PI * 0.18, ang + PI * 0.5 - PI * 0.18, 24,
		Color(0.95, 0.25, 0.2, 0.55 * a), 4.0)
	draw_circle(c + dir * 124.0, 2.4, Color(1.0, 0.4, 0.3, 0.5 * a))


func _draw_vignette(col: Color) -> void:
	var vp := get_viewport_rect().size
	var edge := 160.0
	for i in range(6):
		var k := float(i) / 6.0
		var w := edge * (1.0 - k)
		var cc := Color(col.r, col.g, col.b, col.a * (1.0 - k) * 0.5)
		draw_rect(Rect2(0, 0, vp.x, w * 0.32), cc)
		draw_rect(Rect2(0, vp.y - w * 0.32, vp.x, w * 0.32), cc)
		draw_rect(Rect2(0, 0, w * 0.32, vp.y), cc)
		draw_rect(Rect2(vp.x - w * 0.32, 0, w * 0.32, vp.y), cc)


func _txt(pos: Vector2, s: String, size: int, col: Color, centered: bool, f: Font) -> void:
	if centered:
		var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		draw_string(f, Vector2(pos.x - w * 0.5, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
	else:
		draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _txt_right(pos: Vector2, s: String, size: int, col: Color, f: Font) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(f, Vector2(pos.x - w, pos.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)