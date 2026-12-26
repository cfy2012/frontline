class_name Blast
extends RefCounted

# 爆炸冲击波毁伤模型（空爆/地爆近似）
# 依据：球形爆炸面杀伤算法（Henrych 分段超压公式 + Sadovsky 远场公式、比例距离、超压-冲量联合分级判据）
# 比例距离 Z = R / W^(1/3)，R 为爆心到目标表面距离(m)，W 为 TNT 当量(kg)，Z 单位 m/kg^(1/3)。
# 峰值超压 ΔP 单位 MPa。

const THRESHOLDS := {
	# 轻度 / 中度 / 重度 / 摧毁（峰值超压 MPa）
	"soldier": [0.02, 0.05, 0.10, 0.20],
	"light_vehicle": [0.03, 0.06, 0.12, 0.25],
	"brick": [0.05, 0.10, 0.20, 0.40],
	"rc": [0.10, 0.20, 0.40, 0.80],
}

const GRADE_NAMES := ["完好", "轻度毁伤", "中度毁伤", "重度毁伤", "摧毁"]


static func overpressure_mpa(z: float) -> float:
	if z <= 0.05:
		return 100.0
	if z <= 0.3:
		# Henrych 近场
		return 1.40717 / z + 0.554 / (z * z) - 0.0359 / (z * z * z) - 0.000625 / pow(z, 4.0)
	if z <= 1.0:
		# Henrych 中近场
		return 0.61938 / z - 0.0326 / (z * z) + 0.21324 / (z * z * z)
	if z <= 10.0:
		# Henrych 中远场
		return 0.0662 / z + 0.405 / (z * z) + 0.3288 / (z * z * z)
	# Sadovsky 远场
	return 0.082 / z + 0.265 / (z * z) + 0.686 / (z * z * z)


# 正压作用时间 t+ (s)
static func duration_s(z: float, w_kg: float) -> float:
	return maxf(1.35e-3 * pow(maxf(w_kg, 0.05), 1.0 / 3.0) * sqrt(maxf(z, 0.05)), 0.03)


# 峰值冲量（按指数衰减三角形近似，MPa·s）
static func impulse_mpa_s(dp: float, tp: float) -> float:
	return 0.5 * dp * tp


# 联合判据（超压 + 冲量）：返回 0 无 / 1 轻 / 2 中 / 3 重 / 4 摧毁
static func grade(dp: float, imp: float, kind: String) -> int:
	var th: Array = THRESHOLDS.get(kind, THRESHOLDS["brick"])
	var g: int = 0
	for i in range(4):
		var t: float = float(th[i])
		if dp >= t:
			g = i + 1
	# 冲量不足时降一级（短脉冲只削表面，不掀结构）
	if g >= 3 and imp < 0.004:
		g -= 1
	return g


static func grade_name(g: int) -> String:
	return GRADE_NAMES[clampi(g, 0, 4)]