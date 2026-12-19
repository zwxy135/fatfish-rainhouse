shader_type canvas_item;
#include "res://wash.gdshaderinc"
uniform float progress=0.;
uniform float seed=0.;
void fragment(){
 COLOR=vec4(pigments(texture(TEXTURE,UV).rgb,textureLod(TEXTURE,UV,3.9).rgb,UV,progress,seed,true),1.);
}
