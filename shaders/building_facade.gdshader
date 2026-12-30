shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// 程序化城市立面：世界空间三平面投影，按开间/层高生成窗洞、窗框、腰线、檐口、雨痕污渍和随机亮灯窗
uniform vec3 wall_color : source_color = vec3(0.62, 0.58, 0.52);
uniform vec3 trim_color : source_color = vec3(0.90, 0.88, 0.84);
uniform vec3 glass_color : source_color = vec3(0.06, 0.09, 0.13);
uniform vec3 glass_tint : source_color = vec3(0.20, 0.30, 0.42);
uniform vec3 lit_color : source_color = vec3(1.0, 0.74, 0.40);
uniform float bay_w = 3.3;
uniform float floor_h = 3.1;
uniform float win_w = 1.55;
uniform float win_h = 1.75;
uniform float lit_ratio = 0.16;
uniform float seed = 0.0;
uniform float bldg_h = 12.0;
uniform float curtain = 0.0; // 1 = 玻璃幕墙
uniform float emissive_gain = 0.72;

varying vec3 wpos;
varying vec3 wnrm;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec3 albedo = wall_color;
	float rough = 0.86;
	float metal = 0.0;
	vec3 emis = vec3(0.0);

	if (abs(n.y) > 0.55) {
		// 屋顶 / 底面：深色卷材 + 斑驳噪点
		float g = hash21(floor(wpos.xz * 0.9) + seed);
		float g2 = hash21(floor(wpos.xz * 3.7) + seed * 2.0);
		albedo = wall_color * (0.40 + 0.10 * g + 0.06 * g2);
		rough = 0.95;
	} else {
		float u = abs(n.x) > abs(n.z) ? wpos.z : wpos.x;
		float v = wpos.y;
		float fh = mix(floor_h, 3.7, curtain);
		float bh = mix(bay_w, 2.5, curtain);
		vec2 cell = vec2(u / bh, v / fh);
		vec2 id = floor(cell);
		vec2 f = fract(cell);

		// 墙面：色斑 + 竖向雨痕 + 近地污渍
		float nz = hash21(floor(vec2(u * 0.7, v * 0.22)) + seed);
		albedo *= 0.90 + 0.16 * nz;
		float streak = hash21(vec2(floor(u * 1.4), floor(v * 0.18)) + seed);
		albedo *= 1.0 - 0.12 * smoothstep(0.55, 1.0, streak);
		albedo *= 1.0 - 0.30 * smoothstep(2.6, 0.2, v);

		// 楼层腰线
		float band = 1.0 - smoothstep(0.0, 0.045, abs(f.y - 0.975));
		albedo = mix(albedo, trim_color * 0.92, band * mix(0.55, 0.20, curtain));

		// 窗洞尺寸：普通窗 / 幕墙 / 底层店面
		float is_ground = step(v, fh) * (1.0 - curtain);
		float wx = mix((win_w / bh) * 0.5, 0.44, curtain);
		wx = mix(wx, 0.40, is_ground);
		float wy = mix((win_h / fh) * 0.5, 0.42, curtain);
		wy = mix(wy, 0.30, is_ground);
		float cy = mix(0.52, 0.50, curtain);
		cy = mix(cy, 0.44, is_ground);

		vec2 d2 = abs(f - vec2(0.5, cy));
		float d = max(d2.x - wx, d2.y - wy);
		float aa = fwidth(d) * 1.1 + 0.0015;
		float win = 1.0 - smoothstep(-aa, aa, d);
		float frame = (1.0 - smoothstep(-aa, aa, d - 0.07)) * (1.0 - win);

		// 窗框 / 窗台
		albedo = mix(albedo, trim_color, frame * mix(0.85, 0.32, curtain));

		// 玻璃与随机亮灯
		float hcell = hash21(id + seed * 1.73);
		float lit = step(1.0 - lit_ratio, hcell);
		float blind = hash21(id * 1.31 + 7.0 + seed);
		vec3 gcol = mix(glass_color, glass_tint, 0.30 + 0.45 * hash21(id + 3.3));
		float upper = smoothstep(cy + wy * (0.95 - 0.75 * blind), cy + wy, f.y);
		gcol = mix(gcol, gcol * 1.9 + vec3(0.04), upper * 0.45);
		albedo = mix(albedo, gcol, win);
		rough = mix(rough, 0.10, win);
		metal = mix(metal, 0.30, win);
		if (lit > 0.5) {
			vec3 warm = lit_color * (0.55 + 0.45 * hash21(id + 11.0));
			emis += warm * win * emissive_gain * (1.0 - 0.55 * upper);
			albedo = mix(albedo, warm * 0.22, win);
		}
		// 底层店面：窗下方的深色墙裙
		albedo = mix(albedo, albedo * 0.55, is_ground * step(f.y, 0.12));

		// 顶部檐口
		float corn = smoothstep(bldg_h - 0.60, bldg_h - 0.48, v);
		albedo = mix(albedo, trim_color * 0.80, corn * 0.9);
		rough = mix(rough, 0.75, corn);
	}
	ALBEDO = albedo;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = metal;
	EMISSION = emis;
}
