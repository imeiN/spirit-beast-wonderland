shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, fog_disabled;
varying vec3 local;

void vertex(){
	local=VERTEX;
}
void fragment(){
	vec3 base=COLOR.rgb;
	// 布面细纹随骨骼一起转动，远景渐隐。
	float cloth=(1.-smoothstep(.32,.63,base.b))*smoothstep(.34,.79,base.r)*(1.-smoothstep(.41,.7,base.g));
	float weave=sin((local.x+local.z)*337.)*sin(local.y*411.);
	base*=1.+.058*cloth*weave*(1.-smoothstep(3.,7.,length(VERTEX)));
	ALBEDO=base;
}
void light(){
	float key=dot(NORMAL,LIGHT);
	float up=dot(NORMAL,VIEW_MATRIX[1].xyz);
	float bounce=.5+.5*up;
	vec3 fill=mix(vec3(.64,.48,.56),vec3(.77,.81,.93),bounce);
	float strength=smoothstep(-.45,.87,key)*(.33+.67*ATTENUATION);
	DIFFUSE_LIGHT+=fill+vec3(.47,.37,.236)*strength;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.)*smoothstep(-.16,.75,up-key*.38);
	float sparkle=pow(max(dot(NORMAL,normalize(VIEW+LIGHT)),0.),34.);
	SPECULAR_LIGHT+=vec3(1.,.72,.42)*(.32*rim+.069*sparkle*ATTENUATION);
}
