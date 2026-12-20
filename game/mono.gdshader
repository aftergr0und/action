shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform bool invert;
uniform float split;
void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	float gray = dot(c, vec3(0.299,0.587,0.114));
	vec2 d = vec2(split*SCREEN_PIXEL_SIZE.x,0.0);
	COLOR = split > 0.0 ? vec4(texture(screen,SCREEN_UV-d).r,c.g,texture(screen,SCREEN_UV+d).b,1.0)
		: vec4(vec3(invert ? 1.0-gray : gray),1.0);
}
