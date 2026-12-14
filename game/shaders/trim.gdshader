shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 ink : source_color;
uniform float luminous;
void fragment(){
    vec3 n=normalize(mat3(INV_VIEW_MATRIX)*NORMAL);
    float diffuse=max(0.,dot(n,normalize(vec3(1.,.823,-.71))));
    float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
    vec3 sky=mix(vec3(.44,.49,.59),vec3(.85,.91,1.),n.y*.5+.5);
    ALBEDO=ink*(sky+vec3(.37,.32,.27)*diffuse+luminous)+vec3(.081)*rim;
}
