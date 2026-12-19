shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,fog_disabled;
#include "res://season.gdshaderinc"
uniform sampler2D reflecting:hint_screen_texture,repeat_disable,filter_linear;
uniform sampler2D depth_buffer:hint_depth_texture,repeat_disable,filter_nearest;
varying vec3 surface;
void vertex(){surface=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float rain_circle(vec2 at,float t){
 vec2 cell=floor(at);
 vec2 p=fract(at)-.5;
 float id=noise12(cell);
 p+=.29*vec2(sin(id*167.),cos(id*49.));
 float a=fract(t+id*2.);
 float r=length(p);
 float q=r-.325*a;
 return smoothstep(.022,.101,a)*(1.-smoothstep(.39,.987,a))*(1.-smoothstep(.0,.033,abs(q)))*step(.29,id);
}
float reflection(vec3 view,vec3 star,vec2 flow){
 float arc=abs(view.x*star.z-view.z*star.x);
 float d=abs(view.y-star.y);
 float glint=exp(-arc*49.-4.8*d);
 float striation=clamp((flow.y+.189)*3.2,0.,1.);
 return glint*(striation+.154)+.57*exp(-arc*13.9-12.*d);
}
void fragment(){
 vec3 v=CAMERA_POSITION_WORLD-surface;
 float range=length(v);
 vec3 dir=v/max(range,.01);
 float tick=when;
 vec2 p=surface.xz;
 vec2 a=p*vec2(.88,4.43);
 float broad=velvet_noise(a+vec2(.166*tick,-.45*tick));
 float fine=velvet_noise(a*1.832+vec2(-.248*tick,.725*tick));
 float ruffles=velvet_noise(a*vec2(3.622,5.84)+vec2(.446*tick,.573*tick));
 float spray=mix(0.,velvet_noise(a*6.81+tick*.432)-.5,1.-smoothstep(10.,34.,range));
 vec2 flow=vec2(fine-.5,.57*(broad-.5)+.38*(fine-.5)+.27*(ruffles-.5)+.344*spray);
 float circle=0.;
 if(climate.x>.001){
  circle=(rain_circle(p*1.891,when*.937)+rain_circle(p.yx*2.91+3.758,when*1.191))*climate.x*(1.-smoothstep(13.,37.,range));
  flow.y+=.135*circle;
 }
 float dist_factor=.57+.43*(1.-smoothstep(13.,39.,range));
 vec2 moved=SCREEN_UV+flow*vec2(.0062,.047)*dist_factor*(1.+.23*climate.x);
 float skydepth=texture(depth_buffer,moved).x;
 if(skydepth>FRAGCOORD.z-.000005 || moved.y>.997 || moved.y<.003)moved=SCREEN_UV;
 vec3 image=texture(reflecting,moved).rgb;
 // A second slightly offset ray softens only rippled reflections.
 vec2 b=SCREEN_UV+(moved-SCREEN_UV)*.719;
 vec3 reflection_rgb=mix(image,texture(reflecting,b).rgb,.29);
 float fresnel=pow(1.-clamp(dir.y,0.,1.),2.814);
 vec3 lake=vec3(.048,.222,.278)*climate.x+vec3(.022,.434,.528)*climate.y+vec3(.014,.064,.133)*climate.z+vec3(.086,.159,.326)*climate.w+vec3(.176,.34,.352)*murk();
 float depth=mix(.701,1.05,smoothstep(-18.,-7.,surface.z));
 vec3 tint=lake*(.851+flow.y*.18+.219*broad)*depth;
 float near_bank=1.-smoothstep(7.9,14.4,-surface.z);
 tint+=climate.y*near_bank*(.21+.31*broad)*vec3(.177,.492,.34);
 vec3 color=mix(tint,reflection_rgb,.189+.49*fresnel);
 color+=.018*vec3(.187,.371,.413)*(1.+flow.y);
 vec3 sun=reflect(-dir,vec3(0.,1.,0.));
 float spark=pow(max(.0,ruffles-.381),3.136)*max(0.,fine-.344);
 color+=vec3(1.,.964,.851)*spark*climate.y*2.25;
 color+=climate.z*vec3(.77,.937,1.35)*reflection(sun,moon_dir(),flow)*.892;
 color+=climate.w*vec3(1.,.425,.154)*reflection(sun,dusk_dir(),flow)*.828;
 color+=climate.y*vec3(1.,.914,.651)*reflection(sun,sun_dir(),flow)*.638;
 vec3 light=normalize(vec3(-8.38,6.37,-32.15)-CAMERA_POSITION_WORLD);
 color+=(1.-climate.y)*vec3(1.32,.553,.139)*reflection(sun,light,flow)*.641*smoothstep(-34.,-28.,surface.z);
 color+=circle*vec3(.266,.279,.318);
 float line=smoothstep(.216,.398,flow.y)*(1.-smoothstep(18.,52.,range));
 color+=(.226+.354*climate.y)*line*vec3(.825,.926,1.);
 // Contact under the hull, planks and piles. Keep the ripples in lake space.
 vec2 boat=p-vec2(1.71,-12.256);
 vec2 hull=vec2(dot(boat,vec2(.93358,.35837)),dot(boat,vec2(-.35837,.93358)));
 float oval=length((hull+.012*flow)/vec2(1.395,.408));
 float keel=1.-smoothstep(.701,1.387,oval);
 float wash=1.-smoothstep(.007,.069,abs(oval-1.0-flow.y*.051));
 vec2 pier=p-vec2(4.103,-10.711);
 vec2 deck=vec2(dot(pier,vec2(.99506,-.09932)),dot(pier,vec2(.09932,.99506)));
 float shade=1.-smoothstep(-.27,.54,length(max(abs(deck)-vec2(.942,3.74),vec2(0.)))-.117);
 vec2 pile=vec2(abs(deck.x)-1.,deck.y-(-3.55+clamp(round((deck.y+3.55)/1.76),0.,4.)*1.76));
 float wave=length(pile)+flow.y*.073;
 color*=1.-.53*keel;
 color*=1.-.406*shade-.32*(1.-smoothstep(.086,.286,wave));
 color+=vec3(.32,.529,.532)*(wash+.525*(1.-smoothstep(.012,.06,abs(wave-.205))))*(.23+.517*fine)*(.884-.373*climate.z);
 ALBEDO=mix(color,horizon()*.689,.29*(1.-exp(-.022*range))+.2*murk());
 ALPHA=1.;
}
