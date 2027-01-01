shader_type canvas_item;
render_mode unshaded;

// 赋魔之眼 · 探视野：全屏滤镜
// 取样屏幕 → 桶形畸变 / 边缘色散 / 紫调单色化 / 虹膜叶片与光环 / 扫描线与颗粒 / 四周暗角
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float aspect = 1.7777778;
uniform vec4 tint : source_color = vec4(0.58, 0.42, 1.0, 1.0);
uniform vec4 deep : source_color = vec4(0.035, 0.015, 0.085, 1.0);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - vec2(0.5);
	vec2 ca = c * vec2(aspect, 1.0);
	float r = length(ca);
	float ang = atan(ca.y, ca.x);
	float t = TIME;

	// —— 镜头畸变：桶形 + 自中心向外荡开的涟漪 ——
	vec2 duv = c * (1.0 + 0.06 * smoothstep(0.04, 0.85, r));
	vec2 rdir = r > 0.0001 ? vec2(ca.x / aspect, ca.y) / r : vec2(0.0);
	duv += rdir * (sin(r * 46.0 - t * 5.2) * 0.0018 * smoothstep(0.03, 0.40, r));

	// —— 色散：越靠边缘 RGB 偏离越大 ——
	float disp = 0.0015 + 0.008 * smoothstep(0.10, 0.75, r);
	vec3 col;
	col.r = texture(screen_tex, vec2(0.5) + duv * (1.0 + disp)).r;
	col.g = texture(screen_tex, vec2(0.5) + duv).g;
	col.b = texture(screen_tex, vec2(0.5) + duv * (1.0 - disp)).b;

	// —— 紫调：抽灰 → 套上赋魔紫 → 再轻微加紫 ——
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 mono = tint.rgb * (0.05 + lum * 1.35) + vec3(0.03, 0.008, 0.075);
	vec3 graded = mix(col, mono, 0.70);
	graded *= mix(vec3(1.0), tint.rgb * 1.5, 0.40);
	graded *= 1.10;

	// —— 四周暗角：中间大片视域保持清晰，越往边缘越沉入深紫；上下边缘再压一层 ——
	float vig = smoothstep(0.52, 1.04, r);
	graded = mix(graded, deep.rgb, vig * 0.86);
	graded = mix(graded, deep.rgb, smoothstep(0.40, 0.54, abs(c.y)) * 0.42);

	// —— 虹膜叶片：靠近边缘的一圈缓慢转动的明暗扇面 ——
	float blades = 0.5 + 0.5 * sin(ang * 18.0 + t * 0.5 + sin(t * 0.6 + r * 7.0) * 0.7);
	float blade_zone = smoothstep(0.42, 0.66, r) * (1.0 - smoothstep(0.74, 1.02, r));
	graded = mix(graded, graded * (0.70 + 0.30 * blades) + tint.rgb * 0.05, blade_zone * 0.9);

	// —— 晶状体光环：内圈实环 + 外圈旋转虚线环 ——
	float r1 = 0.335 + 0.004 * sin(t * 2.4);
	float ring1 = smoothstep(0.004, 0.0, abs(r - r1));
	float ring2 = smoothstep(0.0035, 0.0, abs(r - 0.455)) * step(0.42, fract(ang / 6.2831853 * 20.0 - t * 0.12));
	float halo = exp(-abs(r - r1) * 48.0) * 0.30;
	graded += (tint.rgb * 0.85 + vec3(0.10)) * ring1 * 0.70;
	graded += tint.rgb * (ring2 * 0.55 + halo * 0.55);

	// —— 扫描线 / 噪点 / 自上而下的探照扫描带 ——
	float scan = 0.5 + 0.5 * sin(uv.y / SCREEN_PIXEL_SIZE.y * 1.9 + t * 4.0);
	graded *= 1.0 - 0.055 * scan;
	float grain = hash21(floor(uv / SCREEN_PIXEL_SIZE) + floor(t * 24.0));
	graded += vec3(grain - 0.5) * 0.05;
	float sy = fract(t * 0.16);
	float sweep = smoothstep(0.05, 0.0, abs(uv.y - sy));
	graded += tint.rgb * sweep * 0.16;

	// —— 与原始画面混合（intensity 控显隐）——
	vec3 orig = texture(screen_tex, uv).rgb;
	COLOR = vec4(mix(orig, graded, intensity), 1.0);
}