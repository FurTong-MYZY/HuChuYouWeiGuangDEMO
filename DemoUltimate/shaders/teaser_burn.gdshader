shader_type canvas_item;
// 标题界面「焚毁 → 地狱」演出用底图。
// burn 控制火焰前沿自下而上推进，hell 控制地狱底色浓度，ember 控制底部余烬辉光。

uniform float burn : hint_range(0.0, 1.0) = 0.0;
uniform float hell : hint_range(0.0, 1.0) = 0.0;
uniform float ember : hint_range(0.0, 1.0) = 0.0;
uniform float t = 0.0;
uniform vec4 hot_color : source_color = vec4(1.0, 0.38, 0.05, 1.0);
uniform vec4 core_color : source_color = vec4(1.0, 0.96, 0.74, 1.0);
uniform vec4 hell_color : source_color = vec4(0.42, 0.055, 0.02, 1.0);
uniform vec4 dark_color : source_color = vec4(0.045, 0.006, 0.01, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;

	// 火焰前沿：从屏幕底部向上推进，带两层噪声撕裂
	float n1 = fbm(vec2(uv.x * 3.2, uv.y * 1.5 - t * 0.32));
	float n2 = fbm(vec2(uv.x * 7.5 + 3.0, uv.y * 4.6 - t * 1.05));
	float n3 = fbm(vec2(uv.x * 19.0, uv.y * 9.0 - t * 2.4));
	float front = 1.18 - burn * 1.42 + (n1 - 0.5) * 0.16 + (n2 - 0.5) * 0.05;

	float burned = smoothstep(front - 0.015, front + 0.05, uv.y);
	// 火舌：每一列前沿高低不同，越靠近底部越碎
	float tongue = n2 * 0.11 + n3 * 0.035;
	float band = smoothstep(0.085, 0.022, abs(uv.y - front + tongue));
	float core = smoothstep(0.030, 0.0, abs(uv.y - front + tongue * 0.6));

	// 地狱底色：上暗下热，叠大块烟与竖向热流
	float smoke = fbm(vec2(uv.x * 2.4 + t * 0.03, uv.y * 1.35 - t * 0.16));
	float streak = fbm(vec2(uv.x * 5.5, uv.y * 0.9 - t * 0.5));
	vec3 hell_c = mix(dark_color.rgb, hell_color.rgb, smoothstep(1.05, 0.06, uv.y));
	hell_c *= 0.50 + 0.85 * smoke;
	hell_c += hot_color.rgb * pow(smoothstep(0.58, 1.02, uv.y), 2.0) * 0.55;
	hell_c += hot_color.rgb * smoothstep(0.52, 0.92, streak) * smoothstep(0.82, 0.30, uv.y) * 0.13;
	// 暗角：四周压黑，中间留热
	float vig = smoothstep(1.30, 0.30, length((uv - vec2(0.5, 0.56)) * vec2(1.55, 1.05)));
	hell_c *= mix(0.52, 1.0, vig);

	vec3 fire_c = mix(hot_color.rgb, core_color.rgb, core);
	fire_c += hot_color.rgb * band * 0.22;

	float a_hell = hell * burned * (0.968 + 0.030 * n2);
	float a_fire = clamp(band * band * (1.35 + 0.45 * n2), 0.0, 1.0) * clamp(burn * 5.0, 0.0, 1.0);
	float a = a_hell + a_fire;

	vec3 col = hell_c * a_hell + fire_c * a_fire;
	col /= max(a, 0.0001);

	// 底部常燃辉光（地狱场景稳定后保留）
	float glow_band = smoothstep(0.66, 1.05, uv.y);
	col = mix(col, hot_color.rgb, ember * glow_band * 0.24);
	a = max(a, ember * glow_band * 0.48);

	COLOR = vec4(col, clamp(a, 0.0, 1.0));
}
