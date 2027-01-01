shader_type canvas_item;
// 序章 0:07-0:09 的错乱/故障过场：条带横移 + RGB 分离 + 细噪点 + 撕裂白线 + 亮度抖动
// amt 由 intro.gd 每帧推进（0 = 干净画面）

uniform float amt = 0.0;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float frame = floor(TIME * 20.0);

	// 整帧轻微跳动（信号不稳）
	uv += vec2(hash(vec2(frame, 1.0)) - 0.5, (hash(vec2(frame, 7.0)) - 0.5) * 1.4) * 0.018 * amt;

	// 粗条带整条横移，这是错乱感的主体
	float bands = 14.0;
	float b = floor(uv.y * bands);
	float r = hash(vec2(b, frame));
	uv.x += (r - 0.5) * 0.17 * amt * step(0.45, r);

	// 窄扫描线，少量
	float b2 = floor(uv.y * 72.0);
	float r2 = hash(vec2(b2, frame * 1.3));
	uv.x += (r2 - 0.5) * 0.045 * amt * step(0.86, r2);

	// RGB 分离
	float sp = 0.009 * amt;
	vec3 c;
	c.r = texture(TEXTURE, vec2(uv.x + sp, uv.y)).r;
	c.g = texture(TEXTURE, uv).g;
	c.b = texture(TEXTURE, vec2(uv.x - sp, uv.y)).b;

	// 细噪点：只占 1% 出头，够脏但不糊住画面
	vec2 cell = floor(uv * vec2(320.0, 180.0));
	float n = hash(cell + vec2(frame * 0.31, frame * 0.17));
	c = mix(c, vec3(n * 0.85), amt * 0.4 * step(0.989, n));

	// 亮度抖动 + 撕裂白线
	c *= 1.0 - 0.16 * amt * hash(vec2(frame, 3.0));
	float tear = step(0.996, hash(vec2(floor(uv.y * 96.0), frame)));
	c = mix(c, vec3(1.0), tear * amt * 0.5);

	COLOR = vec4(c, 1.0);
}
