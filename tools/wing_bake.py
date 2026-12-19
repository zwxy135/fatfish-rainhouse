"""Rebuild changed batches only. Preserve the original furniture and its lighting."""
import sys,time,struct,json
from pathlib import Path
import numpy as np
import house,shapes
root=Path(__file__).resolve().parents[1]
def room():
 for fn in (house.structure,house.stair,house.hall,house.bathroom,house.rest,house.kitchen,house.games,house.study,house.closet,house.nursery,house.bedroom,house.atelier):
  fn()
def geometry_only():
 result=dict(groups=list(shapes.parts),coll=shapes.coll,actions=shapes.actions,windows=shapes.windows_data,clocks=shapes.clocks,house=True)
 (root/'src/house.json').write_text(json.dumps(result,indent=1),encoding='utf8')
def same(tag):
 path=root/'src'/(tag+'.dat')
 if not path.exists():return False
 with path.open('rb') as f:
  nv,ni=struct.unpack('<II',f.read(8))
  if nv!=sum(len(p)for p,*_ in shapes.parts[tag]):return False
  for p,*_ in shapes.parts[tag]:
   if not np.array_equal(np.fromfile(f,'<f4',p.size).reshape(p.shape),p):return False
 return True
def render(tag,samples):
 target=shapes.parts[tag]
 pos=np.vstack([p for p,*_ in target])
 norm=np.vstack([n for _,n,*_ in target])
 clr=np.vstack([c for _,_,c,*_ in target])
 allfaces=[];obstructors=[];offset=0
 for p,_,_,faces,cast in target:
  allfaces.append(faces+offset)
  if cast:obstructors.append(faces+offset)
  offset+=len(p)
 others=[]
 low=pos.min(0)-1.62
 high=pos.max(0)+1.62
 for k,geo in shapes.parts.items():
  if k==tag:continue
  for p,_,_,faces,cast in geo:
   if cast and np.all(p.min(0)<=high) and np.all(p.max(0)>=low):
    others.append(p);obstructors.append(faces+offset);offset+=len(p)
 # The raytracer normally visits every vertex. Give it only this subset of query points.
 import ctypes as ct,os,light
 x=np.vstack([pos,*others,pos[-1:]])
 tris=np.vstack(obstructors).astype('i')
 src=np.ascontiguousarray(light.sources,dtype='f')
 out=np.zeros((len(pos),4),'f')
 with os.add_dll_directory(str(light.folder)):
  emb=ct.CDLL(str(light.folder/'embree4.dll'))
  dll=ct.CDLL(str(root/'build'/'light.dll'))
  ptr=lambda a:ct.c_void_p(a.ctypes.data)
  rc=dll.bake_region(len(pos),ptr(x),ptr(norm),len(tris),ptr(tris),ptr(out),samples,len(src),ptr(src),len(x)-1)
  assert rc==0
 lines=np.vstack(allfaces).astype('<i4')
 assert np.isfinite(out).all()
 keys=np.ascontiguousarray(np.round(np.c_[pos*1600,norm*1500]).astype('i2')).view('V12').ravel()
 _,inv=np.unique(keys,return_inverse=True)
 inv=inv.ravel()
 counts=np.bincount(inv)
 for j in range(4):out[:,j]=(np.bincount(inv,weights=out[:,j])/counts)[inv]
 with open(root/'src'/(tag+'.dat'),'wb') as fp:
  fp.write(struct.pack('<II',len(pos),lines.size))
  for buf in [pos,norm,clr,out,lines]:fp.write(buf.tobytes())
 print('Wrote',tag,len(pos),len(lines),samples,flush=True)
if __name__=='__main__':
 room()
 geometry_only()
 sel=sys.argv[2:] or [k for k in shapes.parts if not same(k)]
 print('Changed groups',sel,flush=True)
 if '--check' not in sys.argv:
  for k in sel:render(k,int(sys.argv[1]))
