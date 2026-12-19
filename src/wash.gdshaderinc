float paper(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
vec3 pigments(vec3 paint,vec3 draft,vec2 uv,float ink_progress,float ink_seed,bool ink_has_image){
  float grain=(paper(floor(uv*722.2))-.5)*(1.-smoothstep(.001,.006,fwidth(uv.y)));
  float strokes=sin(12.*uv.x+ink_seed)*.035+sin(34.*uv.x+10.*uv.y)*.013;
  float edge=.012*grain+.004*sin(189.*uv.x);
  float field=.71*length((uv-vec2(.46,.63))*vec2(1.08,.96))+.39*(1.-uv.y);
  float wet=smoothstep(-.052,.013,ink_progress*1.187-.163-field+strokes+edge);
  float detail=smoothstep(-.056,.135,ink_progress*1.257-.308-field+.69*strokes+edge);
  vec3 linen=vec3(1.,.894,.719);
  if(ink_has_image){
   float base=smoothstep(0.,.064,ink_progress);
   vec3 wash=mix(linen,draft,.377+.623*wet);
   vec3 painter=mix(wash,paint,detail);
   painter=mix(painter,paint,smoothstep(.808,.992,ink_progress));
   linen=mix(linen,painter,base);
  }else{
   // Only light practice strokes while the offline image is being prepared.
   // Never save these marks or substitute them for a finished image.
   vec2 d=uv-vec2(.463+.052*cos(ink_seed),.604);
   float daub=length(d*vec2(1.26,2.09))+strokes+edge;
   float trace=1.-smoothstep(.002,.007,abs(daub-.26));
   float shade=(1.-smoothstep(.241,.267,daub))*.14+.244*trace;
   linen=mix(linen,vec3(.205,.331,.519),shade*smoothstep(.0,.078,ink_progress));
  }
  return linen*(.997+.069*grain)+.004;
}
