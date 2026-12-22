shader_type spatial;
render_mode fog_disabled, ambient_light_disabled, specular_disabled, cull_disabled;
uniform vec3 day_tint=vec3(1.);
uniform vec3 focus;
varying vec3 world;
varying float clearance;
uniform bool dawn_isles=false;
uniform vec2 mist_center;
uniform float mist=0.;
uniform float daybreak=1.;
void vertex(){
	vec3 root=MODEL_MATRIX[3].xyz;
	float height=length(MODEL_MATRIX[1].xyz);
	vec2 ray=CAMERA_POSITION_WORLD.xz-focus.xz;
	float len=max(length(ray),.001);
	vec2 dir=ray/len;
	vec2 delta=root.xz-focus.xz;
	float along=dot(delta,dir);
	float across=abs(dot(delta,vec2(-dir.y,dir.x)));
	float radius=height*.435;
	// 按整棵树的位置处理镜头和角色之间的遮挡，树根与树枝同步退场。
	float front=smoothstep(-radius-.45,-.25,along)*(1.-smoothstep(len+.2,len+radius,along));
	float side=1.-smoothstep(radius+.55,radius+1.22,across);
	float near_base=1.-smoothstep(.86,1.48,length(delta));
	clearance=max(near_base,front*side);
	VERTEX.x+=UV.x*.009*sin(TIME*1.65+root.x+VERTEX.y*6.);
	VERTEX.z+=UV.x*.006*cos(TIME*2.2+root.z+VERTEX.x*5.);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if(clearance>.001){
		float dither=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if(dither<clearance) discard;
	}
	// 主角在树冠边缘或跳起时，仍留出从靴底到帽尖的视线。
	vec2 line=focus.xz-CAMERA_POSITION_WORLD.xz;
	float t=dot(world.xz-CAMERA_POSITION_WORLD.xz,line)/max(.001,dot(line,line));
	vec3 axis=mix(CAMERA_POSITION_WORLD,focus,t);
	if(t>=0. && t<1.08 && length(world.xz-axis.xz)<.24+1.03*t && abs(world.y-axis.y)<.25+1.65*t) discard;
	vec3 normal=normalize(NORMAL);
	float sun=dot(normal,normalize(mat3(VIEW_MATRIX)*vec3(-.54,.81,.32)));
	float light=smoothstep(-.58,.83,sun);
	vec3 tint=COLOR.rgb*mix(vec3(.58,.68,.79),vec3(1.12,1.07,.96),light);
	tint+=vec3(.15,.106,.018)*smoothstep(.58,1.,sun);
	if(dawn_isles){
		vec2 loc=world.xz;
		float fogbank=mist*(1.-smoothstep(5.,23.,distance(loc,mist_center)));
		tint*=mix(vec3(.76,.84,.98),vec3(1.),daybreak);
		tint=mix(tint,vec3(.49,.45,.67),fogbank*.73);
		float mine=1.-smoothstep(34.,46.,distance(loc,vec2(120.,20.)));
		tint=mix(tint,tint*vec3(1.15,.76,.71),mine);
	}
	ALBEDO=mix(tint,vec3(.68,.84,.85),smoothstep(11.,64.,length(VERTEX))*.77);
	ALBEDO*=day_tint;
}

void light(){
	DIFFUSE_LIGHT+=mix(vec3(.69,.76,.85),vec3(1.),ATTENUATION);
}
