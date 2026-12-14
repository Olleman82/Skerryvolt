shader_type spatial;
render_mode cull_disabled,unshaded,blend_add,depth_draw_never,shadows_disabled,fog_disabled;

uniform vec3 hue : source_color=vec3(1.,.084,.173);
instance uniform float age = 0.0;
varying float strength;
varying float color_mix;
varying float head;

void vertex() {
    float i=floor(float(INSTANCE_ID)/11.);
    float tail=mod(float(INSTANCE_ID),11.)*.1;
    float t=age-tail*.136;
    float inner=step(32.,i);
    float phi=mix(i*.19635,(i-32.)*.392699,inner)+.31;
    float radius=(2.84+sin(i*11.4)*.244)*(1.-exp(-t*3.1))*(1.-inner*.427);
    vec3 dp=vec3(cos(phi)*radius,sin(phi)*radius-1.85*t*t,sin(i*12.361)*.52*radius);
    vec3 position=MODEL_MATRIX[3].xyz+dp;
    float glitter=.7+.3*cos(i*134.+t*41.);
    head=1.-step(.05,tail);
    float mag=(.193+head*.357)*(1.-.77*tail)*mix(1.,glitter,smoothstep(.15,.55,t));
    strength=(1.-smoothstep(.294,.872+.117*sin(i*8.),age))*(1.-.84*tail)*step(0.,t);
    color_mix=(.096+.26*inner+.071*cos(i*173.))*(1.-tail);
    MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(INV_VIEW_MATRIX[0].xyz*mag,0.),vec4(INV_VIEW_MATRIX[1].xyz*mag,0.),vec4(INV_VIEW_MATRIX[2].xyz*mag,0.),vec4(position,1.));
}
void fragment() {
    vec2 p=abs(UV-.5)*2.;
    float d=length(p);
    float star=max(.0,1.-(p.x+p.y+p.x*p.y*23.));
    float glow=pow(max(1.-d,.0),3.);
    ALBEDO=mix(hue*1.65,vec3(1.71,1.43,.93),color_mix+smoothstep(.82,.93,glow)*.38);
    ALPHA=clamp(strength*(glow*1.47+star*head*1.45),0.,1.);
}
