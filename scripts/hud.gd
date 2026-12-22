extends Control

const CY := Color(0.32, 0.86, 0.95)
const WH := Color(0.94, 0.97, 1.0)
const DIM := Color(0.58, 0.66, 0.73)
const RED := Color(0.95, 0.32, 0.28)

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

	_frame(vp)

	if player.aiming and not player.dead:
		_draw_scope(vp, c)
	else:
		_draw_cross(c)

	if player.hurt_t > 0.0:
		_draw_hurt(c)

	var low: float = clampf(1.0 - player.health / 45.0, 0.0, 1.0)
	if low > 0.0 and not player.dead:
		var a: float = 0.22 + 0.10 * sin(pulse * 6.0)
		_draw_vignette(Color(0.55, 0.05, 0.05, a * low))

	_draw_vitals(vp)
	_draw_ammo(vp)
	_draw_top(c)
	if world:
		_draw_capture(c)
		_draw_minimap(vp)

	if player.hit_t > 0.0:
		var a2: float = clampf(player.hit_t / 0.18, 0.0, 1.0)
		var hc := Color(0.85, 1.0, 1.0, a2)
		for d in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			draw_line(c + d * 8.0, c + d * 17.0, hc, 2.0)

	if kill_pop > 0.0:
		var kc := Color(CY.r, CY.g, CY.b, clampf(kill_pop, 0.0, 1.0))
		_txt(Vector2(c.x, c.y - 68), "击倒目标  +1" if zh else "TARGET DOWN  +1", 20, kc, true, font)

	if player.dead:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.20, 0.02, 0.03, 0.46))
		_txt(Vector2(c.x, c.y - 26), "信号中断" if zh else "SIGNAL LOST", 44, WH, true, font)
		var touch_on: bool = GS.touch != null
		var hint := "%.1f 秒后重新部署" % maxf(player.respawn_t, 0.0) if zh else "REDEPLOY IN %.1f S" % maxf(player.respawn_t, 0.0)
		if touch_on:
			hint = "点击屏幕立即部署"
		_txt(Vector2(c.x, c.y + 22), hint, 18, Color(CY.r, CY.g, CY.b, 0.9), true, font)
		if zh and player.last_killer != "":
			_txt(Vector2(c.x, c.y + 50), "被 %s 击杀" % player.last_killer, 15, DIM, true, font)
		if world != null and world.has_method("deploy_name"):
			if touch_on:
				_txt(Vector2(c.x, c.y + 86), "部署点：%s" % world.deploy_name(), 16, Color(0.85, 0.95, 1.0, 0.9), true, font)
			else:
				_txt(Vector2(c.x, c.y + 86), "部署点：%s   [T] 切换" % world.deploy_name(), 16, Color(0.85, 0.95, 1.0, 0.9), true, font)

	if world and world.game_over:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0.01, 0.02, 0.03, 0.72))
		var big := "攻防胜利" if world.won else "防线失守"
		if not zh:
			big = "VICTORY" if world.won else "DEFEAT"
		var col2 := CY if world.won else RED
		_txt(Vector2(c.x, c.y - 26), big, 62, col2, true, font)
		_txt(Vector2(c.x, c.y + 30), "剩余兵力 %d  ·  攻占 %d/%d  ·  积分 %d" % [int(ceil(world.tickets_us)), mini(world.sector_i, world.sectors.size()), world.sectors.size(), world.p_score], 26, WH, true, font)
		_txt(Vector2(c.x, c.y + 74), ("点击屏幕重新开始" if GS.touch != null else "按 ENTER 重新部署") if zh else "PRESS ENTER TO REDEPLOY", 17, Color(CY.r, CY.g, CY.b, 0.85), true, font)


