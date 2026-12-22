shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
uniform float brightness;
void fragment(){
	float r=length(UV-.5)*2.;
	float glow=pow(max(0.,1.-r),2.6);
	ALBEDO=vec3(1.,.53,.14);
	ALPHA=brightness*glow*.54;
}
