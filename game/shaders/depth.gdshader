shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform bool entrance=false;
void fragment(){
    vec2 p=UV-.5;
    float r=length(p)*2.;
    // The planar projection extends past the tube along its diagonals.
    // Stop halfway through the thickness of the circular wall.
    if(r>.98)discard;
    float wave=sin(17.*log(max(.002,r))-TIME*13.);
    float a=atan(p.y,p.x);
    float spokes=.5+.5*cos(a*14.+TIME*2.35);
    vec3 base=vec3(.001,.006,.007)+pow(clamp(r,0.,1.),2.)*vec3(.001,.03,.021);
    float glow=pow(max(0.,wave),18.)*.413+spokes*.103;
    if(entrance)base+=vec3(.022,.469,.165)*glow*r;
    ALBEDO=base;
}
