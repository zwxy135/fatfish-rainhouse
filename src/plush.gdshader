shader_type spatial;
#include "res://diorama.gdshaderinc"
render_mode unshaded,cull_disabled;
#include "res://inside.gdshaderinc"
uniform vec2 circuits=vec2(1.);
uniform vec4 shell;
uniform vec4 eye;
uniform vec4 mouth;
uniform vec4 span;
uniform float hands_full=0.;
uniform float joy=0.;
uniform float hug=0.;
uniform float front=0.;
uniform float dream=0.;
varying float face_mix;
varying vec3 site;
varying float seam;
uniform sampler2D textile:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform bool surface_detail = true;
uniform sampler2D fabric_pilling_fuzz : repeat_enable,filter_linear_mipmap;
uniform float level=1.;
uniform float daylight=.0;
uniform float phase=0.;
uniform float step_weight=0.;
uniform float sit=0.;
uniform float rest=0.;
uniform float blink=0.;
uniform float tilt=0.;
uniform vec2 hinge;
varying vec4 lining;
uniform float breath=0.;
uniform float swing=0.;
uniform float bodytype=0.;
varying vec3 local;
varying vec3 world;
varying vec3 norm;
mat2 spin(float a){return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));}
void vertex(){
 vec3 v=vec3(-VERTEX.z,VERTEX.y,VERTEX.x);
 vec3 n=vec3(-NORMAL.z,NORMAL.y,NORMAL.x);
 local=v;
 lining=CUSTOM2;
 float skull=step(.5,CUSTOM2.r);
 site=MODEL_MATRIX[3].xyz;
 // Work with the individual doll's cheek surface, before any head rotation.
 // The eye sockets close into the same continuous curve as the bridge.
 float dy=v.y-eye.y;
 float target=shell.x-shell.y*v.x*v.x-shell.z*dy*dy+shell.w*dy;
 float skin=clamp(CUSTOM1.w,0.,1.);
 float upper=smoothstep(-.084,-.036,dy)*(1.-smoothstep(.052,.093,dy));
 float lips=1.-smoothstep(.94,1.78,length((v.xy-mouth.xy)/mouth.zw));
 // Round the oral surface once. Holding and blinking only change stitches.

 float fitted=upper*(1.-lips);
 target+=.0085*exp(-pow(abs(abs(v.x)-.095)/.059,2.)-pow(abs(dy+.073)/.038,2.));
 float dz=clamp(target-v.z,-.029,.042);
 v.z+=skin*fitted*dz*.985;
 vec3 fitted_n=normalize(vec3(2.*shell.y*v.x,2.*shell.z*dy-shell.w,1.));
 if(soft_light)n=normalize(mix(n,CUSTOM1.xyz,.592));
 n=normalize(mix(n,fitted_n,skin*max(fitted*.992,soft_light?.516*(1.-lips):0.)));
 face_mix=skin;
 seam=local.z-target;
 float big=float(bodytype==1.);
 float slim=float(bodytype==2.);
 float kid=float(bodytype==3.);
 float xx=abs(v.x);
 // Ease the cheek-framing locks outward by a few millimetres. The gap is
 // constant through blinking so the outer thread never sinks into the fur.
 float margin=smoothstep(.083,.149,xx)*(1.-smoothstep(.163,.251,xx));
 margin*=(1.-smoothstep(.021,.144,abs(dy)))*smoothstep(.085,.195,v.z);
 v.x+=sign(v.x)*(.006+.002*big+.014*slim+.002*kid)*margin;
 local.x=v.x;
 float h=.093-.004*big-.037*slim-.041*kid;
 float leg=CUSTOM0.r*(1.-skull);
 float side=smoothstep(-.011,.011,v.x)*2.-1.;
 float a=fract(phase/6.2831853+step(.0,side)*.5);
 float foot= a<.5?.5-a*2.:-.5+smoothstep(.5,1.,a);
 float lift=pow(max(0.,-sin(a*6.2831853)),1.42);
 float stride=.174-.036*big-.012*kid;
 float stepSize=leg*step_weight;
 float bounce=(.007-.007*cos(phase*2.))*step_weight;
 float roll=sin(phase)*step_weight;
 float body=1.-leg;
 float tail=CUSTOM0.b*(1.-skull);
 float wave=CUSTOM0.a*(1.-skull);
 float arm=CUSTOM0.g*(1.-hands_full)*(1.-skull);
 // Head and body are two disconnected, capped meshes with the same origin.
 // Rotate the complete head about the collar pin BEFORE any shared root motion.
 // Neither the jaw nor the neckline has a blended joint weight.
 if(skull>.5){
  // Only the free ends of the long rear locks hang back against the dress.
  // Every face point, including the underside of the jaw, is rigid.
  float length_gate=1.-smoothstep(hinge.x-.119,hinge.x+.115,local.y);
  float behind=1.-smoothstep(-.071,.046,local.z);
  float loose=behind*length_gate*(1.-kid)*(.76+.197*big);
  mat2 nod=spin((tilt+breath*.014)*(1.-loose));
  v.yz=hinge+nod*(v.yz-hinge);
  n.yz=nod*n.yz;
 }
 vec2 axis=vec2(.029,h);
 v.yz=axis+spin(.288*lift*stepSize)*(v.yz-axis);
 v.z+=stepSize*stride*foot;
 v.y+=.049*lift*stepSize;
 v.y+=stepSize*.067*foot*foot;
 v.y+=body*bounce;
 v.x+=body*(.014*roll+.012*wave*swing);
 float hand_swing=cos(phase-.37)*step_weight;
 v.z+=body*(tail*.019*swing-arm*(.031+.011*slim-.014*big-.013*kid)*side*hand_swing);
 v.y+=arm*(.007*breath+.013*sit+.012*step_weight*abs(hand_swing));
 v.x+=arm*side*(.006*breath-.014*sit);
 v.y+=tail*(.017*swing);
 // Plump arms lift out of the skirt. The very round body already holds
 // its paws together beneath the ribbon. Keep that silhouette.
 v.y+=arm*hug*(.028-.04*big+.026*slim-.043*kid);
 v.z+=arm*hug*(.024-.023*big+.048*slim-.023*kid);
 v.x+=arm*hug*side*(.031-.031*big-.021*kid);
 float sitf=sit*(1.-rest);
 vec2 pivot=vec2(.159-.021*big-.011*kid-.005*slim,h);
 float rk=(-1.17+.053*big+.003*slim)*leg*sitf;
 v.yz=pivot+spin(rk)*(v.yz-pivot);
 n.yz=spin(rk)*n.yz;
 v.z+=leg*sitf*(.048+.023*big);
 v.x+=leg*sitf*side*.022;
 v.y-=sitf*(body*(.072-.031*big-.011*slim)+leg*(.018-.015*big-.005*kid));
 v.y+=sitf*body*(1.-skull)*smoothstep(.116,.22,local.z)*(1.-smoothstep(.149,.292,local.y))*(.054+.041*big)*(1.-hug*(.124+.329*big));
 v.y-=sitf*body*(1.-skull)*(1.-smoothstep(.03,.11,local.z))*.014;
 v.y+=sitf*.031*tail;
 v.x-=hug*leg*side*.025;
 v.y-=hug*leg*(.027+.001*big+.001*kid);
 v.z+=hug*leg*(.026-.02*big);
 v.y+=hug*tail*.033;
 v.y=mix(v.y,.004+v.y*.113,sitf*(1.-smoothstep(-.024,.009,v.y)));
 float wobble=body*(.052*roll+breath*.006);
 v.xy=spin(wobble)*vec2(v.x,v.y-.27)+vec2(0.,.27);
 n.xy=spin(wobble)*n.xy;
 float lean=.057*step_weight*body;
 v.yz=spin(lean)*(v.yz-hinge)+hinge;
 n.yz=spin(lean)*n.yz;
 v.y+=body*breath*.0038;

 float lie=-1.33*rest;
 v.yz=spin(lie)*(v.yz-vec2(.435,.0))+vec2(.435,.0);
 n.yz=spin(lie)*n.yz;
 v.y-=rest*(.158-.026*big+.016*slim+.017*kid);
 v.y=max(v.y,.006*rest);
 VERTEX=v;
 NORMAL=n;
 norm=normalize(MODEL_NORMAL_MATRIX*n);
 world=(MODEL_MATRIX*vec4(v,1.)).xyz;
 if(showcase) {
  vec3 anchor=MODEL_MATRIX[3].xyz;
  vec3 dp=dollstage(anchor)+(world-anchor)*mix(2.953,2.064,rest);
  // Keep the miniature above its landing in the flattened view.
  // Depth changes leave the 3D walking camera and physical location alone.
  float steps=smoothstep(-6.621,-6.405,anchor.x)*(1.-smoothstep(-3.465,-3.235,anchor.x));
  float corridor=smoothstep(1.678,2.314,anchor.z);
  dp.z+=8.71*max(steps,corridor);
  // Keep the same depth ordering relative to the projected foreground
  // table and rug. The cutaway camera is orthographic.
  float dining=(1.-smoothstep(2.391,2.928,abs(anchor.x)))*(1.-smoothstep(2.979,3.32,anchor.y));
  dp.z+=5.813*dining*smoothstep(-1.699,-1.147,anchor.z);
  POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(dp,1.);
 }else {
  POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
  // Reverse Z. Keep the mutual 3D occlusion of hands, curls and face
  // while compressing the entire rig toward the near plane at a wall.
  POSITION.z=mix(POSITION.z,.64*POSITION.w+.23*POSITION.z,front);
 }
}
// All distances for the embroidery are in the undeformed local coordinates.
// The eye embroidery never follows the camera or the texture chart edges.
float edge(float d,float aa){return 1.-smoothstep(-aa,aa,d);}
float stitch(vec2 p,vec2 a,vec2 b,float width,float tip,float aa){
 vec2 v=b-a;
 float t=clamp(dot(p-a,v)/max(.000001,dot(v,v)),0.,1.);
 return edge(length(p-(a+t*v))-mix(width,tip,t),aa);
}
// Eye layout works in eyelid half-spans on the original cheek, not UV islands.
// Only the lids move during a blink. The two pupils always keep their height
// and diameter relative to one another. Layered curved seams follow each lid.
float sqr(float v){return v*v;}
float lash_arch(float u,float amount,float cheerful,float sleepy){
 float t=clamp(amount,0.,1.);
 float arc=u+.185;
 float opened=.802-.519*arc*arc-.077*sqr(arc*arc);
 float end=mix(-.172+.211*u*u+.039*u-.096*sleepy,.272-.376*u*u-.133*u,cheerful);
 float between=mix(opened,end,t);
 return between+4.*t*(1.-t)*mix(-.036,-.123,cheerful)+4.*t*(1.-t)*.167*sqr(u+.049);
}
vec3 blue_iris(vec2 q,float cap,float shut,float aa,float fibers,float side_x){
 // q is local, scaled eye coordinates with its origin through the pupil.
 // Preserve the deep indigo orbital rim and a curved, blue lower pool.
 float d=length(q);
 float y=q.y;
 float x=q.x;
 float lit=smoothstep(-.28,.97,-y);
 vec3 c=mix(vec3(.018,.032,.176),vec3(.045,.174,.617),lit);
 float arc=length((q-vec2(-.01,-.811))*vec2(1.,1.22));
 c=mix(c,mix(vec3(.043,.294,.862),vec3(.121,.604,1.068),smoothstep(.05,.93,-y)),edge(arc-.843,aa*1.4+.019));
 float pearl=length((q-vec2(-.041,-.748))*vec2(1.,1.21));
 c=mix(c,vec3(.609,.843,1.142),edge(pearl-.437,.026+aa)*.814);
 // The pool of pale thread moves subtly as the cheeks lift.
 float pupil=length((q-vec2(-.026,-.008))*vec2(1.,.857));
 c=mix(c,vec3(.01,.015,.078)+vec3(.01,.023,.045)*smoothstep(-.1,.251,-y),edge(pupil-.235,.024+aa));
 float rim=smoothstep(.789,1.,d);
 c*=1.-rim*.461;
 c*=.954+.811*fibers;
 c*=.638+.362*smoothstep(-.012,.312,cap);
 vec2 point=vec2(-.177*side_x,.479-.156*shut);
 vec2 z=(q-point)*vec2(1.,1.136);
 float light=edge(length(z)-mix(.216,.149,shut),aa+.012);
 float pin=edge(length((z-vec2(.341*side_x,.147))*vec2(1.,1.112))-.071,aa);
 float split=edge(length(vec2(abs(x)-.839,(y+.314-.04*shut)*1.23))-.080,aa);
 c+=vec3(.031,.034,.041)*exp(-dot(z,z)*9.);
 c=mix(c,vec3(1.572,1.38,1.252),max(light,pin*(1.-smoothstep(.1,.86,shut)))*(1.-.086*shut));
 return mix(c,vec3(1.071,1.019,1.056),split*(1.-smoothstep(.28,.88,shut)));
}
vec3 expression(vec3 original,float tuft,float pix,out float ink,out float skinpart){
 float xx=abs(local.x);
 float dy=local.y-eye.y;
 float skinmask=smoothstep(.0,.638,face_mix);
 vec3 c=original;
 float pink=smoothstep(.015,.19,original.r-original.b);
 float textile_skin=skinmask*pink*smoothstep(.142,.49,original.r);
 // Cheek tint and the small stitched strokes live on the continuous face.
 float unit=eye.z;
 vec2 coord=vec2((xx-eye.x)/unit,dy/unit);
 coord.x*=1.+.015*coord.x;
 float aa=clamp(.603*pix/unit,.006,.188);
 float inside=smoothstep(-1.37,-1.06,coord.x)*(1.-smoothstep(1.72,2.04,coord.x))*smoothstep(-1.21,-.907,coord.y)*(1.-smoothstep(1.298,1.565,coord.y));
 float hair=smoothstep(.022,.057,original.b-max(original.g,original.r))*smoothstep(.051,.094,original.b);
 float depthgate=smoothstep(-.062,-.044,seam)*(1.-smoothstep(.023,.041,seam));
 float additional=inside*depthgate*(1.-hair);
 skinmask=max(skinmask,additional);
 // Do not recolour the edges of the loose bangs at grazing angles.
 float keep_hair=hair*max(smoothstep(.0015,.011,seam),smoothstep(1.07,1.46,abs(coord.x)));
 skinmask*=1.-keep_hair;
 // Some scans have a second stitched strip above the eye socket. Include
 // that short curved island in the lid without touching the bangs.
 float arc=coord.y-(.977-.473*coord.x*coord.x);
 float band=(1.-smoothstep(.29,.534,abs(arc)))*(1.-smoothstep(.675,.953,abs(coord.x-.095)));
 float island=band*(1.-smoothstep(.026,.040,seam))*smoothstep(-.033,-.021,seam);
 skinmask=max(skinmask,island);
 float lock_tip=smoothstep(.4,.644,coord.x)*(1.-smoothstep(1.132,1.259,coord.x));
 lock_tip*=smoothstep(.709,.942,coord.y)*(1.-smoothstep(1.191,1.329,coord.y));
 if(bodytype==3.)skinmask=max(skinmask,lock_tip*depthgate);

 float edge_fringe=smoothstep(.039,.115,original.b-original.r);
 skinmask*=1.-edge_fringe*max(smoothstep(.844,1.37,coord.x),smoothstep(.013,.027,seam));

 float corners=1.-smoothstep(.919,1.41,abs(coord.x));
 skinmask=max(skinmask,inside*corners*(1.-smoothstep(.009,.021,seam))*(1.-smoothstep(.66,.88,coord.y))*smoothstep(-.039,-.022,seam));
 if(bodytype==3. && coord.x>.33 && coord.x<1.167 && coord.y>.69 && coord.y<1.28 && seam<.034 && seam>-.028){
  float small_lock=smoothstep(.01,.055,1.155-coord.x)*smoothstep(.01,.16,coord.y-.68);
  skinmask=max(skinmask,small_lock);
 }
 float x=coord.x;
 float y=coord.y;
 float awake=joy*smoothstep(.03,.897,blink);
 float side=smoothstep(-.35,.74,x);
 vec2 cheek=vec2((xx-1.178*eye.x)/(1.03*unit),(dy+1.136*unit)/(.787*unit));
 float glow=exp(-dot(cheek,cheek)*.967);
 float ticks=0.;
 for(int i=-1;i<=1;i++){
  float u=float(i)*.221;
  ticks=max(ticks,stitch(cheek,vec2(u-.125*sign(local.x),-.23),vec2(u+.068*sign(local.x),.214),.013,.021,aa*1.12));
 }
 vec3 skin=vec3(1.085,.749,.603)*(.985+.178*tuft);
 skin*=1.-.186*smoothstep(.004,.079,dy)-.175*smoothstep(.093,.169,xx);
 skin*=1.-.085*exp(-pow(xx/.048,2.)-pow(abs(dy-.017)/.035,2.));
 skin*=1.-.105*smoothstep(.068,.142,-dy);
 skin=mix(skin,vec3(1.062,.318,.238),(.772+.11*awake)*glow);
 skin=mix(skin,vec3(.799,.227,.154),ticks*(.301+.149*awake)*glow);
 // Preserve the original irises, embroidery and painted smile while open.
 vec2 uv_m=(local.xy-mouth.xy)/mouth.zw;
 float lips=1.-smoothstep(.98,1.56,length(uv_m));
 float below=smoothstep(-.19,-.05,0.-y);
 float brighten=soft_light?.319:0.;
 c=mix(c,skin,brighten*textile_skin*(1.-lips)*(.61+.39*below));
 // Preserve the fitted widths of all four original pairs of eyelashes.
 float radius=.5*(span.y-span.x);
 float px=(local.x-span.w)*sign(local.x);
 float s=(px-.5*(span.x+span.y))/radius;
 float u=clamp(s,-1.,1.);
 float py=dy/radius;
 float pixel=clamp(.65*pix/radius,.004,.228);
 float e=smoothstep(.0,1.,blink);
 float half_closed=smoothstep(.0,.568,e);
 float smile=joy*(1.-dream);
 float mid=lash_arch(u,e,smile,dream);
 float h=clamp(span.z/radius,.321,.389);
 float lid=pow(max(.0,1.-u*u),.354)*(1.-.356*(1.-smoothstep(-1.,-.509,u)));
 float thick=h*mix(.434,.467,e)*lid;
 float slope=(lash_arch(u+.022,e,smile,dream)-lash_arch(u-.022,e,smile,dream))/.044;
 thick*=sqrt(1.+.259*slope*slope);
 float blade=py-mid;
 float fiber_fade=1.-smoothstep(.011,.048,pixel);
 float soft_thread=(.148*sin(203.3*s+9.3*py+sin(58.1*py))+.139*cos(188.61*py-71.73*s+cos(62.*s)))*fiber_fade+.56*tuft;
 // The corners taper together along a curved opening. Lift the lower
 // eyelid, keeping the same limbal contour and the bottom cyan crescent.
 float k=(s+.082)/.901;
 float chord=sqrt(max(0.,1.-k*k));
 float lower=mix(-.735+.331*sqr(u+.119)+.101*u,-.416+.162*sqr(u+.068)+.047*u,half_closed);
 float opening=max(.0,mid-lower);
 opening*=1.-smoothstep(.437,.987,e);
 float l_edge=smoothstep(mix(.551,.598,half_closed),1.,abs(k));
 float low=mid-opening*mix(1.,pow(chord,.89),l_edge)+opening*.014*smoothstep(.04,.82,-k)*smoothstep(.14,.479,e);
 float high=mid-.458*thick;
 float aperture=edge(max(max(low-py,py-high),abs(k)-1.),pixel);
 aperture*=1.-smoothstep(.861,.951,e);
 float mask=skinmask*smoothstep(-2.466,-1.425,y)*(1.-smoothstep(1.462,1.914,y));
 mask*=1.-lips;
 vec3 face=skin;
 // Delicate warm self-shadow below the upper lid.
 float band_shadow=(1.-smoothstep(.0,.133+pixel,abs(blade)-thick))*lid;
 face*=1.-vec3(.077,.158,.177)*band_shadow;
 vec2 q=vec2((s+.324-.051*half_closed)/.637,(py-.033+.033*half_closed)/(.812-.271*half_closed));
 float on_iris=edge(length(q)-1.,pixel*1.68+.013);
 vec3 sclera=mix(vec3(.533,.334,.313),vec3(1.107,.937,.862),.83*smoothstep(-.058,.26,high-py));
 sclera=mix(sclera,vec3(.857,.447,.324),.326*(1.-smoothstep(.058,.236,py-low)));
 sclera=mix(sclera,skin,.438*smoothstep(.352,.772,u)+.331*(1.-smoothstep(0.,.143,py-low))); sclera*=1.+.235*tuft;
 vec3 ir=blue_iris(q,high-py,half_closed,pixel*1.46,soft_thread,sign(local.x));
 face=mix(face,mix(sclera,ir,on_iris),aperture);
 c=mix(c,face,mask);
 // Satin stitch. The tips are curved at the outer corners. A tiny second
 // thread along the inner edge is separated from the long arc at its tip.
 float sdist=max(abs(blade)-thick,abs(s)-.999);
 float lash=edge(sdist,pixel);
 vec2 w=vec2(s,blade);
 float sz=mix(1.,.79,dream);
 float flash=stitch(w,vec2(.263,h*.243),vec2(.491,h*.517+.151*sz),.068,.003,pixel);
 flash=max(flash,stitch(w,vec2(.521,h*.138),vec2(.756,h*.43+.118*sz),.065,.002,pixel));
 float outer=stitch(w,vec2(.541,.033),vec2(1.,.363-.129*e),h*.297,.006,pixel);
 float hook=stitch(w,vec2(.634,-.014),vec2(.971,.096-.154*e),h*.214,.004,pixel);
 float inner=stitch(w,vec2(-.6,.041),vec2(-.986,.117),.048,.002,pixel);
 float v0=lash_arch(.739,e,smile,dream);
 float m=clamp((v0-py)/(.641-.411*half_closed),0.,1.);
 float taper=max(py-v0-.021,-py+v0-(.641-.411*half_closed));
 float tip_d=abs(s-.789+.137*m*m)-(.085*(1.-m*m)+.003);
 float lower_tip=edge(max(tip_d,taper),pixel)*(1.-smoothstep(.497,.738,e));
 lash=max(lash,max(max(outer,max(hook,flash)),max(lower_tip,inner)));
 float above=h*.485+.141-.089*(s+.219)*(s+.219);
 float brow=edge(abs(blade-above)-.019,pixel+.006)*(1.-smoothstep(.281,.68,abs(s+.416)));
 float attach=max(skinmask,(1.-smoothstep(1.012,1.08,abs(s)))*depthgate*(1.-smoothstep(.947,1.261,abs(py))));
 float temple=smoothstep(.469,.676,s);
 float strand=smoothstep(.023,.065,original.b-1.038*original.r);
 float haircut=max(strand,smoothstep(.015,.033,seam)*smoothstep(.008,.041,original.b-original.r));
 attach*=1.-temple*haircut*smoothstep(.002,.012,seam);
 float thread=lash*attach;
 c=mix(c,vec3(.474,.154,.078)*(.998+.187*tuft),brow*skinmask*.677);
 float ends=.861*smoothstep(.271,.895,s)+.84*(1.-smoothstep(-.929,-.489,s));
 vec3 espresso=mix(vec3(.009,.006,.023),vec3(.103,.017,.024),ends*mix(1.,.572,e));
 float satin=(.194*cos(s*211.51-14.*blade+sin(s*51.-blade*46.))+.062*sin(s*456.+8.8*blade))*fiber_fade;
 float across=clamp(blade/max(.042,thick),-1.,1.);
 float glisten=exp(-6.2*(across-.289)*(across-.289));
 float crown=1.-smoothstep(.338,.981,abs(s+.027));
 float raised=crown*.855+.137;
 espresso*=.894+.392*tuft+.171*across+satin;
 espresso+=mix(vec3(.018,.019,.042),vec3(.021,.012,.024),e)*glisten*raised*(.949+.669*tuft+2.32*satin);
 espresso*=1.-.21*smoothstep(.652,1.,abs(across))*raised;
 c=mix(c,espresso,thread);
 float glint=edge(length(vec2(s+.143,(blade-.016)*1.282))-.058,pixel);
 c=mix(c,vec3(1.408,1.216,1.146),glint*thread*smoothstep(.565,.936,e)*max(smile,.44*dream));
 // Sleep closes the stitches, without moving the underlying mouth surface.
 if(bodytype<1.5 && dream>0. && lips>0.){
  vec2 m=(local.xy-mouth.xy)/unit;
  float quiet_m=abs(m.y-1.014*m.x*m.x+.072);
  float seam_l=edge(quiet_m-.031,aa)*(1.-smoothstep(.341,.464,abs(m.x)));
  vec3 lip=mix(skin,vec3(.347,.082,.054),seam_l*.937);
  c=mix(c,lip,dream*lips*skinmask);
 }
 // The infant wears a smaller version of the embroidered smile. Its lower
 // edge is a single round arc. The original frown and dimple stay covered
 // even during a natural blink. The edge feather is measured in pixels.
 if(bodytype>=1.5){
  bool small=bodytype==3.;
  vec2 m=(local.xy-(small?vec2(.001,.4527):vec2(.000,.5006)))/unit;
  float cloth=smoothstep(small?.177:.143,small?.216:.176,local.z)*(1.-smoothstep(1.02,1.50,length(m*vec2(1.,1.12))));
  float laugh=smoothstep(.04,.91,max(awake,.79*hug))*(1.-dream);
  float w=mix(small?.648:.628,small?.799:.746,laugh);
  float h=mix(.537,.669,laugh);
  vec2 u=m/vec2(w,h);
  float top_lip=.616+.102*u.x*u.x-.034*exp(-u.x*u.x*13.);
  float outline=max(length((u-vec2(0.,.185))*vec2(1.,.974))-1.,u.y-top_lip);
  float aa_lip=clamp(aa*1.62+.034+tuft*.042,.035,.251);
  float opening=edge(outline,aa_lip);
  float tongue=edge(length((u+vec2(-.024,.695))*vec2(.976,1.16))-.919,aa_lip+.025);
  vec3 inner=mix(vec3(.466,.052,.036),vec3(.936,.298,.174),tongue);
  inner*=.9+.12*smoothstep(-.743,.34,-u.y)+.23*tuft;
  vec3 seam_ink=mix(vec3(.55,.075,.045),inner,edge(outline+.062,aa_lip+.04));
  vec3 smile_c=mix(skin,seam_ink,opening);
  float seam_d=abs(m.y-.494*m.x*m.x+.069);
  float asleep=edge(seam_d-.043,aa+.016)*(1.-smoothstep(.49,.598,abs(m.x)));
  vec3 sleep_c=mix(skin,vec3(.434,.075,.046),asleep);
  float paint_mouth=small?1.:max(dream,max(hug,smoothstep(.012,.771,awake)));
  c=mix(c,mix(smile_c,sleep_c,smoothstep(.06,.966,dream)),cloth*paint_mouth);
  lips=mix(opening,asleep,dream)*cloth;
  skinmask=max(skinmask,cloth);
 }
 float iris=mask*aperture;
 ink=max(thread,max(iris,lips*skinmask));
 skinpart=skinmask;
 return c;
}

