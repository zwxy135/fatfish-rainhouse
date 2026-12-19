from interior import *
def arcblock(x,y,z,w,h,d,r,c,k=3):
 # One fabric block with a continuous curved opening and round front bevel.
 # The inner and outer contours have corresponding samples around the arch.
 with at((x,y,z)):
  W=w*.5
  bevel=min(.059,w*.055,d*.128)
  b=bevel*1.49
  center=max(.061,.725*h-r)
  lo=np.c_[-W*np.ones(16),np.linspace(.0,center,16)]
  up=np.c_[-W*np.ones(13),np.linspace(center,h-b,13)]
  a=np.linspace(pi,pi/2,16)
  arc=np.c_[-W+b+b*np.cos(a),h-b+b*np.sin(a)]
  top=np.c_[np.linspace(-W+b,0.,24),h*np.ones(24)]
  left=np.concatenate([lo[:-1],up[:-1],arc[:-1],top])
  outer=np.r_[left,left[:-1][::-1]*[-1.,1.]]
  radial=unit(outer-[0.,center])
  inner=np.stack([r*np.where(outer[:,1]<center,np.sign(outer[:,0]),radial[:,0]),np.where(outer[:,1]<center,outer[:,1],center+r*radial[:,1])],axis=-1)
  def perpendicular(arr):
   dirs=unit(np.gradient(arr,axis=0))
   return np.c_[-dirs[:,1],dirs[:,0]]
  on=perpendicular(outer)
  inn=-perpendicular(inner)
  z0=d*.5
  for s in [-1.,1.]:
   r1=outer-bevel*on;r2=inner-bevel*inn
   line=np.linspace(.0,1.,17)[None,:,None]
   xy=r1[:,None,:]*(1.-line)+r2[:,None,:]*line
   v=np.concatenate([xy,np.full((*xy.shape[:2],1),s*z0)],axis=-1)
   ns=np.zeros_like(v);ns[:,:,2]=s
   surface(v,ns,c,k)
   for path,n in [(outer,on),(inner,inn)]:
    t=np.linspace(0.,pi*.5,11)[None,:,None]
    xy=path[:,None,:]+bevel*(np.cos(t)-1.)*n[:,None,:]
    zz=(z0-bevel+bevel*np.sin(t))*s+np.zeros_like(xy[:,:,:1])
    v=np.concatenate([xy,zz],-1)
    nn=np.concatenate([np.cos(t)*n[:,None,:],s*np.sin(t)+np.zeros_like(zz)],-1)
    surface(v,nn,c,k)
  for path,n in [(outer,on),(inner,inn)]:
   z=np.linspace(-z0+bevel,z0-bevel,23)
   v=np.zeros((len(n),len(z),3));v[:,:,:2]=path[:,None,:];v[:,:,2]=z
   nn=np.zeros_like(v);nn[:,:,:2]=n[:,None,:]
   surface(v,nn,c,k)
  for s in [-1,1]:
   box((s*(W+r)*.5,.022,0),(W-r,.044,d),c,.02,k)
def castle():
 # Wide central tunnel, smaller blue play arch on the left and one top turret.
 for s in [-1,1]:
  for j in range(2):
   box((s*1.742,.286+j*.553,0),(.569,.554,.713),(paper,sky)[int(s>0)^j],.076,3,.065,6)
  box((s*1.164,.297,0),(.579,.584,.731),paper,.071,3,.062,5)
 arcblock(0,.007,0,1.79,1.728,.818,.412,'ffdfb9')
 arcblock(-1.16,.008,.459,.735,.645,.538,.181,'7397bb')
 box((-1.164,.857,0),(.557,.565,.716),sea,.065,3)
 box((-1.157,1.431,0),(.573,.585,.719),sky,.066,3)
 box((-1.158,2.001,0),(.554,.561,.719),paper,.066,3)
 for j,c in enumerate([sky,paper]):
  box((1.166,.851+.566*j,0),(.566,.557,.726),c,.064,3,.057,5)
 with at((.489,1.734,0)):
  arcblock(0,0,0,1.145,.598,.765,.193,'668cb8')
  # One soft, peaked block, with a rolled bottom edge and a rounded tip.
  profile=[(.072,.531),(.516,.531),(.573,.542),(.628,.569),(.644,.599),(.645,.629),(.621,.671)]
  profile+=[(.621*(1.-u)+.058*u,.671+.736*u)for u in np.linspace(.041,1.,27)]
  profile+=[(.046,1.416),(.024,1.426),(.001,1.433)]
  phase,i=np.meshgrid(np.linspace(0.,pi*2.,119),np.arange(len(profile)))
  sx=np.sin(phase);cz=np.cos(phase)
  ray=(np.abs(sx)**12+np.abs(cz)**12)**(-1./12.)
  r,yy=A(profile).T
  v=np.stack([ray*sx*r[i],yy[i],ray*cz*r[i]*.873],-1)
  n=unit(np.cross(np.gradient(v,axis=1),np.gradient(v,axis=0)))
  surface(v,n,"ffdfae",2)
