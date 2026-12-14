shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
uniform vec3 ink : source_color=vec3(.137,.041,.09);
uniform float opacity=.53;
void fragment(){
    float d=distance(UV,vec2(.5));
    ALBEDO=ink;
    ALPHA=opacity*(1.-smoothstep(.0,.5,d));
}
