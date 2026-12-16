shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec2 panel_size = vec2(900.0, 540.0);

void fragment() {
	vec2 p = (UV - 0.5) * panel_size;
	float radius = 14.0;
	vec2 q = abs(p) - panel_size * 0.5 + radius;
	float distance_to_edge = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	float coverage = 1.0 - smoothstep(-1.0, 0.5, distance_to_edge);
	float light = exp(-4.0 * length((SCREEN_UV - vec2(0.78, 0.22)) * vec2(0.9, 1.0)));
	vec3 scenery = textureLod(screen_texture, SCREEN_UV, 3.0).rgb;
	vec3 glass = mix(scenery, vec3(0.32, 0.37, 0.40), 0.46);
	glass += vec3(0.14, 0.13, 0.10) * light;
	float rim = 1.0 - smoothstep(1.0, 2.5, abs(distance_to_edge + 1.0));
	glass = mix(glass, vec3(0.78, 0.81, 0.79), rim * (0.35 + 0.35 * light));
	COLOR = vec4(glass, coverage);
}
