shader_type canvas_item;

uniform vec2 direction = vec2(1.0, 0.0);
uniform float blur_span : hint_range(0.01, 0.40) = 0.14;
uniform float sigma : hint_range(0.5, 20.0) = 8.0;
uniform int radius : hint_range(1, 24) = 18;

void fragment() {
	vec2 step_uv = direction * (blur_span / float(max(radius, 1)));
	vec3 acc = vec3(0.0);
	float weight_sum = 0.0;
	float two_sigma_sq = 2.0 * sigma * sigma;

	for (int i = -radius; i <= radius; i++) {
		float x = float(i);
		float weight = exp(-(x * x) / two_sigma_sq);
		vec2 sample_uv = clamp(UV + step_uv * x, vec2(0.002), vec2(0.998));
		acc += texture(TEXTURE, sample_uv).rgb * weight;
		weight_sum += weight;
	}

	COLOR = vec4(acc / max(weight_sum, 0.0001), 1.0);
}
