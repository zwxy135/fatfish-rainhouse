extends RefCounted
# This is the CPU version of the cutaway projection for labels and camera follow.
const H=3.395
const Y=1.698
const WALLS=[[-16.5,-13.76,-11.1,-6.65,-3.2,3.2,9.5,15.75],[-16.5,-10.83,-6.65,-3.2,1.67,9.5]]
const CUTS=[[-16.5,-14.395,-12.065,-8.224,-4.775,2.405,9.5,15.75],[-16.5,-11.253,-6.438,-6.41,-.26,9.5]]
static func position_for(p):
 var top=int(p.y>3.26)
 var walls=WALLS[top]
 var cut=CUTS[top]
 var z=clampf((2.38-p.z)/5.08,0.,1.)
 var depth=z*(1.135-.135*z)
 var local_h=clampf(p.y-top*H,0,3.036)
 var y_offset=.907-local_h*.425
 if p.x>1.688 and p.y>3.332:y_offset+=.41*(1.-smoothstep(.12,2.85,local_h))
 if absf(p.x)<3.19 and p.y<3.116:y_offset+=.241*smoothstep(.42,.97,depth)*(1.-smoothstep(.79,2.75,local_h))
 if p.x>3.211 and p.y<3.116:y_offset+=.281*(1.-smoothstep(.371,2.401,local_h))
 if p.x< -11.11 and p.x> -13.751 and p.y<3.116:y_offset-=.278*(1.-smoothstep(.227,2.644,local_h))
 y_offset*=depth*(1.-smoothstep(6.43,6.485,p.y))*(1.-smoothstep(3.042,3.20,p.y)+smoothstep(3.266,3.396,p.y))*smoothstep(-.051,-.001,p.y)
 var x=p.x
 for i in range(1,walls.size()):
  if p.x>walls[i]:continue
  var u=inverse_lerp(walls[i-1],walls[i],p.x)
  var shrink=.167*depth*clampf(minf(walls[i]-p.x,p.x-walls[i-1])/.091,0.,1.)
  x=lerpf(cut[i-1],cut[i],lerpf(u,.5,shrink))
  break
 var dx=p.x-5.585
 var sep=absf(dx)
 var gap=smoothstep(.898,1.137,sep)*(1.-smoothstep(3.55,3.789,sep))
 gap*=clampf(.115+.219*(p.z+2.023),0.,1.)*smoothstep(3.29,3.389,p.y)*(1.-smoothstep(4.774,5.18,p.y))
 x+=gap*signf(dx)*(.969-.19*sep)
 var out=Vector3(x,(p.y+y_offset)*Y,p.z)
 var lead=(1.-depth)*(1.-smoothstep(2.38,4.553,p.z))
 var rise=(.736 if top==0 else .421)*lead*(1.-smoothstep(.011,1.614,local_h))
 out.y+=rise*smoothstep(-.051,-.001,p.y)*(1.-smoothstep(3.042,3.20,p.y)+smoothstep(3.266,3.396,p.y))
 out.y+=smoothstep(3.894,4.463,p.z)*.222/1.121
 var inside=smoothstep(-6.514,-6.199,p.x)*(1.-smoothstep(-3.672,-3.393,p.x))
 if inside>0. and p.z<3.426:
  var t=clampf(p.y/.16975,0.,20.)
  var u=maxf(0.,t-10.)
  var s=minf(t,10.)
  var a=s*.1
  var b=u*.1
  var bend=.031*a+.969*smoothstep(.265,.831,a)
  var stair=Vector3(-7.43+1.534*bend-1.93*b,.791+3.488*a+.126*sin(a*PI)+1.48571*b,7.062-.119*s-.0637*u)
  stair.x+=clampf(p.x-(-4.105 if t>10. else -5.743),-.27,.27)*.41
  out=out.lerp(stair,inside*(1.-smoothstep(2.398,3.408,p.z)))
 out.y=(out.y-5.48)*1.121+5.536
 var zone=(1.-smoothstep(2.246,2.93,absf(p.x)))*(1.-smoothstep(.049,.818,p.y))
 out.y-=.467*zone*smoothstep(.752,1.581,p.z)*(1.-smoothstep(1.862,3.573,p.z))
 return out
