shader_type canvas_item;
render_mode unshaded;

uniform vec2 grid_size = vec2(672.0, 378.0);
uniform float bank = 0.5717;
uniform float clock = 0.0;
uniform float effects = 1.0;
uniform float mirror = 0.84;
uniform float agitation = 0.42;
uniform float wind = 0.26;
uniform float fog = 0.12;
uniform float ice = 0.0;
uniform float storm = 0.0;
uniform float flash = 0.0;
uniform sampler2D sky_effect : filter_nearest, repeat_disable;
uniform sampler2D sky_mask : filter_nearest, repeat_disable;
uniform bool use_sky_mask = false;
uniform float sky_mix = 0.0;
uniform float sky_height = 0.52;
uniform float exposure = 1.0;

float hash21(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

float value_noise(vec2 p) {
	vec2 i=floor(p);
	vec2 f=fract(p);
	vec2 u=f*f*(3.0-2.0*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.0,0.0)),u.x),
		mix(hash21(i+vec2(0.0,1.0)),hash21(i+vec2(1.0,1.0)),u.x),u.y);
}

float mist_noise(vec2 p) {
	return 0.58*value_noise(p)+0.27*value_noise(p*2.07)+0.15*value_noise(p*4.21);
}

// Prefer an authored sky mask. The blue-sky shortcut is useful for quick experiments on a fixed backdrop.
vec3 add_sky(vec2 p, vec3 base, vec3 source) {
	if (sky_mix <= 0.0 || p.y >= sky_height) {
		return base;
	}
	float open_sky = use_sky_mask ? texture(sky_mask, p).r :
		smoothstep(0.10, 0.28, source.b-source.g) *
		smoothstep(0.20, 0.34, source.b) *
		(1.0-smoothstep(0.21, 0.39, p.y));
	vec2 sky_uv = vec2(p.x, p.y/sky_height*0.9+0.08);
	vec4 layer = texture(sky_effect, sky_uv);
	vec3 light = max(layer.rgb, vec3(0.0)) * (0.80 + layer.a * 0.28);
	float glow = max(light.r, max(light.g, light.b));
	return base * (1.0 - glow * open_sky * sky_mix * 0.48) +
		light * open_sky * sky_mix * 1.23;
}

void fragment() {
	vec2 p=(floor(UV*grid_size)+0.5)/grid_size;
	vec3 original=texture(TEXTURE,p).rgb;
	vec3 rgb=original*mix(vec3(0.96,1.0,1.04),vec3(0.51,0.65,0.89),storm*0.66);

	rgb = add_sky(p, rgb * exposure, original);

	if (p.y>=bank) {
		float depth=clamp((p.y-bank)/(1.0-bank),0.0,1.0);
		float rows=floor(p.y*grid_size.y);
		float wave=sin(rows*0.22-clock*(2.1+agitation));
		float cross=sin(p.x*30.0+depth*11.0+clock*(0.35+wind));
		float wobble=(wave+cross*0.55)*(0.0008+agitation*0.0040)*smoothstep(0.0,0.19,depth);
		float y_mirror=bank-(p.y-bank)/0.82;
		vec2 sample_uv=vec2(clamp(p.x+wobble,0.0,1.0),clamp(y_mirror,0.0,bank-0.002));
		sample_uv=(floor(sample_uv*grid_size)+0.5)/grid_size;
		vec3 reflected=texture(TEXTURE,sample_uv).rgb;
		vec3 reflected_source=reflected;
		reflected*=exposure;
		reflected=mix(reflected, add_sky(sample_uv,reflected,reflected_source), 0.68);
		float reflection_alpha=mirror*(0.92-0.32*depth)*(1.0-ice*0.78);
		vec3 water=mix(vec3(0.055,0.115,0.16),vec3(0.012,0.035,0.079),depth);
		rgb=mix(water,reflected*vec3(0.73,0.89,0.99),reflection_alpha);
		float long_wave=sin(rows*0.47+sin(p.x*31.0+clock*0.6)*0.9-clock*2.0);
		float breaks=smoothstep(0.52,0.82,value_noise(vec2(p.x*24.0-depth*3.0,rows*0.22+clock*0.1)));
		rgb+=vec3(0.022,0.065,0.086)*smoothstep(0.93,1.0,long_wave)*breaks*(0.44+agitation*0.9);
		float wet_edge=(1.0-smoothstep(0.001,0.013+(value_noise(vec2(p.x*67.0,3.0))*0.006),p.y-bank));
		rgb+=vec3(0.06,0.13,0.14)*wet_edge;
		float frozen=value_noise(vec2(p.x*23.0,p.y*17.0));
		vec3 ice_rgb=mix(vec3(0.089,0.23,0.29),vec3(0.37,0.59,0.68),frozen*0.67+wet_edge*0.25);
		float line_noise=value_noise(vec2(p.x*37.0+depth*3.0,p.y*42.0));
		float network=(1.0-smoothstep(0.009,0.024,abs(line_noise-0.49)))*
			smoothstep(0.48,0.72,value_noise(vec2(p.x*11.0,depth*24.0)));
		ice_rgb+=vec3(0.12,0.19,0.20)*network;
		rgb=mix(rgb,ice_rgb,ice*0.86);
	}

	// Make weather colour changes read across both the trees and the water.
	float luminance=dot(rgb,vec3(0.20,0.70,0.10));
	rgb=mix(rgb,mix(rgb,vec3(luminance)*vec3(1.04,1.23,1.48)+vec3(0.045,0.075,0.11),0.58),ice);
	float belt=smoothstep(0.19,0.58,p.y)*(1.0-smoothstep(0.79,1.0,p.y));
	float roll=mist_noise(vec2(p.x*5.8-clock*(0.12+wind*0.1),p.y*13.0+0.19*sin(clock*0.35)));
	float drift=smoothstep(0.28,0.78,roll) * belt;
	float fine=mist_noise(vec2(p.x*10.8+clock*0.09,p.y*26.0));
	float low=smoothstep(0.49,0.71,p.y)*(1.0-smoothstep(0.82,1.0,p.y));
	rgb=mix(rgb,vec3(0.47,0.67,0.70),clamp(fog*(drift*1.03+low*fine*0.25),0.0,0.76));
	rgb=mix(rgb,clamp(rgb*1.75+vec3(0.20,0.27,0.43),0.0,1.0),flash*0.79);
	COLOR=vec4(mix(original,rgb,effects),1.0);
}
