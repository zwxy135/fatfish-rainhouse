"""A threedimensional cutaway casing. The stair is turned in profile only in the overview."""
from interior import *
H=3.395*1.698
def surround():
 royal='1d325a'
 seam='2b4577'
 cream='ffe1bd'
 with at(tag='piping'):
  # Continuous cushion envelope. A single elliptical cross-section sweeps
  # from the shallow side seam into wider upholstered top and bottom edges.
  def upholstered_border():
   path=[];outward=[]
   for j in range(4):
    theta=j*pi*.5
    cx=-3.5+(12.962-.317)*[1,-1,-1,1][j]
    cy=5.412+(5.492-.317)*[1,1,-1,-1][j]
    arc=A([[cos(a),sin(a),0.] for a in np.linspace(theta,theta+pi*.5,45)])
    inner=A([cx,cy,5.109])+.317*arc
    if path:
     between=np.linspace(path[-1],inner[0],int(np.linalg.norm(path[-1]-inner[0])/.076))[1:-1]
     path+=list(between);outward+=list(np.tile(arc[0],(len(between),1)))
    path+=list(inner);outward+=list(arc)
   between=np.linspace(path[-1],path[0],int(np.linalg.norm(path[-1]-path[0])/.076))[1:]
   path+=list(between);outward+=list(np.tile(outward[0],(len(between),1)))
   a=A(outward)
   width=.289+.269*a[:,1]**2
   width+=.068*a[:,1]**3
   theta=np.linspace(0,pi*2,89)[None,:,None]
   w=width[:,None,None];face=a[:,None,:]
   zdepth=.586+.095*face[:,:,1:2]**2
   v=A(path)[:,None,:]+face*w*(1+np.cos(theta))+Z*zdepth*np.sin(theta)
   n=unit(face*np.cos(theta)/w+Z*np.sin(theta)/zdepth)
   surface(v,n,'1b2d4f',11)
  upholstered_border()
  box((-3.5,11.243,5.488),(27.167,.638,.751),'21365b',.324,11,.067,10)
  box((-3.5,11.492,5.363),(26.762,.276,.659),'182947',.113,11,.09,8)
  # A continuous inner welting along the soft forms.
  for y in [0.,H]:
   x,w=(-3.5,26.094) if not y else (.795,17.504)
   if y>0:y+=.121
   else:y+=.101
   box((x,y-.544,5.282),(w+.283,.487,.728),'1f3252',.245,11,.089,9)
   box((x,y-.113,5.278),(w,.561,.881),cream,.271,2,.076,9)
  box((-6.429,8.337,2.367),(.303,5.19,.343),peach,.145,2,.082,6)
  for x in [-8.05,-4.959]:
   box((x,2.558,2.43),(.274,5.146,.346),peach,.12,2,.094,5)
  # The one-storey studio has a padded gable and a glowing porthole.
  with at((12.729,0.,5.19)):
   box((0,-.271,0),(6.822,.972,1.071),'1b3057',.37,11,.104,7)
   box((0,-.019,.162),(6.21,.515,.888),'ffe1bd',.235,2,.073,7)
   box((3.17,2.557,.022),(.688,6.424,1.091),'213760',.319,11,.086,8)
   box((-.02,5.614,-.051),(6.71,.63,1.126),'1f355b',.284,11,.082,8)
   for b in range(-24,25):
    x=b*.126
    high=1.657-abs(x)*.503
    box((x,5.662+high*.5,-.127),(.135,high+.12,.351),honey if b%4 else maple,.033,1,.078,3)
   for s in [-1.,1.]:
    with at((s*1.607,6.624,.017),(0,0,-s*26.69)):
     box((0,.0,0.),(4.18,.627,1.291),'233b66',.307,11,.084,7)
     box((0,-.158,.367),(4.16,.249,.723),'2f4973',.124,11,.077,7)
   with at((0.,6.44,.189),(90.,0,0)):
    cylinder((0.,0.,0.),.474,.175,tea,1,None,64,.04)
    cylinder((0.,.108,0.),.386,.125,'ffe39d',5,None,64,.013)
    ring((0,.136,0.),.433,.055,'ffd29e',2,62)
    for a in range(4):
     with at((0,.177,0),(0.,90.*a,0)):
      box((.198,0,0),(.395,.063,.044),tea,.011,1)
   for x in [-2.38,.0,2.34]:
    light((x,4.39,2.414),1,.743,3.48)
  for y in [-1.42,5.86,15.2]:
   for x in np.arange(-16,17.1,3.81):
    light((x,y,7.984),1,1.53,3.71)
