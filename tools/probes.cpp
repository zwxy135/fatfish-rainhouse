// Offline transfer for moving plush dolls. Coordinates are those of the navigable house.
// The three circuits are stored separately for real-time light switches.
#include "light.cpp"
struct alignas(16) Hit { Vec Ng; float u,v; unsigned prim,geom,inst[8]; };
struct alignas(16) Query {Ray ray; Hit hit;};
struct Material {Vec albedo;float ambient;float bright[3];float kind;};
struct V4 {Vec v;float a;};
extern "C" __declspec(dllexport) int trace_grid(int nv,Vec *p,int nf,int* tris,Material* mat,int nl,float *sources,int nr,Vec* at,int samples,V4* output) {
 HMODULE lib=GetModuleHandleW(L"embree4.dll");
 proc(ptr,rtcNewDevice,const char*);proc(ptr,rtcNewScene,ptr);proc(ptr,rtcNewGeometry,ptr,int);
 proc(void,rtcSetSharedGeometryBuffer,ptr,int,unsigned,unsigned,ptr,size_t,size_t,size_t);
 proc(void,rtcCommitGeometry,ptr);proc(unsigned,rtcAttachGeometry,ptr,ptr);proc(void,rtcCommitScene,ptr);
 proc(void,rtcReleaseGeometry,ptr);proc(void,rtcReleaseScene,ptr);proc(void,rtcReleaseDevice,ptr);
 proc(int,rtcGetDeviceError,ptr);proc(void,rtcOccluded1,ptr,Ray*,ptr);proc(void,rtcIntersect1,ptr,Query*,ptr);
 ptr dev=rtcNewDevice("threads=6"),scene=rtcNewScene(dev),geo=rtcNewGeometry(dev,0);
 rtcSetSharedGeometryBuffer(geo,1,0,0x9003,p,0,12,nv);
 rtcSetSharedGeometryBuffer(geo,0,0,0x5003,tris,0,12,nf);
 rtcCommitGeometry(geo);rtcAttachGeometry(scene,geo);rtcReleaseGeometry(geo);rtcCommitScene(scene);
 int err=rtcGetDeviceError(dev);if(err)return err;
 atomic<int> start(0);
 auto task=[&](){
  for(;;){
   int a=start.fetch_add(64);if(a>=nr)break;
   for(int i=a;i<min(a+64,nr);i++){
    V4* out=output+i*6;Vec o=at[i];
    for(int j=0;j<nl;j++){
     float *s=sources+6*j;int circuit=int(s[3])-1;
     Vec q{s[0],s[1],s[2]},v=q-o;float d2=v.dot(v);
     if(d2>25.f||fabsf(v.y)>3.15f)continue;
     float power=s[5]*min(1.f,(25.f-d2)*.1f)/(1.f+d2);
     int taps=circuit==2?48:24;
     for(int k=0;k<taps;k++){
      float t=6.2831853f*k*.618033989f, y=2.f*(k+.5f)/taps-1.f,r=sqrtf(1-y*y);
      Vec dir=v+Vec{r*cosf(t),y*(circuit==2?.53f:.72f),r*sinf(t)*(circuit==2?.015f:1.f)}*s[4];
      float len=dir.len();dir=dir.unit();
      Ray ray{o,.002f,dir,0.f,max(.002f,len-.007f),~0u,0,0};
      rtcOccluded1(scene,&ray,nullptr);
      if(ray.farT>0.f){
       out[circuit].v=out[circuit].v+dir*(power/taps);
       out[circuit].a+=power/taps;
      }
     }
    }
    int valid=0;
    for(int j=0;j<samples;j++){
     float y=(j+.5f)*2.f/samples-1.f, r=sqrtf(1.f-y*y);
     float t=2.39996323f*j+(i%31)*.3917f;
     Vec d{r*cosf(t),y,r*sinf(t)};
     Query h{{o,.004f,d,0.f,6.3f,~0u,0,0},{}};
     h.hit.geom=~0u;h.hit.inst[0]=~0u;rtcIntersect1(scene,&h,nullptr);
     if(h.hit.geom==~0u){valid++;continue;}
     if(h.hit.prim>=unsigned(nf))continue;
     // Faces in the game are clockwise. Ignore samples inside walls.
     if(h.hit.Ng.dot(d)<0.f)continue;
     valid++;
     auto *ix=tris+h.hit.prim*3;
     auto &m=mat[ix[0]],&n=mat[ix[1]],&p2=mat[ix[2]];
     float f=h.hit.u,g=h.hit.v,e=1.f-f-g;
     float open=clamp(e*m.ambient+f*n.ambient+g*p2.ambient,0.f,1.f);
     float factor=(.245f+.755f*open*open)*min(1.f,(6.3f-h.ray.farT)*.5f);
     Vec col=m.albedo*.8f+Vec{.2f,.2f,.2f};
     for(int k=0;k<3;k++){
      float raw=e*m.bright[k]+f*n.bright[k]+g*p2.bright[k];
      float emit=(m.kind==5.f&&k==0)||(m.kind==6.f&&k==1)?2.f:0.f;
      float x=min(3.f,raw*factor+emit);
      out[k+3].v=out[k+3].v+col*x;
     }
    }
    for(int k=3;k<6;k++){
     out[k].a=float(valid)/samples;
     out[k].v=out[k].v*(1.f/max(1,valid));
    }
   }
  }
 };
 vector<thread> jobs;for(int j=0;j<6;j++)jobs.emplace_back(task);for(auto &t:jobs)t.join();
 int last=rtcGetDeviceError(dev);rtcReleaseScene(scene);rtcReleaseDevice(dev);return last;
}
