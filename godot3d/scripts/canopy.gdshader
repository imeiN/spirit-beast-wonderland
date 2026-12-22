shader_type spatial;
render_mode fog_disabled, ambient_light_disabled, specular_disabled;
uniform vec3 day_tint=vec3(1.);
uniform vec3 focus;
varying vec3 pos;
varying float top;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	top=VERTEX.y+.5;
	// 灌木沿视线降低，避免半个灌木穿过脚踝。脚边的小花向下收拢。
	vec3 center=MODEL_MATRIX[3].xyz;
	float size=length(MODEL_MATRIX[0].xyz);
	vec2 sight=CAMERA_POSITION_WORLD.xz-focus.xz;
	float t=clamp(dot(center.xz-focus.xz,sight)/max(.01,dot(sight,sight)),0.,1.);
	float gap=distance(center.xz,focus.xz+sight*t);
	float hide=(1.-smoothstep(.42*size+.63,.42*size+1.13,gap))*smoothstep(.33,.69,size)*(1.-smoothstep(.6,1.7,t*(CAMERA_POSITION_WORLD.y-focus.y+1.47)));
	if(size<3.) VERTEX.y-=.57*hide;
	if(size<.26){
		float press=1.-smoothstep(.57,.96,distance(center.xz,focus.xz));
		VERTEX.y-=.44*press/max(.01,length(MODEL_MATRIX[1].xyz));
	}
	VERTEX.x+=.025*top*sin(TIME*1.32+pos.x*.64+pos.z);
	VERTEX+=NORMAL*.027*sin(pos.z*5.+pos.y*4.)*cos(pos.x*6.-pos.y*3.);
}
void fragment(){
	vec3 n=normalize(NORMAL);
	float v=dot(n,normalize(mat3(VIEW_MATRIX)*vec3(-.45,.81,.28)));
	float spots=sin(pos.x*9.+pos.z*4.)*sin(pos.y*9.+pos.z*6.)*.12;
	float light=smoothstep(-.33,.63,v+spots);
	vec3 c=COLOR.rgb*mix(vec3(.42,.62,.71),vec3(1.22,1.09,.94),light);
	c+=vec3(.14,.094,.018)*smoothstep(.69,.84,v+spots);
	c*=.76+.31*top;
	ALBEDO=mix(c,vec3(.67,.85,.86),smoothstep(5.,54.,length(VERTEX))*.84);
	ALBEDO*=day_tint;
}

void light(){
	DIFFUSE_LIGHT+=mix(vec3(.61,.7,.82),vec3(1.),ATTENUATION);
}
