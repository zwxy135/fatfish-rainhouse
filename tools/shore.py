"""A small, continuous lakeshore in the coordinates of the house.
Water is at -0.62 m. The back of the house ends at Z = -2.85 m.
All terrain, islands, flowers, boats, pier, trees, rocks, houses and clouds
are procedural meshes. The same geometry serves every window.
"""
from shapes import *
import shapes as S
from shore_bake import daylight
rng.seed(157067)
L=-.62
TOWER=(-8.38,-32.15)
GRASS,STONE,TRUNK,FOLIAGE,PINE,WOOD,CREAM,ROOF,LIT,BLOOM,PEAK,CLOUD,BOAT,STEM,METAL,LEAF,SAND,WINDOW=range(1,19)
def ss(a,b,t):
 u=np.clip((t-a)/(b-a),0,1)
 return u*u*(3.-2.*u)
def coast(x,z):
 basin=29.58*(np.hypot((x-4.75)/48.8,(z+37.85)/29.58)-1)
 basin=basin+.78*np.sin(.288*x+.087*z+1.)+.45*np.sin(.417*x+.591*z)+.18*np.cos(1.14*x+.327*z)
 headland=11.7-np.hypot((x-28)*.85,(z+27)*1.0)
 left=9.-np.hypot(.845*(x+29.),z+26.1)
 isle=4.70-np.hypot((x-TOWER[0])*.884,z-TOWER[1])+.21*np.sin(.792*x+z)+.105*np.cos(x-.786*z)
 return np.maximum(np.maximum(basin,isle),np.maximum(headland+.513*np.sin(.862*z),left+.261*np.sin(x)))
def mountain(x,z):
 r=np.hypot((x-4)*.834,(z+10.)*1.)
 a=np.arctan2(x-4,-10.-z)
 r=r+2.37*np.sin(6.*a)+1.18*np.cos(9.*a-.3)
 valley=.18+.82*ss(.025,.45,np.abs(a-.067))
 n=.4+.268*np.cos(a*8.27+.43)+.152*np.sin(13.*a+1.3)+.098*np.sin(23.*a-1.05)+.041*np.sin(51.*a)
 low=(1.63+3.65*n+1.5*valley+.772*np.sin(x*.156+z*.28)+.217*np.cos(x*.29-z*.186))*np.exp(-np.square((r-61.)/11.6))
 mid=(4.77+7.22*valley+3.546*n+1.091*np.cos(8*a-.17*r)+.52*np.sin(.462*x+.247*z))*np.exp(-np.square((r-82.)/15.4))
 # A leeward ridge with irregular snow caps and a gap above the water.
 crest=13.31+5.24*valley+5.212*n+1.52*np.cos(a*14.+.1)+1.423*np.sin(35.*a+1.3)+.632*np.cos(a*77.-.2*r)+.434*np.sin(.207*r+121*a)
 high=crest*np.exp(-np.abs((r-112.)/19.)**1.19)
 return np.maximum.reduce([low,mid,high])*ss(5.,19.,coast(x,z))
def ground(x,z):
 d=coast(x,z)
 noise=.067*np.sin(2.1*x+.67*z)+.072*np.cos(x*.49-z*.911)+.028*np.cos(x*3.16+z*1.91)
 broad=np.sin(x*.38+np.sin(z*.47))*np.cos(z*.361)+.55*np.sin(.19*x+.611*z)
 value=-.62+.676*np.tanh(d*.43)+.062*np.maximum(d-.34,0.)+.014+ss(-.39,1.4,d)*noise
 value+=ss(1.,8.,d)*(.14+.364*broad)
 value+=.331*np.exp(-np.square((x-TOWER[0])/3.36)-np.square((z-TOWER[1])/2.839))
 value+=(.358+.21*np.sin(x*.43))*np.exp(-np.square((x-25.)/10.)-np.square((z+28.)/9.6))
 value+=mountain(x,z)
 value=np.where(z>-7.16,value+(0.-value)*ss(-7.16,-3.26,z),value)
 value-=.131*ss(-9.,-7.,z)*(1.-ss(-6.7,-3.11,z))*(1.-ss(12.7,26.,np.abs(x-6.)))
 return value
def g(x,z):return float(ground(x,z))
def c(x,z):return float(coast(x,z))
def append(p,n,col,t,cast=True):
 S.parts.setdefault(S.group,[]).append((np.asarray(p,dtype='f'),np.asarray(n,dtype='f'),np.asarray(col,dtype='u1'),np.asarray(t,dtype='i'),cast))
