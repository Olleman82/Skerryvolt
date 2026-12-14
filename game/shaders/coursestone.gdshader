shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 stone : source_color;
uniform float span=1.;
uniform float relief=.045;
uniform float warmth=0.;
uniform float gloss=.0;
varying vec3 world_p;
varying vec3 wn;
void vertex(){
    world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=normalize(wn);
    bool top=abs(n.y)>.57;
    vec2 p=top?world_p.xz:(abs(n.x)>.57?world_p.zy:world_p.xy);
    vec2 uv=p/vec2(span,top?span:span*.59);
    if(!top)uv.x+=mod(floor(uv.y),2.)*.5;
    vec2 id=floor(uv);
    vec2 cell=fract(uv)-.5;
    vec2 m=abs(cell);
    vec2 d=m-vec2(.444);
    float edge=.056-length(max(d,vec2(0.)))-min(0.,max(d.x,d.y));
    float aa=clamp(length(fwidth(uv))*.54,.002,.22);
    float mortar=smoothstep(.011-aa,.016+aa,edge);
    float lip=(1.-smoothstep(.012,.012+relief,edge))*mortar;
    vec2 shape=normalize(max(d+vec2(.001),vec2(.0001)))*sign(cell);
    float high=dot(shape,top?vec2(-.64,.77):vec2(-.62,.79));
    float b=texture(grain,id*.013).r;
    vec4 tex=texture(grain,p*.49);
    float micro=(tex.b-.5)*.43+(tex.a-.5)*.24;
    vec3 base=stone*(.79+b*.44+micro);
    vec3 ink=base*(.24+.76*mortar)+vec3(.039)*lip*max(0.,high);
    ink*=1.+lip*high*.50;
    vec3 a=normalize(cross(NORMAL,abs(NORMAL.y)>.93?vec3(1.,0.,0.):vec3(0.,1.,0.)));
    NORMAL=normalize(NORMAL+a*(tex.r-.5)*.19+cross(a,NORMAL)*(tex.g-.5)*.19);
    ALBEDO=max(ink,vec3(.001));
    ROUGHNESS=.79-.4*gloss;
    SPECULAR=.33+.24*gloss;
    EMISSION=ink*.09+vec3(1.,.092,.007)*warmth*(1.-smoothstep(-1.7,1.13,world_p.y));
}