def profile(t):
 # A pair of continuous flights. The overview uses ten visible steps on
 # the lower run and five wider treads above the landing.
 a=min(t*.1,1.);b=max(0,t*.1-1)
 w=min(1.,max(0.,(a-.265)/.566))
 bend=w*w*(3.-2.*w)
 x=-5.85+1.534*(.031*a+.969*bend)-1.93*b
 y=.791+3.488*a+.126*sin(a*pi)+(H-.791-3.488)*b
 return A([x,y,7.062-1.19*a-.637*b])
def stair():
 with at((-1.58,0,0),tag="turn"):
  box((-4.925,3.081,4.625),(3.08,4.732,.474),'ecc29a',.143,7,.079)
  for t in [3.16,4.887]:light((-4.77,t,5.499),1,.567,1.577)
  # Hide the exposed sides of the risers with a continuous curved wall.
  line=np.vstack((
   curve((-5.287,.781,7.966),(-5.287,1.032,7.967),(-5.318,1.609,7.854),(-5.287,1.951,7.742),45)[:-1],
   curve((-5.287,1.951,7.742),(-5.234,2.543,7.524),(-4.812,2.911,7.367),(-4.32,3.231,7.335),70)[:-1],
   curve((-4.32,3.231,7.335),(-4.075,3.413,7.318),(-3.986,3.385,7.302),(-3.724,3.385,7.305),29)))
  # Soft swept cross-section, wrapping from the front into the recess.
  tann=unit(np.gradient(line[:,:2],axis=0))
  face=np.c_[tann[:,1],-tann[:,0],np.zeros(len(tann))]
  def sweep_wall():
   s=np.linspace(0,2*pi,49)[None,:,None]
   def power(x,k):return np.sign(x)*abs(x)**k
   p=line[:,None,:]+.137*face[:,None,:]*power(np.cos(s),.631)+Z*(.21*power(np.sin(s),.631)-.04)
   n=unit(face[:,None,:]*power(np.cos(s),1.369)/.137+Z*power(np.sin(s),1.369)/.21)
   surface(p,n,'ffdeb7',16)
   edge=line.copy();edge[:,2]-=.136
   edge+=face*.134
   inner=edge.copy();inner[:,0]+=.128;inner[:,2]=5.172
   v=edge[:,None,:]+(inner-edge)[:,None,:]*np.linspace(0.,1.,43)[None,:,None]
   normal=unit(np.cross(np.gradient(v,axis=1),np.gradient(v,axis=0)))
   surface(v,normal,'ebbf96',7)
   ball(line[-1]+A([0.,0.,-.036]),(.268,.271,.415),'ffdeb7',16,36,19,.781)
   # A backing that fills only the area below the treads, leaving the
   # planted nook open and preserving soft contact on the cheek.
   inner=edge.copy();inner[:,0]=-6.385+1.39*np.clip((inner[:,1]-2.09)*.79,0.,1.)
   inner[:,2]=5.52;edge[:,2]=5.51
   v=edge[:,None,:]+(inner-edge)[:,None,:]*np.linspace(0.,1.,37)[None,:,None]
   n=np.broadcast_to(Z,v.shape)
   surface(v,n,'e3b07d',7)
  sweep_wall()
  for index in range(1,15):
   first_part=len(parts['turn'])
   i=float(index) if index<=10 else 10.+2.*(index-10)
   x,y,z=profile(i)
   first=index==1
   lower=i<=10
   # On the return flight, the exposed faces are progressively farther
   # away. The lit nosings overlap the risers of the step above.
   tilt=[0.,0.,0.,-2.,-11.,-17.,-19.,-18.,0.,0.,0.,12.,17.,18.,15.,7.][index]
   if not lower:
    x+=.012
    y+=.01+.074*(index-11)*.333
    z=5.872-.047*(index-10)
   if index in [4,5,6,7]:x-=.065;y+=.12
   if index==8:y-=.007
   if index==9:y+=.007
   if index==10:y+=.082;z+=.218
   w=1.178 if lower else 1.252
   with at((x,y,z),(0,0,tilt)):
    ht=.379 if first else (.51 if lower else .529)
    box((0,-ht*.5,-.085),(w-.017,ht,.987),'edb687',.082,1,.048,7)
    box((0,-.222,.299),(w-.049,.343,.252),'ecaa6e',.076,1,.038,7)
    box((0,-.033,.04),(w+.03,.211,1.073),'ffc98e',.101,1,.038,9)
    if index!=9 and index<15:
     h=.163 if index in [10,11,12,13,14] else .227
     dx=.012 if index<11 else .189
     size=.351 if lower else .396
     with at(cast=False):
      ball((dx,-h,.532),(size+.203,.093,.043),'f8a141',14,42,23,.8)
      ball((dx,-h,.601),(size,.045,.037),'fff1ac',13,36,20,.731)
     light((dx,-.227,.66),2,.17,1.16)
   # Terminate each board inside the cheek. All vertices in this group
   # have already been transformed into house coordinates.
   if index<=9:
    for v,n,c,tri,shadow in parts["turn"][first_part:]:
     bound=np.interp(v[:,1],line[:,1],line[:,0])-1.58
     v[:,0]=np.minimum(v[:,0],bound)
   if index>=11:
    # Form the stepped return on the underside of the rail. The down-facing
    # lip must not project beyond the cream-and-blue stringer.
    for v,n,c,tri,shadow in parts["turn"][first_part:]:
     edge=-4.82-1.348*np.clip(v[:,1]-4.354,0.,1.27)
     v[:,0]=np.maximum(v[:,0],edge-1.58)
     v[:,1]=np.maximum(v[:,1],4.262)
   if index==10:
    box((x,3.803,5.816),(1.177,.835,.594),'e9b280',.129,1,.052,7)
  # A short horizontal bridge connects the two reaches of the banister.
  left=A([-6.425,2.856,8.239]);joint=A([-4.842,4.366,8.093])
  ball((-6.444,H+.135,8.211),(.148,.059,.142),'c78752',17,24,13)
  right=A([-3.724,4.366,7.752]);elbow=A([-3.724,5.382,7.813])
  end=A([-4.603,H+.533,8.212]);start=A([-6.444,H+.533,8.212])
  def wood(a,b,r,c='c78351'):
   rod(a,b,r,c,17,sides=36)
  for a,b,r in [(left,joint,.078),(joint,right,.065),(right,elbow,.081),(elbow,end,.073),(end,start,.077)]:
   wood(a,b,r)
  for a,bottom in [(left,2.692),(joint,4.332),(right,3.473),(end,H-1.146),(start,H+.132)]:
   wood([a[0],bottom,a[2]],a,.073,'ce8754')
  for a in [start,end,left,joint,right,elbow]:
   ball(a,(.255,.255,.255),'d48e53',17,38,22)
  for i in [1,2,3]:
   m=i*.25
   pt=start*(1-m)+end*m
   wood(pt,pt-Y*(.369+1.212*m)-Z*.684,.038)
   pt=elbow*(1-m)+end*m
   wood(pt,pt-Y*(1.265+.126*m)-Z*1.917-X*.039,.043)
   pt=left*(1-m)+joint*m
   wood(pt,pt-Y*(1.311-.577*m)-Z*.613,.044)
  # The main newel disappears into a padded bottom sleeve.
  box((-6.423,1.785,8.193),(.215,2.012,.329),'ffdeb7',.096,16,.055,9)
  box((-3.724,3.899,7.183),(.161,.911,.233),'d99757',.055,17,.052,8)
  # The cream fascia joins the blue edge of the middle floor.
  w=np.linspace(0.,1.,69)
  # The left-hand floor and the inclined soffit share a continuous sweep.
  level=np.linspace(-14.782,-6.479,162)
  z=5.336+2.435*np.clip((level+9.614)/2.87,0.,1.)**2
  straight=np.c_[level,level*0.+H-.023,z]
  elbow=curve((-6.479,H-.023,7.771),(-6.23,H-.023,7.816),(-6.185,H-.177,7.82),(-5.945,H-.335,7.794),29)
  slope=curve((-5.945,H-.335,7.794),(-5.525,H-.6,7.834),(-5.151,H-1.116,7.684),(-4.886,H-1.342,7.111),61)
  spine=np.vstack([straight[:-1],elbow[:-1],slope])
  # Move the bend by 5.5 pixels at the review scale and ease back to
  # the measured handrail joint. Both welts share this same centerline.
  spine[:,0]+=(.089-.012*np.exp(-((spine[:,0]+5.993)/.245)**2))*np.clip((spine[:,0]+14.45)/6.,0.,1.)*np.clip((-4.897-spine[:,0])/.79,0.,1.)
  spine[:,1]-=.047*np.exp(-((spine[:,0]+5.91)/.306)**2)
  def rollover(line,r,deep,c,material):
   if material==15:
    r=(r-.051*np.exp(-((line[:,0]+5.539)/.682)**2))[:,None,None]
   if material==11:
    # The bottom of the navy fabric is squeezed into the wood joint.
    a=np.clip((line[:,0]+5.56)/.522,0.,1.)
    fade=(1.-.773*a*a*(3.-2.*a))[:,None,None]
    r=r*fade;deep=deep*fade
   t=unit(np.gradient(line[:,:2],axis=0))
   side=np.c_[-t[:,1],t[:,0],np.zeros(len(t))][:,None,:]
   phi=np.linspace(0,2*pi,53)[None,:,None]
   pp=line[:,None,:]+r*side*np.cos(phi)+Z*deep*np.sin(phi)
   nn=unit(side*np.cos(phi)/r+Z*np.sin(phi)/deep)
   surface(pp,nn,c,material)
  underside=spine+A([-.074,-.463,-.101])
  underside=underside[:-16]
  a=underside[-1]
  finish=curve(a,a+A([.063,-.054,-.045]),(-5.136,4.214,7.261),(-5.042,4.169,7.264),25)
  underside=np.vstack([underside,finish[1:]])
  underside[:,1]+=.035*np.exp(-((underside[:,0]+5.288)/.49)**2)
  with at(cast=False):
   rollover(spine,.237,.323,'ffe0b7',15)
   rollover(underside,.249,.353,'1e3153',11)
   ball(spine[0],(.46,.546,.814),'ffe0b7',15,26,14)
   ball(underside[0],(.467,.462,.742),'1e3153',11,26,14)
  for v in [spine[-1]]:ball(v+Z*.081,(.478,.475,.524),'ffdbab',2,26,14)
  for v in [underside[-1]]:ball(v+A([.004,.002,-.002]),(.119,.116,.168),'1e3153',11,30,15)
  box((-3.509,2.098,5.072),(.331,2.79,.662),'edc193',.168,7,.067,7)
  # Linen pot with broad leaves in the recess.
  # The real exposed hallway floor continues underneath the stair.
  box((-4.415,.758,6.791),(1.985,.091,1.018),'e4bc8e',.032,2,.073,4)
  with at((-4.375,.867,7.216)):
   ball((0,-.043,0),(.74,.129,.773),'966944',1,29,12)
   lathe((0,0,0),[(0,0),(.231,0),(.293,.044),(.354,.177),(.369,.358),(.352,.492),(.317,.597),(.281,.604),(.242,.514),(0,.466)],'deb27d',16,64)
   cylinder((0,-.028,0),.255,.072,'9b6b4b',1,.266,48,.024)
   for s in [.134,.151,.233,.267,.336,.446,.458]:ring((0,s,0),.36-.38*(s-.3)**2,.005,'c18e57',1,55)
   ring((0,.58,0),.302,.024,'d4a26d',2,55)
   cylinder((0,.562,0),.284,.031,'67472d',0)
   for j in range(8):
    with at((0,0,0),(0,j*137,0)):
     a=rand(0.,1.)
     v=[.225+.175*a,.997+.485*(1.-a),.0]
     rod((0,.558,0),v,.031,'355129')
     with at(v,(0,0,61.-a*47)):
      ball((0,0,0),(.539,.185,.328),choice(['48712a','56863b','6d9145','547c35']),0,24,11)
  for x,y in [(-5.76,2.18),(-4.112,3.73),(-5.759,5.546)]:light((x,y,8.123),1,.403,1.352)
  for i in range(5):
   light((-5.578+i*.464,2.22,6.138),1,.393,.313)
surround()
stair()
bake_room(int(sys.argv[1]) if len(sys.argv)>1 else 64,"overview.json")
