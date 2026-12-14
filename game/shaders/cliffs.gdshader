shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded,shadows_disabled;
#else
render_mode diffuse_burley,specular_schlick_ggx;
#endif

uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 world_p;
varying float around;

void vertex() {
    world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    around=UV.x*32.;
}
void fragment() {
    vec2 p=vec2(around,world_p.y*1.65);
    vec3 n=texture(grain,p*vec2(.125,.211)).rgb;
    float wave=.09*sin(p.x*3.141593)+.17*(n.b-.5);
    float course=p.y+wave*.35;
    vec2 tile=vec2(p.x*.5,course);
    float checker=mod(floor(tile.x)+floor(tile.y),2.);
    vec3 ochre=mix(vec3(.39,.091,.032),vec3(.476,.133,.045),checker);
    vec2 edge=min(fract(tile),1.-fract(tile));
    ochre*=.92+.113*smoothstep(.0,.064,min(edge.x*2.,edge.y));
    ochre*=.87+.28*n.b;
    ochre*=.8+.2*smoothstep(-3.59,-2.31,world_p.y);
    float ledge=world_p.y+1.246+wave;
    vec3 moss=mix(vec3(.099,.238,.012),vec3(.179,.412,.021),smoothstep(.0,.24,ledge));
    ochre*=1.-.52*smoothstep(-.368,.18,ledge);
    vec3 coast=mix(ochre,moss,smoothstep(-.092,-.069,ledge));
    coast+=vec3(.011,.082,.135)*(1.-smoothstep(-3.55,-3.0,world_p.y));
    ALBEDO=coast;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    vec3 n_world=(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz;
    ALBEDO=pow(ALBEDO,vec3(.47))*(.71+.28*dot(n_world,vec3(.76,.42,-.49)));
#endif
    ROUGHNESS=.841;
    SPECULAR=.21;
}