def beacon(x,y,z):
 with at((x,y,z)):
  box((0,0,0),(.251,.276,.064),aqua,.031,4)
  with at(cast=False):
   box((0,0,.041),(.219,.225,.036),'80f9fd',.017,12)
  light((0,0,.144),3,.171,2.206)
def miniature_uniform(x,y,z,angle=0,ivory=False):
 # These ornaments share one cut, with a single inside-out uniform on the middle hanger.
 with at((x,y,z),(0,angle,0)):
  shade="365783" if not ivory else "ffe9cb"
  trim="ffedcf" if not ivory else "3e6595"
  p=[(.135,-.561),(.176,-.554),(.174,-.521),(.144,-.401),(.102,-.306),(.123,-.163),(.128,-.132),(.092,-.111),(.051,-.103),(.05,-.146)]
  t,f=np.meshgrid(np.linspace(0,2*pi,67),np.linspace(0,len(p)-1,51))
  r=np.interp(f,np.arange(len(p)),A(p)[:,0])
  yy=np.interp(f,np.arange(len(p)),A(p)[:,1])
  r*=1.+.083*np.cos(t*8)*np.clip((-yy-.319)*5,0,1)
  v=np.stack([np.sin(t)*r*1.15,yy,np.cos(t)*r*.689],-1)
  n=unit(np.cross(np.gradient(v,axis=1),np.gradient(v,axis=0)))
  surface(v,n,shade,2)
  ball((0,-.309,.009),(.276,.036,.172),trim,2,34,17,.484)
  for s in [-1,1]:
   with at((s*.144,-.181,.003),(0,0,s*24)):
    ball((0,0,0),(.112,.151,.164),shade,2,20,15,.705)
    cylinder((0,-.068,0),.058,.015,trim,2)
   with at((s*.051,-.157,.074),(0,0,s*37)):ball((0,0,0),(.051,.143,.039),trim,2,19,12,.678)
   with at((s*.026,-.192,.091),(0,0,s*18)):ball((0,0,0),(.055,.051,.031),navy,2,16,10,.648)
  ball((0,-.192,.11),(.024,.023,.014),gold,4)
  for h in [-.254,-.231]:ball((0,h,.081),(.014,.013,.014),gold,4)
  # A little embroidered hem follows the pleats.
  a=np.linspace(0,pi*2,89)
  radii=(1.+.083*np.cos(a*8))*.176
  tube(np.stack([np.sin(a)*radii*1.15,-.532+0.*a,np.cos(a)*radii*.69],-1),.004,'e5b974',2,7,Y)
def petals(x,y,z):
 with at((x,y,z)):
  rod((0,0,0),(0,-.455,0),.02,tea)
  cylinder((0,-.448,0),.066,.055,honey,1)
  light((0,-.763,0),1,.193,2.784)
  with at(cast=False):
   for j in range(9):
    with at((0,0,0),(0,j*40,0)):
     with at((0,-.576,.173),(-44,0,0)):
      ball((0,0,0),(.198,.349,.084),'ffd48f',5,22,12,.759)
   ball((0,-.642,0),(.338,.189,.338),paper,5,28,16)


def softmat(x,z,w,d,c,bar):
 # Oval cotton mat with a rounded edge and a fine double line of stitching.
 with at((x,.016,z)):
  ball((0,-.006,0),(w,.028,d),tint(c,.82),2,94,25,.96)
  ring_pts=lambda a,b,h:[(a*.5*cos(t),h,b*.5*sin(t)) for t in np.linspace(0,pi*2,112)]
  tube(ring_pts(w-.037,d-.037,-.001),.015,tint(c,.907),2,11,Y)
  tt,rr=np.meshgrid(np.linspace(0,2*pi,112),np.linspace(0,1,43))
  vert=np.stack([rr*np.cos(tt)*(w-.038)*.5,.013*(1-.195*rr**7),rr*np.sin(tt)*(d-.038)*.5],-1)
  normal=vert*0.;normal[:,:,1]=1
  surface(vert,normal,c,2)
  for size in [.191,.262]:
   tube(ring_pts(w-size,d-size,.013),.0048,bar,2,6,Y)
from whale_plush import blue_whale
