// Metal ignores sampler LOD bias. Estimate the footprint explicitly so
// distant subjects stay legible but tiny icons still get mip filtering.
vec4 detailed(sampler2D tex, vec2 uv) {
	vec2 size = vec2(textureSize(tex, 0));
	vec2 dx = dFdx(uv) * size;
	vec2 dy = dFdy(uv) * size;
	float lod = max(0.0, 0.5 * log2(max(1.0, max(dot(dx,dx), dot(dy,dy)))) - 0.48);
	vec4 base = textureLod(tex, uv, lod);
	// Limit local contrast changes at glints and transparent fur edges.
	vec4 soft = textureLod(tex, uv, lod + 1.25);
	vec3 detail = clamp((base.rgb - soft.rgb) * 0.40, vec3(-0.05), vec3(0.05));
	float coverage = smoothstep(0.85, 1.0, min(base.a, soft.a));
	return vec4(clamp(base.rgb + coverage * detail, 0.0, 1.0), base.a);
}
