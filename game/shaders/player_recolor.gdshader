shader_type canvas_item;

// white where the player color goes, black everywhere else, one per frame
uniform sampler2D mask : hint_default_black, filter_linear_mipmap;
// body color as drawn, and the color to turn it into
uniform vec4 key_color : source_color = vec4(1.0, 0.953, 0.890, 1.0); // #FFF3E3
uniform vec4 tint : source_color = vec4(1.0, 0.953, 0.890, 1.0);
// outline color, so the soft edge between body and line blends into the tint
uniform vec4 ink_color : source_color = vec4(0.165, 0.141, 0.125, 1.0); // #2A2420
// 1 = fully grey (offline lobby slots).
uniform float grayscale : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	float m = texture(mask, UV).r;
	vec3 weights = vec3(0.2126, 0.7152, 0.0722);
	float l = dot(col.rgb, weights);
	float l_key = dot(key_color.rgb, weights);
	float l_ink = dot(ink_color.rgb, weights);

	// inside the mask keep each pixel's brightness but move it onto the new color,
	// darker than the body fades toward the outline, lighter fades toward white
	vec3 recolored;
	if (l <= l_key) {
		float t = clamp((l - l_ink) / (l_key - l_ink), 0.0, 1.0);
		recolored = mix(ink_color.rgb, tint.rgb, t);
	} else {
		float u = clamp((l - l_key) / (1.0 - l_key), 0.0, 1.0);
		recolored = mix(tint.rgb, vec3(1.0), u);
	}
	col.rgb = mix(col.rgb, recolored, m);

	float lum = dot(col.rgb, weights);
	col.rgb = mix(col.rgb, vec3(lum), grayscale);
	COLOR = col;
}