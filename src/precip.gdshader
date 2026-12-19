shader_type spatial;
render_mode unshaded,depth_draw_never,cull_disabled,fog_disabled;
#include "res://season.gdshaderinc"
varying float alpha;
varying vec3 color;
varying float mist;
void vertex(){
 float id=float(INSTANCE_ID);
 float a=noise12(vec2(id,.892));
 float b=noise12(vec2(34.29,id));
 float ry=noise12(vec2(id+1.,3.9));
 float spark=step(2238.,id);
 float snow=step(1198.,id)*(1.-spark);
 float rain=(1.-step(1198.,id));
 vec3 p=vec3(a*39.-13.,0.,-3.043-28.*b*b);
 float drift=sin(when*.687+id*.76+ry*11.);
 float speed=mix(1.161+ry*.586,.113+.089*ry,snow);
 p.y=9.89*fract(id*.5731-when*speed)-.51;
 p.x+=snow*(.461*drift+.41*sin(when*.916+a))+rain*(p.y*.229+.066*drift);
 if(spark>.5){
  p.z=-4.-10.26*b;
  p.y=.823+.98*ry+.443*sin(when*.471+id*2.842);
  p.x+=.817*sin(.474*when+id*52.);
 }
 float dist=distance(CAMERA_POSITION_WORLD,p);
 float rad=mix(.0066,.017+.024*ry,snow);
 float height=mix(.213+.162*ry,rad,snow);
 if(spark>.5){rad=.084+.067*ry;height=rad;}
 float size=1.+min(1.7,dist*.038);
 vec2 corner=VERTEX.xy*vec2(rad,height)*size;
 vec3 q=p+INV_VIEW_MATRIX[0].xyz*corner.x+INV_VIEW_MATRIX[1].xyz*corner.y;
 q.x+=rain*corner.y*.218;
 alpha=rain*climate.x*(.24+.172*ry)+snow*climate.w*(.593+.38*ry)+spark*climate.z*smoothstep(-.27,.96,sin(1.73*when+id*17.2));
 color=mix(vec3(.783,.872,1.01),vec3(1.863,1.727,1.99),snow)+spark*vec3(3.541,2.529,.066);
 mist=spark;
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(q,1.);
}
void fragment(){
 vec2 q=2.*UV-1.;
 float r=dot(q,q);
 float weight=mix(1.-smoothstep(.19,1.,r),.167*exp(-r*5.)+.83*exp(-r*97.),mist);
 ALBEDO=color;
 ALPHA=alpha*weight;
}
