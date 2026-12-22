shader_type spatial;
render_mode fog_disabled, ambient_light_disabled, specular_disabled;
uniform float lamps;
uniform vec3 day_tint=vec3(1.);
uniform vec3 focus;
uniform vec3 mist_color = vec3(.67,.84,.87);
varying vec3 world;
varying float haze;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec3 ray=focus-CAMERA_POSITION_WORLD;
	float t=dot(world-CAMERA_POSITION_WORLD,ray)/max(.01,dot(ray,ray));
	float gap=length(world-CAMERA_POSITION_WORLD-t*ray);
	if(t>0. && t<.97 && gap<.3+1.49*t && world.y>focus.y-1.36) discard;
	vec3 paint=COLOR.rgb;
	float detail=1.-smoothstep(11.,28.,length(VERTEX));
	float kind=UV2.x;
	if(kind>.5 && kind<1.5){
		float fibers=UV.y*71.+2.1*sin(UV.y*13.+sin(UV.x*3.))+sin(UV.x*6.+UV.y*7.);
		float growth=sin(fibers)*.064+.043*sin(fibers*2.14)+.074*sin(fibers*.23);
		paint*=.97+detail*growth*.71;
	}else if(kind>1.5 && kind<2.5){
		paint=mix(vec3(1.,.59,.16),vec3(1.,.96,.65),UV2.y);
	}else{
		float grit=sin(world.x*37.+world.y*83.)*sin(world.z*86.+world.y*41.);
		float streak=sin(world.x*6.+world.z*8.+sin(world.y*4.));
		paint*=.945+detail*(grit*.025+streak*.023);
		if(kind<.5) paint*=.81+.21*UV2.y;
	}
	// 自定义光照在兼容渲染器中单独混入远雾，避免远处墙面过曝。
	haze=.86*smoothstep(14.,60.,length(VERTEX));
	ALBEDO=mix(paint,mist_color,.82*smoothstep(9.,62.,length(VERTEX)));
	if(kind>1.5 && kind<2.5){
		ALBEDO=mix(ALBEDO*day_tint,vec3(1.,.62,.17)+UV2.y*vec3(0.,.31,.35),lamps);
	}else ALBEDO*=day_tint;
}
void light(){
	float facing=dot(NORMAL,LIGHT);
	float fill=dot(NORMAL,VIEW_MATRIX[1].xyz)*.074;
	vec3 ambient=vec3(.64,.66,.79)+fill;
	vec3 sun=vec3(.61,.511,.298)*smoothstep(-.16,.89,facing);
	vec3 shade=ambient+ATTENUATION*sun;
	if(UV2.x>1.5 && UV2.x<2.5) shade=vec3(1.15,1.08,1.);
	DIFFUSE_LIGHT+=mix(shade,vec3(1.),haze);
}
