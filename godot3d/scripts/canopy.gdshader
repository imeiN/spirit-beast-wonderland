shader_type spatial;
render_mode fog_disabled, ambient_light_disabled, specular_disabled;
uniform vec3 day_tint=vec3(1.);
uniform vec3 focus;
varying vec3 pos;
varying float top;
varying float fg_fade;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	top=VERTEX.y+.5;
	// 灌木保持实体挺立绝不塌陷擦除；仅脚边低矮小花在角色走过时向外自然弯折，且仅对严格挡在相机前方视线上的灌木做柔和前景半透。
	vec3 center=MODEL_MATRIX[3].xyz;
	float size=length(MODEL_MATRIX[0].xyz);
	float sy=length(MODEL_MATRIX[1].xyz);
	vec2 sight=CAMERA_POSITION_WORLD.xz-focus.xz;
	float sight_len=max(.01,length(sight));
	vec2 dir=sight/sight_len;
	vec2 delta=center.xz-focus.xz;
	float along=dot(delta,dir);
	float across=abs(dot(delta,vec2(-dir.y,dir.x)));
	float in_front=smoothstep(.45,.82,along)*(1.-smoothstep(sight_len+.2,sight_len+1.5,along));
	float foot_ray_y=mix(focus.y-1.35,CAMERA_POSITION_WORLD.y,clamp(along/sight_len,0.,1.));
	float crosses_sight=1.-smoothstep(-.10,.55,foot_ray_y-(center.y+sy*.62));
	fg_fade=in_front*(1.-smoothstep(.38*size+.35,.38*size+.88,across))*smoothstep(.24,.45,size)*crosses_sight;
	if(size<.26){
		vec2 push=center.xz-focus.xz;
		float dist=length(push);
		float bend=1.-smoothstep(.25,.88,dist);
		vec2 push_dir=dist>.001 ? push/dist : vec2(1.,0.);
		VERTEX.xz+=push_dir*(top*.42*bend);
		VERTEX.y-=.22*top*bend;
	}
	VERTEX.x+=.025*top*sin(TIME*1.32+pos.x*.64+pos.z);
	VERTEX+=NORMAL*.027*sin(pos.z*5.+pos.y*4.)*cos(pos.x*6.-pos.y*3.);
}
void fragment(){
	if(fg_fade>.001){
		float dither=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if(dither<fg_fade) discard;
	}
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
