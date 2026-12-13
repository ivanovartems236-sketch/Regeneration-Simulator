shader_type spatial;
render_mode cull_disabled;
uniform vec4 tissue_color : source_color;
uniform int layer = 0;
uniform int wound_count = 0;
uniform vec4 wounds[32];
uniform float progress[32];
varying vec3 local_pos;
void vertex() {
	local_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (layer > 0) {
		for (int i = 0; i < wound_count; i++) {
			float start = float(layer - 1) * 0.22;
			float healing = smoothstep(start, start + 0.56, progress[i]);
			float radius = wounds[i].w * (1.0 - healing);
			vec3 p = wounds[i].xyz;
			radius *= 1.0 + float(3 - layer) * 0.35;
			if (distance(local_pos, p) < radius) { discard; }
		}
	}
	ALBEDO = tissue_color.rgb;
	METALLIC = layer == 0 ? 0.85 : 0.0;
	ROUGHNESS = layer == 0 ? 0.25 : 0.65;
}
