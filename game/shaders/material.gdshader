shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,cull_back;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float micro = .028;
uniform float rough = .49;
uniform float metallic = .0;
uniform float light_wrap = .025;
uniform float shine = .0;
uniform float coat = .0;
uniform float glow = .0;
uniform float scale = 1.0;
uniform float tint_variation = .0;
uniform float sway = .0;
uniform bool cloud = false;
uniform bool pipe = false;
uniform bool fabric = false;
uniform bool hands = false;
uniform bool snow = false;
uniform bool fired = false;
uniform bool masonry = false;
uniform vec3 tint : source_color = vec3(1.);
instance uniform float flash = 0.0;
varying vec3 world_p;
varying vec3 local_p;
varying vec3 orig_n;
varying vec3 world_n;

void vertex() {
    local_p=VERTEX;
    orig_n=NORMAL;
    world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    world_n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    if(sway>0.0){
        float w=TIME*2.7+world_p.x*1.9+world_p.z*.51;
        float k=sin(w)*.73+sin(w*1.8)*.26;
        VERTEX.x += max(VERTEX.y,0.)*k*sway;
        VERTEX.z += max(VERTEX.y,0.)*sin(.91*w)*sway*.43;
    }
}
void fragment() {
    vec3 albedo = COLOR.rgb*tint;
    vec3 n=normalize(world_n);
    vec3 vn=normalize(NORMAL);
    vec3 p=local_p*scale;
    float fresnel=pow(1.-clamp(dot(vn,VIEW),0.,1.),3.);
    vec3 emission=vec3(0.);
    float detail=0.;
    if (micro>0.) {
        vec2 uv = abs(orig_n.y) > max(abs(orig_n.z),abs(orig_n.x)) ? p.xz : (abs(orig_n.x)>abs(orig_n.z) ? p.zy : p.xy);
        vec4 field = texture(grain,uv);
        detail=(field.a-.5)*.8+(field.b-.5)*.6;
        if(fabric) {
            vec2 weave=cos(uv*318.);
            float blend=1.-smoothstep(.002,.016,max(fwidth(uv).x,fwidth(uv).y));
            detail+=weave.x*weave.y*.26*blend;
        }
        albedo*=1.+detail*micro;
        vec3 v = normalize(cross(vn,abs(vn.y)>.96?vec3(1.,0.,0.):vec3(0.,1.,0.)));
        vec3 u = cross(vn,v);
        NORMAL=normalize(vn+((field.r-.5)*v+(field.g-.5)*u)*micro*.85);
    }
    if(tint_variation>0.) {
        float variation = texture(grain,world_p.xz*.052 + world_p.y*.005).b;
        albedo *= 1.+(variation-.5)*tint_variation;
    }
    if(masonry){
        vec3 dir = max(abs(orig_n)-.18,vec3(0.));
        float bevel = 1.-max(dir.x,max(dir.y,dir.z));
        albedo *= 1.+(bevel-.18)*.33;
        albedo += vec3(.056,.026,.008)*smoothstep(.27,.42,bevel);
    }
    if(pipe) {
        float s = dot(orig_n.xz,normalize(vec2(-.83,.56)));
        float glint = pow(abs(s),20.)*.11+smoothstep(.988,.994,s)*.115;
        albedo+=vec3(.43,.88,.29)*glint*step(.08,albedo.g);
        emission +=vec3(.08,.2,.043)*glint;
    }
    if((fired || snow) && albedo.g>albedo.r*1.7 && albedo.g>.19){
        albedo=vec3(1.,.34,.04)*albedo.g;
        emission+=albedo*.18;
    }
    if(cloud){
        float outside = clamp(n.y*.4+.6,.0,1.0);
        emission+=albedo*mix(vec3(.2,.34,.55),vec3(1.,1.,.98),outside)+vec3(fresnel*.14);
        albedo*=.29;
    }
    emission += albedo*glow;
    emission += albedo*light_wrap*(1.-n.y);
    emission += vec3(1.0,.925,.76)*fresnel*shine;
    if(flash>0.0){
        vec3 rainbow=cos(TIME*9.+world_p.y*3.+vec3(.2,2.1,4.2))*.5+.5;
        emission+=rainbow*flash*(.62+fresnel);
    }
    ALBEDO=max(vec3(.0),albedo);
    ROUGHNESS=clamp(rough+micro*detail,.16,.99);
    METALLIC=metallic;
    SPECULAR=masonry?.22:.39;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
    CLEARCOAT=coat;
    CLEARCOAT_ROUGHNESS=.28;
#endif
    EMISSION=emission;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    // Imported glTF colours are linear. WebGL shades in display space.
    ALBEDO=pow(ALBEDO,vec3(.474));
    EMISSION=pow(max(EMISSION,vec3(0.0)),vec3(.69))*.85;
#endif
}
