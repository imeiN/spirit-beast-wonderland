shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, fog_disabled, cull_disabled;
uniform float brightness;
varying float blink;
void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	float offset=center.x*3.23+center.z*1.32;
	float phase=TIME*1.42+offset;
	center+=vec3(.53*sin(phase*.58),.21*cos(phase),.43*cos(phase*.71));
	blink=(.51+.49*sin(phase))*(1.-smoothstep(9.,22.,distance(center,CAMERA_POSITION_WORLD)));
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],vec4(center,1.));
}
void fragment(){
	float r=length(UV-.5)*2.;
	float halo=pow(max(0.,1.-r),3.);
	ALBEDO=vec3(1.,.94,.35);
	ALPHA=brightness*blink*(.35*halo+1.-smoothstep(.036,.14,r));
}
