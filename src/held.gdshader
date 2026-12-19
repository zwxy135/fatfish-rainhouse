shader_type spatial;
#include "res://diorama.gdshaderinc"
render_mode unshaded,cull_disabled;
#include "res://inside.gdshaderinc"
uniform vec2 circuits=vec2(1.);
uniform vec3 place;
uniform mat3 turn=mat3(1.);
uniform float size_k=1.;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 norm;
varying vec3 tint;
varying vec3 p;
varying flat float matcode;
void vertex(){
 matcode=round(COLOR.a*255.);
 tint=pow(COLOR.rgb,vec3(2.18));
 p=VERTEX;
 vec3 point=place+turn*VERTEX*size_k;
 world=(MODEL_MATRIX*vec4(point,1.)).xyz;
 norm=normalize(MODEL_NORMAL_MATRIX*turn*NORMAL);
 if(showcase){
  vec3 anchor=MODEL_MATRIX[3].xyz;
  vec3 dp=dollstage(anchor)+(world-anchor)*2.953;
  float steps=smoothstep(-6.621,-6.405,anchor.x)*(1.-smoothstep(-3.465,-3.235,anchor.x));
  dp.z+=8.71*max(steps,smoothstep(1.678,2.314,anchor.z));
  float dining=(1.-smoothstep(2.391,2.928,abs(anchor.x)))*(1.-smoothstep(2.979,3.32,anchor.y));
  dp.z+=5.813*dining*smoothstep(-1.699,-1.147,anchor.z);
  POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(dp,1.);
 }else POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
}
void fragment(){
 vec3 n=normalize(norm);
 vec3 v=showcase?vec3(0.,0.,1.):normalize(CAMERA_POSITION_WORLD-world);
 vec3 cell=grid_point(world);
 vec4 a=light_at(cell,0.)*circuits.x+light_at(cell,1.)*circuits.y;
 vec4 sky=light_at(cell,2.);
 vec3 reflected=bounce(cell,vec3(circuits,1.));
 float lamp=dot(circuits,vec2(.67,.33));
 float f=clamp(.47+.52*dot(n,a.xyz)/(.04+a.w),0.,1.);
 float cloth=texture(grain,p.xy*1.88+p.z*vec2(.33,1.75)).r-.5;
 vec3 flux=vec3(.116,.146,.212)+vec3(.453,.402,.371)*lamp;
 flux+=vec3(1.089,.947,.766)*(.112+.704*f*f)*a.w/(.75+a.w);
 flux+=.507*reflected+sky.w/(.42+sky.w)*vec3(.163,.227,.434);
 flux*=.944+.108*n.y;
 if(!soft_light)flux=mix(vec3(.142,.176,.293),vec3(.806,.764,.701)+vec3(.492,.38,.27)*dot(n,normalize(vec3(-.41,.91,.28))),lamp);
 float sheen=pow(1.-clamp(abs(dot(n,v)),0.,1.),2.5);
 vec3 base=tint*(1.+cloth*(matcode==2.?.118:.045));
 vec3 col=base*flux+sqrt(max(base,vec3(.002)))*flux*sheen*.167;
 if(matcode==4.)col+=.135*flux*pow(clamp(abs(dot(n,normalize(v+vec3(.14,.45,.19)))),0.,1.),19.);
 ALBEDO=clamp(col,vec3(.0001),vec3(2.1));
}
