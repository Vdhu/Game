shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform float nvg_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 source = texture(screen_texture, SCREEN_UV).rgb;
	float luminance = dot(source, vec3(0.2126, 0.7152, 0.0722));
	// Lift dark values before the phosphor tint so the effect improves visibility,
	// rather than merely recoloring already-visible pixels.
	float lifted = pow(max(luminance, 0.0), 0.68) * 1.18;
	float phosphor_level = clamp((lifted - 0.015) * 0.90, 0.0, 0.82);
	vec3 phosphor = vec3(phosphor_level * 0.12, phosphor_level * 0.86, phosphor_level * 0.30);
	vec2 centered = SCREEN_UV - vec2(0.5);
	float vignette = smoothstep(0.28, 0.78, length(centered));
	phosphor *= 1.0 - vignette * 0.32;
	COLOR = vec4(mix(source, phosphor, nvg_strength), 1.0);
}