vec3 plush_light(vec3 eye_position,vec3 c,vec3 normal,vec3 v,float grain_f,float ink,float skinpart,float tuft){
 vec3 N=normalize(normal);
 vec3 anchor=mix(site+vec3(0.,.247-.109*rest,0.),world,.78);
 vec3 uv=grid_point(mix(anchor,mix(eye_position,world,.28),hug));
 vec4 top=light_at(uv,0.)*circuits.x;
 vec4 table=light_at(uv,1.)*circuits.y;
 vec4 window_light=light_at(uv,2.);
 vec3 reflected=bounce(uv,vec3(circuits,1.));
 float on=dot(circuits,vec2(.67,.33));
 vec4 key=top+table;
 float open_sky=window_light.a/(.282+window_light.a);
 vec3 blue=vec3(.102,.137,.213)*(.98+.095*N.y);
 vec3 fill=blue+vec3(.426,.398,.385)*on;
 float gain=key.a/(key.a+.755);
 // Integrate a broad lobe with non-negative wrap; a back-facing normal
 // loses the key, but cannot subtract any energy from the bounced light.
 float sun=clamp(.514+.487*dot(N,key.xyz)/(.051+key.a),0.,1.);
 float wrap=sun*sun*(2.-sun);
 float direct=gain*(.093+.611*wrap);
 vec3 lamp=vec3(1.18,1.003,.858)*direct;
 vec3 warm=min(vec3(.287,.232,.206),.401*reflected);
 vec3 moon=vec3(.217,.363,.584)*open_sky*(.62+.35*dot(N,window_light.xyz)/(.024+window_light.a));
 vec3 light=fill+lamp+warm+moon;
 light+=daylight*(.082+.24*open_sky)*vec3(.899,.931,.998)*(.84+.16*N.y);
 float steps=(1.-smoothstep(1.391,1.78,abs(world.x+4.925)))*(1.-smoothstep(2.17,2.82,world.z));
 float up=clamp(.54-.455*N.y,0.,1.);
 float strip=steps*circuits.y*up*(.5+.5*table.a/(.227+table.a));
 light+=vec3(.311,.177,.063)*strip;
 float blue_fur=smoothstep(.012,.102,c.b-c.r)*(1.-skinpart);
 float lace=smoothstep(.165,.655,min(c.g,c.b))*(1.-skinpart);
 // Keep light fabrics clean but preserve the dark embroidery.
 c=mix(c,vec3(c.r,max(c.g,c.r*.905),max(c.b,c.r*.906)),.508*lace);
 c*=mix(vec3(1.),vec3(.955,1.039,1.131),blue_fur);
 c+=sqrt(c)*(.017*blue_fur+.013*lace);
 float rim=pow(clamp(1.-abs(dot(N,v)),0.,1.),2.79);
 vec3 scatter=mix(vec3(.238,.211,.185),vec3(.164,.213,.306),blue_fur);
 float variance=.902+grain_f*.291+tuft*.42;
 float velvet=(1.-.79*skinpart)*(1.-.93*ink);
 vec3 sheen=rim*sqrt(max(c,vec3(.001)))*scatter*variance*velvet;
 light=mix(light,max(light,fill+vec3(.406,.403,.368)*on),skinpart*.641);
 light=mix(light,light*.734+vec3(.396,.37,.351)*on+vec3(.046,.053,.08),hug);
 light*=1.-.003*skinpart+.026*ink;
 return c*light+sheen*min(vec3(1.425),light+vec3(.087))+sqrt(c)*blue_fur*rim*strip*vec3(.292,.133,.024);
}
void fragment(){
 vec3 N=normalize(norm);
 vec3 v=showcase?vec3(0.,0.,1.):normalize(CAMERA_POSITION_WORLD-world);
 float grain_f=texture(grain,local.xy*1.23+local.z*vec2(.468,.258)).r-.5;
 vec3 c=texture(textile,UV).rgb;
 if(soft_light){
  // Filtering is restricted to the woven base; preserve the ink contours.
  vec3 tex=texture(textile,UV,1.027).rgb;
  c=mix(c,tex,mix(.499,.197,face_mix));
 }
 float ink=0.,skinpart=0.;
 float pix=max(length(dFdx(local.xy)),length(dFdy(local.xy)));
 if(local.z>.083 && abs(local.y-eye.y)<.163 && abs(local.x)<.238)c=expression(c,grain_f,pix,ink,skinpart);
 if(lining.g>.001){
  vec3 weave=mix(vec3(.018,.022,.067),vec3(.045,.085,.215),lining.a);
  if(lining.r>.5)weave=mix(weave,vec3(.837,.547,.42),lining.b);
  c=mix(c,weave*(.874+.24*grain_f),lining.g);
  ink*=1.-lining.g;
  skinpart*=1.-lining.g;
 }
 // The collar and the bottom of each face used to share a dark baked crease.
 // Keep the neckline dark and carry the face fabric over the newly rounded rim.
 if(lining.r>.5){
  float floor_y=bodytype==0.?.441:(bodytype==1.?.376:(bodytype==2.?.457:.393));
  float jaw=smoothstep(.069,.144,local.z)*(1.-smoothstep(.092,.153,abs(local.x)));
  jaw*=(1.-smoothstep(floor_y+.005,floor_y+.044,local.y))*smoothstep(floor_y-.049,floor_y-.024,local.y);
  jaw*=1.-smoothstep(.006,.094,c.b-c.r)*(1.-lining.g);
  float soft_chin=smoothstep(.089,.239,local.z);
  vec3 lower_face=vec3(1.015,.702,.557)*(.472+.449*soft_chin+.15*grain_f);
  c=mix(c,lower_face,jaw*.941);
  skinpart=max(skinpart,jaw);
 }
 c=clamp(c,vec3(.0002),vec3(2.));
 float nap=surface_detail?texture(fabric_pilling_fuzz,local.xy*5.23+local.z*vec2(2.38,2.917)).r-.46:0.;
 if(soft_light){
  vec3 coat=plush_light(CAMERA_POSITION_WORLD,c,N,v,grain_f,ink,skinpart,nap);
  ALBEDO=any(isnan(coat))?c:clamp(coat,vec3(.0001),vec3(2.3));
 }else{
  float rim=pow(clamp(1.-abs(dot(norm,v)),0.,1.),2.6);
  float f=dot(norm,normalize(vec3(-.32,.9,.45)));
  c=c*(1.+grain_f*.217);
  vec3 col=c*(vec3(.642,.558,.52)+vec3(.53,.463,.414)*f)+sqrt(c)*rim*(.26+.11*grain_f);
  if(surface_detail){
   float face=(1.-smoothstep(.17,.217,abs(local.x)))*smoothstep(.286,.366,local.y)*(1.-smoothstep(.682,.798,local.y))*smoothstep(.08,.132,local.z);
   float blue=smoothstep(.016,.12,c.b-c.r);
   float mask=blue*(1.-face)*(1.-ink);
   float soft=pow(1.-clamp(abs(dot(norm,v)),0.,1.),2.18);
   col*=1.+mask*(.367*nap-.017+.025*soft);
   col+=mask*sqrt(c)*soft*vec3(.059,.083,.117)*(.68+.616*nap);
  }
  ALBEDO=col*mix(vec3(.167,.23,.368),vec3(1.13,1.084,1.05),level);
 }
}
