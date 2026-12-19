// The gallery folds out of the cutaway. Give each chamber its own vanishing point.
// Grid spacing and first person collisions remain in world units.
uniform bool showcase = false;
float projected_y(float y){return (y-5.48)*1.121+5.536;}
vec2 bay(float x, bool top) {
 if (x < -16.5) return vec2(-16.5,-16.5);
 if (x > 9.5) return top?vec2(9.5,9.5):vec2(9.5,15.75);
 if (top) {
  if(x < -10.83)return vec2(-16.5,-10.83);
  if(x < -6.65)return vec2(-10.83,-6.65);
  if(x < -3.2)return vec2(-6.65,-3.2);
  if(x < 1.67)return vec2(-3.2,1.67);
  return vec2(1.67,9.5);
 }
 if(x < -13.76)return vec2(-16.5,-13.76);
 if(x < -11.1)return vec2(-13.76,-11.1);
 if(x < -6.65)return vec2(-11.1,-6.65);
 if(x < -3.2)return vec2(-6.65,-3.2);
 if(x < 3.2)return vec2(-3.2,3.2);
 return vec2(3.2,9.5);
}
float insetX(float x, bool top, float far) {
 vec2 walls=bay(x,top);
 float edge=clamp(min(x-walls.x,walls.y-x)/.091,0.,1.);
 return x+far*(.5*(walls.x+walls.y)-x)*edge*.167;
}
// Coordinates of the original fabric partitions measured in the cutaway.
float fit_x(float x, bool up){
 if(x<=-16.5 || x>=9.5)return x;
 if(up){
  if(x< -10.83)return -16.5+(x+16.5)*5.247/5.67;
  if(x< -6.65)return -11.253+(x+10.83)*4.815/4.18;
  if(x< -3.2)return -6.438+(x+6.65)*.028/3.45;
  if(x<1.67)return -6.41+(x+3.2)*6.15/4.87;
  return -.26+(x-1.67)*9.76/7.83;
 }
 if(x< -13.76)return -16.5+(x+16.5)*2.105/2.74;
 if(x< -11.10)return -14.395+(x+13.76)*2.33/2.66;
 if(x< -6.65)return -12.065+(x+11.10)*3.841/4.45;
 if(x< -3.2)return -8.224+(x+6.65)*3.449/3.45;
 if(x<3.2)return -4.775+(x+3.2)*7.18/6.40;
 return 2.405+(x-3.2)*7.095/6.30;
}
vec3 dollpoint(vec3 p){
 float z=clamp((2.38-p.z)/5.08,0.,1.);
 float depth=z*(1.135-.135*z);
 float upper=smoothstep(3.043,3.32,p.y);
 float inner=clamp(p.y-upper*3.395,0.,3.036);
 float w=clamp((p.y-3.04)/.354,0.,1.);
 float fade=1.-smoothstep(6.43,6.485,p.y);
 float corner=(1.-smoothstep(3.042,3.20,p.y))+smoothstep(3.266,3.396,p.y);
 float floor_edge=smoothstep(-.051,-.001,p.y);
 float offset=.907-inner*.425;
 if(p.x>1.688 && p.y>3.332)offset+=.41*(1.-smoothstep(.12,2.85,inner));
 if(abs(p.x)<3.19 && p.y<3.116) offset+=.241*smoothstep(.42,.97,depth)*(1.-smoothstep(.79,2.75,inner));
 if(p.x>3.211 && p.y<3.116)offset+=.281*(1.-smoothstep(.371,2.401,inner));
 if(p.x< -11.11 && p.x> -13.751 && p.y<3.116)offset-=.278*(1.-smoothstep(.227,2.644,inner));
 offset*=depth*fade*corner*floor_edge;
 float x=mix(fit_x(insetX(p.x,false,depth),false),fit_x(insetX(p.x,true,depth),true),w);
 // Local perspective of the two rows of beds, anchored to the foot of each.
 float dx=p.x-5.585;
 float sep=abs(dx);
 float gap=smoothstep(.898,1.137,sep)*(1.-smoothstep(3.55,3.789,sep));
 gap*=clamp(.115+.219*(p.z+2.023),0.,1.)*smoothstep(3.29,3.389,p.y)*(1.-smoothstep(4.774,5.18,p.y));
 x+=gap*sign(dx)*(.969-.19*sep);
 // Open the front strip of the actual walkable gallery. The same
 // continuous elevation is used under the rooms and the foot of the stair.
 float life=1.-smoothstep(.011,1.614,inner);
 float lead=(1.-depth)*(1.-smoothstep(2.38,4.553,p.z));
 float rise=mix(.736,.421,upper)*lead*life*floor_edge*corner;
 float y=(p.y+offset)*1.698+rise;
 return vec3(x,projected_y(y),p.z);
}

vec3 dollstage(vec3 p){
 vec3 q=dollpoint(p);
 float margin=smoothstep(3.894,4.463,p.z);
 q.y+=margin*.222;
 float inside=smoothstep(-6.514,-6.199,p.x)*(1.-smoothstep(-3.672,-3.393,p.x));
 if (inside>0. && p.z<3.426){
  float t=clamp(p.y/.16975,0.,20.);
  float u=max(0.,t-10.);
  float s=min(t,10.);
  float a=s*.1;float b=u*.1;
  float bend=.031*a+.969*smoothstep(.265,.831,a);
  vec3 stair=vec3(-5.85+1.534*bend-1.93*b,.791+3.488*a+.126*sin(a*3.14159265)+1.48571*b,7.062-.119*s-.0637*u);
  stair.x-=1.58;
  stair.y=projected_y(stair.y);
  stair.x+=clamp(p.x-(t>10.?-4.105:-5.743),-.27,.27)*.41;
  q=mix(q,stair,inside*(1.-smoothstep(2.398,3.408,p.z)));
 }
 float zone=(1.-smoothstep(2.246,2.93,abs(p.x)))*(1.-smoothstep(.049,.818,p.y));
 q.y-=.467*zone*smoothstep(.752,1.581,p.z)*(1.-smoothstep(1.862,3.573,p.z));
 return q;
}
