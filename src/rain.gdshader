shader_type spatial;
#include "res://diorama.gdshaderinc"
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
uniform float rain=1.0;
uniform float tick=0.;
uniform float light=1.;
uniform vec4 climate=vec4(1.,0.,0.,0.);
uniform sampler2D panorama:source_color,filter_linear,repeat_disable;
varying vec3 world;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 if(showcase)VERTEX=dollpoint(world)-MODEL_MATRIX[3].xyz;
}
float rseed(vec2 v){return fract(sin(dot(v,vec2(42.5131,27.371)))*18342.876);}
float bead_layer(vec2 world_p,float size,float speed){
 vec2 p=world_p*size*vec2(1.12,.741);
 float drop=rseed(vec2(floor(p.x),9.));
 p.y+=speed*tick*(.46+1.27*drop)+drop*32.;
 vec2 disk=fract(p)-.5;
 float id=rseed(floor(p));
 disk.x+=.147*cos(id*45.8)+sin(disk.y*5.3+drop*45.)*.016;
 disk.y+=.194*sin(id*83.);
 float scale=.056+.043*rseed(floor(p)+.489);
 float ellipse=length(disk*vec2(1.,1.176));
 float edge=(1.-smoothstep(.002,.021,abs(ellipse-scale)))*(.312+.418*disk.y/scale);
 float dotlight=1.-smoothstep(.006,.064,length(disk-vec2(-.37,-.494)*scale));
 float film=exp(-max(0.,ellipse-scale)*36.);
 return step(.693,id)*(.464*max(edge,.0)+.597*dotlight+.054*film);
}
void fragment(){
 vec3 d=normalize(world-CAMERA_POSITION_WORLD);
 float haze=clamp(1.-dot(climate,vec4(1.)),0.,1.);
 float drip=0.;
 if(climate.x>.001){
  drip=(bead_layer(world.xy,21.37,.0)+.738*bead_layer(world.xy+vec2(.008,12.89),11.6,.209)+.453*bead_layer(world.xy+vec2(.137,.5),25.4,.024))*climate.x*smoothstep(.106,.545,distance(world,CAMERA_POSITION_WORLD));
 }
 float lamp=light*.065*exp(-8.*length(vec2(abs(d.x)-.318,d.y-.143)));
 float bank=.097+.037*sin(UV.x*16.+1.1)+.019*sin(UV.x*28.7);
 float ice=climate.w*(smoothstep(1.-bank,1.-bank+.037,UV.y)+.16*smoothstep(.32,.50,abs(UV.x-.5)));
 vec3 glaze=mix(vec3(.873,.932,1.16),vec3(1.24,.634,.28),lamp*6.);
 float alpha=clamp(drip+ice+lamp+.047*haze,.0,.961);
 if(showcase){
  float shift=world.x>9.5?.129:(world.y>3.4?.005:-.093);
  vec2 at=UV*vec2(.669,.891)+vec2(.166+shift,.064);
  vec3 vista=texture(panorama,at).rgb;
  ALBEDO=mix(vista*.885,glaze,alpha);
  ALPHA=1.;
 }else{
  ALBEDO=glaze;
  ALPHA=alpha;
 }
}
