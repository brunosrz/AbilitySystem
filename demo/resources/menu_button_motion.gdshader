shader_type canvas_item;

// The button and its text share the same transform. Layout and hit testing stay stable.
uniform vec2 button_size = vec2(300.0, 48.0);
uniform float emphasis : hint_range(0.0, 1.0) = 0.0;
uniform vec2 displacement = vec2(0.0);
uniform vec2 growth = vec2(0.045, 0.065);

void vertex() {
	vec2 center = button_size * 0.5;
	VERTEX = center + (VERTEX - center) * (vec2(1.0) + growth * emphasis) + displacement;
}
