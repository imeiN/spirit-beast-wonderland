shader_type canvas_item;

// Pure fragment-space directional lighting from a normal map, independent of
// Light2D. Lets us judge the relief effect without global light overexposure.
uniform sampler2D normal_tex : hint_normal, filter_linear;
uniform vec2 light_dir = vec2(-0.6, -0.8);   // light from upper-left
uniform float strength = 1.0;
uniform float ambient = 0.58;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec3 n = texture(normal_tex, UV).rgb * 2.0 - 1.0;
	n = normalize(vec3(n.xy * strength, max(n.z, 0.15)));
	vec3 L = normalize(vec3(normalize(light_dir), 0.85));
	float diff = max(dot(n, L), 0.0);
	float shade = ambient + (1.0 - ambient) * diff;
	COLOR = vec4(base.rgb * shade, base.a);
}
