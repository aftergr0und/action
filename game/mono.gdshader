shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform bool invert;
void fragment() {
	float gray = dot(texture(screen, SCREEN_UV).rgb, vec3(0.299,0.587,0.114));
	COLOR = vec4(vec3(invert ? 1.0-gray : gray),1.0);
}