shader_type canvas_item;
render_mode unshaded;

uniform sampler2D landscape : source_color, filter_linear_mipmap;
uniform vec4 shadow : source_color = vec4(0.045, 0.075, 0.105, 1.0);
uniform vec4 haze : source_color = vec4(0.12, 0.22, 0.27, 1.0);

void fragment() {
	vec2 uv = UV;
	vec2 image_uv = (uv - 0.5) * 0.88 + 0.5;
	vec3 scenery = texture(landscape, image_uv).rgb;
	float light = exp(-3.5 * length((uv - vec2(0.83, 0.20)) * vec2(0.85, 1.0)));
	float vignette = smoothstep(0.32, 0.78, length(uv - 0.5));
	vec3 col = mix(shadow.rgb, scenery, 0.22 + light * 0.19);
	col = mix(col, haze.rgb, light * 0.20);
	col *= 1.0 - vignette * 0.30;
	COLOR = vec4(col, 1.0);
}