func _frame(vp: Vector2) -> void:
	var m := 16.0
	var l := 30.0
	var col := Color(CY.r, CY.g, CY.b, 0.35)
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
	var col := Color(0.90, 0.96, 1.0, 0.85)
	draw_line(c + Vector2(-gap, 0), c + Vector2(-gap - 8, 0), col, 1.6)
	draw_line(c + Vector2(gap, 0), c + Vector2(gap + 8, 0), col, 1.6)
	draw_line(c + Vector2(0, -gap), c + Vector2(0, -gap - 8), col, 1.6)
	draw_line(c + Vector2(0, gap), c + Vector2(0, gap + 8), col, 1.6)
	draw_circle(c, 1.5, Color(CY.r, CY.g, CY.b, 0.9))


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
	var x := 42.0
	var y := vp.y - 74.0
	_txt(Vector2(x, y - 24), "生命" if zh else "VITALS", 12, DIM, false, font)
	var hp: float = clampf(player.health / 100.0, 0.0, 1.0)
	_txt(Vector2(x, y + 8), "%03d" % int(ceil(player.health)), 30, WH if hp > 0.35 else RED, false, mono)
	draw_rect(Rect2(x, y + 18, 232, 8), Color(1, 1, 1, 0.08))
	var segs := 20
	for i in range(segs):
		if float(i) / float(segs) < hp:
			var col: Color = CY if hp > 0.35 else RED
			draw_rect(Rect2(x + i * 11.6, y + 18, 9.0, 8), Color(col.r, col.g, col.b, 0.9))
	draw_rect(Rect2(x, y + 18, 232, 8), Color(CY.r, CY.g, CY.b, 0.25), false, 1.0)


func _draw_ammo(vp: Vector2) -> void:
	var rx := vp.x - 42.0
	var y := vp.y - 52.0
	_txt(Vector2(rx - 150, y - 34), player.weapon_name(), 15, DIM, false, font)
	var big := "%02d" % player.ammo
	var bw := mono.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, 42).x
	draw_string(mono, Vector2(rx - 74 - bw, y + 4), big, HORIZONTAL_ALIGNMENT_LEFT, -1, 42, WH if player.ammo > 0 else RED)
	var sm := "/ %03d" % player.reserve
	draw_string(mono, Vector2(rx - 70, y), sm, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, DIM)
	var mode := "AUTO" if bool(player.cfg()["auto"]) else "SEMI"
	if player.reload_t > 0.0:
		mode = "RELOAD"
		draw_rect(Rect2(rx - 150, y + 16, 150, 3), Color(1, 1, 1, 0.12))
		var f: float = 1.0 - player.reload_t / float(player.cfg()["reload"])
		draw_rect(Rect2(rx - 150, y + 16, 150 * clampf(f, 0.0, 1.0), 3), Color(CY.r, CY.g, CY.b, 0.9))
	draw_string(mono, Vector2(rx - 150, y + 34), mode, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(CY.r, CY.g, CY.b, 0.7))
	_txt(Vector2(rx - 150, y + 54), "手雷 ×%d  [G]" % player.grenades, 13, DIM, false, font)


