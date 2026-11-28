// Painted water: depth-tinted body read from the depth buffer, a flat sky
// reflection band with fresnel, crisp white glints where painted ripples face the
// sun, and a soft foam line at the shore. `flow` > 0 scrolls ripples along UV.y
// (river); lakes drift slowly.
//
// Mobile renderer fallback: hint_depth_texture is unavailable on OpenGL ES /
// mobile. When DEPTH_TEXTURE_SUPPORTED is false the depth-fade and shore foam
// are skipped and the water renders as a flat shallow colour.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, blend_mix, specular_disabled, shadows_disabled;

#include "res://shaders/inc/toon.gdshaderinc"

uniform sampler2D depth_tex : hint_depth_texture, filter_linear, repeat_disable;
uniform vec4 shallow : source_color = vec4(0.56, 0.82, 0.81, 1.0);
uniform vec4 deep : source_color = vec4(0.25, 0.53, 0.69, 1.0);
uniform vec4 sky_reflect : source_color = vec4(0.80, 0.90, 0.97, 1.0);
uniform vec4 foam_color : source_color = vec4(0.97, 0.98, 1.0, 1.0);
uniform float depth_fade = 3.2;
uniform float flow = 0.0;
uniform float flow_speed = 0.9;
uniform float clarity = 0.55;
uniform vec3 sun_dir = vec3(0.45, 0.7, 0.3); // toward the sun, set by the map loader
uniform vec4 glint_color : source_color = vec4(1.0, 0.97, 0.9, 1.0);

varying vec3 v_world;

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world.xz;
	vec2 fuv = flow > 0.5 ? vec2(UV.x * 3.0, UV.y * 0.12 - TIME * flow_speed * 0.12) : wp * 0.06 + vec2(TIME * 0.01, TIME * 0.004);
	float r1 = texture(sr_grain, fuv * vec2(1.0, 0.5)).r;
	float r2 = texture(sr_grain, fuv * 1.7 + vec2(0.37, TIME * 0.02)).g;
	float ripple = r1 * 0.6 + r2 * 0.4;

	// Depth-based shore fade and foam — skipped on mobile (no depth buffer access).
	float wdepth = depth_fade; // fallback: treat as fully deep
	float foam = 0.0;

#ifdef DEPTH_TEXTURE_SUPPORTED
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float scene_z = -vp.z / vp.w;
	float surf_z = -VERTEX.z;
	wdepth = max(scene_z - surf_z, 0.0);
	float shore = 1.0 - smoothstep(0.0, 0.6, wdepth);
	foam = shore * step(0.72, ripple) * foam_color.a;
#endif

	float depth_t = 1.0 - exp(-wdepth / depth_fade);
	vec4 water_col = mix(shallow, deep, depth_t * clarity);

	// Fresnel sky reflection band.
	float fresnel = pow(1.0 - clamp(-NORMAL.y, 0.0, 1.0), 3.0);
	water_col = mix(water_col, sky_reflect, fresnel * 0.45);

	// Cel glints where ripples face the sun.
	vec3 ripple_n = normalize(vec3(r1 - 0.5, 1.5, r2 - 0.5));
	float spec = max(dot(ripple_n, normalize(sun_dir + vec3(0.0, 1.0, 0.0))), 0.0);
	float glint = step(0.78, spec) * step(0.6, ripple);
	water_col.rgb = mix(water_col.rgb, glint_color.rgb, glint);

	// Shore foam overlay.
	water_col.rgb = mix(water_col.rgb, foam_color.rgb, foam);

	ALBEDO = water_col.rgb;
	ALPHA = water_col.a;
}
