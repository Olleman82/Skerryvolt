shader_type spatial;
render_mode cull_disabled,unshaded,blend_add,depth_draw_never,shadows_disabled,fog_disabled;
uniform vec3 hue : source_color=vec3(1.,.884,.43);
uniform bool pollen=false;
uniform bool burst=false;
varying float strength;
void vertex() {
    vec3 pos=MODEL_MATRIX[3].xyz;
    float mag=length(MODEL_MATRIX[0].xyz);
    float blink=1.;
    if (pollen) {
        float a=float(INSTANCE_ID)*4.237;
        pos.z=CAMERA_POSITION_WORLD.z+mod(pos.z-CAMERA_POSITION_WORLD.z+14.+TIME*.383,28.)-14.;
        pos.x+=sin(TIME*.71+a)*.61;
        pos.y+=sin(TIME*1.231+a)*.41;
        blink=pow(.5+.5*cos(TIME*2.7+a),1.85)*smoothstep(.85,2.,length(CAMERA_POSITION_WORLD-pos));
        blink*=1.-smoothstep(8.,14.,length(CAMERA_POSITION_WORLD-pos));
    }
    strength=blink;
    MODELVIEW_MATRIX = VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*mag,0.),vec4(INV_VIEW_MATRIX[1].xyz*mag,0.),vec4(INV_VIEW_MATRIX[2].xyz*mag,0.),vec4(pos,1.));
}
void fragment(){
    vec2 p=abs(UV-.5)*2.;
    float d=length(p);
    float phase=max(0.,1.-d);
    float s=pow(phase,3.);
    float star=max(.0,1.-(p.x+p.y+p.x*p.y*24.));
    ALBEDO=hue;
    ALPHA=clamp(strength*(s*.78+star*1.38),0.,1.);
    if(!pollen)ALBEDO=hue*(burst?2.37:1.55);
}
