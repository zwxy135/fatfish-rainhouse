#include <windows.h>
#include <cmath>
#include <thread>
#include <atomic>
#include <vector>
#include <cstdio>
#include <algorithm>
using namespace std;
struct Vec {
 float x,y,z;
 Vec operator+(Vec b)const{return {x+b.x,y+b.y,z+b.z};}
 Vec operator-(Vec b)const{return {x-b.x,y-b.y,z-b.z};}
 Vec operator*(float s)const{return {x*s,y*s,z*s};}
 float dot(Vec b)const{return x*b.x+y*b.y+z*b.z;}
 float len()const{return sqrtf(dot(*this));}
 Vec unit()const{return *this*(1.f/max(.0000001f,len()));}
};
struct alignas(16) Ray { Vec pos;float nearT; Vec dir;float time;float farT;unsigned mask,id,flags; };
using ptr=void*;
#define proc(R,N,...) auto N=(R(*)(__VA_ARGS__))GetProcAddress(lib,#N);if(!N)return -1
extern "C" __declspec(dllexport) int bake_region(int count,Vec* p,Vec* n,int nf,int* tris,float* dest,int quality,int nl,float *lights,int nv){
 HMODULE lib=GetModuleHandleW(L"embree4.dll");
 proc(ptr,rtcNewDevice,const char*);proc(ptr,rtcNewScene,ptr);proc(ptr,rtcNewGeometry,ptr,int);
 proc(void,rtcSetSharedGeometryBuffer,ptr,int,unsigned,unsigned,ptr,size_t,size_t,size_t);
 proc(void,rtcCommitGeometry,ptr);proc(unsigned,rtcAttachGeometry,ptr,ptr);proc(void,rtcCommitScene,ptr);
 proc(void,rtcReleaseGeometry,ptr);proc(void,rtcReleaseScene,ptr);proc(void,rtcReleaseDevice,ptr);
 proc(int,rtcGetDeviceError,ptr);proc(void,rtcOccluded1,ptr,Ray*,ptr);
 ptr dev=rtcNewDevice("threads=6"), scene=rtcNewScene(dev), geo=rtcNewGeometry(dev,0);
 rtcSetSharedGeometryBuffer(geo,1,0,0x9003,p,0,12,nv);
 rtcSetSharedGeometryBuffer(geo,0,0,0x5003,tris,0,12,nf);
 rtcCommitGeometry(geo);rtcAttachGeometry(scene,geo);rtcReleaseGeometry(geo);rtcCommitScene(scene);
 int err=rtcGetDeviceError(dev);if(err)return err;
 atomic<int> q(0);
 auto task=[&](){
  unsigned seed=125;
  auto rng=[&](){seed=seed*1664525u+1013904223u;return (seed>>8)*(1.f/16777216);};
  auto unit=[&](){float z=2*rng()-1, t=6.2831853f*rng(),r=sqrtf(max(0.f,1-z*z));return Vec{r*cosf(t),z,r*sinf(t)};};
  for(;;){
   int idx=q.fetch_add(256);if(idx>=count)break;
   for(int i=idx;i<min(count,idx+256);i++){
    seed=2157233u*(1+i);Vec normal=n[i],start=p[i]+normal*.0044f;
    auto visible=[&](Vec d,float dist){Ray r{start,.00025f,d,0,dist,~0u,0,0};rtcOccluded1(scene,&r,nullptr);return r.farT>0.f;};
    float ao=0;
    for(int j=0;j<quality;j++){Vec d=(unit()+normal).unit();float v=rng();ao+=visible(d,.047f+v*v*2.31f);}
    dest[4*i]=ao/quality;
    Vec sun=Vec{-.529f,.695f,.483f}.unit();
    float outside=0,sky=0;
    for(int j=0;j<max(4,quality/2);j++){
      Vec v=(sun+unit()*.085f).unit();
      outside+=visible(v,143.f)?1.f:0.f;
      Vec b=(Vec{.001f,1.f,0.f}+unit()*.204f).unit();
      sky+=visible(b,15.f)?1.f:0.f;
    }
    dest[4*i+1]=outside/max(4,quality/2);
    dest[4*i+3]=sky/max(4,quality/2);
    auto light=[&](Vec at,float radius,float power,int samples,float sy=1,float sz=1){
      Vec delta=at-start;float len=delta.len();
      if(normal.dot(delta)<-radius)return 0.f;
      float lit=0;
      for(int j=0;j<samples;j++){
        Vec u=unit()*radius;u.y*=sy;u.z*=sz;
        Vec dir=delta+u;float distance=dir.len();dir=dir.unit();
        float nd=normal.dot(dir);
        if(nd>0&&visible(dir,distance-.003f))lit+=nd;
      }
      return power*lit/(samples*(1.f+len*len));
    };
    int s=max(2,quality/4);
    for(int j=0;j<nl;j++){
     float* a=lights+6*j;Vec pt{a[0],a[1],a[2]};
     int channel=(int)a[3];
     Vec delta=pt-start;float r2=delta.dot(delta);
     if(r2>25.f||abs(delta.y)>3.15f||normal.dot(delta)<-a[4])continue;
     float range=min(1.f,(25.f-r2)*.1f);
     dest[4*i+channel]+=light(pt,a[4],a[5]*range, max(2,int(s*min(1.f,5.f/(1.f+r2)))),channel==3?.53f:.72f,channel==3?.015f:1.f);
    }
   }
  }
 };
 vector<thread> jobs;for(int j=0;j<6;j++)jobs.emplace_back(task);for(auto&x:jobs)x.join();
 rtcReleaseScene(scene);rtcReleaseDevice(dev);return 0;
}


extern "C" __declspec(dllexport) int bake(int count,Vec* p,Vec* n,int nf,int* tris,float* dest,int quality,int nl,float *lights){
 return bake_region(count,p,n,nf,tris,dest,quality,nl,lights,count);
}
