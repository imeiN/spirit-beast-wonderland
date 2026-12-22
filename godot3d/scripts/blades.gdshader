shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 day_tint=vec3(1.);
varying float tip;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	tip=clamp(VERTEX.y,0.,1.);
	float gust=sin(TIME*1.62+p.x*.98+p.z*.49)+.45*cos(TIME*3.12+p.x*2.4);
	VERTEX.x+=tip*tip*(.21+.23*gust);
	VERTEX.z+=tip*tip*.12*gust;
}
void fragment(){
	ALBEDO=COLOR.rgb*mix(vec3(.59,.77,.66),vec3(1.21,1.15,.91),tip);
	ALBEDO*=day_tint;
}
