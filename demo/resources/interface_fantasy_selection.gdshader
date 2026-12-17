// Smooth light for a selected control. Draw behind its text and input surface.
shader_type canvas_item;
render_mode unshaded;

uniform vec4 glow_color : source_color = vec4(0.95, 0.73, 0.37, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform vec2 surface_size = vec2(300.0, 48.0);

void fragment() {
	vec2 p = UV * surface_size;
	float halo = exp(-length((p - vec2(surface_size.x * phase, 0.0)) / 35.0));
	float wash = exp(-UV.y * 4.0) * 0.16;
	COLOR = vec4(glow_color.rgb, glow_color.a * strength * (wash + halo * 0.24));
}
