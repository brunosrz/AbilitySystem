shader_type canvas_item;
render_mode unshaded;

uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform vec4 base : source_color = vec4(0.055, 0.09, 0.14, 1.0);
uniform vec4 glow : source_color = vec4(0.13, 0.26, 0.38, 1.0);

void fragment() {
	vec2 uv = UV;
	float light = exp(-5.0 * length((uv - vec2(0.83, 0.12)) * vec2(0.85, 1.0)));
	float lower = exp(-7.0 * length(uv - vec2(0.10, 0.95)));
	vec3 col = mix(base.rgb, glow.rgb, light * 0.85 + lower * 0.32);
	vec2 grid = abs(fract((uv + vec2(uv.y * 0.28, 0.0)) * vec2(32.0, 18.0)) - 0.5);
	float line = smoothstep(0.485, 0.5, grid.x) + smoothstep(0.49, 0.5, grid.y);
	col += vec3(0.025, 0.043, 0.058) * line * (0.25 + light * 0.75);
	COLOR = vec4(col, opacity);
}
