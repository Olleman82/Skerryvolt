shader_type spatial;
render_mode cull_disabled,unshaded;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
void vertex() {
    VERTEX.z+=.061*sin(TIME*4.+VERTEX.x*13.+VERTEX.y*2.);
    VERTEX.z+=.52*pow(abs(UV.y-.5)*2.,4.);
}
void fragment() {
    vec2 uv=UV*vec2(1.38,.54);
    float fly=texture(grain,uv-vec2(.002*TIME,TIME*.42)).b;
    float speed=texture(grain,uv*vec2(2.,.83)-vec2(.0,TIME*.69)).a;
    float sun=smoothstep(.57,.84,fly*.37+speed*.63);
    float froth=smoothstep(.24,.51,abs(UV.y-.5)+.086*sun);
    vec3 col=mix(vec3(.019,.375,.843),vec3(.192,.948,1.),fly);
    ALBEDO=mix(col,vec3(.88,1.,1.),min(1.,sun+.86*froth));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    ALBEDO=sqrt(ALBEDO);
#endif
}