func _draw_top(c: Vector2) -> void:
	var deg: float = fposmod(-rad_to_deg(player.yaw), 360.0)
	var marks := [["N", 0.0], ["E", 90.0], ["S", 180.0], ["W", 270.0]]
	for m in marks:
		var a: float = wrapf(float(m[1]) - deg, -180.0, 180.0)
		if absf(a) < 46.0:
			var x := c.x + a / 46.0 * 170.0
			draw_line(Vector2(x, 30), Vector2(x, 38), Color(CY.r, CY.g, CY.b, 0.55), 1.5)
			draw_string(mono, Vector2(x - 4, 25), m[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, DIM)
	for i in range(-3, 4):
		var x2 := c.x + i * 24.0
		draw_line(Vector2(x2, 30), Vector2(x2, 34), Color(1, 1, 1, 0.16), 1.0)
	var label := "击杀 %d   阵亡 %d" % [player.kills, player.deaths] if zh else "KILLS %d   DEATHS %d" % [player.kills, player.deaths]
	_txt(Vector2(c.x, 62), label, 14, Color(0.85, 0.9, 0.95, 0.85), true, font)
	if world != null:
		var vp2 := get_viewport_rect().size
		_txt(Vector2(vp2.x - 180, 62), "积分 %d" % world.p_score, 15, CY, false, font)


func _draw_capture(c: Vector2) -> void:
	if world.game_over:
		return
	var tk: float = world.tickets_us
	_txt(Vector2(c.x - 118, 92), "攻方兵力" if zh else "TICKETS", 13, DIM, true, font)
	_txt(Vector2(c.x - 62, 92), "%03d" % int(ceil(tk)), 24, CY, true, mono)
	var tms: int = int(maxf(world.time_left, 0.0))
	var tstr := "%02d:%02d" % [tms / 60, tms % 60] if GS.battle_min > 0.0 else "∞"
	_txt(Vector2(c.x + 62, 92), tstr, 24, Color(0.95, 0.97, 1.0), true, mono)
	_txt(Vector2(c.x + 132, 92), "剩余时间" if zh else "TIME", 13, DIM, true, font)

	var bar_w := 340.0
	var by := 104.0
	draw_rect(Rect2(c.x - bar_w * 0.5, by, bar_w, 5), Color(1, 1, 1, 0.10))
	var f: float = clampf(tk / 300.0, 0.0, 1.0)
	draw_rect(Rect2(c.x - bar_w * 0.5, by, bar_w * f, 5), CY)
	draw_line(Vector2(c.x, by - 3), Vector2(c.x, by + 8), Color(1, 1, 1, 0.35), 1.0)

	var n_sec: int = world.sectors.size()
	var cur: int = mini(world.sector_i + 1, n_sec)
	var sname := String(world.sectors[world.sector_i][2]) if world.sector_i < n_sec else ""
	_txt(Vector2(c.x, 126), "据点 %d/%d  %s" % [cur, n_sec, sname], 14, Color(CY.r, CY.g, CY.b, 0.9), true, font)

	var prog: float = world.cap_prog
	var state := ""
	var st_col := Color(0.85, 0.9, 0.95)
	if prog >= 0.999:
		state = "据点已控制" if zh else "POINT SECURED"
		st_col = CY
	elif prog <= -0.999:
		state = "敌方控制中" if zh else "DEFENDED"
		st_col = RED
	elif prog > 0.001:
		state = "攻占中 %d%%" % int(prog * 50.0 + 50.0)
		st_col = Color(0.55, 0.95, 0.85)
	elif prog < -0.001:
		state = "被压制 %d%%" % int(-prog * 50.0)
		st_col = RED
	else:
		state = "前往下一个据点" if zh else "ADVANCE TO NEXT POINT"
	_txt(Vector2(c.x, 148), state, 15, st_col, true, font)

	var cw := 240.0
	var cy := 158.0
	draw_rect(Rect2(c.x - cw * 0.5, cy, cw, 3), Color(1, 1, 1, 0.10))
	var mid := c.x
	if prog >= 0.0:
		draw_rect(Rect2(mid, cy, cw * 0.5 * prog, 3), Color(CY.r, CY.g, CY.b, 0.9))
	else:
		draw_rect(Rect2(mid + cw * 0.5 * prog, cy, cw * 0.5 * -prog, 3), RED)

	if world.feed.size() > 0:
		var fy := 192.0
		var n: int = mini(4, world.feed.size())
		for i in range(n):
			var txt: String = world.feed[world.feed.size() - 1 - i]
			_txt(Vector2(c.x, fy + i * 20), txt, 12, Color(0.70, 0.76, 0.82, 0.75 - i * 0.12), true, font)

	if player.in_vehicle != null and is_instance_valid(player.in_vehicle):
		var v = player.in_vehicle
		var vp2 := get_viewport_rect().size
		var spd: float = v.linear_velocity.length() * 3.6
		var cx: float = vp2.x * 0.5
		var ratio: float = clampf(v.hp / v.MAX_HP, 0.0, 1.0)
		var bw := 300.0
		var bxp: float = cx - bw * 0.5
		var byp: float = vp2.y - 102.0
		_txt(Vector2(cx, byp - 22), ("装甲车  %d km/h   下车" if GS.touch != null else "装甲车  %d km/h   F 下车") % int(spd), 17, Color(0.85, 0.95, 1.0, 0.92), true, font)
		var hc := Color(0.30, 0.90, 0.95)
		if ratio < 0.5:
			hc = Color(0.98, 0.78, 0.25)
		if ratio < 0.25:
			hc = Color(0.98, 0.30, 0.24)
		draw_rect(Rect2(bxp, byp, bw, 8), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(bxp, byp, bw * ratio, 8), hc)
		draw_rect(Rect2(bxp - 1, byp - 1, bw + 2, 10), Color(1, 1, 1, 0.25), false, 1.0)
		for k in range(1, 4):
			draw_line(Vector2(bxp + bw * k / 4.0, byp), Vector2(bxp + bw * k / 4.0, byp + 8), Color(0, 0, 0, 0.45), 1.0)
		_txt(Vector2(bxp + bw + 12, byp + 10), "车体 %d%%" % int(ratio * 100.0), 14, hc, false, font)
		_txt(Vector2(cx, vp2.y - 66), "左摇杆 油门与转向   开火键 车载机枪" if GS.touch != null else "W/S 油门倒车   A/D 转向   Space 手刹   左键 车载机枪", 13, DIM, true, font)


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
	var origin := Vector2(40.0, 48.0)
	var bg := Color(0.02, 0.05, 0.08, 0.62)
	draw_rect(Rect2(origin, Vector2(size, size)), bg)
	for i in range(1, 4):
		var t := float(i) / 4.0 * size
		draw_line(origin + Vector2(t, 0), origin + Vector2(t, size), Color(1, 1, 1, 0.06), 1.0)
		draw_line(origin + Vector2(0, t), origin + Vector2(size, t), Color(1, 1, 1, 0.06), 1.0)
	# 据点
	for i in range(world.sectors.size()):
		var sd = world.sectors[i]
		var sp: Vector3 = sd[0]
		var rr: float = maxf(float(sd[1]) / mm_span * size, 4.0)
		var q := _mm_pt(sp, origin, size)
		var col := Color(0.58, 0.65, 0.72, 0.55)
		if i < world.captured.size():
			col = Color(CY.r, CY.g, CY.b, 0.8)
		elif i == world.sector_i:
			col = Color(1.0, 0.78, 0.25, 0.95)
		draw_arc(q, rr, 0.0, TAU, 28, col, 1.6)
		if i == world.sector_i:
			draw_circle(q, 2.6, col)
	# 载具
	for v in world.vehicles:
		if is_instance_valid(v) and not v.dead:
			var mp := _mm_pt(v.global_position, origin, size)
			draw_rect(Rect2(mp - Vector2(3, 3), Vector2(6, 6)), Color(0.45, 0.95, 0.55, 0.9))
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
	# 士兵：友军全显；敌军只显示在玩家附近或当前据点圈内的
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
	draw_line(pp, pp + dirv * 9.0, Color(1, 1, 1, 0.95), 2.4)
	draw_circle(pp, 3.0, Color(1, 1, 1, 0.95))
	# 标记进攻点
	if world.ping_active:
		var mq := _mm_pt(world.ping_pos, origin, size)
		var pr: float = 4.0 + 2.0 * sin(pulse * 6.0)
		draw_arc(mq, pr, 0.0, TAU, 18, Color(1.0, 0.62, 0.15, 0.95), 2.0)
		draw_circle(mq, 2.2, Color(1.0, 0.62, 0.15, 0.95))
		var pd: float = Vector2(world.ping_pos.x - ppos.x, world.ping_pos.z - ppos.z).length()
		_txt(Vector2(origin.x + size + 8.0, origin.y + 18.0), "进攻点 %dm" % int(pd), 13, Color(1.0, 0.72, 0.3, 0.95), false, font)
		_txt(Vector2(origin.x + size + 8.0, origin.y + 36.0), "%d秒" % int(ceil(world.ping_t)), 11, Color(1.0, 0.72, 0.3, 0.7), false, font)
	draw_rect(Rect2(origin, Vector2(size, size)), Color(CY.r, CY.g, CY.b, 0.45), false, 1.5)
	var hint := "V / 中键 标记进攻点" if GS.touch == null else "点“标记”下达进攻目标"
	_txt(Vector2(origin.x, origin.y + size + 16.0), hint, 11, Color(0.58, 0.66, 0.73, 0.85), false, font)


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
