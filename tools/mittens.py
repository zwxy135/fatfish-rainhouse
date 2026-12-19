"""Soft knitted player hands. One reversible mesh, Y along the forearm."""
from shapes import *
# A smoothly flared sleeve followed by a folded, ribbed cuff.
def knit(profile,color,code,nr=36):
 a,j=np.meshgrid(np.linspace(0,pi*2,12*nr+1),np.arange(len(profile)))
 r,h,rib=A(profile).T
 lobe=.00098*np.cos(a*nr)+.00028*np.cos(a*nr*2)
 radius=r[j]+rib[j]*lobe
 p=np.stack([np.sin(a)*radius,h[j],np.cos(a)*radius],-1)
 norm=unit(np.cross(np.gradient(p,axis=1),np.gradient(p,axis=0)))
 norm[:,0]=norm[:,-1]=unit(norm[:,0]+norm[:,-1])
 surface(p,norm,color,code)
knit([(.156,-.646,0),(.155,-.582,0),(.156,-.46,0),(.149,-.36,0),(.144,-.31,0),(.145,-.26,0),(.149,-.225,0),(.143,-.182,0),(.131,-.159,0),(.113,-.139,0),(.10,-.115,0),(.082,-.082,0)],'3e507e',2,8)
knit([(.108,-.165,0),(.123,-.165,.3),(.131,-.161,.6),(.137,-.152,.85),(.139,-.141,1.),(.139,-.116,1.2),(.135,-.091,1.3),(.131,-.065,1.12),(.128,-.047,.78),(.124,-.041,.48),(.118,-.036,.24),(.112,-.032,.08),(.091,-.031,0),(.078,-.041,0)],'495d8c',3,37)
with at((.0,.048,.0),(0.,0.,10.)):
 ball((0.,0.,0.),(.201,.323,.193),'ffdbbb',1,54,42,.919)
 with at((-.061,.067,.046),(8.,-12.,21.)):
  ball((.0,.0,.0),(.093,.179,.094),'ffdcbd',1,40,26,.949)
# Keep both soft hands the same volume across different grips.
verts=[];normals=[];tags=[];idx=[];off=0
for v,n,c,f,_ in parts['room']:
 verts.append(v);normals.append(n);tags.append(c);idx.append(f+off);off+=len(v)
with open(base/'src'/'toy_mitten.dat','wb') as f:
 f.write(struct.pack('<II',off,3*sum(map(len,idx))))
 for block in [verts,normals,tags,idx]:f.write(np.vstack(block).tobytes())
 print('mitten',off,sum(map(len,idx)))
