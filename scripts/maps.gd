class_name Maps


const ORDER := ["songnan", "oldtown", "harbor"]


static func def(id: String) -> Dictionary:
	match id:
		"oldtown":
			return {
				"id": "oldtown",
				"name": "老城街区",
				"sub": "巷战 · 四段推进 · 黄昏",
				"ally": Vector3(0, 0.2, 330),
				"enemy": Vector3(0, 0.05, -330),
				"ally_yaw": 0.0,
				"sectors": [
					[Vector3(0, 0, 200), 10.0, "北市场"],
					[Vector3(0, 0, 70), 10.0, "中央大街"],
					[Vector3(0, 0, -70), 10.0, "钟楼广场"],
					[Vector3(0, 0, -200), 10.0, "货运站"],
				],
				"campus": false,
				"only_old": true,
				"gen": "oldtown",
				"sky": [Color(0.14, 0.16, 0.34), Color(0.86, 0.50, 0.32), Color(0.24, 0.18, 0.15)],
				"fog": Color(0.62, 0.48, 0.44),
				"fog_density": 0.0011,
				"sun_rot": Vector3(-13.0, -58.0, 0.0),
				"sun_color": Color(1.0, 0.70, 0.48),
				"sun_energy": 2.2,
				"ambient": 0.30,
				"exposure": 1.0,
				"saturation": 1.12,
				"ground": ["Asphalt033", 0.06, Color(0.52, 0.51, 0.50)],
				"skyline": true,
				"vehicles": [Vector3(-6, 1.0, 322), Vector3(6, 1.0, 322)],
			}
		"harbor":
			return {
				"id": "harbor",
				"name": "江畔码头",
				"sub": "集装箱区 · 开阔地 · 阴天",
				"ally": Vector3(0, 0.2, 320),
				"enemy": Vector3(0, 0.05, -290),
				"ally_yaw": 0.0,
				"sectors": [
					[Vector3(0, 0, 180), 11.0, "堆场南"],
					[Vector3(0, 0, 40), 11.0, "仓库区"],
					[Vector3(0, 0, -110), 11.0, "吊机码头"],
					[Vector3(0, 0, -240), 11.0, "栈桥尽头"],
				],
				"campus": false,
				"gen": "harbor",
				"sky": [Color(0.34, 0.42, 0.50), Color(0.72, 0.76, 0.78), Color(0.34, 0.36, 0.37)],
				"fog": Color(0.68, 0.73, 0.76),
				"fog_density": 0.0016,
				"sun_rot": Vector3(-46.0, -30.0, 0.0),
				"sun_color": Color(0.92, 0.95, 1.0),
				"sun_energy": 1.7,
				"ambient": 0.46,
				"exposure": 1.0,
				"saturation": 1.0,
				"ground": ["Concrete016", 0.10, Color(0.66, 0.67, 0.68)],
				"skyline": true,
				"vehicles": [Vector3(-6, 1.0, 312), Vector3(6, 1.0, 312)],
			}
		_:
			return {
				"id": "songnan",
				"name": "松南校园",
				"sub": "校园攻防 · 五段推进 · 傍晚",
				"ally": Vector3(241.6, 0.2, 136.0),
				"enemy": Vector3(242, 0.05, -132),
				"ally_yaw": 0.0,
				"enemy_max": 8,
				"sectors": [
					[Vector3(241.6, 0, 106), 9.0, "校门"],
					[Vector3(241.6, 0, 24.9), 9.0, "中心广场"],
					[Vector3(325.5, 0, 17.5), 12.0, "操场"],
					[Vector3(240, 0, -62), 9.0, "教学楼群"],
					[Vector3(242, 0, -112), 9.0, "北门"],
				],
				"campus": true,
				"gen": "",
				"sky": [Color(0.10, 0.16, 0.30), Color(0.74, 0.60, 0.50), Color(0.26, 0.22, 0.19)],
				"fog": Color(0.52, 0.56, 0.64),
				"fog_density": 0.0005,
				"sun_rot": Vector3(-24.0, -40.0, 0.0),
				"sun_color": Color(1.0, 0.84, 0.66),
				"sun_energy": 2.5,
				"ambient": 0.36,
				"exposure": 1.05,
				"saturation": 1.18,
				"ground": ["Gravel043", 0.05, Color(0.66, 0.63, 0.56)],
				"skyline": true,
				"vehicles": [Vector3(218, 1.0, 130), Vector3(266, 1.0, 130)],
			}


static func blank() -> Dictionary:
	return {
		"id": "custom",
		"name": "自定义沙盒",
		"sub": "玩家自建地图",
		"ally": Vector3(0, 0.2, 60),
		"enemy": Vector3(0, 0.05, -60),
		"ally_yaw": 0.0,
		"sectors": [[Vector3(0, 0, 0), 10.0, "核心据点"]],
		"campus": false,
		"gen": "",
		"sky": [Color(0.10, 0.16, 0.30), Color(0.74, 0.60, 0.50), Color(0.26, 0.22, 0.19)],
		"fog": Color(0.52, 0.56, 0.64),
		"fog_density": 0.0006,
		"sun_rot": Vector3(-28.0, -40.0, 0.0),
		"sun_color": Color(1.0, 0.86, 0.70),
		"sun_energy": 2.5,
		"ambient": 0.38,
		"exposure": 1.04,
		"saturation": 1.14,
		"ground": ["Gravel043", 0.05, Color(0.64, 0.62, 0.56)],
		"skyline": true,
		"vehicles": [],
	}