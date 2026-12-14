shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform vec3 accent : source_color;
uniform float drift=1.;
uniform float width=.072;
varying float strength;
void vertex(){
    vec3 p=MODEL_MATRIX[3].xyz;
    float phase=fract(TIME*drift*.096+p.y*.357);
    p.y=mix(-1.6,10.8,phase);
    p.x+=sin(TIME+p.z)*.65;
    float pulse=.68+.32*cos(TIME*3.+p.z*6.);
    strength=sin(phase*3.14159)*pulse;
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz,0.),vec4(INV_VIEW_MATRIX[1].xyz,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),vec4(p,1.));
    VERTEX.xy*=width*(.6+strength);
}
void fragment(){
    vec2 p=UV-.5;
    float a=length(p);
    ALBEDO=accent*1.6;
    ALPHA=strength*(1.-smoothstep(.13,.5,a));
}
