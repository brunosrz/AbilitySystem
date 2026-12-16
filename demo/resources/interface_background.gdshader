shader_type canvas_item;
render_mode unshaded;

uniform sampler2D landscape : source_color, filter_linear_mipmap;

void fragment() {
	vec2 uv = UV;
	vec2 image_uv = (uv - 0.5) * 0.88 + 0.5;
	vec3 scenery = texture(landscape, image_uv).rgb;
	float light = exp(-4.0 * length((uv - vec2(0.78, 0.22)) * vec2(0.9, 1.0)));
	float vignette = smoothstep(0.38, 0.80, length(uv - 0.5));
	vec3 col = mix(vec3(0.14, 0.17, 0.19), scenery, 0.56 + light * 0.20);
	col += vec3(0.09, 0.075, 0.045) * light;
	col *= 1.0 - vignette * 0.16;
	COLOR = vec4(col, 1.0);
}