def grid(v,colors,k,up=True):
 H,W=v.shape[:2]
 face_id=np.arange(H*W).reshape(H,W)[:-1,:-1].ravel()
 tri=face_id[:,None]+[0,1,W,1,W+1,W]
 tri=tri.reshape(-1,3)
 normal=unit(np.cross(np.gradient(v,axis=0),np.gradient(v,axis=1)))
 if normal[H//2,W//2,1]<0 and up:
  normal=-normal
  tri=tri[:,::-1]
 rgba=np.empty((H,W,4),'u1')
 rgba[:,:,:3]=np.clip(255*colors,0,255)
 rgba[:,:,3]=k
 append(v.reshape(-1,3),normal.reshape(-1,3),rgba.reshape(-1,4),tri)
def landscape():
 xs=np.unique(np.r_[np.linspace(-178,-56,91),np.linspace(-56.,-21.,105),np.linspace(-21.,32.,493),np.linspace(32.,65.,95),np.linspace(65.,174.,89)])
 zs=np.unique(np.r_[np.linspace(-162.,-78.,116),np.linspace(-78.,-44.,78),np.linspace(-44.,-16.,145),np.linspace(-16.,-2.856,179)])
 x,z=np.meshgrid(xs,zs);y=ground(x,z);d=coast(x,z)
 rock=ss(3.74,11.,y)*ss(27.,68.,-z+.6*np.abs(x))
 moss=.51+.179*np.sin(x*1.61+z*.421)+.099*np.cos(x*3.2-z*2.51)+.189*np.sin(x*.825+np.sin(z*.368)*2.33)
 turf=rgb('64883e')+(rgb('a7bf55')-rgb('64883e'))*moss[...,None]
 turf=turf*(.698+.302*ss(14.,2.,d))[...,None]
 shore=ss(.64,.022,d)[...,None]
 turf=turf*(1.-shore)+rgb('d4bd8f')*shore
 crag=rgb('3a6084')+.139*moss[...,None]
 snow=ss(12.84,15.732,y+1.01*np.sin(x*.54+z*.36)+.787*np.sin(x*.88+z*.66)+.75*np.cos(2.39*x+z*.29))[...,None]
 mts=crag*(1.-snow)+rgb('edf2f4')*snow
 color=turf*(1.-rock[...,None])+mts*rock[...,None]
 grid(np.stack([x,y,z],axis=-1),color,np.where(rock>.496,PEAK,np.where(shore[:,:,0]>.56,SAND,GRASS)))
# Template meshes for natural objects. A few independent lobes break the outline.
def blob(p,d,color,kind,rough=.071,u=9,v=6,exp=.851):
 a,b=np.meshgrid(np.linspace(0.,2.*pi,u+1),np.linspace(-.5*pi,.5*pi,v+1))
 phase=rand(.01,6.)
 def powr(x,p):return np.sign(x)*np.abs(x)**p
 def make(e):
  ring=powr(np.cos(b),e)
  return np.stack([ring*powr(np.sin(a),e),powr(np.sin(b),e),ring*powr(np.cos(a),e)],-1)
 f=1.+rough*(np.sin(3.*a+phase+1.7*b)*.548+.249*np.sin(5.*a-2.*phase+4.*b)+.379*np.cos(2.*a+b*5.7))*np.cos(b)
 q=make(exp)
 q[:,:,0]+=.042*np.sin(2.7*b+phase)
 surface(A(p)+q*(.5*A(d))*f[...,None],unit(make(2.-exp)/A(d)),color,kind)
def pebble(x,y,z,r,small=False):
 shade=choice(['877f80','b7ada4','d9c6a9','8a9089','cdbca8','a89b93','837e80','b39d86'])
 with at((x,y,z),(rand(-22,22),rand(-64,64),rand(-17,17))):
  blob((0,0,0),(r*rand(.81,1.45),r*rand(.49,.94),r*rand(.71,1.3)),shade,STONE,.157,7 if small else 11,5 if small else 7,.739)
def pine(x,y,z,h,far=False):
 stem=h*.027
 col=rgb(choice(['226852','346b4e','437c51','2f735e','376d48','24564b','407452','417653','256558','467a53']))
 count=4 if far else rng.randint(5,7)
 w=rand(.179,.291)
 # Sink each foot below the coarse hillside even on the far side of the lake.
 rod((x,y-.146,z),(x,y+h*(.294 if far else .758),z+.012),stem,'735038' if far else '926349',TRUNK,stem*(.79 if far else .45),5 if far else 7)
 skew=rand(-.052,.052)
 for j in range(count):
  q=j/(count-1)
  a,b=np.meshgrid(np.linspace(0,2*pi,8 if far else 13),np.arange(4 if far else 6))
  phase=rand(0,6.)
  wave=(1+.114*np.sin(a*5+phase)+.065*np.sin(3*a-phase))
  r=w*h*(1.-.612*q)*wave
  y0=y+h*(.104+q*.595)
  h0=h*(.414-.135*q+(.049 if far else 0.))
  profile=A([[.064,.022],[1.,0.],[.678,.28],[.031,1.]] if far else [[.04,.052],[.794,-.014],[1.,.018],[.871,.18],[.445,.501],[.018,1.]])
  radial=r*profile[b,0]
  vert=y0+h0*profile[b,1]+(.033*np.cos(a*4+phase)+.017*np.sin(3.*a-phase))*radial
  vv=np.stack([x+skew*h*q+np.sin(a)*radial,vert,z+np.cos(a)*radial],-1)
  ny=A([-.922,-.21,.575,.989] if far else [-.991,-.625,.074,.587,.551,.999])[b]
  side=np.sqrt(1.-ny*ny)
  nn=np.stack([side*np.sin(a),ny,side*np.cos(a)],-1)
  surface(vv,nn,tint(col,(.91+.244*q)*rand(.935,1.06)),PINE)
def grove(x,y,z,h,front=False):
 r=h*.058
 wood=choice(['6a4032','804c36','664837','976441'])
 drift=rand(-.05,.04)*h
 crown=np.array([x+drift,y+h*.706,z])
 rod((x,y-.07,z),crown,r,wood,TRUNK,.48*r,9)
 col=rgb(choice(['73993b','87af42','96b742','568e58','75a343','9eac43','629d59','96b343','c3b543']))
 for j in range(9 if front else 5):
  a=j*2.405
  delta=h*rand(.235,.424)
  where=crown+A([cos(a)*delta,h*rand(-.116,.158),sin(a)*delta])
  rod((x,y+.36*h,z),where,r*rand(.38,.69),wood,TRUNK,.01*h,7)
  rad=rand(.256,.445)*h
  blob(where,(rad*1.35,rad,rad*1.08),tint(col,rand(.941,1.14)),FOLIAGE,.134,12 if front else 9,8 if front else 5)
 blob(crown+A([0,.171*h,0]),(.581*h,.492*h,.602*h),tint(col,1.142),FOLIAGE,.122,14,8)
def forest():
 for j in range(3790):
  x=rand(-78.,79.);z=rand(-88.,-13.)
  d=c(x,z)
  if d<.73 or d>29.2:continue
  y=g(x,z)
  if (x+8.38)**2+(z+32.15)**2<40:continue
  if x>13. and x<32. and z< -19. and z> -35.:continue
  if z>-19 and -20<x<29:continue
  h=rand(2.1,5.467)
  if j%9==0 and z>-47:grove(x,y,z,h*.81)
  else:pine(x,y-.321,z,h,z< -49. or abs(x)>38.)
 for j in range(96):
  x=rand(14,36) if j%2 else rand(-35,-15)
  z=rand(-42,-19)
  if c(x,z)<.646 or (x>14 and x<30 and z> -31):continue
  y=g(x,z);h=rand(2.4,5.82)
  if j%3==0:grove(x,y,z,h*.855)
  else:pine(x,y,z,h)
 for x,z,h in [(-5.42,-6.64,4.81),(7.31,-5.05,3.53),(17.84,-6.56,5.615),(-14.34,-9.72,6.65),(24.68,-8.17,4.21),(-17.65,-10.8,5.63)]:
  grove(x,g(x,z),z,h,True)
def boulders():
 for j in range(74):
  ang=j*2.*pi/74
  x=TOWER[0]+5.053*sin(ang)+rand(-.39,.29)
  z=TOWER[1]+4.65*cos(ang)+rand(-.33,.36)
  pebble(x,g(x,z)+.07,z,rand(.51,1.478))
 for j in range(1720):
  x=rand(-45.,55.);z=rand(-67,-6.)
  k=c(x,z)
  if abs(k)>.836:continue
  y=g(x,z)
  pebble(x,y,z,rand(.49,1.686) if z< -16 else rand(.12,.42))
 for j in range(280):
  x=rand(-12.,23.)
  if abs(x-4.05)<1.46:continue
  z=rand(-12.7,-5.23)
  if abs(c(x,z))>.712:continue
  pebble(x,g(x,z),z,rand(.133,.638),True)

def tower():
 x,z=TOWER
 y0=g(x,z)-.244
 ink='35505e';rust='bb4938';red='d05b39';cream='f4e6c8';rim='eacf9f'
 with at((x,y0,z),(0,12,0)):
  cylinder((0,.136,0),1.438,.543,'a59587',STONE,1.367,34,.064)
  cylinder((0,.363,0),1.373,.221,rim,CREAM,None,38,.04)
  cylinder((0,2.622,0),1.25,4.654,cream,CREAM,.823,44,.041)
  for height,r in [(4.783,.887),(4.898,.94),(4.956,1.083),(5.094,1.269)]:
   cylinder((0,height,0),r,.154,rust if height>5. else rim,ROOF if height>5. else CREAM,None,34,.028)
  for j in range(18):
   with at((0,0,0),(0,j*20,0)):
    rod((0,5.093,1.164),(0,5.726,1.164),.024,ink,METAL,None,7)
  for y in [5.415,5.735]:ring((0,y,0),1.164,.027,ink,METAL,36)
  cylinder((0,5.241,0),.781,.284,red,ROOF,None,24,.026)
  cylinder((0,5.847,0),.681,1.029,'ffdc92',LIT,None,22,.039)
  light((0,5.795,1.025),2,.419,2.41)
  for j in range(8):
   with at((0,0,0),(0,j*45,0)):
    cylinder((0,5.853,.691),.054,1.094,ink,METAL,None,8)
  cylinder((0,6.419,0),.94,.151,rust,ROOF,None,28,.036)
  lathe((0,6.431,0),[(0,0),(.953,0.),(.964,.071),(.941,.104),(.68,.223),(.192,.666),(.104,.813),(.0,.855)],red,ROOF,30)
  rod((0,7.135,0),(0,7.726,0),.04,ink,METAL,None,9)
  ball((0,7.612,0),(.19,.184,.187),'efab53',METAL,11,6)
  for j,(height,angle) in enumerate([(1.734,-54.),(2.826,18.),(4.12,-18.),(3.47,72.),(1.452,50.)]):
   r=1.256-(height-.338)*.092
   with at((0,0,0),(0,angle,0)):
    with at((0,height,r),(-5.,0.,0.)):
     box((0.,0.,0.),(.345,.546,.129),ink,.038,METAL,.36,1)
     box((0.,0.,.073),(.211,.406,.042),'edb26d',.016,WINDOW,.29,1)
  with at((0,.88,1.205),(-5.,0.,0.)):
   box((0,0,0),(.681,1.001,.171),rust,.072,ROOF,.23,2)
   ball((0,.443,.0),(.677,.483,.169),rust,ROOF)
   box((0.,0.,.082),(.552,.942,.066),ink,.031,WOOD,.235,1)
   ball((0.,.387,.085),(.551,.361,.078),ink,WOOD)
   ball((.18,-.033,.13),(.061,.064,.048),'f7be5c',METAL,9,6)
   box((0.,-.461,.123),(.718,.141,.767),rim,.029,STONE,.248,1)
   box((0.,-.62,.368),(.793,.192,.765),'b79a74',.035,STONE,.23,1)
  for j in range(14):
   a=rand(0,2.*pi)
   r=rand(2.21,3.72)
   x0=r*sin(a);z0=r*.85*cos(a)
   if abs(x0)<1.4 and z0>0:continue
   blob((x0,-.229,z0),(1.53,rand(.71,1.95),1.334),choice(['95a538','92aa41','77a13f','9cb54c']),FOLIAGE,.144,12,6)
 for dx,dz,h in [(2.27,-1.524,3.61),(3.071,-.621,2.681),(-2.861,-1.01,2.823),(-3.276,-.712,1.71)]:
  pine(x+dx,g(x+dx,z+dz),z+dz,h)
def cottage(x,z,scale,angle,roof):
 ground0=g(x,z)
 timber='81503b';rim='e5ac73';honey='c68b5a'
 with at((x,ground0-.04,z),(0,angle,0)):
  with scaled(scale,scale,scale):
   box((0,-.287,0),(4.21,.812,3.36),'938878',.071,STONE,.65,2)
   box((0,1.096,0),(4.02,2.12,3.25),honey,.037,WOOD,.444,1)
   for j in range(8):box((0,.169+j*.26,0),(4.033,.245,3.282),tint(honey,rand(.91,1.06)),.021,WOOD,.679,1)
   with at((0,2.11,0),(0,0,45)):box((0,0,0),(2.806,2.806,3.21),timber,.021,WOOD,.54,1)
   for s in [-1,1]:
    with at((s*1.12,3.053,0),(0,0,-s*44)):
     box((0.,0.,0.),(3.298,.212,4.113),timber,.043,WOOD,.422,2)
     for j in range(8):
      box(((j-3.5)*.419,.115,.0),(.465,.126,4.09),tint(roof,rand(.901,1.097)),.041,ROOF,.54,2)
     box((0.,.013,2.064),(3.374,.262,.129),rim,.034,WOOD,.64,2)
    for end in [-1,1]:box((s*1.996,1.,end*1.599),(.163,2.3,.173),timber,.012,WOOD,.38,1)
   box((1.168,3.43,-.406),(.53,1.96,.633),'b77656',.048,STONE,.335,1)
   box((1.168,4.39,-.406),(.618,.178,.744),'745348',.041,STONE,.37,1)
   for xx,yy,zz,a in [(1.261,1.102,1.673,0),(-1.261,1.102,1.673,0),(0.,2.875,1.673,0),(-2.029,1.153,.45,-90),(-2.029,1.153,-.781,-90)]:
    with at((xx,yy,zz),(0,a,0)):
     box((0,0,0),(.864,1.023,.166),timber,.034,WOOD,.29,1)
     box((0,0,.098),(.714,.842,.039),'ffcb78',.014,WINDOW,.33,1)
     for w,h in [(.052,.875),(.734,.045)]:box((0,0,.123),(w,h,.04),timber,.01,WOOD,.33,1)
     box((0,-.494,.141),(.983,.111,.156),rim,.021,WOOD,.52,1)
     light((0,0,.335),2,.311,.963)
   box((0,.82,1.695),(.839,1.652,.154),'4c6260',.047,WOOD,.337,2)
   box((0,1.24,1.782),(.44,.366,.034),'ffc881',.013,WINDOW,.21,1)
   box((0,1.849,1.938),(1.134,.163,.853),roof,.039,ROOF,.3,2)
   for j in range(3):
    box((0,.039-.143*j,1.936+.298*j),(1.191,.217,.523),honey,.031,WOOD,.34,1)
def lantern(x,y,z,size=1.):
 dark='704939'
 with at((x,y,z)):
  with scaled(size,size,size):
   cylinder((0,.04,0),.141,.078,dark,METAL,.128,14,.014)
   cylinder((0,.173,0),.09,.236,'ffe5a5',LIT,.104,12,.012)
   for j in range(4):
    with at((0.,0,0),(0,90*j+42,0)):rod((0,.066,.09),(0,.28,.103),.009,dark,METAL,None,6)
   cylinder((0,.309,0),.167,.045,dark,METAL,.16,14,.01)
   cylinder((0,.357,0),.153,.069,'b97838',METAL,.052,13,.007)
   ball((0,.406,0),(.073,.084,.076),dark,METAL,8,4)
   light((0,.174,0),2,.171,1.58)
def harbor():
 # Accessible path and pier with shallow steps, individually rounded planks and mooring rope.
 dark='85523a'
 honey='c78953'
 with at((4.103,-.221,-10.711),(0,5.7,0)):
  for j in range(25):
   with at((0,rand(-.012,.012),3.55-j*.301),(0,rand(-.91,.85),rand(-.37,.37))):
    box((0.,0.,0.),(2.04+rand(-.045,.052),.147,.295),tint(honey,rand(.884,1.064)),.025,WOOD,.283,2)
    for s in [-1,1]:cylinder((s*.752,.074,0),.024,.008,'665048',METAL,None,7)
  for s in [-1,1]:
   box((.779*s,-.141,0),(.185,.231,7.56),dark,.027,WOOD,.576,1)
   for j in range(5):
    z=-3.55+j*1.76
    x=1.*s
    cylinder((x,-.334,z),.121,1.983,dark,WOOD,.116,12,.012)
    cylinder((x,.67,z),.133,.071,'d3a36f',WOOD,None,14,.018)
    for m in range(3):ring((x,.437+.037*m,z),.12,.021,'d9c19b',WOOD,14)
    if j and not (s<0 and j in [1,2]):
     tube(curve((x,.487,z),(x,.024,z-.52),(x,.04,z-1.19),(x,.455,z-1.76),13),.022,'ddbd8a',WOOD,6,Z)
    if (j==0 or j==3):lantern(x,.705,z,1.357)
 for j in range(14):
  z=-3.102-j*.297
  for s in [-1,1]:
   x=3.632+.589*np.sin((z+4.74)*-.578)+s*.36+rand(-.061,.061)
   y=g(x,z)
   with at((x,y+.021,z),(rand(-6,6),rand(-9,9),rand(-6,6))):
    blob((0,0,0),(rand(.616,.735),.152,rand(.317,.413)),choice(['e2bc90','cfa57f','cea983','c69068']),STONE,.057,10,6,.534)
def little_boat():
 # A real open hull, inside ribs, seat planks and a paddle. The entire boat
 # moves rigidly with the lake surface and has the same movement in reflection.
 with at((1.71,L+.028,-12.256),(0,-21.,0),tag='skiff'):
  for side in [-1,1]:
   a,b=np.meshgrid(np.linspace(-1,1,27),np.linspace(0,1,6))
   x=a*(1.367+.136*b)
   w=.486*np.power(np.clip(1.-a*a,0,1),.694)
   y=-.173+b*.458+np.abs(a)**3*.167
   z=side*w*(.579+.421*np.sqrt(b))
   q=np.stack([x,y,z],-1)
   n=unit(np.cross(np.gradient(q,axis=1),np.gradient(q,axis=0)))*side
   surface(q,n,'bb4832',BOAT)
   surface(q-n*.032,-n,'c98358',WOOD)
   tube(q[-1],.044,'e7bf89',WOOD,8,Y)
   tube(q[-2],.017,'f1d3b0',CREAM,7,Y)
  blob((0,-.039,0),(2.631,.168,.707),'995937',WOOD,.018,22,6)
  for x in [-.91,-.134,.679]:
   box((x,.182,0),(.199,.086,.836*np.sqrt(1.-(x/1.45)**2)),'e2a362',.017,WOOD,.191,2)
  with at((.1,.336,.091),(2.,9.,0.)):
   rod((-1.,0,0),(.997,0,0),.029,'ffcf81',WOOD,None,9)
   blob((.942,0,0),(.473,.062,.152),'ab6442',WOOD,.017,9,5,.62)

def daisy(x,y,z,scale=1.):
 with at((x,y,z),(rand(2,37),rand(-68,68),rand(-31,31))):
  r=scale
  for j in range(7):
   a=2*pi*j/7.
   with at((sin(a)*.614*r,.04*r,cos(a)*.614*r),(rand(-.3,2.6),j*360./7.,0)):
    ball((0,0,0),(.529*r,.338*r,1.008*r),'fff8de',BLOOM,8,5)
  ball((0,.186*r,0),(.79*r,.402*r,.798*r),'ffbe22',BLOOM,8,4)
def lily():
 for i in range(36):
  x=choice([rand(-5.3,-.04),rand(7.69,10.917),rand(13.522,16.498)])
  z=rand(-12.27,-9.62)
  if c(x,z)>-.21:continue
  rr=rand(.16,.346)
  with at((x,L+.022,z),(0,rand(-176,168),0)):
   a,b=np.meshgrid(np.linspace(.251,2*pi-.193,18),np.linspace(0.,rr,4))
   vv=np.stack([np.cos(a)*b,.037*b*b+.009*np.sin(4.*a)*b/rr,np.sin(a)*b],-1)
   surface(vv,Y+np.zeros_like(vv),choice(['5f9346','79a450','6d9748','54975c']),LEAF)
   if i%3:continue
   for j in range(10):
    with at((0,.021,0.),(-12 if j<6 else -36,j*72.,0)):
     ball((0,0,rr*.27),(rr*.267,rr*.197,rr*.697),choice(['fff1da','ffded9','fff4f2']),BLOOM,8,4)
   ball((0,.075,0),(.127,.087,.127),'ffbc26',BLOOM,7,4)
def tundra():
 # Blade patches are curved, two-sided, and individually coloured.
 total=3900
 gen=np.random.default_rng(63383)
 x=gen.uniform(-12.2,25.,total);z=gen.uniform(-11.49,-3.14,total)
 y=ground(x,z)
 walk=3.632+.589*np.sin((z+4.74)*-.578)
 ok=(np.abs(x-walk)>.906)&(y>L-.079)
 x=x[ok];y=y[ok];z=z[ok]
 m=len(x)*6
 a=gen.uniform(0,pi*2,(m,1))
 h=gen.uniform(.086,.277,(m,1))*np.repeat(gen.uniform(.452,1.058,len(x)),6)[:,None]
 w=h*gen.uniform(.061,.156,(m,1))
 pivot=np.repeat(np.stack([x,y-.028,z],1),6,0)
 side=np.stack([np.cos(a),a*0.,np.sin(a)],2)
 axis=np.stack([np.sin(a),a*0.,-np.cos(a)],2)
 u=np.array([[0.,0.,.65,.65,1.]])
 k=np.array([[-1,1,-.82,.82,0.]])
 points=pivot[:,None,:]+side*((w*k)[:,:,None])+(h*u)[:,:,None]*Y+axis*((h*(.144+.85*u**1.6))[:,:,None])
 norms=unit(axis*.6+(1.4*u+.33)[:,:,None]*Y)
 col=gen.integers(0,4,size=m)
 colors=np.repeat(np.array([[87,135,56,STEM],[148,179,56,STEM],[113,159,52,STEM],[171,183,74,STEM]],dtype='u1')[col],5,0)
 tri=((np.arange(m)[:,None]*5+np.array([0,1,2,1,3,2,2,3,4]))).reshape(-1,3)
 append(points.reshape(-1,3),norms.reshape(-1,3),colors,tri)
 for j in range(512):
  i=rng.randrange(len(x));xx=x[i];zz=z[i];yy=y[i]
  if abs(xx-4.027)<1.11 or abs(xx)<.578 and j%4:continue
  if abs(xx-1.83)<1.473 and zz<-5.66:continue
  if j<116:
   tone=choice(['68913e','8eac3f','50813c','5e8e42','9caa49'])
   size=rand(.21,.577)
   for l in range(6):
    a=l*2.72
    width=size*rand(.576,1.14)
    blob((xx+cos(a)*.37*size,yy+rand(.015,.103),zz+sin(a)*.397*size),(width*1.07,width*rand(.61,1.15),width*.921),tint(tone,rand(.881,1.142)),FOLIAGE,.186,10,6)
   continue
  height=rand(.214,.581)
  with at((xx,yy,zz),(rand(-15,16),rand(-19,19),rand(-19,19))):
   rod((0.,0.,0.),(0.,height,0.),.013,'719344',STEM,.009,5)
   if j%3!=0:daisy(0.,height,0.,rand(.057,.138))
   else:
    color=choice(['ba7cb6','708cd1','e58997','eda043','e97493','8a72c3'])
    for t in range(12):
     ang=t*2.402
     rad=.079-.0032*t
     blob((rad*.61*sin(ang),height+.0221*t,rad*.574*cos(ang)),(rad,.071,rad),tint(color,.959+.013*t),BLOOM,.065,8,5)
   for q in [-1,1]:
    with at((q*.06,height*.43,0),(0.,0.,-q*59.)):blob((0.,0.,0.),(.081,.233,.05),'739535',STEM,.044,7,4)
 # Cattails and a small cluster of river reeds.
 for j in range(63):
  xx=choice([-3.577,-1.86,8.88,10.386,16.05])+rand(-.661,.621)
  zz=min(np.arange(-12.6,-6.8,.112),key=lambda q:abs(c(xx,q)+.19))+rand(-.374,.193)
  yy=g(xx,zz)-.034
  hh=rand(.443,.859)
  with at((xx,yy,zz),(rand(-12,13),rand(-87,75),rand(-16,17))):
   rod((0,0,0),(0,hh,0),.014,'71843e',STEM,.009,5)
   if j%3:blob((0,hh,0),(.066,.241,.066),'935332',BLOOM,.046,8,5,.71)
def leaves():
 # Overhanging branches at the outer thirds, outside the viewing axes.
 for i,(p,q) in enumerate([((-5.42,2.35,-6.64),(-2.16,3.18,-6.18)),((7.31,2.22,-5.05),(9.285,3.38,-5.674)),((17.84,2.71,-6.56),(14.61,4.056,-5.04))]):
  p=A(p);q=A(q)
  path=curve(p,p+[.28,.26,.02],q+[-.623,.45,.135],q,16)
  tube(path,np.linspace(.178,.041,len(path)), '755038',TRUNK,10)
  for k in range(8):
   a=path[7+k]
   b=a+A([rand(.117,.486)*(-1 if i==2 else 1),rand(-.667,.248),rand(-.587,.572)])
   rod(a,b,.034,'966237',TRUNK,.008,7)
   for j in range(8):
    where=a+(b-a)*(j/8.)
    with at(where,(rand(-91,81),rand(-44,46),(-1 if j%2 else 1)*rand(94,148))):
     color=choice(['8aaa38','abc43b','acc958','8da837','7da632','77a249'])
     ball((0,.127,0),(.173,.371,.093),color,LEAF,9,6)
     rod((0.,.018,.05),(.0,.213,.041),.0057,'c3ce58',LEAF,.002,5)
def sky_puffs():
 # Reserve a clear path across the moon. Cotton banks keep the same silhouette at dusk.
 with at(tag='puffs',cast=False):
  banks=[(-1.35,29.,12.),(-1.03,42.,14.),(-.79,21.1,5.71),(-.61,41.7,8.8),(-.46,32.12,5.15),(-.245,22.21,3.15),(-.041,39.581,8.7),(.071,35.403,3.48),(.228,55.3,9.71),(.514,24.1,4.03),(.667,32.,5.99),(.803,46.,9.8),(1.04,26.1,7.41),(1.39,52.,12.31),(1.716,31.23,6.6)]
  for i,(a,h,d) in enumerate(banks):
   x=sin(a)*104.+5.;z=-3.45-cos(a)*104.
   with at((x,h,z),(0,-math.degrees(a),0)):
    blob((0,0,0),(3.647*d,.74*d,1.72*d),'f5f8fe',CLOUD,.109,23,10,1.)
    # Overlapping puffs soften the lower edge, including the side seen from upstairs.
    for n in range(9):
     u=(n-4)*.46
     r=d*(1.17-.147*abs(u)+rand(-.11,.12))
     blob((u*d,rand(-.16,.13)*d,.34*d),(1.34*r,r*rand(.82,1.21),r*1.08),'f5f8fe',CLOUD,.084,16,10,.98)
    for s in range(18):
     u=rand(-2.23,2.23);r=rand(.557,1.329)*d*(1.-.188*abs(u))
     y=d*(.886-.39*abs(u))
     blob((u*d,y+rand(-.25,.27)*d,rand(-.681,.68)*d),(1.622*r,r*rand(.99,1.727),1.362*r),'f5f8fe',CLOUD,.123,15,10,.968)
    for s in range(16):
     u=rand(-2.06,2.15);r=rand(.32,.725)*d
     blob((u*d,.193*d+rand(-.24,.19)*d,.79*d),(1.39*r,r,.814*r),'f5f8fe',CLOUD,.107,12,8,.961)
def build(q=8):
 with at(tag='ground'):
  landscape()
 with at(tag='forest'):
  forest()
  for pt in [(17.041,-25.379,2.796),(22.585,-20.264,3.563),(18.818,-27.764,3.22),(27.984,-27.148,4.76),(15.271,-27.847,2.37)]:
   grove(pt[0],g(pt[0],pt[1]),pt[1],pt[2])
  boulders()
 with at(tag='beacon'):
  tower()
  cottage(19.682,-23.893,.826,-33,'a65d41')
  cottage(23.869,-25.941,1.047,-21,'445c65')
  cottage(17.621,-30.225,.706,-16,'a14d34')
  cottage(-25.849,-24.691,1.,25,'8e4e32')
 with at(tag='pier'):harbor()
 little_boat()
 with at(tag='meadow'):
  tundra();lily();leaves()
 sky_puffs()
 chunks=[]
 start=0;records=[]
 for tag,objects in parts.items():
  first=start
  faces=[]
  for v,n,col,t,casts in objects:
   chunks.append((v,n,col,t+start if casts else None))
   faces.append(t+start-first)
   start+=len(v)
  index=np.concatenate(faces)
  records.append((tag,first,start,index))
  print(tag,start-first,len(index),flush=True)
 p,n,col=[np.concatenate([o[j] for o in chunks]) for j in range(3)]
 rays=np.concatenate([o[3]for o in chunks if o[3] is not None])
 print('vertices / triangles / samples',len(p),len(rays),q,flush=True)
 start=time.monotonic()
 shade=daylight(p,n,rays,q,sources) if q else np.ones((len(p),4),'f')
 print('light',round(time.monotonic()-start,1),flush=True)
 shade[:,2]=np.sqrt(np.clip(shade[:,2],0.,3.8)*.25)
 if not q:shade[:,2]=0.
 out=[]
 for name,a,b,t in records:
  # Handoff as a compact Godot ArrayMesh with custom attributes for ambient
  # visibility, sun shadow, amber point lights and the sky/snow exposure.
  v=p[a:b];nv=n[a:b];color=col[a:b];data=shade[a:b]
  assert np.isfinite(v).all() and np.isfinite(nv).all() and np.isfinite(data).all()
  assert t.min()>=0 and t.max()<b-a
  stem=base/'src'/('coast_'+name+'.dat')
  with stem.open('wb') as dst:
   dst.write(struct.pack('<II',b-a,t.size))
   for block in [v.astype('<f4'),nv.astype('<f4'),color.astype('u1'),np.clip(np.round(data*255.),0,255).astype('u1'),t.astype('<i4')]:
    dst.write(block.tobytes())
  out.append(dict(key=name,points=b-a,faces=len(t),min=v.min(0).tolist(),max=v.max(0).tolist()))
 # Preserve the actual elevation grid for future navigation, separate from
 # today's indoor-only collider. The paths end at the inside of the glass.
 points=chunks[0][0];zx=np.unique(points[:,2]);xx=np.unique(points[:,0])
 assert len(zx)*len(xx)==len(points)
 summary={'quality':q,'water':L,'beacon':list(TOWER),'vertices':len(p),'grid':[len(zx),len(xx)],'groups':out,'lamps':sources}
 (base/'src'/'lakeshore.json').write_text(json.dumps(summary,indent=1),encoding='utf-8')
 print('complete',round(time.monotonic()-start,2),flush=True)
if __name__=='__main__':build(int(sys.argv[1]) if len(sys.argv)>1 else 16)
