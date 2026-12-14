shader_type sky;
uniform vec3 sun = vec3(-0.49,0.69,-0.5);
uniform float evening = .0;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
void sky() {
    vec3 eye = normalize(EYEDIR);
    float h = max(eye.y,0.);
    float a = max(0.,dot(eye,normalize(sun)));
    vec3 sea = vec3(.22,.58,.85);
    vec3 horizon = vec3(.266,.615,1.09);
    vec3 skycolor = mix(horizon,vec3(.021,.288,.98),smoothstep(-.075,.288,h));
    skycolor = mix(skycolor,vec3(.008,.075,.592),smoothstep(.18,.911,h));
    vec2 uv = eye.xz / (max(0.,h)+.065);
    float stratus = texture(grain,uv*vec2(.078,.39)).b*.55 + texture(grain,uv*.096).b*.45;
    skycolor += smoothstep(.60,.86,stratus)*(.26-.24*h)*smoothstep(.06,.22,h);
    skycolor += vec3(.84,.72,.44) * (pow(a,9.)*.33+pow(a,83.)*.54+pow(a,600.)*1.6);
    skycolor += vec3(7.5,5.6,3.8)*smoothstep(.9991,.9993,a);
    if(evening>.0) {
        vec3 night=mix(vec3(1.37,.362,.112),vec3(.474,.098,.294),smoothstep(.0,.152,h));
        night=mix(night,vec3(.082,.069,.302),smoothstep(.085,.324,h));
        night=mix(night,vec3(.006,.009,.092),smoothstep(.256,.643,h));
        vec2 st=eye.xy*114.;
        float pick=fract(sin(dot(floor(st),vec2(12.9898,78.233)))*43758.5453);
        float point=1.-smoothstep(.015,.122,length(fract(st)-.5));
        night+=vec3(.91,.881,.718)*point*step(.96,pick)*smoothstep(.093,.382,h);
        night+=vec3(.831,.237,.068)*smoothstep(.56,.921,stratus)*(1.-h);
        skycolor=mix(skycolor,night,evening);
        sea=mix(sea,vec3(.089,.053,.31),evening);
    }
    COLOR = mix(sea,skycolor,smoothstep(-.4,.02,eye.y));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
    COLOR = pow(COLOR,vec3(.49));
#endif
}
