"""Local migration of the unlit front-ornament batch without rebaking the whole room.
Run on a P8 front.dat backup. New full builds create this shape directly via house.hall().
"""
from pathlib import Path
import numpy as np, struct, json
import shapes,house,light
root=Path(__file__).resolve().parents[1]
with shapes.at((2.589,.615,.272),(1.,14.,-4.),tag='p8',cast=False):house.whale(.763)
old=np.vstack([v for v,*_ in shapes.parts['p8']])
with (root/'build'/'front_p8.dat').open('rb') as fp:
 n,i=struct.unpack('<II',fp.read(8))
 def part(c,d):return np.fromfile(fp,dtype=d,count=c*n).reshape(n,c)
 p=part(3,'<f4');norm=part(3,'<f4');tint=part(4,'u1');transfer=part(4,'<f4')
 faces=np.fromfile(fp,'<i4',i).reshape(-1,3)
k=int(np.linalg.norm(p-old[0],axis=1).argmin())
assert np.array_equal(p[k:k+len(old)],old)
with shapes.at((2.484,.56,.272),(0,14,1),tag="toy"):
 with shapes.scaled(.542,.61,.543):house.blue_whale()
with shapes.at(tag='seat'):
 shapes.cylinder((2.589,.194,.272),.43,.395,'efdaca',2,.413,36,.072)
 shapes.box((3.18,1.64,.3),(.112,3.25,5.9),'ffdfcd',step=.35)
 shapes.box((0,-.08,.0),(6.8,.16,7.),'ffdfcd',step=.35)
pts=[];ns=[];clrs=[];tris=[];occluders=[];off=0
for label in ['toy','seat']:
 for v,t,c,f,cast in shapes.parts[label]:
  pts.append(v);ns.append(t);clrs.append(c)
  if label=='toy':tris.append(f+off)
  if cast:occluders.append(f+off)
  off+=len(v)
 if label=='toy':count=off
v=np.vstack(pts);t=np.vstack(ns);c=np.vstack(clrs)
light.sources[:]=json.loads((root/'build'/'probes.json').read_text('utf8'))['sources']
b=light.bake(v,t,np.vstack(occluders),384)[:count]
assert np.isfinite(b).all()
def splice(a,val):return np.vstack([a[:k],val[:count],a[k+len(old):]])
inside=(faces>=k)&(faces<k+len(old))
assert np.all(inside.all(1)==inside.any(1))
oldfaces=faces[~inside.all(1)].copy()
oldfaces[oldfaces>=k+len(old)]+=count-len(old)
idx=np.vstack([oldfaces,np.vstack(tris)+k]).astype('<i4')
total=len(p)+count-len(old)
assert idx.max()<total
with (root/'src'/'front.dat').open('wb') as fp:
 fp.write(struct.pack('<II',total,idx.size))
 for data in [splice(p,v),splice(norm,t),splice(tint,c),splice(transfer,b),idx]:fp.write(data.tobytes())
print('whale pouf',v[:count].min(0),v[:count].max(0),total,idx.size//3)
