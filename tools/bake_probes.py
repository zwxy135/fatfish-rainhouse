"""Bake directional lamp transfer and one diffuse bounce into a small 3D light field."""
from pathlib import Path
import json, ctypes as ct, numpy as np, os
import house,shapes,light
root=Path(__file__).resolve().parents[1]
def geometry():
 for fn in (house.structure,house.stair,house.hall,house.bathroom,house.rest,house.kitchen,house.games,house.study,house.closet,house.nursery,house.bedroom,house.atelier):
  fn()
 pcs=[];tris=[];mats=[];start=0
 assert list(shapes.parts)==json.loads((root/'src/house.json').read_text())['groups']
 for tag,part in shapes.parts.items():
  src=root/'src'/(tag+'.dat')
  with open(src,'rb') as f:
   nv,ni=np.fromfile(f,'<u4',2)
   v=np.fromfile(f,'f',3*nv).reshape(-1,3)
   f.seek(12*nv,1)
   col=np.fromfile(f,'B',4*nv).reshape(-1,4)
   lum=np.fromfile(f,'f',4*nv).reshape(-1,4)
  p=0
  for pts,n,c,ix,cast in part:
   assert np.max(abs(v[p:p+len(pts)]-pts))<1.e-4,tag
   if cast: tris.append(ix+p+start)
   p+=len(pts)
  assert p==nv
  pcs.append(v)
  mats.append(np.c_[(col[:,:3]/255)**2.18,lum,col[:,3]])
  start+=nv
 return np.concatenate(pcs),np.concatenate(tris).astype('i'),np.ascontiguousarray(np.concatenate(mats),'f'),np.asarray(light.sources,'f')
def run():
 v,tris,mat,lamps=geometry()
 x0,y0,z0=-16.5,0.,-2.75
 nz,ny,nx=31,28,130
 zz,yy,xx=np.mgrid[0:nz,0:ny,0:nx]
 at=np.c_[x0+xx.ravel()*.25,y0+yy.ravel()*.25,z0+zz.ravel()*.25].astype('f')
 data=np.zeros((len(at),6,4),'f')
 samples=320
 print('Mesh, occluder triangles, lights, probes',len(v),len(tris),len(lamps),len(at),flush=True)
 with os.add_dll_directory(str(light.folder)):
  emb=ct.CDLL(str(light.folder/'embree4.dll'))
  dll=ct.CDLL(str(root/'build/probes.dll'))
  buf=lambda a:ct.c_void_p(a.ctypes.data)
  v=np.vstack([v,v[-1:]]).astype('f',order='C')
  res=dll.trace_grid(len(v)-1,buf(v),len(tris),buf(tris),buf(mat),len(lamps),buf(lamps),len(at),buf(at),samples,buf(data))
  assert res==0,res
 assert np.isfinite(data).all()
 grid=data.reshape(nz,ny,nx,6,4)
 conf=np.clip((grid[:,:,:,3,3]-.40)*2.4,0.,1.)[:,:,:,None,None]
 # In-solid probes borrow only from neighbours with enough front-facing returns.
 def blur(a):
  for i in range(3):
   a=.58*a+.21*(a.take(np.maximum(0,np.arange(a.shape[i])-1),axis=i)+a.take(np.minimum(a.shape[i]-1,np.arange(a.shape[i])+1),axis=i))
  return a
 den=blur(conf)
 b=blur(grid*conf)/np.maximum(den,.001)
 grid=b+(grid-b)*conf*np.array([.58,.46,.56,.29,.29,.26],dtype='f')[None,None,None,:,None]
 grid=grid.transpose(0,1,3,2,4).reshape(nz,ny,nx*6,4)
 out=root/'src/lightgrid.dat'
 grid.astype('<f2').tofile(out)
 cfg={'grid':[nx,ny,nz],'voxel':.25,'origin':[x0,y0,z0],'bands':['pendant','small','sky','pendant bounce','small bounce','sky bounce'],'sources':lamps.tolist(),'directions':samples}
 (root/'build/probes.json').write_text(json.dumps(cfg,indent=1))
 for name,x,y,z in [('living',-1,.37,1.8),('table',.15,.87,-.06),('hall',-4,.37,3.5),('steps',-5.75,1.025,1.45),('lamp',-5.75,1.75,.5),('window',.36,1.02,-2.06),('bedroom',7,4.31,1.74),('crib',-1.33,4.27,-1.78),('desk',-14,4.31,-1.39)]:
  a=grid[round((z-z0)*4),round(y*4)].reshape(6,nx,4)[:,round((x-x0)*4)]
  print(name,'key energy',a[:3,3].round(3),'bounce',a[3:,:3].mean(1).round(3),'valid',round(float(a[-1,3]),3))
if __name__=='__main__':run()
