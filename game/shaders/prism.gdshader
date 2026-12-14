shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform bool beam=false;
void fragment() {
    if(beam){
        float t=UV.y;
        ALBEDO=vec3(1.,.79,.366);
        ALPHA=.13*pow(t,1.56);
    }else{
        vec2 q=vec2(UV.x*2.-1.,(1.-UV.y));
        float r=length(q);
        float mask=smoothstep(.679,.734,r)*(1.-smoothstep(.895,.931,r));
        vec3 hue=.505+.49*cos((.933-r)*23.+vec3(.0,-2.094,-4.188));
        ALBEDO=hue;
        ALPHA=.55*mask*smoothstep(.0,.38,q.y);
    }
}
