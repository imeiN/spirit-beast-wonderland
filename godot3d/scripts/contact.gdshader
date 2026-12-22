shader_type spatial;
render_mode unshaded, depth_draw_never;
void fragment(){
	float r=length(UV-.5)*2.;
	ALBEDO=vec3(.085,.125,.21);
	ALPHA=COLOR.a*(1.-smoothstep(.06,1.,r));
}
