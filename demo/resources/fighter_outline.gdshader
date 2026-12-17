shader_type canvas_item;
render_mode unshaded;

varying vec2 local_position;
varying vec2 frame_half_size;
varying vec4 sprite_tint;

void vertex() {
	// AnimatedSprite2D is centered and uses its frame-sized local quad.
	local_position = VERTEX;
	frame_half_size = abs(VERTEX);
	sprite_tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	float outline = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			if (x == 0 && y == 0) {
				continue;
			}
			vec2 direction = vec2(float(x), float(y));
			vec2 neighbor_position = local_position + direction;
			// Keep samples inside this animation frame on the sprite sheet.
			if (all(lessThan(neighbor_position, frame_half_size)) &&
				all(greaterThanEqual(neighbor_position, -frame_half_size))) {
				outline = max(outline, texture(TEXTURE, UV + direction * TEXTURE_PIXEL_SIZE).a);
			}
		}
	}
	float alpha = max(pixel.a, outline);
	vec3 rgb = pixel.rgb * sprite_tint.rgb * pixel.a / max(alpha, 0.0001);
	COLOR = vec4(rgb, alpha * sprite_tint.a);
}
