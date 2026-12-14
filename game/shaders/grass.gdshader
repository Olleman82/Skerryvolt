shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled,unshaded,shadows_disabled;
#else
render_mode cull_disabled, diffuse_lambert;
#endif
varying float y;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float w=TIME*2.73+p.x*1.73+p.z*1.39;
    y=max(0.,VERTEX.y);
    VERTEX.x+=y*.27*(sin(w)+sin(w*1.84)*.34);
    VERTEX.z+=y*.13*cos(w*.71);
}
void fragment(){
    NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz*.65+.35*(FRONT_FACING?NORMAL:-NORMAL));
    ALBEDO=COLOR.rgb;
    ROUGHNESS=.86;
    EMISSION=COLOR.rgb*y*.6;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    ALBEDO=pow(ALBEDO,vec3(.47))*(.86+y*.66);
    EMISSION*=.62;
#endif
}
