shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;

uniform sampler2D camera_image : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float plane = 2.45;
uniform float aperture = .15;
void vertex() {
    POSITION = vec4(VERTEX.xy, 1., 1.);
}
float view_depth(vec2 uv, mat4 inv) {
    float z = textureLod(depth_map,uv,0.).x;
    vec4 p = inv * vec4(uv*2.-1.,z,1.);
    return -p.z/max(.000001,p.w);
}
void fragment() {
    vec2 uv=SCREEN_UV;
    float z=view_depth(uv,INV_PROJECTION_MATRIX);
    vec3 central=textureLod(camera_image,uv,0.).rgb;
    float coc=aperture*max(0.,1.-plane/z)*.1078;
    float spread=coc*VIEWPORT_SIZE.y;
    vec3 rgb=central;
    if (spread>.44) {
        float lod=clamp(log2(spread*.433),.0,3.54);
        float weight=.84;
        vec3 sum=textureLod(camera_image,uv,lod).rgb*weight;
        for(int i=0;i<20;i++) {
            float t=float(i)+.5;
            float theta=2.39996323*t;
            vec2 q=uv+vec2(cos(theta),sin(theta))*sqrt(t/20.)*spread/VIEWPORT_SIZE;
            float near_mask=smoothstep(plane,plane+.36,view_depth(q,INV_PROJECTION_MATRIX));
            vec3 val=textureLod(camera_image,q,lod).rgb;
            float w=near_mask*(1.+.62*smoothstep(.88,1.66,dot(val,vec3(.2126,.7152,.0722))));
            sum+=val*w;
            weight+=w;
        }
        rgb=mix(central,sum/weight,smoothstep(.44,1.71,spread));
    }
    ALBEDO=max(rgb,vec3(0.));
}
