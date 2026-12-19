"""Small parametric furniture workshop. Right-handed coordinates, Y up, metres."""
import math, numpy as np, random, struct, json, sys, time
from pathlib import Path
from contextlib import contextmanager
from math import pi,cos,sin,sqrt,radians
from light import bake,base,sources
windows_data=[];clocks=[]
def light(p,channel,radius,power):
 sources.append([*(O+R@p),channel,radius,power])
def window(p,w,h):
 windows_data.append([*(O+R@p),w,h])
 light(p,3,w*.36,1.56)
def clock(p):clocks.append((O+R@p).tolist())
A=np.asarray
rng=random.Random(724)
rand=rng.uniform
choice=rng.choice
X,Y,Z=np.eye(3)
def unit(v):
 return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-12)
def rot(x=0,y=0,z=0):
 a,b,c=np.deg2rad([x,y,z])
 return A([[cos(b),0,sin(b)],[0,1,0],[-sin(b),0,cos(b)]])@A([[1,0,0],[0,cos(a),-sin(a)],[0,sin(a),cos(a)]])@A([[cos(c),-sin(c),0],[sin(c),cos(c),0],[0,0,1]])
O=np.zeros(3);R=np.eye(3);group='room';shadow=True
parts={};coll=[];actions=[]
@contextmanager
def at(offset=(0,0,0),angles=(0,0,0),tag=None,cast=None):
 global O,R,group,shadow
 old=O,R,group,shadow
 O=O+R@offset;R=R@rot(*angles)
 if tag!=None:group=tag
 if cast!=None:shadow=cast
 try:yield
 finally:O,R,group,shadow=old
@contextmanager
def scaled(x,y,z):
 global R
 old=R
 R=R @ np.diag([x,y,z])
 try:yield
 finally:R=old
def hit(p,d,key=''):
 coll.append([key,*np.round(O+R@p,5).tolist(),*d,round(math.atan2(R[0,2],R[2,2]),5)])
def action(key,p,r):
 actions.append([key,*np.round(O+R@p,5).tolist(),r])
def rgb(c):
 return A(list(bytes.fromhex(c)))/255 if isinstance(c,str) else A(c)
def tint(c,m):return np.clip(rgb(c)*m,0,1)
def surface(v,n,c,k=0):
 # Regular patch, derive winding per triangle, including mirrored parts.
 H,W=v.shape[:2]
 v=v.reshape(-1,3)@R.T+O;n=unit(n.reshape(-1,3)@R.T)
 ii=np.arange(H*W,dtype='i').reshape(H,W)[:-1,:-1].ravel()
 t=(ii[:,None]+[0,1,W,1,W+1,W]).reshape(-1,3)
 a,b,d=(v[t[:,j]] for j in range(3))
 cross=np.cross(b-a,d-a)
 inv=np.einsum('ij,ij->i',cross,n[t[:,0]]+n[t[:,1]]+n[t[:,2]])>0
 t[inv]=t[inv,::-1]
 t=t[np.linalg.norm(cross,axis=1)>1e-12]
 col=np.empty((len(v),4),dtype='u1');col[:,:3]=np.round(rgb(c)*255);col[:,3]=k
 parts.setdefault(group,[]).append((v.astype('f'),n.astype('f'),col,t.astype('i'),shadow))
def box(p,d,c,r=.015,k=0,step=.11,seg=3):
 h=A(d)*.5;r=min(r,min(h)*.98);core=h-r
 def axis(a):
  b=core[a];cnt=max(1,math.ceil(2*b/step))
  return np.r_[np.linspace(-h[a],-b,seg+1)[:-1],np.linspace(-b,b,cnt+1),np.linspace(b,h[a],seg+1)[1:]]
 axes=[axis(a) for a in range(3)]
 for i in range(3):
  j,l=(i+1)%3,(i+2)%3
  a,b=np.meshgrid(axes[j],axes[l])
  q=np.empty((*a.shape,3));q[:,:,j]=a;q[:,:,l]=b
  for s in (1,-1):
   q[:,:,i]=s*h[i];w=np.clip(q,-core,core)
   n=unit(q-w)
   surface(p+w+r*n,n,c,k)
def ball(p,d,c,k=0,u=18,v=10,exp=1):
 h=A(d)*.5;ang,lat=np.meshgrid(np.linspace(0,pi*2,u+1),np.linspace(-pi/2,pi/2,v+1))
 def powr(a,e):return np.sign(a)*np.abs(a)**e
 def gen(e):
  a=powr(np.cos(lat),e);return np.stack((a*powr(np.sin(ang),e),powr(np.sin(lat),e),a*powr(np.cos(ang),e)),axis=-1)
 surface(p+gen(exp)*h,gen(2-exp)/h,c,k)
