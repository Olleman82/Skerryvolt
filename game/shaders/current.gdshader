shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool fire=false;
varying vec2 p;
void vertex(){
    p=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
    VERTEX.y+=.076*sin(p.x*3.+TIME*2.7)*cos(.84*p.y+TIME)+.04*sin(4.*p.y+TIME*4.9);
}
vec2 h(vec2 v){
    return fract(sin(vec2(dot(v,vec2(127.1,311.7)),dot(v,vec2(269.5,183.3))))*43758.5453);
}
void fragment(){
    float t=TIME*.31;
    vec4 grain_a=texture(grain,p*.056+vec2(t*.026,.0));
    vec4 grain_b=texture(grain,p*.12+vec2(0.,t*.11));
    vec2 q=p*(fire?.84:.43)+vec2(.08*t,.26*t)+(grain_a.rg-.5)*.54;
    vec2 v=floor(q);
    vec2 f=fract(q);
    vec2 near=vec2(3.);
    for(int x=-1;x<=1;x++){
        for(int y=-1;y<=1;y++){
            vec2 i=vec2(float(x),float(y));
            vec2 point=.5+.415*sin(t+6.283*h(v+i));
            vec2 diff=i+point-f;
            float d=dot(diff,diff);
            near=vec2(min(d,near.x),min(near.y,max(near.x,d)));
        }
    }
    float seam=near.y-near.x;
    float light=1.-smoothstep(.01,.055+grain_a.b*.068,seam);
    float haze=grain_a.b*.56+grain_b.b*.47;
    if(fire){
        vec3 lava=mix(vec3(.44,.008,.001),vec3(1.,.24,.006),haze);
        lava=mix(lava,vec3(1.,.83,.13),light*.91);
        lava+=vec3(.42,.14,.006)*smoothstep(.52,.8,haze);
        ALBEDO=lava;
        EMISSION=lava*1.41;
    }else{
        vec3 pool=mix(vec3(.009,.058,.24),vec3(.011,.49,.7),haze)+vec3(.019,.37,.45)*light;
        ALBEDO=pool;
        EMISSION=pool*.7;
    }
}
