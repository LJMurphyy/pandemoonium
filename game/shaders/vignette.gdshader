shader_type canvas_item;
// Warm light in the middle of the café, darker corners (the design's radial overlay).
// Uses SCREEN_UV, so it covers whatever rectangle it is drawn on. Settings: scripts/map/decor/vignette.gd

uniform vec4 center_color : source_color = vec4(1.0, 0.84, 0.59, 0.10);
uniform vec4 edge_color : source_color = vec4(0.157, 0.07, 0.03, 0.38);
uniform vec2 center = vec2(0.5, 0.45);
// 0..1 distance (centre to farthest corner) where the light fades out and the darkening starts
uniform float inner = 0.45;

void fragment() {
	vec2 far = max(center, vec2(1.0) - center);
	float r = length((SCREEN_UV - center) / far) / sqrt(2.0);
	vec4 c;
	if (r < inner) {
		c = vec4(center_color.rgb, center_color.a * (1.0 - r / inner));
	} else {
		c = vec4(edge_color.rgb, edge_color.a * clamp((r - inner) / (1.0 - inner), 0.0, 1.0));
	}
	COLOR = c;
}
