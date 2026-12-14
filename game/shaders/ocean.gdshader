shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled,depth_draw_opaque,unshaded,shadows_disabled;
#else
render_mode cull_disabled,depth_draw_opaque;
#endif
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D shore : repeat_disable,filter_linear;
varying vec3 p;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    VERTEX.y+=.15*sin(p.x*1.25+TIME)+.074*sin(p.z*2.1-p.x+TIME*.83);
}
void fragment(){
    vec2 uv=p.xz;
    float t=TIME*.067;
    vec4 a=texture(grain,uv*.073+vec2(t*.384,-t*.47));
    vec4 b=texture(grain,uv*.102+vec2(-t*.38,t*.42));
    float field=a.b*.61+b.b*.39;
    float foil=smoothstep(.625,.785,field);
    float glint=smoothstep(.65,.756,field+.1*(a.a-.5));
    float feather=smoothstep(.41,.44,field)-smoothstep(.44,.49,field);
    float f=pow(1.-max(0.,dot(NORMAL,VIEW)),3.);
    vec3 tint=mix(vec3(.005,.231,.50),vec3(.025,.761,.805),smoothstep(.08,.87,field));
    tint=mix(tint,vec3(.63,.924,1.),foil*.76+f*.23);
    tint+=feather*vec3(.055,.107,.116);
    vec2 position=(uv+vec2(32.,240.))/vec2(64.,272.);
    float dist=texture(shore,position).r*3.0;
    float rippled=dist+(field-.54)*.59+.035*sin(41.*t+uv.y);
    float tidal=.5+.5*sin(rippled*13.4-28.6*t+1.4*field);
    float rings=smoothstep(.862,.917,tidal)*(1.-smoothstep(.25,1.15,rippled));
    float edge=1.-smoothstep(.16,.29,rippled);
    float foam=max(edge,rings*.82);
    tint=mix(tint,vec3(.043,.87,.711),.63*(1.-smoothstep(.0,2.4,dist)));
    tint=mix(tint,vec3(.89,1.,1.),foam);
    NORMAL=normalize(NORMAL+(a.rga+b.gra-1.)*.37);
    ALBEDO=tint;
    ROUGHNESS=.27;
    SPECULAR=.25;
    EMISSION=tint*(.24+.24*foam)+vec3(glint*1.15);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    ALBEDO=pow(ALBEDO,vec3(.46))+vec3(glint*.79);
#endif
}