def lathe(p,profile,c,k=0,sides=24):
 a,h=np.meshgrid(np.linspace(0,pi*2,sides+1),np.arange(len(profile)))
 r,y=A(profile).T
 x=np.sin(a);z=np.cos(a)
 dr,dy=unit(np.diff(A(profile),axis=0)).T
 def avg(q):return np.r_[q[0],(q[1:]+q[:-1])/2,q[-1]]
 surface(p+np.stack([x*r[h],y[h],z*r[h]],-1),np.stack([x*avg(dy)[h],-avg(dr)[h],z*avg(dy)[h]],-1),c,k)
def cylinder(p,r,h,c,k=0,r2=None,sides=20,bevel=.005):
 a=r2 if r2 is not None else r;z=min(r*.4,a*.4,h*.33,bevel);b=h/2
 pr=[(0,-b),(r-z,-b),(r-.25*z,-b+.22*z),(r,-b+z)]+[(r+(a-r)*i/5,(-b+z)*(1-2*i/5)) for i in range(1,5) if h>.2]+[(a,b-z),(a-.25*z,b-.22*z),(a-z,b),(0,b)]
 lathe(p,pr,c,k,sides)
def rod(a,b,r,c,k=0,r2=None,sides=12):
 v=A(b)-a;h=np.linalg.norm(v)
 with at((A(a)+b)*.5,(math.degrees(math.acos(np.clip(v[1]/h,-1,1))),math.degrees(math.atan2(v[0],v[2])),0)):
  cylinder((0,0,0),r,h,c,k,r2,sides)
def tube(pts,r,c,k=0,sides=8,guide=Y):
 pts=A(pts);t=unit(np.gradient(pts,axis=0));a=unit(np.cross(t,guide));b=np.cross(t,a)
 theta=np.linspace(0,2*pi,sides+1)[None,:,None]
 norm=a[:,None,:]*np.cos(theta)+b[:,None,:]*np.sin(theta)
 surface(pts[:,None,:]+norm*A(r).reshape(-1,1,1),norm,c,k)
def ring(p,r,s,c,k=0,seg=32):
 tube([p+A([r*sin(a),0,r*cos(a)])for a in np.linspace(0,pi*2,seg+1)],s,c,k)
def curve(a,b,c,d,count=22):
 t=np.linspace(0,1,count)[:,None];return (1-t)**3*a+3*(1-t)**2*t*b+3*(1-t)*t*t*c+t**3*d
def bake_room(q,outname="house.json"):
 geo=[];start=0;info=[]
 for key,objects in parts.items():
  cnt=sum(len(v) for v,*_ in objects)
  print(key,cnt,flush=True)
  info.append((key,start,cnt,sum(len(item[3])for item in objects)))
  for v,n,c,f,cast in objects:
   geo.append((v,n,c,f+start,cast));start+=len(v)
 p,n,col=[np.concatenate([x[j] for x in geo])for j in range(3)]
 tris=np.concatenate([x[3]for x in geo if x[4]])
 print('Baking',len(p),len(tris),q,flush=True);before=time.monotonic()
 lights=bake(p,n,tris,q)
 print('Finished in',time.monotonic()-before,lights.min(0),lights.max(0),flush=True)
 faces=np.concatenate([x[3] for x in geo]);idx=0
 # Keep shared borders continuous by using one lighting sample per coincident normal.
 keys=np.ascontiguousarray(np.round(np.c_[p*1600,n*1500]).astype('i2')).view('V12').ravel()
 _,inv=np.unique(keys,return_inverse=True)
 ct=np.bincount(inv)
 for a in range(4):lights[:,a]=(np.bincount(inv,weights=lights[:,a])/ct)[inv]
 for key,start,cnt,nf in info:
  sl=slice(start,start+cnt)
  with open(base/'src'/(key+'.dat'),'wb') as fp:
   fp.write(struct.pack('<II',cnt,nf*3))
   for buf in [p[sl],n[sl],col[sl],lights[sl],faces[idx:idx+nf]-start]:fp.write(buf.tobytes())
   idx+=nf
 (base/'src'/outname).write_text(json.dumps(dict(groups=[i[0]for i in info],coll=coll,actions=actions,windows=windows_data,clocks=clocks),indent=1),encoding='utf8')
 print('Total triangles',len(faces),flush=True)
