"""Small original solid props in the dolls' local units, +Z faces the viewer."""
from shapes import *
from pathlib import Path
root=Path(__file__).resolve().parents[1]
milk='fff1d9';ink='273158';brass='ffcc72';cream='ffeec6';lake='5896ca'
def bit(x,y,z,r,col,deep=.003):
 ball((x,y,z),(r*2,r*2,deep),col,4,14,8)
def ray(x,y,z,size,col):
 for a in (0,90):
  with at((x,y,z),(0,0,a)):ball((0,0,0),(size*.252,size,.0023),col,4,12,8)
def whale(x,y,z,s,sign=1):
 with at((x,y,z),(0,0,-6)):
  with scaled(s,s,sign*s):
   ball((0,0,0),(.053,.036,.004), '79c6e7',2,24,10)
   ball((-.003,-.009,.0015),(.046,.012,.003),'fff1ce',2)
   with at((.028,-.004,0),(0,0,26)):
    ball((0,0,0),(.031,.01,.003),'79c6e7',2)
    for t in [-1,1]:
     with at((.014,.004*t,0),(0,0,t*31)):
      ball((0,0,0),(.019,.008,.003),'79c6e7',2)
   bit(-.013,.001,.0027,.0028,ink)
   for a in [-1,1]:
    with at((a*.005,.022,0),(0,0,-43*a)):
     ball((0,0,0),(.004,.012,.002),milk)
def book():
 with at(tag='book'):
  # Flexible binding between the board covers.
  box((0,0,.0003),(.022,.162,.018),ink,.007,2,.021)
  for y in [-.07,-.057,.057,.07]:
   box((0,y,.009),(.018,.003,.002),brass,.001,4,.03,1)
  for side in [-1,1]:
   with at((0,0,0),(0,side*14,0)):
    x=.074*side
    box((x,0,0),(.139,.163,.012),'254070',.0059,2,.018,3)
    # Down-turned boards, 3 layers of paper and a raised foil border.
    for j,c in enumerate([cream,'e5b37b',milk]):
     box((x,.001,-.008-j*.004),(.126-j*.002,.148-j*.001,.0047),c,.0018,9,.024,1)
    for sy in [-.070,.070]:
     box((x,sy,.0064),(.113,.0019,.0018),brass,.0007,4,.02,1)
    for sx in [-.056,.056]:
     box((x+sx,0,.00645),(.0018,.141,.0017),brass,.0006,4,.02,1)
    for j in range(4):
     box((x,-.022-.009*j,-.0186),(.084- .018*(j==3),.00186,.0013),'846955',.00055,9,.012,1)
    if side<0:
     whale(x-.006,.001,.007,1.29)
     for u,v in [(.031,.036),(-.028,.045),(.006,-.045)]:
      ray(x+u,v,.007,.011,brass)
     with at((x,.022,-.019),(0,180,0)):whale(-.004,0,0,1.18)
    else:
     for a,b in [(0,.032),(-.032,-.026),(.028,-.012)]:ray(x+a,b,.007,.024,brass)
     for a,b in [(-.04,.032),(.031,.051),(.0,-.045),(-.03,.005),(.034,-.029)]:bit(x+a,b,.0065,.0023,milk)
     bit(x,.026,-.019,.023,'bedde2')
     ball((x,.025,-.021),(.026,.025,.0018),'ffbd61',9)
  with at((.042,-.069,-.021),(0,0,6)):
   box((0,-.013,0),(.016,.051,.003),'e5614e',.0014,2)
   box((0,-.031,-.002),(.016,.003,.0012),brass,.0004,4,.02,1)
def bun():
 with at(tag='bun'):
  # A steamed bun with pinched radial pleats, a little face and cheeks.
  angle,t=np.meshgrid(np.linspace(0,2*pi,97),np.linspace(-pi*.5,pi*.5,39))
  y=np.sin(t)
  folds=.047*np.cos(10*angle+1.03*y)*np.clip((y-.029)*1.42,0,1)
  rad=.079*np.maximum(0.,np.cos(t))**.827*(1.+folds-.235*y)
  pts=np.stack((rad*np.sin(angle),.059*np.maximum(y,-.786)+.01*np.clip(y,0.,1.)**4,rad*np.cos(angle)),axis=-1)
  normal=unit(np.cross(np.gradient(pts,axis=1),np.gradient(pts,axis=0)))
  surface(pts,normal,'ffdda0',0)
  for i in range(10):
   a=i*2*pi/10.
   with at((.010*sin(a),.064,.010*cos(a)),(10,math.degrees(a),0)):
    ball((0,0,0),(.012,.017,.021),'ffdea2',0,12,8)
  for side in [-1,1]:
   bit(.024*side,-.005,.076,.005,'5a3428',.008)
   bit(.024*side-.001,-.003,.080,.00165,'fffdfa',.002)
   with at((.035*side,-.014,.073),(0,25*side,0)):ball((0,0,0),(.017,.008,.0037),'f58e6e')
  tube(curve((-.007,-.010,.081),(-.004,-.016,.081),(.004,-.016,.081),(.007,-.010,.081),10),.00133,'7f422a',0,7,guide=Z)
  lathe((0,-.049,0),[(0,0),(.057,.0),(.074,.004),(.08,.012),(.075,.014),(.054,.005),(0,.004)],'fff4d7',0,40)
  ring((0,-.0388,0),.078,.002,'6ea9cc',0,42)
def pad():
 with at(tag='pad'):
  box((0,0,.0),(.239,.106,.063),'fef0d2',.031,0,.036,5)
  for s in [-1,1]:
   with at((s*.102,-.026,0),(0,0,21*s)):
    box((0,0,0),(.085,.16,.076),'f6e6d6',.037,0,.02,5)
    box((0,-.031,-.009),(.083,.102,.063),'4b6788',.031,2,.024,4)
   ball((s*.043,-.021,.035),(.045,.044,.019),ink,0)
   ball((s*.043,-.021,.044),(.029,.028,.012),'4d719b',4)
   with at((s*.089,.051,-.009),(0,0,0)):box((0,0,0),(.064,.018,.041),'33466b',.007,0)
  for a in [0,90]:
   with at((-.093,.014,.039),(0,0,a)):box((0,0,0),(.055,.017,.015),ink,.0051,0,.02,2)
  for j in range(4):
   ball((.092+.022*sin(j*pi/2),.014+.022*cos(j*pi/2),.042),(.018,.018,.014),['e45769','efb644','328dd6','57ceaa'][j],4)
  box((0,.009,.033),(.066,.044,.008),ink,.004,2,.01,2)
  whale(-.005,.004,.038,.64)
  # The motif is also visible on the front lip and underside.
  with at((.0,0.,-.033),(0,180,0)):whale(-.006,0.,0.,1.18)
  for i in [-1,0,1]:
   bit(.011*i,.041,.031,.0033,['66bfd8','ffd562','7ad9d4'][i+1])
def build():
 book();bun();pad()
 for key,parts0 in parts.items():
  idx=0;fs=[]
  for v,n,c,t,cast in parts0:
   fs.append(t+idx);idx+=len(v)
  p,n,c=[np.concatenate([x[i]for x in parts0]) for i in range(3)]
  f=np.concatenate(fs).astype('<i4')
  print(key,len(p),len(f),p.min(0),p.max(0))
  with open(root/'src'/('toy_'+key+'.dat'),'wb')as output:
   output.write(struct.pack('<II',len(p),f.size))
   for buf in (p,n,c,f):output.write(buf.tobytes())
if __name__=='__main__': build()
