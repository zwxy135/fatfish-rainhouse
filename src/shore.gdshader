shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
#include "res://season.gdshaderinc"
uniform sampler2D fibre:repeat_enable,filter_linear_mipmap;
uniform sampler2D noise_map:repeat_enable,filter_linear_mipmap;
uniform bool mirrored=false;
instance uniform bool floating=false;
varying vec3 p;
varying vec3 n;
varying vec4 shade;
varying vec3 base;
varying flat int kind;
void vertex(){
 p=VERTEX;
 n=NORMAL;
 kind=int(round(CUSTOM0.w*255.));
 base=pow(max(CUSTOM0.rgb,vec3(.001)),vec3(2.12));
 shade=CUSTOM1;
 if(floating){
  float sway=.021*sin(when*1.174)+.009*sin(when*2.06);
  p.y+=.032*sin(when*.97)+sway*(p.x-1.71);
  p.x+=.05*sin(when*.481);
 }else if(kind==12){
  p.x+=sin(.017*when)*5.;
 }else if(kind==14 || kind==4 || kind==5 || kind==16 || kind==10){
  float h=kind==5?.052:(kind==4?.037:.021);
  p.x+=h*sin(when*1.29+.496*p.z+p.x*.44)*(.404+.596*clamp(p.y+.47,0.,1.));
  p.z+=h*.421*sin(when*.831+.72*p.x);
 }
 if(kind!=12 && kind!=9 && kind!=18){
  float drift=climate.w*smoothstep(.21,.84,n.y)*shade.w;
  p.y+=drift*((kind==5 || kind==4)?.111:.041);
 }
 VERTEX=p;
 if(mirrored)VERTEX.y=2.*surface_y-p.y;
}
void fragment(){
 if(p.y<surface_y-.003)discard;
 vec3 V=CAMERA_POSITION_WORLD-p;
 float d=length(V);
 V/=max(.001,d);
 vec3 N=normalize(n);
 vec3 key=normalize(vec3(-.529,.695,.483));
 float density=climate.x*.847+climate.z+climate.w*.702+murk()*.395;
 float sun=clamp(dot(key,N)*.792+.231,0.,1.);
 float sky=clamp(.537+.463*N.y,.155,1.);
 float vis=clamp(shade.x,0.,1.);
 float shadow=clamp(shade.y,0.,1.);
 float amber=shade.z*shade.z*4.;
 float rim=pow(max(0.,1.-abs(dot(V,N))),2.92);
 vec3 albedo=base;
 vec2 along=abs(N.y)>.556?p.xz:(abs(N.z)>.786?p.xy:p.zy);
 float cloth=texture(fibre,along*1.06).r-.488;
 float grain=texture(noise_map,(p.xy+p.z*vec2(.357,.45))*.511).r-.5;
 float marbling=velvet_noise(p.xz*3.71+p.y*2.17);
 float frost=climate.w*smoothstep(.115,.671,N.y+marbling*.23)*(.42+.58*shade.w);
 float fuzz=.0;
 if(kind==1 || kind==4 || kind==5 || kind==16 || kind==14){
  albedo*=.891+.23*marbling+.366*cloth+.166*grain;
  albedo=mix(albedo,albedo*vec3(.437,.653,.75),climate.w);
  fuzz=.181;
  if(kind==5 || kind==4){
   frost=max(frost,climate.w*smoothstep(.16,.566,N.y+marbling*.452-.11)*(.425+.575*shade.w));
   albedo*=.72+.43*sky;
   fuzz=.297;
  }
 }else if(kind==6 || kind==13 || kind==3){
  float rings=sin(85.*along.y+3.*sin(along.x*2.51)+marbling*3.96);
  albedo*=1.+.086*rings+.246*cloth+.183*grain;
  fuzz=.043;
 }else if(kind==2 || kind==17 || kind==11){
  albedo*=.898+.208*marbling+.176*grain+.216*cloth;
  if(kind==11)albedo*=vec3(.76,.884,1.)*(.886+.242*velvet_noise(along*.854));
  fuzz=.119;
 }else if(kind==10){
  fuzz=.275;
 }else if(kind==9 || kind==18)frost=0.;
 albedo=mix(albedo,vec3(.938,.966,1.)*(.913+.146*marbling+.173*cloth),frost);
 vec3 ambient=vec3(.33,.522,.659)*climate.x+vec3(.311,.426,.637)*climate.y+vec3(.054,.106,.241)*climate.z+vec3(.247,.28,.574)*climate.w+vec3(.702,.813,.842)*murk();
 vec3 direct=vec3(.188,.231,.25)*climate.x+vec3(1.315,1.176,.801)*climate.y+vec3(.086,.16,.41)*climate.z+vec3(.774,.402,.262)*climate.w+vec3(.199,.172,.127)*murk();
 float occlusion=mix(.183,1.,vis*vis);
 if(kind==5 || kind==4){albedo*=vec3(.79,.938,.863);}
 vec3 illuminance=ambient*(.641+.36*sky)*occlusion+direct*sun*(.051+.949*shadow)*(.23+.77*vis);
 illuminance+=vec3(1.92,.776,.243)*amber*density;
 vec3 color=albedo*illuminance+sqrt(albedo)*fuzz*(.24+.76*rim)*illuminance;
 if(kind==18 || kind==9){
  float warm=(kind==9?1.:.75)*density;
  color=mix(color,vec3(3.22,1.61,.318),warm);
  if(kind==9 && p.y>4. && p.z< -29.){
   float beam=pow(max(.0,cos(when*.78+atan(V.x,V.z))),27.);
   color+=density*vec3(5.14,2.96,1.21)*beam;
  }
 }
 if(kind==12){
  float top=clamp(.313+.583*sun+.227*N.y+.198*(marbling-.5),.0,1.);
  vec3 warm=vec3(1.742,1.583,1.402)*climate.y+vec3(.374,.474,.562)*climate.x+vec3(.071,.126,.265)*climate.z+vec3(1.255,.56,.422)*climate.w+vec3(.761,.86,.868)*murk();
  vec3 shadow_c=vec3(.556,.697,1.048)*climate.y+vec3(.081,.132,.212)*climate.x+vec3(.018,.031,.097)*climate.z+vec3(.186,.169,.326)*climate.w+vec3(.47,.556,.653)*murk();
  color=mix(shadow_c,warm,top)*(.953+.012*grain+.047*cloth);
  color=mix(color,horizon(),clamp(.079+climate.x*.273+murk()*.712,0.,1.));
 }else{
  if(kind==11)color+=vec3(.012,.023,.058)*(.56+.421*climate.z);
  vec3 beam=p-vec3(-8.38,6.38,-32.15);
  float glare=exp(-.69*length(beam));
  color+=density*glare*vec3(1.,.48,.12)*.754;
  color=lake_air(color,p,d);
 }
 if(mirrored)color*=.914;
 ALBEDO=max(color,vec3(.0001));
}
