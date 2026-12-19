shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
uniform sampler2D nap: repeat_enable, filter_linear_mipmap;
uniform float front=0.;
uniform float lamp=1.;
uniform float grip=1.;
uniform float hand=1.;
varying vec3 p;
varying vec3 N;
varying vec3 tint;
varying flat float kind;
void vertex(){
 p=VERTEX;
 kind=round(COLOR.a*255.);
 tint=pow(COLOR.rgb,vec3(2.2));
 vec3 shape=vec3(hand,1.,1.);
 vec3 point=shape*VERTEX;
 point.x+=hand*smoothstep(.0,.31,-VERTEX.y)*.044;
 vec4 v=MODELVIEW_MATRIX*vec4(point,1.);
 // The glove and the folded cuff keep their dimensions. The far end
 // of the knitted sleeve continues out of frame toward the elbow.
 if(kind==2. && VERTEX.y<-.26){
  vec3 hem=(MODELVIEW_MATRIX*vec4(0.,-.646,.0,1.)).xyz;
  float extra=max(0.,hem.y-hem.z/max(.01,PROJECTION_MATRIX[1][1])+.173);
  v.xyz+=vec3(.377*hand,-1.,.106)*extra*smoothstep(.258,.633,-VERTEX.y);
 }
 N=normalize(mat3(MODELVIEW_MATRIX)*(NORMAL*shape));
 POSITION=PROJECTION_MATRIX*v;
 POSITION.z=mix(POSITION.z,.64*POSITION.w+.23*POSITION.z,front);
}
void fragment(){
 vec3 n=normalize(N);
 vec2 uv=p.xy+p.z*vec2(.446,.635);
 float wool=texture(nap,uv*8.39).r-.476;
 float thread=texture(grain,uv*3.8).r-.49;
 float oblique=abs(n.z);
 float v=pow(1.-min(oblique,1.),2.68);
 float top=clamp(.518+dot(n,normalize(vec3(-.39,.75,.45)))*.481,.0,1.);
 vec3 light=vec3(.122,.175,.263)+lamp*(vec3(.498,.439,.396)+vec3(.562,.491,.435)*top);
 float shade=1.-.35*exp(-2401.*(p.y+.034)*(p.y+.034));
 if(kind==1.){
  // Contact under the pleated skirt, including the hidden thumbs.
  float press=1.-smoothstep(-.069,.061,p.x);
  shade*=1.-.43*grip*press*smoothstep(-.069,.128,p.y);
  shade*=1.-.142*smoothstep(.027,.15,p.y);
 }else if(kind==2.)shade*=.724+.276*smoothstep(.0,.107,-p.y-.158);
 float fibers=.989+.431*wool+.354*thread;
 // Small V stitches travelling along the cuff and the length of the sleeve.
 vec2 yarn=vec2(atan(p.x,p.z)*5.889,p.y*88.91);
 float blend=1.-smoothstep(.212,1.,max(length(dFdx(yarn)),length(dFdy(yarn))));
 vec2 stitch=fract(yarn)-.5;
 float line=cos(6.2832*(yarn.y-.829*abs(stitch.x)));
 float rib=cos(yarn.x*6.2832);
 fibers*=1.+blend*(kind==1.?.061:.189)*(.557*line+.773*rib-.272*line*rib);
 if(kind==3.)fibers*=.931;
 vec3 base=tint*shade*light*max(.669,fibers);
 ALBEDO=base+sqrt(base)*v*.198;
}
