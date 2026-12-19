shader_type spatial;
#include "res://diorama.gdshaderinc"
render_mode unshaded,cull_disabled;
#include "res://inside.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool surface_detail = true;
uniform sampler2D fabric_weave_height : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fabric_weave_normal : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fabric_pilling_fuzz : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_grain_pores : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float pendants=1.0;
uniform float lamps=1.0;
uniform float moonlight=1.0;
uniform vec4 atmosphere=vec4(1.,0.,0.,0.);
uniform int resident_count=5;
uniform vec4 doll_foot[20];
uniform vec4 doll_pose[20];
uniform vec4 mini_feet[20];
uniform bool tv_on=true;
uniform bool trim_only=false;
instance uniform int section = 0;
uniform vec2 pads_busy=vec2(0.);
uniform float time_s=0.;
varying vec4 bake;
varying vec3 world;
varying vec3 norm;
varying vec3 base;
varying vec2 plan;
varying flat float mat;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 norm=MODEL_NORMAL_MATRIX*NORMAL;
 base=COLOR.rgb;
 mat=round(COLOR.a*255.0);
 bake=CUSTOM0;
 if(showcase) {
  vec3 model=world;
  // Foreground furnishings get their own foreshortening just as each room
  // has its own vanishing point in the open-front view.
  // Place the dining furniture around the same table as in first person.
  // In the cutaway the front and back rows remain separately readable.
  bool linen=(section==10 && world.y<.079);
  if(section==10){
   if(linen){
    vec2 local=vec2(world.x-.25,world.z+.08);
    vec2 edge=max(abs(local)-vec2(1.698,1.14),vec2(0.));
    float turn=max(edge.x,edge.y);
    if(turn>.0004)local+=sign(local)*edge*(turn/length(edge)-1.);
    model.x=local.x*1.509+.047;
    model.z=local.y*1.098-.08;
   }else if(world.y>1.446){
    float signx=sign(world.x-.25);
    model.x=.04+(world.x-.25-signx*.969)*1.417+signx*1.091;
    model.y+=.167*(1.-smoothstep(2.444,3.006,world.y));
   }else{
    model.x=(model.x-.25)*1.296+.049;
    model.z=(model.z+.08)*1.27-.08;
    model.y=model.y*.926-.106*world.z;
   }
  }
  if(section==17){
   float center=clamp(round((world.x-.25)/.824),-1.,1.)*.824;
   model.x=(world.x-.25-center)*1.32+center*1.075+.04;
   model.y*=1.022;
  }
  if(section==18){
   float s=sign(world.x-.25);
   float d=world.x-.25-s*1.581;
   model.x=.04+s*1.862+d*1.036+s*(world.z+.05)*.378;
   model.y*=1.074;
  }
  if(section==19){
   model.x=(world.x-.25)*1.573+.03;
   model.y*=.97;
   model.z=(world.z+.08)*1.182-.08;
  }
  if(section==15 && world.x> -1.605) model.x=.541+1.181*(model.x-.366);
  if(section==11) {
   model.x=(model.x+8.982)*1.377-8.597;
   model.y*=.934;
  }
  if(section==3 && world.z< -1.69 && world.x<6.29)model.x-=.298;
  if(section==4 && world.z< -1.04 && world.y>3.411 && world.y<6.117)model.x-=.092;
  if(section==5 && world.z> -1.59 && world.z<.393 && abs(world.x+13.665)<1.97 && world.y<5.42)model.x+=(model.x+13.665)*.145+.131;
  if(section==7 && world.y<4.79 && world.x<-.694 && world.z< -1.056)model.z+=.247;
  VERTEX=dollpoint(model);
  if(section==20 && world.y>3.01)VERTEX.y=min(VERTEX.y,projected_y(5.62));
  if(linen){
   VERTEX.y-=.361+.158*world.z;
   VERTEX.z=4.737+.068*world.z;
  }else if(section==10 && world.y<1.446){
   VERTEX.y-=.215;
   VERTEX.z=5.813+world.z;
  }else if(section>=17 && section<=19){
   float front=step(.0,world.z);
   VERTEX.y-=mix(.282,.473,front)-.099*world.y;
   VERTEX.z=5.813+world.z;
   if(section==18){
    VERTEX.y-=.126*(1.-front);
    VERTEX.z-=.011;
   }
  }
  if(section==12){
   VERTEX.x-=.293;
   VERTEX.y-=.115;
   VERTEX.z+=.479;
   if(world.y>.64)VERTEX.y+=(world.y-.64)*.138;
  }
  if(section==16){
   float center=world.x<4.621?4.105:(world.x<5.639?5.175:6.058);
   VERTEX.x+=(world.x-center)*.196-.056;
   VERTEX.y-=.403;
   VERTEX.z+=1.332;
  }
  if(section==13){
   VERTEX.x=4.61+(VERTEX.x-4.61)*1.056+.049;
   VERTEX.y+=(world.y-1.08)*.034;
   VERTEX.y+=.053;
  }
  if(section==6 && mat==2. && base.b>base.r && abs(model.x-5.585)>1.07){
   float edge=1.-smoothstep(.31,.629,model.y-3.395);
   VERTEX.y-=edge*.037;
  }
  if(section==14){
   VERTEX.y=1.007+(VERTEX.y-1.007)*1.082-.206;
   VERTEX.z+=.804;
   VERTEX.x=7.129+(VERTEX.x-7.129)*1.052+.247;
  }
  if(section==8)VERTEX.x=-13.23+(VERTEX.x+13.23)*1.024+.116;
 }
 if(trim_only)VERTEX.y=projected_y(world.y);
 plan=VERTEX.xy;
}
float pat(vec2 uv){return texture(grain,uv).r-0.5;}
// Microdetail is locked to world space for furnishings. Tangent-space
// yarn shadows modulate the existing warm bake, never the night lights.
vec2 threads(vec2 p){
 float height=texture(fabric_weave_height,p).r-.618;
 vec2 yarn=texture(fabric_weave_normal,p).rg*2.-1.;
 return vec2(height,dot(yarn,vec2(-.458,.813)));
}
float timber(vec2 p){
 vec2 grains=p*vec2(1.182,2.41);
 grains.y+=.031*pat(.045*p)+.03*sin(1.59*p.x+.75*p.y);
 float pores=texture(wood_grain_pores,grains).r-.721;
 float veins=texture(wood_grain_pores,p*vec2(.553,.861)+.385).r-.721;
 return .765*pores+.235*veins;
}
vec3 blend_axes(vec3 n){
 vec3 a=n*n;a*=a;a*=a;
 return a/max(.0001,dot(a,vec3(1.)));
}
void fragment(){
 if(section==16 && mat!=2. && ((world.x<4.621 && pads_busy.x>.5) || (world.x>=4.621 && world.x<5.639 && pads_busy.y>.5)))discard;
 vec3 N=normalize(norm);
 vec3 V=normalize(CAMERA_POSITION_WORLD-world);
 vec3 c=pow(max(vec3(.002),base),vec3(2.18));
 vec2 q=vec2(world.x+.525*world.z,world.y+.63*world.z);
 vec3 nw=abs(N);
 vec2 uv=(nw.y>nw.x && nw.y>nw.z)?world.xz:(nw.x>nw.z?world.zy:world.xy);
 float grain1=pat(q*1.2);
 float rim=pow(clamp(1.-abs(dot(N,V)),0.,1.),3.);
 float fuzz=0.;
 if(mat==1.||mat==8.){
  vec2 t=uv*(mat==1.?vec2(.042,.72):vec2(.032,.31));
  t.y+=.035*pat(uv*.018)+.008*sin(uv.x*5.+uv.y);
  float w=pat(t)+.45*pat(t*vec2(.6,2.14));
  c*=1.+(w*.25+grain1*.062)*(mat==1.?1.:.55);
 }else if(mat==2.||mat==3.||mat==7.){
  float fiber=pat(q*vec2(3.,.83)+.024*pat(q*.15));
  float felt=pat(q*.24)+pat(q*.43)*.5;
  float s=mat==3.?1.65:(mat==7.?.45:1.);
  c*=1.+(grain1*.265+fiber*.26+felt*.085)*s;
  fuzz=(.31+fiber*.45)*rim*s;
  if(mat==2.)c*=1.+.036*sin(uv.x*1300.)*sin(uv.y*1210.)*max(0.,1.-length(fwidth(uv))*95.);
 }else{
  c*=1.+grain1*.025;
 }
 if(surface_detail && (mat==1. || mat==8.)){
  vec3 basis=blend_axes(nw);
  vec3 p=world+vec3(.04,.093,.137);
  float wood=dot(vec3(timber(p.zy),timber(p.xz),timber(p.xy)),basis);
  float k=mat==1.?.786:.409;
  c*=1.+k*clamp(wood,-.544,.269)*vec3(.937,1.072,1.165);
 }else if(surface_detail && (mat==2.||mat==3.||mat==7.)){
  vec3 basis=blend_axes(nw);
  vec3 yarns=world/(mat==3.?.109:.131);
  float nap=texture(fabric_pilling_fuzz,q*2.36).r-.46;
  if(mat==7.){
   c*=1.+.149*nap;
  }else{
   vec2 fibre=threads(yarns.zy)*basis.x+threads(yarns.xz)*basis.y+threads(yarns.xy)*basis.z;
   float pile=(mat==3.?.861:.769);
   float side=1.-abs(dot(N,V));
   float sheen=side*side;
   float lint=texture(fabric_pilling_fuzz,uv*4.03+vec2(.13,.61)).r-.46;
   float woven=mat==3.?.516:1.;
   float relief=woven*(.514*fibre.x+.692*fibre.y)+.296*nap+.176*lint;
   c*=max(.45,1.+pile*(relief-.052+.093*sheen));
   fuzz+=pile*(.128+.162*nap)*sheen;
  }
 }
 float vis=clamp(bake.x,0.,1.);
 vec3 occ=mix(vec3(.133,.068,.041),vec3(1.),pow(vis,1.98));
 float lum=.68*pendants+.32*lamps;
 vec3 ambient=(vec3(.042,.061,.12)*moonlight+vec3(.398,.235,.153)*lum)*(.89+.11*N.y);
 vec3 hot=vec3(1.23,.562,.204)*(bake.y*pendants+bake.z*lamps);
 vec3 blue=vec3(.29,.57,1.23)*bake.w*moonlight;
 vec3 light=ambient*occ+(hot+blue)*mix(.221,1.,vis*vis);
 if(soft_light && !trim_only){
  vec3 uvw=grid_point(world+.138*N);
  vec3 reflected=bounce(uvw,vec3(pendants,lamps,moonlight));
  // Preserve occlusion deep in the seams. A broad reflected lobe fills
  // open shaded surfaces. Apply filmic compression only near bright bulbs.
  float open=vis*vis;
  float side=clamp(1.-.179*N.y,.774,1.16);
  vec3 fill=min(vec3(.272,.21,.189),reflected*.514)*side;
  vec3 occl=mix(vec3(.124,.094,.085),vec3(1.),pow(vis,1.77));
  vec3 indirect=vec3(.041,.061,.123)*moonlight+vec3(.298,.206,.153)*lum;
  vec3 pooled=(indirect+fill)*occl*(.92+.08*N.y);
  vec3 warmkey=hot*vec3(.948,1.,1.062);
  vec3 direct=(warmkey+blue)*mix(.202,1.,open);
  direct/=1.+.081*max(0.,dot(direct,vec3(.397,.475,.128))-1.23);
  light=mix(light,pooled+direct,showcase?.55:.81);
 }
 if(section==14){
  // The seams and embroidered eyes sit on the cloth and do not punch AO holes.
  float pale=smoothstep(.38,.72,c.r)*smoothstep(.27,.52,c.g);
  float azure=smoothstep(.094,.28,c.b-c.r);
  vec3 lambert=vec3(.824,.672,.583)*lum+vec3(.056,.074,.121)*moonlight;
  light=mix(light,max(light,lambert),mix(.226,.661,pale));
  light+=azure*lum*vec3(.026,.084,.149);
  if(!showcase)light*=.634+.366*smoothstep(.025,.158,world.y);
 }
 // Spill from the actual three windows. Avoid tinting the rest of the house.
 float day=atmosphere.y+.471*atmosphere.w+.622*max(.0,1.-dot(atmosphere,vec4(1.)))+.168*atmosphere.x;
 float dx=world.y>3.253?world.x-5.585:(world.x>9.5?world.x-12.31:world.x-.36);
 float z=world.z+2.698;
 float floor_h=world.y>3.253?world.y-3.395:world.y;
 float visible_w=exp(-.176*dx*dx-.086*z*z)*smoothstep(-.33,.08,z);
 float facing=.7+.3*clamp(-N.z+.57*N.y,-1.,1.);
 vec3 window_fill=mix(vec3(.371,.49,.66),vec3(.946,.955,.924),atmosphere.y)*day;
 light+=window_fill*(.146+.327*visible_w*facing)*(.19+.81*vis);
 if(atmosphere.y>.002 && !showcase){
  float ux=dx+.364*z;
  float on_floor=1.-smoothstep(.0,.091,abs(floor_h));
  float pane=(1.-smoothstep(1.356,1.651,abs(ux)))*smoothstep(.827,1.227,z)*(1.-smoothstep(2.79,3.234,z));
  float bar=.14+.86*smoothstep(.015,.094,abs(abs(ux)-.574));
  light+=vec3(1.329,.999,.54)*atmosphere.y*on_floor*pane*bar*pow(vis,3.)*.686;
 }
 vec3 color=c*light;
 color+=fuzz*sqrt(c)*(.225+.775*light);
 if(surface_detail && !trim_only){
  // Let the grain remain apparent beneath warm lights, without tinting
  // emissive objects or changing the night-time ambient level.
  float peak=smoothstep(.69,2.35,max(color.r,max(color.g,color.b)));
  if(mat==1.)color*=1.-peak*(showcase?.178:.34);
  if(mat==2.||mat==3.)color*=1.-peak*.163;
  if(showcase && (mat==8.||mat==7.))color*=mix(.882,1.00,smoothstep(.03,.726,vis));
 }
 if(mat==4.)color+=vec3(1.,.73,.42)*(.14+.72*pow(max(0.,dot(reflect(-V,N),normalize(vec3(-.45,.81,.39)))),7.))*(.22+.78*lum);
 if(mat==5.||mat==6.){
  float lev=mat==5.?pendants:lamps;
  bool strip=mat==6. && world.x> -6.64 && world.x< -3.203 && world.z>-.61 && world.z<2.49;
  if(soft_light)lev*=strip?.641:.926;
  color+=lev*vec3(3.87,1.94,.621)*(.92+.26*rim-.58*N.y);
 }
 if(mat==6. && world.x> -6.64 && world.x< -3.203 && world.z>-.61 && world.z<2.49)color+=vec3(.537,.228,.044)*(1.-lamps);
 if(mat==11.){
  vec3 key=normalize(vec3(-.34,.85,.377));
  float fibre=pat(q*.123)+pat(q*.254)*.61+pat(q*.645)*.82;
  float velvet=.357*pow(clamp(1.-abs(dot(V,N)),0.,1.),2.52);
  color=c*(vec3(.318,.368,.415)+max(0.,dot(key,N))*vec3(.553,.68,.833)+.317*max(N.y,0.));
  color+=sqrt(c)*vec3(.224,.294,.503)*velvet;
  color*=1.+.635*fibre+.507*grain1+.282*pat(q*.096)+.22*pat(q*vec2(.128,.371));
  color*=mix(.41,1.,vis)*.72;
  float weave=pat(q*.052+vec2(q.y*.041,0.))+.45*pat(q*.165+vec2(-q.y*.041,0.));
  color+=vec3(.0015,.0016,.0024)*(.54+weave)*(.44+clamp(N.y,0.,1.));
  // Tufts follow the rolled fabric. At distance only the broad changes
  // in the direction of the nap survive the texture mip levels.
  vec2 warp=vec2(pat(q*.019),pat(q*.013+vec2(.37,.88)));
  float twine=sin(18.3*q.x+6.16*warp.y)*sin(19.8*q.y+5.8*warp.x);
  float rib=pow(max(0.,1.-abs(twine-.04)),6.);
  float edge_light=pow(clamp(N.y,0.,1.),4.)*smoothstep(.48,.98,abs(N.z)+.481);
  float high=1.-smoothstep(.016,.077,length(fwidth(q)));
  color*=vec3(.981,.948,.829)*(1.+.295*weave+(.189*rib-.049)*high);
  color+=vec3(.032,.038,.059)*edge_light*(1.+.307*warp.y);
  float upper=max(0.,dot(key,N));
  color+=vec3(.004,.007,.009)*(upper*upper*upper)*(.9+.81*weave);
  color+=vec3(.0023,.0027,.0031)*high*max(0.,twine)*(.5+.47*warp.x);
  vec2 nap=q*vec2(.217,.264)+.086*warp;
  float clumps=pat(nap)+.36*pat(nap.yx*1.1);
  float bristle=sin(q.x*26.+q.y*18.+14.*warp.x+8.*warp.y);
  color+=sqrt(max(color,vec3(.0)))*(.023*clumps+.017*weave+.003*bristle*high);
  // Navy wool has a narrow rim along the top edge and a dark rolled
  // underside. Keep the nap visible without sparkling in the distance.
  float upper_band=exp(-abs(world.y-12.108)*16.)+.85*exp(-abs(world.y-11.544)*26.);
  float dark_band=exp(-abs(world.y-11.626)*9.48);
  float low_band=exp(-abs(world.y+.203)*11.35);
  float soft_side=1.-smoothstep(.0,.423,min(abs(world.x+16.86),abs(world.x-9.879)));
  color*=1.-dark_band*.395-.112*soft_side;
  color+=vec3(.043,.062,.132)*(upper_band+.41*low_band)*(1.+.421*weave);
  color*=.168+.832*smoothstep(-1.035,-.538,world.y);
  if(surface_detail){
   float pile=texture(fabric_pilling_fuzz,q*1.119).r-.46;
   float ridge=texture(fabric_pilling_fuzz,q*vec2(.552,.787)+vec2(.71,.165)).r-.46;
   color*=.997+.445*pile+.246*ridge;
   color+=vec3(.0014,.0018,.0027)*(.59+pile)*rim;
  }
 }
 if(mat==15.){
  vec3 key=normalize(vec3(-.35,.747,.521));
  color=c*vec3(1.032,.741,.618)*(.698+.423*max(dot(N,key),0.))*(1.+.112*pat(q*.213)+.073*pat(q*.084));
  color*=mix(.284,1.,lum)*(.652+.348*vis)*vec3(.995,.866,.834);
 }
 if(mat==16.||mat==17.){
  vec3 light_ray=normalize(vec3(-.363,.824,.547));
  float keylight=max(dot(N,light_ray),0.);
  float lowlight=max(dot(N,normalize(vec3(.626,-.545,.551))),0.);
  float wrap=.173+1.118*keylight+.138*lowlight;
  vec3 soft=c*vec3(1.021,.793,.728)*wrap*(.826+.174*vis);
  soft*=1.+.112*pat(q*.098)+.071*pat(q*.159);
  soft+=vec3(.593,.336,.144)*pow(max(dot(N,normalize(vec3(-.22,.589,.82))),0.),20.);
  soft+=vec3(.132,.049,.02)*pow(max(N.y,0.),4.);
  if(mat==16.)soft*=vec3(.858,.735,.698);
  if(mat==17.)soft*=vec3(1.1,.801,.719);
  float foot=exp(-19.*abs(world.y-.8));
  soft*=1.-.532*foot;
  color=mix(soft*mix(.202,.991,lum),color,mat==16.?.26:.109);
 }
 if(trim_only && mat==1. && world.z>5.927){
  color*=vec3(1.139,.895,.808);
  if(world.z<7.753)color+=vec3(.103,.032,.016)*sqrt(c)*lamps;
 }
 if(trim_only && world.z>5.566 && world.x<-4.85 && world.x> -8.314 && world.y<5.824 && mat!=11. && mat!=15.){
  // Low, warm step lights also tint the edges of the neighbouring
  // risers and the plaster. Keep the handrail out of the light pool.
  float a=clamp((world.y-.53)/3.54,0.,1.);
  float b=clamp((world.y-4.079)/1.493,0.,1.);
  float side=-7.43+1.534*smoothstep(.278,.871,a)-1.813*b;
  float lat=(world.x-side)*1.466;
  float pool=exp(-3.528*lat*lat);
  float wLight=clamp(abs(N.z)+.321,0.,1.);
  float e=world.y<4.203?1.:1.39;
  float masking=mat==17.?.093:(mat==16.?.29:.93);
  color+=vec3(.434,.122,.026)*lamps*e*pool*masking*wLight;
  if(mat==1.)color*=vec3(1.069,.967,.969);
 }
 if(mat==13.)color=lamps*(trim_only?vec3(6.03,2.171,.367):vec3(7.21,3.571,.518))+color*.17;
 if(mat==14.)color=color*.453+lamps*(trim_only?vec3(1.993,.548,.068):vec3(2.679,.812,.12))*pow(max(N.z,0.),4.);
 if(mat==12.)color+=lamps*vec3(.571,6.83,6.428);
 if(mat==10.){
  vec2 a=(world.xy-vec2(4.809,1.167))*vec2(1.,1.64);
  a.y+=.041*sin(time_s*.37+2.1*a.x);
  float g=fract(sin(dot(floor(a*33.),vec2(44.18,85.67)))*512.2);
  float star=step(.958,g)*(1.-smoothstep(.015,.097,length(fract(a*33.)-.5)));
  color=vec3(.006,.012,.074)+vec3(.046,.073,.594)*exp(-3.6*abs(a.y+.65*a.x+sin(a.x*5.)*.083))+(.57+.46*cos(time_s*2.12+g*526.))*star;
  color+=vec3(.11,.019,.33)*exp(-5.*length(a-vec2(-.428,.199+sin(time_s*.139)*.063)));
  color+=vec3(.042,.401,.871)*exp(-6.*length(a+vec2(-.287,.205)));
  color+=vec3(.164,.125,.624)*exp(-6.1*length(a-vec2(.372,-.243)));
  vec2 spiral=vec2(.91*a.x-.42*a.y,.91*a.y+.42*a.x);
  float glow=exp(-4.84*length(spiral*vec2(.77,2.19)));
  float clouds=.34*pat(a*.17)+pat(a*.056)+.47*pat(a*.111);
  color+=vec3(.35,.171,.797)*glow*(.97+clouds*.86);
  float streak=.562*spiral.x+.046*sin(5.3*spiral.x+tanh(.22*time_s));
  color+=vec3(.179,.468,.864)*glow*exp(-43.*abs(spiral.y+.053*sin(spiral.x*6.)+.05*clouds));
  color+=vec3(.828,.613,.686)*glow*.27*exp(-61.*abs(spiral.y-.31*streak));
  if(!tv_on)color=c*.104+.007*rim;
 }
 if(trim_only && mat!=11.){
  vec2 pos=vec2(world.x,projected_y(world.y));
  float shadow=0.;
  for(int i=0;i<resident_count;i++){
   vec4 foot=doll_foot[i];
   if(foot.w<.02)continue;
   vec2 dv=pos-foot.xy;
   dv.y+=.029;
   dv/=vec2(.699,.187)*foot.w;
   shadow=max(shadow,exp(-dot(dv,dv)));
  }
  color*=1.-vec3(.474,.631,.665)*shadow;
 }
 if(!trim_only && N.y>.145 && mat!=5. && mat!=6.){
  float shadow=0.;
  for(int j=0; j<resident_count; j++){
   vec4 c0=doll_foot[j];
   vec3 a=world-c0.xyz;
   if(c0.w>.01 && abs(a.y)<.126 && dot(a,a)<.48) {
    vec4 pose=doll_pose[j];
    vec2 q=vec2(dot(a.xz,pose.yx*vec2(1.,-1.)),dot(a.xz,pose.xy))/c0.w;
    float x=q.x/(.293+.054*pose.z);
    float z=(q.y-.049)/(.219+.069*pose.z+.294*pose.w);
    float drop=exp(-.68*(x*x+z*z));
    vec2 shoe=vec2((abs(q.x)-.063)*12.8,(q.y-.089)*10.43);
    float point=exp(-dot(shoe,shoe));
    float shade=.44*drop+mix(.355*point,.28*drop,pose.z);
    if(soft_light){
     float core=exp(-1.023*(x*x+z*z));
     float pad=exp(-1.563*dot(shoe,shoe));
     shade=.253*drop+.168*core+mix(.468*pad,.334*core,pose.z);
    }
    shadow=max(shadow,shade*(1.-smoothstep(.011,.106,abs(a.y))));
   }
  }
  color*=1.-shadow*vec3(.858,.944,.927);
 }
 if((mat==7. || mat==8.) && world.z<2.38){
  vec2 sides=bay(world.x,world.y>3.24);
  float nearEdge=max(.0,min(world.x-sides.x,sides.y-world.x)-.093);
  float back=max(.0,world.z+2.689);
  float y=world.y-(world.y>3.242?3.395:0.);
  float lip=max(.0,min(3.046-y,y));
  float wallEdge=(abs(N.z)>.5)?nearEdge:back;
  float corner=abs(N.y)>.58?min(nearEdge,back):min(wallEdge,lip);
  float gain=(showcase?.865:.212)*(mat==7.?1.:.56);
  color*=1.-gain*vec3(.92,1.063,1.166)*exp(-corner*(showcase?2.91:5.7));
 }
 if(showcase){
  if(world.z>2.78 && (mat==1. || mat==2.) && (world.y<.041 || abs(world.y-3.395)<.041))discard;
  float z=clamp((world.z+2.8)*.189,0.,1.);
  color*=vec3(1.237,.987,.948)*(.998+.302*z);
  float y=mod(world.y+.061,3.395)-.061;
  if(mat==7. && N.y<-.38 && y>2.834)color*=vec3(.731,.598,.515);
  if(mat==7. && abs(N.x)>.65)color*=vec3(1.169,1.133,1.101);
  if(mat==7. && N.z>.47 && y<.264)color*=.919;
  if(section==13 && mat==3.){
   float inside=max(0.,1.-abs(N.z));
   color*=vec3(1.038,1.036,1.014)*(1.-.266*inside);
   if(c.b>c.r)color*=vec3(.875,1.068,1.063);
   color+=.063*vec3(1.,.598,.31)*step(.733,N.z)*lum;
  }
  // The back wall and floor are sheltered by the play arch.
  if(world.x>6.21 && world.x<8.96 && world.z< -2.34 && world.y<2.643 && mat==7.){
   vec2 arch=(world.xy-vec2(7.468,.43))/vec2(.655,.847);
   vec2 tower=(world.xy-vec2(7.921,1.484))/vec2(.375,.517);
   color*=1.-.666*exp(-dot(arch,arch))-.71*exp(-dot(tower,tower));
  }
  if(section==10){
   if(world.y<.079){
    color=mix(color,vec3(.874,.622,.433)*lum,.329);
    vec2 mat_pos=vec2(abs(world.x-.25)/1.763,abs(world.z+.08)/1.291);
    float inner=1.-smoothstep(.586,1.021,max(mat_pos.x,mat_pos.y));
    color*=1.-.315*inner;
    float poise=0.;
    for(int j=0;j<resident_count;j++){
     vec4 feet=mini_feet[j];
     if(feet.w<.01)continue;
     vec2 q0=(plan-feet.xy+vec2(0.,.027))/(vec2(.667,.156)*feet.w);
     poise=max(poise,exp(-dot(q0,q0)));
    }
    color*=1.-vec3(.44,.578,.63)*poise;
   }else if(world.y<1.446){
    color*=mat==1.?vec3(.488,.377,.318):vec3(.594,.551,.53);
    if(world.y>.98 && c.g>c.b*1.471)color*=vec3(.474,1.127,.532);
   }else if(mat==5.)color*=vec3(.681,.685,.688);
  }
  if(section==17 || section==18 || section==19){
   if(mat==2.)color*=vec3(.296,.377,.537);
   else color*=vec3(.674,.587,.536);
  }
  if(mat==7. && N.z>.55)color*=1.-.117*exp(-abs(y-2.756)*4.);
  if(mat==4.)color*=.81;
  if(section==16 && mat==2. && world.y<.83)color*=(world.x<5.63?vec3(1.116,1.279,1.167):vec3(1.117,1.223,1.068));
  if(section==6 && mat==2. && y<.055 && N.y>.134)color=mix(color,vec3(.803,.552,.32)*lum,.414);
  if(section==6 && mat==2. && c.b>c.r && world.y<4.482)color*=vec3(.9,.916,.972);
  if(section==14 && mat==3. && c.b>c.r)color*=vec3(.926,.987,1.196);
  if(mat==5. && y>2.765) color+=1.368*pendants*vec3(1.,.504,.132);
  if(mat==5. && y<2.765) color*=vec3(.95,.79,.672);
  if(mat==6.) color*=.659;
  if(world.x>1.676 && world.y>3.331 && world.z<2.38){
   float side=max(1.-smoothstep(2.32,3.864,world.x),.72*smoothstep(7.729,9.187,world.x));
   float pool=side*(1.-smoothstep(1.151,2.20,y));
   color*=mix(vec3(1.),vec3(.653,.514,.466),pool);
   if(mat==6.)color*=vec3(2.014,1.652,1.242);
  }
  if(section==6 && mat==2. && c.r>.786 && world.y<4.751)color*=.83;
  if(section==6 && mat==2. && c.b>c.r && world.y<4.62){
   color*=vec3(.925,1.316,1.293);
   float fold=smoothstep(.225,.669,dot(color,vec3(.33)));
   color*=mix(.665,.461,fold);
  }
  if(section==7 && mat==2. && c.g>.611 && world.y<4.88)color*=1.254;
  if(mat==7.)color=mix(color,sqrt(max(color,vec3(.0)))*vec3(1.144,.733,.471),.087*lum);
  if(mat==2. && c.b>c.r && c.b>.224)color*=vec3(.876,1.031,1.36);
  if(mat==3. && c.b>c.r && c.b>.23)color*=vec3(.819,1.084,1.37);
 }
 if(showcase && mat==8. && world.z>2.241 && N.y>.6){
  // The open-front view exposes the strip covered by hall rugs indoors.
  // Use the floor's weave and broad light, without their baked silhouettes.
  float weight=smoothstep(2.241,2.739,world.z);
  float variation=1.+.092*pat(world.xz*vec2(.038,.511))+.047*pat(world.xz*.097)+.016*cos(.717*world.x);
  vec3 strip=vec3(1.007,.432,.192)*variation;
  vec2 side=bay(world.x,world.y>2.9);
  float end_post=min(abs(world.x-side.x),abs(side.y-world.x));
  float shade=exp(-4.63*max(0.,world.z-2.288))*(.244+.252*exp(-end_post*3.52));
  strip*=.881-shade+.275*smoothstep(2.286,4.212,world.z);
  strip*=1.+.045*pat(world.xz*.045)-.084*exp(-2.21*max(.01,world.z-2.339));
  color=mix(color,strip*mix(.143,1.,lum),weight);
 }
 if(showcase && mat==8. && world.z>=1.43 && world.y<.12 && N.y>.65){
  float near=1.-smoothstep(2.38,4.553,world.z);
  float u=fit_x(world.x,false);
  float shade=exp(-12.*(1.-near))*(1.-smoothstep(.416,.958,abs(u+7.494)));
  float planter=exp(-13.*(1.-near)-7.*(u+5.691)*(u+5.691));
  float edge=clamp(1.-min(abs(u+8.224),abs(u+4.775))/.34,0.,1.);
  float tint=1.-.121*edge-.293*shade-.371*planter;
  color*=mix(1.,tint,smoothstep(1.76,2.41,world.z));
 }
 // The low angle exposes the game room floor beneath its upholstered seats.
 // Their feet are projected relative to the scene, independent of the camera.
 if(showcase && world.x>3.23 && world.y<.067 && (mat==8.||section==3)){
  vec2 a=(plan-vec2(3.652,.805))/vec2(.472,.127);
  vec2 b=(plan-vec2(4.722,.805))/vec2(.472,.129);
  vec2 d=(plan-vec2(5.6,.69))/vec2(.523,.138);
  vec2 h=(plan-vec2(7.441,.447))/vec2(.791,.167);
  float shadow=min(min(dot(a,a),dot(b,b)),min(dot(d,d),dot(h,h)));
  float contact=.474*exp(-2.17*shadow)+.21*exp(-.631*shadow);
  color*=vec3(1.)-vec3(.826,1.046,1.186)*contact;
 }
 // Soft full-width compression of stuffing against the two textile supports.
 if(!showcase){
  if(section==14)color*=.488+.512*smoothstep(.028,.151,world.y);
  else if(world.y<.051 && world.x>6.46 && world.x<8.62 && world.z>0.25){
   vec2 span=world.xz-vec2(7.421,1.243);
   vec2 rel=vec2(.956*span.x-.292*span.y,.292*span.x+.956*span.y)/vec2(.518,.297);
   color*=1.-.563*exp(-1.06*dot(rel,rel));
  }
  if(section==0 && world.x>1.963 && world.x<3.15 && world.z>-.194 && world.z<.875){
   vec2 rel=(world.xz-vec2(2.405,.298))/vec2(.282,.179);
   if(mat==2. && world.y>.344 && world.y<.399)color*=1.-.724*exp(-.714*dot(rel,rel));
   if(mat==3. && world.y>.38){
    color*=.375+.661*smoothstep(.383,.496,world.y);
    color+=vec3(.009,.047,.143)*smoothstep(.094,.276,c.b-c.r)*lum;
   }
  }
 }
 if(section==14 && mat==0. && c.b<.111){
  color+=vec3(.018,.024,.043)*pow(clamp(1.-abs(dot(N,V)),0.,1.),2.)*(.24+.76*lum);
 }
 ALBEDO=clamp(color,vec3(.0001),vec3(8.3));
}
