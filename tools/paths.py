"""Bake a clearance-checked navigation graph from the same collision boxes as the player."""
import numpy as np,json,math
from pathlib import Path
base=Path(__file__).resolve().parents[1]/'src'
data=json.loads((base/'house.json').read_text())
H=3.395
v=[];edges=[];dest=[];corridors=[]
for j in [0,1]:
 y=j*H
 boxes=[]
 for key,x,t,z,w,h,d,r in data['coll']:
  if t+h*.5<=y+.081 or t-h*.5>=y+.663:continue
  boxes.append((x,z,w/2,d/2,r))
 boxes.append((-4.925,-.18,1.725,2.656,0))
 def valid(q):
  px,pz=q[:,0],q[:,1]
  ok=(px>-16.071)&(px<(9.055 if j else 15.289))&(pz>-2.411)&(pz<4.19)
  for x,z,w,d,r in boxes:
   a=abs((px-x)*math.cos(r)-(pz-z)*math.sin(r))-w
   b=abs((pz-z)*math.cos(r)+(px-x)*math.sin(r))-d
   ok&=np.maximum(a,0)**2+np.maximum(b,0)**2>.297**2
  return ok
 raw=np.array([(x,z) for x in np.arange(-16.,9.09 if j else 15.41,.48)for z in np.arange(-2.31,4.135,.459)])
 raw=raw[valid(raw)]
 start=len(v)
 def emit(key,x,z,pose='idle',yaw=0,up=0,ox=0,oz=0,ground=.01):
  if not valid(np.array([[x,z]]))[0]:raise ValueError((key,x,z))
  dest.append([key,len(v),pose,yaw,[x+ox,y+up,z+oz]])
  v.append([x,y+ground,z])
 if not j:
  emit('meet',-1.094,1.604,'idle',-.53)
  emit('cushion',.176,1.689,'sit',-.26)
  emit('read',-2.173,-1.338,'idle',-2.86)
  emit('table',-1.975,-.062,'idle',1.57)
  emit('watch',2.141,1.294,'sit',2.76)
  emit('bench',.29,-1.49,'sit',0,.637,0,-.525)
  emit('tea',-1.163,-1.368,'sit',0,.637,.678,-.63)
  emit('window',1.755,-1.348,'idle',-2.84)
  emit('bread',-8.874,1.796,'idle',.195)
  emit('cook',-9.822,-1.086,'idle',-2.844)
  emit('fridge',-7.44,-.834,'idle',3.12)
  emit('sink',-12.116,-.561,'idle',3.14)
  emit('small',-14.941,.993,'sleep',0,.677,0,-1.917)
  emit('rug',-15.12,1.891,'sit',.123)
  emit('whale',6.264,1.276,'sit',.22,ground=.032)
  emit('screen',4.598,.515,'sit',3.12,ground=.032)
  emit('toys',8.794,.478,'idle',-2.127)
  emit('play',5.664,1.813,'idle',.06,ground=.032)
  emit('welcome',0.,3.41,'idle',.0,ground=.033)
  emit('gallery',-7.22,3.429,'idle',1.49,ground=.033)
  emit('gamehall',4.29,3.365,'idle',-1.8,ground=.033)
  emit('easel',12.826,1.238,'sit',math.radians(162.5),.336,13.26-.683*math.sin(math.radians(17.5))-12.826,-.238+.683*math.cos(math.radians(17.5))-1.238,ground=.032)
  emit('paintings',14.61,.995,'idle',1.571,ground=.005)
  emit('pigments',14.106,-1.269,'idle',1.44)
  emit('artbooks',10.971,-.648,'idle',-1.31)
  emit('atelier',11.456,1.927,'idle',2.186)
  emit('arthall',11.37,3.497,'idle',-.494,ground=.034)
 else:
  for k in range(8):
   sign=1 if k<4 else -1
   z=[-2.023,-.757,.413,1.679][k%4]
   emit('bed%d'%k,5.585-sign*.658,z,'sleep',sign*1.570796,.646,-sign*1.576,0,ground=.032)
  emit('study',-14.314,.521,'sit',.26,ground=.032)
  emit('notes',-12.336,.658,'sit',-.15,ground=.032)
  emit('books',-13.65,1.681,'idle',-2.412)
  emit('quiet',-11.473,1.475,'idle',-1.99)
  emit('dress',-8.653,-.876,'idle',3.135)
  emit('mirror',-8.454,.524,'idle',1.834,ground=.031)
  emit('wardrobe',-9.65,1.712,'sit',-.2)
  emit('nurse',-1.774,-.356,'idle',3.137,ground=.032)
  emit('stars',-.715,.676,'sit',-.411,ground=.032)
  emit('quietplay',.637,1.689,'sit',.18)
  emit('landing',-.37,3.463,'idle',1.71,ground=.033)
  emit('corridor',-11.017,3.491,'idle',1.53,ground=.033)
  emit('sleepy',5.611,2.673,'idle',3.14)
 corridors.append(len(v))
 v.append([(-5.743,-4.105)[j],y+.029,3.325])
 v.extend([[x,y+.012,z] for x,z in raw])
 pp=np.array(v[start:])[:,[0,2]]
 r=np.linalg.norm(pp[:,None,:]-pp[None,:,:],axis=2)
 ia,ib=np.nonzero(np.triu((r<2.65)&(r>.01),1))
 frac=np.linspace(0,1,24)[None,:,None]
 for k in range(0,len(ia),1000):
  a,b=ia[k:k+1000],ib[k:k+1000]
  samp=pp[a,None,:]*(1-frac)+pp[b,None,:]*frac
  good=valid(samp.reshape(-1,2)).reshape(-1,24).all(axis=1)
  edges.extend((np.stack([a[good],b[good]],1)+start).tolist())
 print(j,len(v),len(edges))
stair=[[ -5.743,0,2.39],[-5.743,H/2,-.49],[-5.743,H/2,-1.273],[-4.105,H/2,-1.273],[-4.105,H/2,-.49],[-4.105,H,2.39]]
ix=[corridors[0]]+list(range(len(v),len(v)+6))+[corridors[1]]
v.extend(stair);edges+=list(zip(ix,ix[1:]))
adj=[[]for _ in v]
for a,b in edges:adj[a].append(b);adj[b].append(a)
q=[0];seen={0}
for i in q:
 for b in adj[i]:
  if b not in seen:q.append(b);seen.add(b)
assert all(d[1] in seen for d in dest)
# Never allow a nearest-point query to land on an isolated decorative pocket.
remap={old:i for i,old in enumerate(sorted(seen))}
v=[v[k] for k in sorted(seen)]
edges=[(remap[a],remap[b]) for a,b in edges if a in seen and b in seen]
for d in dest:d[1]=remap[d[1]]
ix=[remap[i] for i in ix]
print('connected',len(seen),len(v),'destinations',len(dest))
(base/'paths.json').write_text(json.dumps(dict(points=np.round(v,5).tolist(),edges=edges,stops=dest,stair=ix),separators=(',',':')),encoding='utf8')
