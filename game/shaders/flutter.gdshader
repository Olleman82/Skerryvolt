shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode unshaded,cull_disabled,shadows_disabled;
#else
render_mode cull_disabled, diffuse_burley;
#endif
varying float shimmer;

void vertex() {
    vec3 anchor=MODEL_MATRIX[3].xyz;
    float phase=anchor.z*4.29+anchor.x*1.25;
    float t=TIME+phase;
    float alert=1.-smoothstep(1.42,4.62,length(anchor-CAMERA_POSITION_WORLD));
    float size=1.-smoothstep(9.5,17.,length(anchor-CAMERA_POSITION_WORLD));
    float lift=.482+.266*sin(t*2.06)+.121*cos(t*5.746)+alert*.608;
    float angle=sign(VERTEX.x)*(.439+.763*cos(t*32.64+sin(4.29*t)));
    float cs=cos(angle),sn=sin(angle);
    mat2 hinge=mat2(vec2(cs,sn),vec2(-sn,cs));
    if(abs(VERTEX.x)>.0165) {
        VERTEX.xy=hinge*VERTEX.xy;
        NORMAL.xy=hinge*NORMAL.xy;
    }
    VERTEX*=size;
    float yaw=sin(1.92*t)*1.32+t*.29;
    mat2 turn=mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)));
    VERTEX.xz=turn*VERTEX.xz;
    NORMAL.xz=turn*NORMAL.xz;
    VERTEX+=vec3(.348*sin(t*1.4)+alert*sign(anchor.x)*.54,lift,.53*cos(t*1.31));
    shimmer=.183+.167*cos(t*8.6);
}

void fragment() {
    ALBEDO=COLOR.rgb;
    ROUGHNESS=.62;
    EMISSION=COLOR.rgb*(.18+shimmer);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    ALBEDO=sqrt(ALBEDO)*(1.02+shimmer);
#endif
}
