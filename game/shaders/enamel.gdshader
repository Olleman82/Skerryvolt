shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 at;
varying vec3 col;
varying float energy;
void vertex(){
    at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    col=COLOR.rgb;
    energy=INSTANCE_CUSTOM.x;
}
void fragment(){
    vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
    vec2 uv=abs(n.y)>.57?at.xz:(abs(n.x)>.57?at.zy:at.xy);
    float mark=texture(grain,uv*.36).b;
    float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    vec3 base=col*(.91+mark*.18);
    ALBEDO=base;
    ROUGHNESS=.45+mark*.21;
    EMISSION=base*(energy+.108)+vec3(.039)*rim;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    ALBEDO=pow(max(ALBEDO,vec3(.001)),vec3(.47));
    EMISSION=pow(max(EMISSION,vec3(.001)),vec3(.68))*.86;
#endif
}
