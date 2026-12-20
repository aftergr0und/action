shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform bool mono;
uniform bool invert;
uniform float split;
// Centre x, centre y, radius and strength of one shock ring, all in pixels.
uniform vec4 wave;
void fragment() {
	vec2 uv = SCREEN_UV;
	if (wave.w > 0.0) {
		vec2 from = uv / SCREEN_PIXEL_SIZE - wave.xy;
		float near = 1.0 - smoothstep(0.0, 13.0, abs(length(from) - wave.z));
		uv -= round(normalize(from + 0.001) * near * wave.w) * SCREEN_PIXEL_SIZE;
	}
	vec3 c = texture(screen, uv).rgb;
	if (split > 0.0) {
		vec2 d = vec2(split * SCREEN_PIXEL_SIZE.x, 0.0);
		c = vec3(texture(screen, uv - d).r, c.g, texture(screen, uv + d).b);
	}
	float gray = dot(c, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mono || invert ? vec3(invert ? 1.0 - gray : gray) : c, 1.0);
}
