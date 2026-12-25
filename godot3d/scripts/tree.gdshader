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
	// 仅对严格挡在镜头与主角之间的前景树柔和退场，角色身旁与身后(along<=0.52)的树木100%保持实体、绝不擦除。
	float front=smoothstep(.52,.92,along)*(1.-smoothstep(len+.2,len+radius,along));
	float side=1.-smoothstep(radius+.45,radius+1.15,across);
	clearance=front*side;
	VERTEX.x+=UV.x*.009*sin(TIME*1.65+root.x+VERTEX.y*6.);
	VERTEX.z+=UV.x*.006*cos(TIME*2.2+root.z+VERTEX.x*5.);
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float dither=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
	if(clearance>.001 && dither<clearance) discard;
	// 仅对严格位于角色前方 1.5m 以外 (t<0.80) 且直接挡住镜头射线的高空枝叶做柔化，绝不触碰角色身旁/身后的树木与树干。
	vec2 line=focus.xz-CAMERA_POSITION_WORLD.xz;
	float t=dot(world.xz-CAMERA_POSITION_WORLD.xz,line)/max(.001,dot(line,line));
	if(t>0.02 && t<0.80 && world.y>focus.y-.15){
		vec3 axis=mix(CAMERA_POSITION_WORLD,focus,t);
		float r_xz=length(world.xz-axis.xz);
		float r_y=abs(world.y-axis.y);
		float block_xz=1.-smoothstep(.20+.52*t,.34+.82*t,r_xz);
		float block_y=1.-smoothstep(.25+1.15*t,.45+1.55*t,r_y);
		if(dither<block_xz*block_y) discard;
	}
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
