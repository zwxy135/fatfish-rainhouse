shader_type spatial;
render_mode unshaded,cull_back;
#include "res://diorama.gdshaderinc"
uniform sampler2D picture:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform bool has_image=false;
uniform float progress=0.;
uniform float seed=1.;
uniform vec2 lights=vec2(1.);
uniform bool tool=false;
uniform vec3 pigment:source_color=vec3(1.);
varying vec3 n;
void vertex(){
 vec3 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 if(showcase)at=dollpoint(at);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(at,1.);
}
#include "res://wash.gdshaderinc"
void fragment(){
 float ambient=clamp(.625*lights.x+.375*lights.y,0.,1.);
 vec3 light=mix(vec3(.123,.164,.259),vec3(1.028,.912,.812),ambient);
 if(tool){
  vec3 norm=normalize(n);
  float sheen=.78+.24*dot(norm,normalize(vec3(.08,.85,.42)));
  ALBEDO=pigment*light*sheen;
 }else{
  vec3 result=pigments(texture(picture,UV).rgb,textureLod(picture,UV,3.9).rgb,UV,progress,seed,has_image);
  float border=min(min(UV.x,UV.y),min(1.-UV.x,1.-UV.y));
  float rim=.871+.129*smoothstep(.0,.018,border);
  ALBEDO=result*light*rim;
 }
}
