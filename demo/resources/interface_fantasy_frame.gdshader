// Pixel-stepped beveled frame with smooth lighting. Apply to a ColorRect behind content.
shader_type canvas_item;
render_mode unshaded;

uniform vec2 surface_size = vec2(320.0, 96.0);
uniform float pixel_size : hint_range(1.0, 8.0) = 2.0;
uniform float bevel : hint_range(1.0, 12.0) = 4.0;
uniform float corner : hint_range(0.0, 24.0) = 8.0;
uniform vec4 rim_light : source_color = vec4(0.82, 0.70, 0.47, 1.0);
uniform vec4 rim_dark : source_color = vec4(0.12, 0.10, 0.09, 1.0);
uniform float selection : hint_range(0.0, 1.0) = 0.0;
uniform float sheen : hint_range(0.0, 1.0) = 0.25;

void fragment() {
	vec2 p = floor(UV * surface_size / pixel_size) * pixel_size;
	vec2 size_px = floor(surface_size / pixel_size) * pixel_size;
	vec2 edge = min(p, size_px - p - pixel_size);
	float cut = max(corner - edge.x, 0.0) + max(corner - edge.y, 0.0);
	bool outside = edge.x < 0.0 || edge.y < 0.0 || cut > corner;
	float dist = min(edge.x, edge.y);
	float diagonal = edge.x + edge.y - corner;
	dist = min(dist, max(diagonal * 0.5, 0.0));
	float alpha = 0.0;
	vec3 col = rim_light.rgb;
	if (!outside && dist < bevel) {
		float upper = step(p.y, size_px.y * 0.5);
		col = mix(rim_dark.rgb, rim_light.rgb, upper * 0.75 + 0.15);
		float sweep_distance = UV.x - fract(TIME * 0.18);
		float sweep = exp(-35.0 * sweep_distance * sweep_distance);
		col = mix(col, rim_light.rgb, sweep * selection * sheen);
		alpha = mix(0.72, 1.0, selection) * rim_light.a;
	}
	COLOR = vec4(col, alpha);
}
