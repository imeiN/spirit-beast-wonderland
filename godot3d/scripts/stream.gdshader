shader_type spatial;
render_mode fog_disabled, ambient_light_disabled, specular_disabled, cull_disabled;
uniform vec3 day_tint=vec3(1.);
uniform vec3 deep:source_color;
uniform vec3 shallow:source_color;
uniform vec3 wake_a;
uniform vec3 wake_b;
varying vec3 world;
float ring(vec3 step_at){
	float r=distance(step_at.xy,world.xz);
	return (1.-smoothstep(.021,.067,abs(r-.11-step_at.z*.96)))*(1.-smoothstep(.06,.78,step_at.z));
}
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	VERTEX.y+=.011*sin(world.z*3.4-TIME*2.+world.x)+.006*sin(world.x*6.+TIME*1.2);
}
void fragment(){
	float edge=UV.y-abs(UV.x);
	vec2 uv=world.xz+vec2(0.,-TIME*.62);
	float ripples=sin(uv.x*5.9+sin(uv.y*4.8))+sin(uv.y*6.3+world.x*3.+sin(uv.x*3.6+TIME));
	float surface=sin(uv.y*11.3+sin(uv.x*6.1+uv.y*1.2)*1.8+sin(world.x*4.+TIME*.85));
	float glint=smoothstep(.80,.99,surface)*smoothstep(.42,1.42,ripples);
	float caustic=sin(uv.x*6.1+uv.y*2.3+sin(uv.y*4.2))+sin(uv.y*5.3+sin(uv.x*5.8+uv.y*.6));
	float foam=smoothstep(.41,.92,cos(edge*27.+ripples+TIME*2.))*(1.-smoothstep(-.09,.31,edge));
	float reflected=smoothstep(-.22,.88,sin(world.x*1.65+ripples*.14+cos(world.z*.72)+surface*.21));
	vec3 c=mix(shallow,deep,smoothstep(-.12,1.75,edge+.064*ripples));
	c+=vec3(.017,.035,.033)*ripples+reflected*vec3(.047,.058,.081);
	c+=vec3(.08,.097,.064)*(1.-smoothstep(.0,.24,abs(caustic)))*(1.-smoothstep(.21,1.95,edge));
	float sparkle=glint*glint+.6*max(ring(wake_a),ring(wake_b));
	ALBEDO=mix(mix(c,vec3(.94,1.,1.),clamp(foam*.9+sparkle,0.,1.)),vec3(.68,.86,.89),.78*smoothstep(12.,65.,length(VERTEX)));
	ALBEDO*=day_tint;
}

void light(){
	DIFFUSE_LIGHT+=mix(vec3(.29,.46,.61),vec3(1.),ATTENUATION);
}
