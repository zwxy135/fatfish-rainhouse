// Rain, sunlight, night, snowy dusk. The remainder is mist.
uniform vec4 climate=vec4(1.,0.,0.,0.);
uniform float when=0.;
const float surface_y=-.620;
float murk(){return clamp(1.-dot(climate,vec4(1.)),0.,1.);}
float noise12(vec2 coord){
 vec3 a=fract(vec3(coord.xyx)*vec3(.10747,.11469,.13787));
 a+=dot(a,a.yzx+19.193);
 return fract((a.x+a.y)*a.z);
}
float velvet_noise(vec2 p){
 vec2 f=fract(p);
 f=f*f*(3.-2.*f);
 vec2 i=floor(p);
 return mix(mix(noise12(i),noise12(i+vec2(1.,0.)),f.x),mix(noise12(i+vec2(0.,1.)),noise12(i+vec2(1.,1.)),f.x),f.y);
}
float fractal(vec2 p){
 mat2 twist=mat2(vec2(1.66,1.213),vec2(-1.213,1.66));
 return velvet_noise(p)*.52+velvet_noise(p*twist+1.78)*.264+velvet_noise(p*twist*twist+3.57)*.149+velvet_noise(p*twist*twist*twist+.91)*.067;
}
vec3 moon_dir(){return normalize(vec3(.216,.272,-1.));}
vec3 sun_dir(){return normalize(vec3(.462,.352,-1.));}
vec3 dusk_dir(){return normalize(vec3(.139,.124,-1.));}
vec3 horizon(){
 return vec3(.268,.413,.524)*climate.x+vec3(.423,.745,1.132)*climate.y+vec3(.014,.056,.164)*climate.z+vec3(.678,.325,.406)*climate.w+vec3(.656,.763,.765)*murk();
}
vec3 lake_air(vec3 col,vec3 p,float d){
 float v=climate.x*.0138+climate.y*.00315+climate.z*.0062+climate.w*.0081+murk()*.039;
 float low=.39+.61*exp(-max(p.y-.1,.0)*.164);
 float k=v*max(d-6.,0.)*(.661+.349*low);
 float mist=.62*climate.x+murk();
 if(mist>.005){
  float fogbank=velvet_noise(p.xz*.091+vec2(when*.0167,.025));
  k+=max(d-11.,0.)*mist*low*(.001+fogbank*.013);
 }
 vec3 tint=horizon()*(.465+.086*climate.y+.311*murk());
 tint+=vec3(.036,.019,.012)*climate.w*exp(-abs(p.x*.024));
 return mix(col,tint,clamp(1.-exp(-k),0.,.989));
}
