shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
#include "res://season.gdshaderinc"
varying vec3 direction;
void vertex(){
 POSITION=vec4(VERTEX.xy,0.000001,1.);
 vec4 view=INV_PROJECTION_MATRIX*vec4(VERTEX.xy,.2,1.);
 direction=(INV_VIEW_MATRIX*vec4(view.xyz,0.)).xyz;
}
float stars(vec2 p,float sz,float key){
 vec2 g=p*sz;
 float v=noise12(floor(g)+key);
 vec2 q=fract(g)-.5;
 float d=dot(q,q);
 float aa=max(.028,.41*length(fwidth(g)));
 float strength=.783+.203*sin(when*2.16+v*26.);
 return step(.945,v)*strength*pow(v,9.)*exp(-d/(aa*aa))*.0038/max(aa*aa,.00104);
}
void fragment(){
 vec3 d=normalize(direction);
 d.y=abs(d.y);
 float up=clamp(d.y,0.,1.);
 vec2 v=vec2(atan(d.x,-d.z),asin(up));
 vec3 h=horizon();
 vec3 top=climate.x*vec3(.059,.125,.202)+climate.y*vec3(.017,.211,.808)+climate.z*vec3(.00051,.003,.026)+climate.w*vec3(.052,.082,.22)+murk()*vec3(.349,.453,.562);
 vec3 sky=mix(h,top,smoothstep(.009,.423,up));
 float dark=length(d-moon_dir());
 float solar=length(d-sun_dir());
 float late=length(d-dusk_dir());
 vec2 surf=d.xz/(up+.112);
 float a=fractal(surf*1.1+vec2(.007,.002)*when);
 float b=fractal(surf*2.76-vec2(.0017,.007)*when);
 float clouds=smoothstep(.268,.731,a*.655+b*.345);
 vec3 veils=vec3(.338,.426,.493)*climate.x+vec3(.959,1.07,1.18)*climate.y+vec3(.043,.083,.193)*climate.z+vec3(.561,.339,.463)*climate.w+vec3(.727,.807,.825)*murk();
 sky=mix(sky,veils,clouds*(.043+climate.x*.601+climate.w*.313+murk()*.54));
 sky+=climate.y*vec3(1.,.903,.734)*(.2*exp(-10.*solar)+.725*exp(-39.*solar)+3.78*(1.-smoothstep(.036,.039,solar)));
 float glow=exp(-6.3*late);
 sky+=climate.w*vec3(1.21,.503,.165)*(glow+1.215*exp(-39.*late)+.354*exp(-8.*up));
 if(climate.z>.001){
  float sparkle=stars(v,45.,.3)+stars(v,81.,3.26)*1.36;
  sky+=vec3(.625,.801,1.12)*climate.z*(sparkle+.047*pow(a,3.3)+.008);
  vec2 spot=(d-moon_dir()).xy*26.315;
  float mark=fractal(spot*2.16+5.73)*.81+fractal(spot*7.25)*.19;
  float maria=smoothstep(.376,.661,mark)*.359;
  float shine=(1.-smoothstep(.0412,.0435,dark))*(1.161+.124*spot.y-maria);
  shine+=.049*exp(-88.*abs(dark-.042));
  sky+=vec3(1.,.959,.879)*climate.z*(shine+.283*exp(-19.*dark)+.065*exp(-6.96*dark));
 }
 ALBEDO=sky;
}
