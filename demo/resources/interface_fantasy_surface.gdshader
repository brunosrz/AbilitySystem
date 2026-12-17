// Procedural surface for a ColorRect or a NinePatchRect using a neutral texture.
shader_type canvas_item;
render_mode unshaded;

uniform vec4 base_color : source_color = vec4(0.19, 0.16, 0.13, 1.0);
uniform vec4 light_color : source_color = vec4(0.56, 0.44, 0.29, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.09, 0.08, 0.08, 1.0);
uniform int material_kind : hint_enum("Stone", "Wood", "Metal") = 0;
uniform vec2 surface_size = vec2(320.0, 96.0);
uniform float grain_strength : hint_range(0.0, 1.0) = 0.24;
uniform float pixel_size : hint_range(1.0, 8.0) = 2.0;
uniform float light_strength : hint_range(0.0, 1.0) = 0.35;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 pixel = UV * surface_size;
	vec2 p = floor(pixel / pixel_size) * pixel_size;
	float grain = noise2(p * 0.09);
	if (material_kind == 1) {
		float bend = noise2(p * vec2(0.012, 0.035)) * 9.0;
		grain = noise2(vec2(p.x * 0.018, p.y * 0.20 + bend));
	} else if (material_kind == 2) {
		grain = noise2(p * vec2(0.025, 0.32));
	}
	float illumination = exp(-3.0 * length((UV - vec2(0.28, 0.0)) * vec2(0.8, 1.0)));
	vec3 col = mix(base_color.rgb, light_color.rgb, illumination * light_strength);
	col = mix(col, grain > 0.5 ? light_color.rgb : shadow_color.rgb,
		abs(grain - 0.5) * 2.0 * grain_strength);
	COLOR = vec4(col, base_color.a);
}
