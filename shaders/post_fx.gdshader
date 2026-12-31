shader_type canvas_item;
// Medium and High graphics: sharpening, colour grading, contrast, a soft
// vignette and a touch of film grain, drawn over the 3D view (not the HUD).

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float sharpen = 0.3;
uniform float saturation = 1.1;
uniform float contrast = 1.05;
uniform vec3 tint = vec3(1.0);
uniform float vignette = 0.2;
uniform float grain = 0.0;
// Rain: the edges blur and go grey-blue a little.
uniform float wet = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	vec3 blur = (texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).rgb + texture(screen_tex, SCREEN_UV - vec2(px.x, 0.0)).rgb
		+ texture(screen_tex, SCREEN_UV + vec2(0.0, px.y)).rgb + texture(screen_tex, SCREEN_UV - vec2(0.0, px.y)).rgb) * 0.25;
	c += (c - blur) * sharpen * 2.0;
	vec2 d = SCREEN_UV - 0.5;
	float edge = dot(d, d);
	if (wet > 0.0) {
		vec3 soft = texture(screen_tex, SCREEN_UV, 2.0).rgb;
		c = mix(c, soft * vec3(0.92, 0.96, 1.04), clamp(wet * edge * 3.0, 0.0, 0.6));
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c *= tint;
	c *= 1.0 - vignette * edge * 2.2;
	c += (hash(SCREEN_UV * 917.0 + TIME) - 0.5) * grain;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
