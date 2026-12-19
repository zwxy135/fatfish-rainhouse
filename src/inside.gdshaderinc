// Six non-overlapping bricks of 130 x 28 x 31 texels. The first moment points
// to the lamp group, alpha encodes scalar irradiance. Samples stay at least
// half a texel from each border. This is the *walkable* house, even in map view.
uniform sampler3D inside_light : filter_linear,repeat_disable;
uniform bool soft_light = false;
vec3 grid_point(vec3 p){
 vec3 at=clamp((p-vec3(-16.5,0.,-2.75))*4.,vec3(0.),vec3(129.,27.,30.));
 return (at+.5)/vec3(780.,28.,31.);
}
vec4 light_at(vec3 uv,float index){
 return textureLod(inside_light,vec3(uv.x+index*(1./6.),uv.yz),0.);
}
vec3 bounce(vec3 uv,vec3 switches){
 vec3 first=light_at(uv,3.).rgb*switches.x;
 vec3 second=light_at(uv,4.).rgb*switches.y;
 vec3 rain=light_at(uv,5.).rgb*switches.z;
 return (first+second)*vec3(1.02,.797,.645)+rain*vec3(.536,.769,1.33);
}
