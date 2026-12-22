shader_type spatial;
render_mode fog_disabled, ambient_light_disabled, specular_disabled;
uniform vec4 porches;
uniform float lamps;
uniform vec3 day_tint=vec3(1.);
uniform vec3 lawn : source_color;
uniform vec2 start;
uniform vec2 goal;
varying vec3 position;

float hash(vec2 p) {
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
uniform bool dawn_isles=false;
uniform vec2 mist_center;
uniform float mist=0.;
uniform float daybreak=1.;
void vertex(){
	position=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	if(UV.x>0.) discard;
	vec2 p=position.xz;
	float mottling=noise(p*.62);
	float grain=noise(p*8.);
	float blade=noise(p*vec2(19.,32.));
	float shade=smoothstep(.27,.69,noise(p*.21+vec2(TIME*.026,0.))*.74+mottling*.26);
	vec2 v=goal-start;
	float t=clamp(dot(p-start,v)/dot(v,v),0.,1.);
	float d=length(p-start-v*t-normalize(vec2(v.y,-v.x))*.45*sin(t*6.283));
	float edge=d+grain*.16+mottling*.28+.068*blade;
	float path=smoothstep(1.14,1.46,edge);
	float lawn_value=.75+.32*mottling+.14*grain+.14*blade;
	vec3 meadow=lawn*lawn_value;
	meadow+=vec3(.107,.079,.01)*smoothstep(.59,.81,mottling);
	vec3 sand=mix(vec3(.78,.53,.327),vec3(1.,.864,.604),.34+.33*mottling+.22*grain+.1*blade);
	float close_detail=1.-smoothstep(8.,21.,length(VERTEX));
	float fleck=smoothstep(.66,.9,blade)*close_detail;
	meadow+=vec3(.074,.065,.006)*fleck;
	sand*=.96+.086*grain-.14*fleck;
	vec3 c=mix(sand,meadow,path);
	c*=mix(vec3(.77,.85,.92),vec3(1.,1.,.976),shade);
	vec3 n=normalize(cross(dFdx(position),dFdy(position)));
	n*=sign(n.y);
	float slope=dot(n,normalize(vec3(-.55,.72,.43)));
	c*=clamp(.81+.31*slope,.64,1.13);
	c=mix(sand*vec3(.83,.85,.86),c,smoothstep(.08,1.34,UV.y+grain*.22));
	float dist=length(VERTEX);
	if(dawn_isles){
		vec2 loc=position.xz;
		float fogbank=mist*(1.-smoothstep(5.,23.,distance(loc,mist_center)));
		c*=mix(vec3(.76,.84,.98),vec3(1.),daybreak);
		c=mix(c,vec3(.49,.45,.67),fogbank*.73);
		float mine=1.-smoothstep(34.,46.,distance(loc,vec2(120.,20.)));
		c=mix(c,c*vec3(1.15,.76,.71),mine);
	}
	ALBEDO=mix(c,vec3(.66,.83,.81),smoothstep(12.,65.,dist)*.72);
	ALBEDO*=day_tint;
	if(lamps>.001){
		vec2 a=position.xz-porches.xy;
		vec2 b=position.xz-porches.zw;
		float glow=1.-smoothstep(.0,15.,min(dot(a,a),dot(b,b)));
		ALBEDO+=lamps*glow*glow*vec3(.52,.246,.054);
	}
}

void light(){
	DIFFUSE_LIGHT+=mix(vec3(.28,.39,.52),vec3(1.),ATTENUATION);
}
