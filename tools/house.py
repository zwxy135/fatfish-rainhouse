from interior import *
from details import castle,beacon,miniature_uniform,petals,softmat,blue_whale
import shapes
H=3.395
left=-16.5;right=9.5
div=[[-16.5,-13.76,-11.10,-6.65,-3.2,3.2,9.5],[-16.5,-10.83,-6.65,-3.2,1.67,9.5]]
def ceiling(x,z,u=.26,lev=3.3):
 light((x,2.804,z),1,u,lev)
 with at((x,2.959,z),cast=False):
  u*=1.485
  lathe((0,0,0),[(0,.074),(u+.035,.074),(u+.033,.019),(u+.015,.002),(u-.007,-.004),(u-.034,-.014),(0,-.011)],'cb8650',1,50)
  ring((0,.008,0),u+.004,.022,oak,1)
  ball((0,-.008,0),(u*1.938,.223,u*1.938),'ffe4ac',5,46,18)
def slab(x1,x2,z1,z2,y,t,c,k=7,spacing=.08,r=.01):
 box(((x1+x2)/2,y,(z1+z2)/2),(x2-x1,t,z2-z1),c,r,k,spacing,2)
def structure():
 # Gallery and cutaway skin
 box((-3.5,-.19,.905),(26.76,.379,7.959),ink,.177,3,.22,6)
 box((-3.5,6.634,.905),(26.76,.35,7.959),ink,.172,3,.22,6)
 for s in [-1,1]:
  if s==1:
   # Continue through the side of the first-floor corridor into the atelier.
   box((9.69,5.014,.902),(.374,3.36,7.919),navy,.169,3,.203,6)
   box((9.49,4.969,3.346),(.178,3.164,2.456),peach,.076,7,.092)
   hit((9.49,4.969,3.346),(.201,3.168,2.474),'wall')
   continue
  box((-3.5+s*13.19,3.28,.902),(.374,6.842,7.919),navy,.181,3,.203,6)
  box((-3.5+s*12.99,3.24,3.346),(.178,6.54,2.456),peach,.076,7,.092)
 for j in [0,1]:
  with at((0,j*H,0),tag='walls'+str(j)):
   cuts=div[j]
   # Cutout in the intermediate floor matches the open stairwell
   rectangles=[(left,-6.65,-2.86,2.39),(-3.2,right,-2.86,2.39),(left,right,2.39,4.598)]
   if j==1:
    slab(left,right,-2.86,4.598,3.074,.074,'f3caa6',7,.108)
   else:
    slab(left,right,-2.86,4.598,-.056,.117,'e5b88f',8,.067)
   for a,b,c,d in rectangles:
    if j==0:
     slab(a,b,c,d,3.127,.172,'efc7a1',7,.092)
     slab(a,b,c,d,3.24,.08,navy,3,.14)
    else:slab(a,b,c,d,-.056,.117,'e5b88f',8,.064)
   # Long soft fascia, visible from outside
   box((-3.5,-.134,4.614),(26.18,.267,.284),navy,.131,3,.16,5)
   box((-3.5,.003,4.527),(26.066,.084,.175),maple,.041,2,.13)
   for x in cuts:
    wallh=3.43 if x in [-6.65,-3.2] else 3.135
    box((x,wallh/2-.032,-.216),(.184,wallh,5.101),'edc39f',.058,7,.087)
    hit((x,1.529,-.217),(.199,3.088,5.11),'wall')
    for s in [-1,1]:
     if (x==left and s<0) or (x==right and s>0):continue
     box((x+.096*s,.083,-.156),(.064,.162,4.951),maple,.026,1,.14)
    box((x,1.528,2.281),(.274,3.073,.245),peach,.092,2,.11,4)
    hit((x,1.48,2.281),(.267,3.,.245),'pillar')
    box((x,.123,2.281),(.326,.241,.302),honey,.037,1)
    box((x,2.948,2.281),(.355,.176,.33),honey,.042,1)
   for a,b in zip(cuts,cuts[1:]):
    cen=(a+b)*.5
    if (j==0 and a==-3.2) or (j==1 and a==1.67):
     off=0 if j==0 else cen-.36
     for x1,x2 in [(a,off-1.32),(off+2.04,b)]:
      box(((x1+x2)/2,1.532,-2.773),(x2-x1,3.129,.16),'efc6a4',.001,7,.071,1)
     with at((off,0,0)):
      for y,h in [(.504,1.008),(2.828,.55)]:box((.36,y,-2.773),(3.36,h,.16),'efc6a4',.003,7,.063,1)
      windows()
    else:
     box((cen,1.54,-2.773),(b-a,3.15,.16),'edc49e',.006,7,.073,1)
    box((cen,.08,-2.664),(b-a-.16,.16,.068),maple,.02,1)
    box((cen,3.014,-2.65),(b-a-.14,.125,.119),maple,.028,1)
   with at(tag='front',cast=False):
    box((-3.5,1.534,4.605),(26.021,3.174,.176),'edc6a7',.054,7,.103)
    box((-3.5,.084,4.486),(26,.175,.088),maple,.027,1)
    box((-3.5,2.99,4.463),(26,.122,.159),maple,.033,1)
    for i,x in enumerate([-14.61,-10.39,-6.55,-2.63,1.44,5.22,8.27]):
     if j==0 and x in [-2.63,1.44]:continue
     with at((x,0,4.519),(0,180,0)):
      picture(0,1.569,.032,1.157 if i%3==0 else .854,.837,(i+j)%3)
    if j==0:
     with at((0,0,4.514),(0,180,0)):front_wall()
    for x in [-14.83,-10.64,-6.526,-2.317,1.08,5.692,8.744]:
     ceiling(x,3.59,.17,1.42)
   for i,x in enumerate([-13.68,-9.087,-4.849,.125,4.723]):
    box((x,.012,3.461),(4.5,.024,1.056),'c69876',.011,2,.055)
    box((x,.019,3.461),(4.452,.021,.982),'edcfaa',.01,2,.062)
    for s in [-1,1]:
     for u in [.407,.441]:box((x,.031,3.461+s*u),(4.448,.004,.017),tea if u>.42 else honey,.001,2,.11,1)
   for x in [left+.096,right-.096]:
    if j==0 and x>0:
     # Retain the 9 pairs of stars from the old hall picture in the
     # random sequence, so existing books and plants do not move.
     for _ in range(18):rng.random()
     continue
    with at((x,0,3.489),(0,90 if x<0 else -90,0)):picture(0,1.6,.048,1.152,1.0,0)
def stair():
 # The first flight goes away from the viewer. The second comes back to the gallery.
 dh=H/20;dz=.288
 with at(tag='stair'):
  box((-4.925,H*.25,-1.591),(3.265,H*.5,2.193),oak,.022,1,.063)
  box((-4.925,H*.5-.036,-1.596),(3.252,.081,2.182),honey,.022,1,.04)
  box((-4.925,3.235,-2.758),(3.44,.382,.191),'edc49e',.017,7)
  for i in range(10):
   h=(10-i)*dh
   box((-4.925,h*.5,-.49+dz*(i+.5)),(.13,h,dz+.004),honey,.006,1)
  for j in range(2):
   x=[-5.745,-4.105][j]
   for i in range(10):
    v=i if j==0 else 9-i
    y=dh*(i+1+j*10)
    z=2.39-dz*(v+.5)
    box((x,(y-.06)/2,z),(1.511,y-.06,dz+.002),oak,.005,1,.109,1)
    box((x,y-.034,z),(1.532,.067,dz+.022),honey,.02,1,.045)
    side=1 if j==0 else -1
    with at(cast=False):
     box((x,y-.054,z+side*.154),(1.136,.021,.012),'ffe6a9',.005,6,.15)
    if i%2==0:
     light((x,y+.159,z),2,.083,.286)
    for k in [-1,1]:
     xx=x+.686*k
     rod((xx,y-.016,z),(xx,y+.89,z),.032,tea,1,.031)
     if i in [0,9]:
      cylinder((xx,y+.426,z),.062,.966,honey,1)
      ball((xx,y+.94,z),(.156,.156,.156),oak,1)
   for k in [-1,1]:
    xx=x+.686*k
    z1,z2=(2.246,-.346) if not j else (-.346,2.246)
    rod((xx,dh*(1+10*j)+.886,z1),(xx,dh*(10+10*j)+.886,z2),.059,oak,1,sides=20)
  for x in [-5.72,-4.125]:
   light((x,4.85,-.749),1,.35,3.26)

  with at((0,H,0)):ceiling(-4.919,-1.23,.26,3.8)
  with at((-4.921,H*.5,-2.676)):picture(0,1.59,.105,1.851,1.16,0)
  for y in [1.68,4.395]:
   for x in [-6.328,-3.522]:
    with at((x,y,-2.375)):lamp(0,.87,0,wall=True)
  # Guard rail at the upstairs opening, cover panel under the return flight
  for x,y,dx in [(-5.788,H,1.63),(-4.086,0,1.55)]:
   with at((x,y,2.408)):
    if y>0:
     rod((-dx/2,.933,0),(dx/2,.933,0),.055,tea,1)
     rod((-dx/2,.165,0),(dx/2,.165,0),.037,oak,1)
     for xx in np.linspace(-dx*.47,dx*.47,9):
      cylinder((xx,.46,0),.029,.946,honey,1)
     for s in [-1,1]:
      ball((dx*.47*s,.946,0),(.153,.153,.153),oak,1)
    else:
     box((0,1.525,-.002),(dx,3.027,.132),'e2b289',.042,7)
     picture(0,1.676,.088,.845,.991,2)
     plant(.254,0,.374,.143,1)
     hit((.254,.326,.374),(.392,.643,.391))
  for x in [-6.65,-3.2]:
   box((x,3.241,-.074),(.197,.352,4.93),'efbe97',.016,7)
  # Trim the open edge at the landing, well away from the walking line.
  for i in range(10):
   h=dh*(i+11)
   z=-.49+dz*(i+.5)
   box((-4.863,h*.5-.01,z),(.069,h-.032,dz+.003),maple,.012,1,.128)
def hall():
 with at(tag='living'):
  with at(tag="sofa"):couch()
  bookshelf()
  ceiling(.026,1.248,.251,1.573)
  with at(tag="dining"):table()
  with at((-2.86,1.82,.08),(0,90,0)):lamp(0,0,0,wall=True)
  with at((2.86,1.79,1.57),(0,-90,0)):lamp(0,0,0,wall=True)
 with at((3.112,0,.169),(0,-90,0)):
  picture(-.158,1.724,.014,1.172,.895,0)
  picture(.78,1.59,.013,.426,.525,2)
  box((.143,1.096,.098),(1.915,.07,.215),honey,.023,1)
  plant(.767,1.134,.117,.057)
  for i in range(4):box((-.443,1.162+.059*i,.11),(.39,.052,.207),[aqua,petal,sea,milk][i],.007,9)
  with at((.054,1.252,.104)):whale(.34,True)
 with at((-3.112,0,-1.052),(0,90,0)):
  picture(0,1.687,.041,.762,.976,1)
 with at(tag="front",cast=False):plant(-2.741,0,-.831,.161,1)
 hit((-2.741,.34,-.831),(.502,.63,.498))
 with at(tag="front",cast=False):plant(2.773,0,-2.172,.184,1)
 hit((2.773,.29,-2.172),(.536,.58,.536))
 plant(.985,1.028,-2.524,.066)
 plant(1.248,1.028,-2.527,.091)
 for i in range(3):
  with at((-.632,1.055+i*.049,-2.507),(0,i*4,0)):box((0,0,0),(.347,.044,.19),[petal,navy,paper][i],.009,9)
 with at((2.589,0,.272),tag="front",cast=False):
  cylinder((0,.194,0),.43,.395,sky,2,.413,36,.072)
  for y in [.064,.34]:ring((0,y,0),.416,.012,sea,2,48)
  hit((0,.196,0),(.766,.391,.77))
  with at((-.105,.56,0),(0,14,1)):
   with scaled(.542,.61,.543):blue_whale()
  action('toy',(0,.62,0),1.47)
 light((0,2.825,2.12),2,.235,1.3)
 clock((2.673,2.075,-2.52))
 with at((2.673,2.075,-2.587),(90,0,0),tag="front",cast=False):
  cylinder((0,0,0),.271,.092,tea,1,sides=40)
  cylinder((0,.05,0),.223,.017,paper,sides=40)
  ring((0,.053,0),.237,.013,honey,1,42)
  for j in range(12):
   a=j*pi/6;ball((.182*sin(a),.061,.182*cos(a)),(.019,.012,.019),choc)
  ball((0,.086,0),(.044,.031,.044),gold,4)

def rug(x,z,w,d,c,bar=milk):
 with at((x,.008,z)):
  box((0,0,0),(w,.031,d),tint(c,.79),.014,2,.052,2)
  box((0,.011,0),(w-.044,.02,d-.044),c,.009,2,.054,2)
  for s in [-1,1]:
   for m in [.089,.121]:
    box((s*(w*.5-m),.023,0),(.012,.004,d-.167),bar,.001,2,.111,1)
    box((0,.023,s*(d*.5-m)),(w-.167,.004,.014),bar,.001,2,.111,1)
def pouf(x,z,c,u=.364):
 with at((x,.198,z)):
  t,a=np.meshgrid(np.linspace(0,2*pi,105),np.linspace(-pi*.5,pi*.5,33))
  r=u*(np.cos(a)**.57)*(1.-.051*(.5+.5*np.cos(t*12))**9*np.cos(a)**2)
  y=np.sign(a)*np.abs(np.sin(a))**.57*.204
  vv=np.stack([r*np.cos(t),y,r*np.sin(t)],-1)
  normal=unit(np.cross(np.gradient(vv,axis=0),np.gradient(vv,axis=1)))
  surface(vv,normal,c,2)
  ring((0,.108,0),u*.949,.009,tint(c,1.24),2,72)
 hit((x,.192,z),(1.72*u,.39,1.72*u))
def mill(x,y,z,c):
 cylinder((x,y+.105,z),.084,.199,c,0,.082,18,.015)
 cylinder((x,y+.224,z),.087,.045,tea,1)
 ball((x,y+.252,z),(.054,.041,.054),gold,4)
 box((x,y+.111,z+.078),(.084,.07,.012),paper,.005,9,.1,1)
def cupboard(x,z,w,h,d,c=oak,count=2):
 with at((x,0,z)):
  box((0,.51*h,0),(w,h*.945,d),c,.032,1,.104)
  hit((0,h/2,0),(w,h,d))
  for i in range(count):
   wid=(w-.047)/count
   a=(i-(count-1)/2)*wid
   box((a,.492*h,d*.5),(wid-.023,.83*h,.047),tint(c,1.09),.017,1,.07)
   box((a,.492*h,d*.5+.025),(wid-.092,.83*h-.088,.014),tint(c,1.04),.006,1,.09)
   handle(a,.67*h,d*.5+.014)
  box((0,h-.025,0),(w+.053,.062,d+.056),maple,.028,1,.058)
def basin(x,y,z,w=.67):
 with at((x,y,z)):
  box((0,.055,0),(w,.132,.478),paper,.064,0,.047)
  box((0,.11,0),(w*.82,.031,.357),'9fbdc9',.015,0,.04)
  box((0,.13,0),(w*.72,.008,.293),'b7d7de',.004,0,.06)
  tube(curve((0,.098,-.2),(0,.472,-.2),(0,.449,.019),(0,.263,.006)),.02,'bfbdb8',4,12,X)
  for s in [-1,1]:
   cylinder((.121*s,.157,-.199),.026,.095,gold,4)
def bathroom():
 with at((-12.43,0,0),tag='bath'):
  ceiling(0,-.246,.227,3.71)
  for j in range(5):
   for i in range(7):box(((i-3)*.347,.18+j*.348,-2.662),(.346,.347,.03),choice(['eed1ae','f0d2ae','f2d9b7']),.005,0,.088,2)
  cupboard(.542,-2.231,1.024,.791,.688,'c59272')
  basin(.544,.799,-2.229)
  with at((.555,1.709,-2.57),(90,0,0),tag="bath_entry",cast=False):
   cylinder((0,0,0),.425,.081,honey,1,sides=40)
   cylinder((0,.044,0),.382,.016,'91b9ca',4,sides=40)
   ring((0,.063,0),.379,.009,gold,4)
  mill(.957,.809,-2.361,aqua)
  beacon(.614,2.287,-2.636)
  with at((-.571,0,-2.058)):
   hit((0,.463,0),(.734,.937,1.083))
   box((0,.572,-.36),(.655,.818,.31),paper,.087,0,.08)
   box((0,.977,-.36),(.68,.083,.343),milk,.039)
   cylinder((0,1.028,-.357),.044,.021,gold,4)
   box((0,.237,.083),(.394,.412,.514),milk,.114)
   ball((0,.437,.103),(.675,.331,.818),paper,0,24,14,.733)
   ball((0,.56,.108),(.708,.102,.853),'fff5e4',0,24,12,.678)
  with at((1.183,0,-.637),(0,-90,0)):
   rod((-.391,1.34,.085),(.391,1.34,.085),.024,gold,4)
   for x in [-.365,.365]:rod((x,1.34,0),(x,1.34,.084),.022,gold,4)
   for x,c in [(-.15,sea),(.15,paper)]:
    box((x,1.063,.108),(.265,.571,.085),c,.036,2,.048)
    for y in [.85,.886]:box((x,y,.151),(.228,.016,.008),maple,.003,2)
  rug(0,-.599,1.73,1.01,'99bcb7')
  with at(tag="bath_entry",cast=False):plant(-.847,0,.735,.145,1)
  hit((-.847,.312,.735),(.34,.66,.34))
  with at((0,0,1.741),tag="bath_entry",cast=False):
   for x in [-.983,.983]:
    box((x,1.51,0),(.549,3.01,.14),peach,.053,7)
    hit((x,1.5,0),(.549,3.,.14))
   box((0,2.689,0),(1.571,.672,.14),peach,.031,7)
   for x in [-.708,.708]:box((x,1.196,.095),(.083,2.392,.122),honey,.026,1)
   box((0,2.362,.1),(1.567,.119,.131),honey,.033,1)
def kitchen():
 with at((-8.875,0,0),tag='kitchen'):
  ceiling(-.41,-.337,.259,4.162)
  cupboard(-.625,-2.236,2.756,.871,.825,honey,4)
  box((-.626,.884,-2.237),(2.839,.073,.891),paper,.024,0,.05)
  with at((-1.342,0,-2.18)):
   box((0,.466,.29),(1.16,.839,.25),'4b474a',.036,0)
   box((0,.401,.416),(1.01,.474,.05),'252732',.018,4)
   rod((-.446,.669,.506),(.446,.669,.506),.024,gold,4)
   for x in np.linspace(-.39,.39,4):
    with at((x,.785,.433),(90,0,0)):cylinder((0,0,0),.052,.067,gold,4)
   box((0,.924,.021),(1.175,.041,.733),'43414b',.018,4)
   for i,x in enumerate([-.28,.28]):
    cylinder((x,.956,.026),.226,.03,ink,4)
    cylinder((x,1.088,.026),.171,.231,[aqua,'c78858'][i],0,.199,24,.022)
    for s in [-1,1]:box((x+s*.219,1.127,.026),(.115,.058,.067),choc,.026)
    ball((x,1.207,.026),(.408,.067,.408),[aqua,tea][i])
    cylinder((x,1.253,.026),.047,.044,ink)
   box((0,2.644,-.292),(.472,.872,.364),'aca097',.028,4)
   box((0,2.144,-.152),(1.16,.138,.664),'ded6c8',.05,4)
   for j in range(5):
    box((0,2.247+j*.05,-.152-j*.019),(1.058-.133*j,.067,.599-j*.056),'d4cbbc',.026,4)
   light((0,2.003,-.04),2,.179,.643)
  basin(.224,.927,-2.246)
  box((-.006,2.097,-2.468),(1.33,.083,.354),oak,.026,1)
  for j,x in enumerate([-.467,-.167,.142,.427]):mill(x,2.148,-2.431,[paper,'8ca9ae',milk,'dd8f65'][j])
  rod((-.617,1.94,-2.494),(.565,1.94,-2.494),.02,tea,1)
  for i,x in enumerate(np.linspace(-.505,.384,4)):
   rod((x,1.937,-2.494),(x,1.552,-2.49),.016,choc)
   ball((x,1.52,-2.49),(.115,.162,.031),tea if i%2 else '4a4441')
  with at((1.389,0,-2.234)):
   hit((0,.438,0),(1.157,.88,.84),'fridge')
   box((0,.436,0),(1.111,.848,.829),'8ea9b7',.054,0,.067)
   box((0,.425,.399),(1.078,.768,.114),'adcbcb',.054,0,.055)
   rod((-.39,.219,.491),(-.39,.66,.491),.021,gold,4)
   box((0,.884,0),(1.174,.073,.895),milk,.021,0)
   plant(.231,.929,.047,.117,0)
   mill(-.235,.936,.087,sky)
   mill(-.408,.936,-.071,paper)
   box((-.13,2.098,-.208),(1.381,.083,.354),oak,.026,1)
   plant(.286,2.143,-.177,.104,2)
   for c,r,y in [(aqua,.192,2.14),(honey,.168,2.207),(paper,.152,2.281)]:
    lathe((-.297,y,-.162),[(0,0),(r*.593,0),(r,.115),(r-.015,.12),(r*.63,.031),(0,.033)],c)
   rod((-.821,1.954,-.202),(.061,1.954,-.202),.017,tea)
   for x in [-.67,-.412,-.19]:
    rod((x,1.95,-.184),(x,1.584,-.179),.018,tea)
    ball((x,1.51,-.181),(.116,.178,.054),'674e42')
  with at((-.107,0,.086),tag="island"):
   cupboard(0,0,2.21,.825,.725,oak,4)
   box((0,.849,0),(2.416,.091,.915),maple,.041,1,.047)
   hit((0,.726,0),(2.419,.191,.916))
   for s in [-1,1]:
    chair(s*.546,.711,0,lilac)
    cylinder((s*.553,.91,.033),.17,.031,paper)
    ring((s*.553,.931,.033),.146,.007,sky)
    for k in range(3):
     with at((s*.55+(k-1)*.071,.965,.02),(0,-11,0)):
      ball((0,0,0),(.073,.077,.168),'db9652',0,16,8,.59)
   plant(.012,.902,-.135,.065)
  with at((-2.09,0,-.326),(0,90,0)):picture(0,1.625,.027,.74,.879,2)
def rest():
 with at((-15.13,0,0),tag='rest'):
  ceiling(0,.25,.189,2.63)
  box((0,.209,-1.311),(1.863,.333,2.511),honey,.084,1)
  hit((0,.291,-1.311),(1.863,.58,2.511))
  box((0,.446,-1.296),(1.844,.199,2.457),paper,.098,2)
  box((0,.559,-.859),(1.892,.189,1.714),'b6c9a6',.092,2,.052,5)
  box((0,.645,-1.574),(1.896,.136,.33),'d4e3bd',.065,2,.05)
  pillow((0,.702,-2.062),(1.022,.734,.298),paper,(-69,0,0))
  for x in [-.544,.544]:pillow((x,.794,-2.282),(.71,.71,.319),navy,(-17,0,x*18))
  picture(0,1.947,-2.648,1.327,.773,2)
  with at((-1.011,1.594,-.561),(0,90,0)):lamp(0,0,0,wall=True)
  softmat(0,1.086,1.898,1.472,'adb698','e5d8b5')
  pillow((-.587,.175,1.073),(.63,.604,.279),paper,(-72,38,0))
  hit((-.587,.173,1.073),(.502,.302,.512))
def gamepad(x,y,z):
 with at((x,y,z),(-33,0,0)):
  box((0,0,0),(.36,.192,.081),paper,.04,0)
  for s in [-1,1]:
   with at((s*.145,-.043,0),(0,0,s*22)):
    box((0,0,0),(.108,.241,.109),paper,.052)
   ball((s*.061,-.021,.047),(.051,.051,.042),ink)
  for a in [0,90]:
   with at((-.126,.022,.05),(0,0,a)):box((0,0,0),(.066,.023,.019),ink,.005)
  for j in range(4):ball((.119+.031*sin(j*pi/2),.02+.031*cos(j*pi/2),.047),(.026,.027,.017),[petal,honey,sky,aqua][j])
def games():
 with at((6.35,0,0),tag='play'):
  ceiling(-1.207,-.68,.26,3.78)
  beacon(.413,2.365,-2.636)
  ceiling(1.957,.66,.247,3.71)
  with at(tag="media"):
   cupboard(-1.586,-2.225,2.416,.5,.592,oak,4)
   for s in [-1,1]:
    with at((-1.652+s*.981,.546,-2.189)):
     ball((0,0,0),(.142,.115,.147),'7a9ea9',2,26,12,.625)
     ball((0,.065,0),(.047,.038,.041),'7ce1d2',4,16,8)
  with at((-1.652,.493,-2.285),tag="media"):
   for s in [-1,1]:rod((s*.697,.005,.108),(s*.611,.147,0),.029,ink)
   box((0,.608,0),(1.576,.914,.105),ink,.045)
   box((0,.609,.057),(1.508,.841,.023),'273665',.011,10,.121)
   action('tv',(0,.74,.038),2.573)
   box((0,.064,.186),(.758,.079,.153),ink,.016)
   for i in range(3):ball((.267+.027*i,.064,.263),(.011,.01,.008),aqua)
  box((-1.432,2.257,-2.488),(2.539,.09,.366),honey,.037,1)
  plant(-2.344,2.311,-2.471,.083,2)
  for i,c in enumerate([sea,sky,milk]):box((-.676,2.341+i*.065,-2.486),(.36,.06,.256),c,.01,9)
  for i,c in enumerate([honey,aqua,petal]):box((-1.649+i*.206,2.412,-2.451),(.181,.21,.221),c,.024,2)
  with at(tag="padset"):
   for x in [-2.245,-1.175]:
    pouf(x,-.879,'7896bd',.378)
    gamepad(x,.492,-.89)
  softmat(.911,1.134,3.72,2.107,'f8dfc3','dfb593')
  with at(tag="padset"):pouf(-.292,-.427,'a49bb2',.433)
  with at((1.117,0,-1.711),tag="castle"):
   with scaled(.858,.727,.89):castle()
   hit((0,1.12,0),(3.456,2.25,.773))
   for j in range(4):
    with at(tag="front",cast=False):box((rand(-.67,1.356),.136,.788+rand(-.15,.394)),(.247,.273,.247),choice([peach,sky,honey,paper]),.033,2)
   hit((.274,.145,.887),(2.143,.304,.895))
  with at((1.267,.338,1.18),(0,17,1),tag="whale"):
   with scaled(1.092,1.111,1.):blue_whale()
  action('toy',(1.102,.383,1.002),1.852)
  hit((1.311,.377,1.173),(1.67,.735,.817))
  with at((2.71,1.818,-.219),(0,-90,0),tag='front',cast=False):lamp(0,0,0,wall=True)
  with at((2.985,0,1.152),(0,-90,0),tag='front',cast=False):picture(0,1.52,.073,1.135,.918,1)
  with at((-2.994,0,.226),(0,90,0),tag='front',cast=False):picture(0,1.595,.063,1.11,.76,2)
def desk(x,z,c):
 with at((x,0,z)):
  box((0,.844,0),(1.698,.096,.771),honey,.043,1)
  hit((0,.441,0),(1.667,.868,.731))
  for s in [-1,1]:
   for t in [-1,1]:rod((s*.708,0,t*.283),(s*.699,.82,t*.259),.044,tea,1,.06)
  box((.459,.693,0),(.623,.232,.607),oak,.029,1)
  handle(.459,.691,.315)
  chair(-.188,.67,-9,c)
  with at((-.147,.908,.098),(0,9,0)):
   box((0,0,0),(.624,.036,.347),navy,.014,9)
   for i in [-1,1]:
    with at((.144*i,.022,0),(0,0,i*5)):
     box((0,0,0),(.294,.042,.328),paper,.009,9)
     for j in range(9):
      box((.002,.023,.023*j-.084),(.224-.021*(j%3),.004,.005),sea,.001,9,.14,1)
  with at((-.611,.899,-.157)):
   cylinder((0,.017,0),.129,.047,tea)
   rod((0,.023,0),(0,.432,0),.019,gold,4)
   rod((0,.432,0),(.301,.616,.018),.019,gold,4)
   for v in [(0,.432,0),(.301,.616,.018)]:ball(v,(.082,.082,.082),tea)
   with at((.326,.497,.025),(0,0,17),cast=False):
    cylinder((0,0,0),.158,.163,'ffe599',6,.071)
    ring((0,-.071,0),.15,.007,gold,4)
   light((.384,.342,.033),2,.111,1.814)
  for i in range(4):box((.542,.917+i*.061,-.131),(.352,.056,.281),[navy,sky,peach,milk][i],.008,9)
  cylinder((.52,.972,.165),.071,.171,aqua)
  for i in range(5):
   rod((.514,.921,.161),(.515+.047*sin(i*2.),1.18+rand(-.045,.049),.158+.043*cos(i*2.)),.01,choice([tea,navy,gold,petal]))
def reading_wall():
 # A pair of broad, shallow shelves behind the writing desks. Retain the
 # footprint of the original work area for everyone navigating the house.
 with at((0.,0.,-2.361)):
  for i in range(5):hit((-2.129+1.053*i,1.125,0),(.976,2.25,.52))
  with at((.21,0,0)):
   box((0,1.092,-.219),(4.569,2.198,.076),'976441',.021,1,.055)
   for x in [-2.251,0.,2.251]:
    box((x,1.091,0),(.118,2.165,.525),oak,.036,1,.043,5)
   for h in [.102,.698,1.159,1.655,2.188]:
    box((0.,h,0.),(4.597,.09,.549),honey if h>2.14 else oak,.025,1,.044,4)
   for s in [-1,1]:
    cx=s*1.127
    box((cx,.391,.107),(2.106,.498,.304),'b1744a',.027,1)
    for dx in [-.516,.516]:
     box((cx+dx,.395,.248),(.998,.475,.037),oak,.016,1)
     ball((cx+dx,.438,.293),(.068,.068,.051),gold,4)
    for j,y in enumerate([.746,1.206,1.703]):
     x=cx-1.03
     stop=cx+(1.025 if j!=0 else .716)
     i=0
     while x<stop-.085:
      width=rand(.086,.151)
      h=rand(.278,.396) if j!=0 else rand(.277,.35)
      if x+width>stop:break
      angle=0
      if i in [3,9] and x<stop-.313:
       angle=rand(-16,-9)
       x+=.061
      c=choice([aqua,'838ca6',sky,navy,'c28459','dfbb86','687f94','a1b5ac','40435a','f1d8ba','db9575','425173'])
      with at((x+width*.5,y+h*.5,rand(.021,.072)),(0,0,angle)):
       box((0.,0.,0.),(width,h,.328),c,.009,9,.084,2)
       box((0.,0.,-.006),(width*.77,h*.974,.298),paper,.003,9,.145,1)
       if i%4==2:
        for k in [.245,.303]:box((0,h*k,.165),(width*.843,.008,.004),tint(c,1.383),.001,9)
      x+=width+.011+(.047 if angle else 0.)
      if i%7==0:x+=.034
      i+=1
    for j,c in enumerate([sky,paper,navy,honey]):
     box((cx+.76,.781+j*.093,.072),(.455,.088,.284),c,.011,9)
    action('book',(cx,1.364,.259),1.72)
   plant(-2.018,2.244,.047,.115,2)
   box((-1.307,2.435,.007),(.744,.386,.431),'ffe4be',.063,2)
   box((-1.307,2.582,.007),(.766,.116,.446),milk,.037,2)
   ball((-1.307,2.418,.223),(.071,.068,.037),gold,4)
   for j,c in enumerate([navy,milk,honey]):box((-.517,2.295+j*.084,.012),(.526,.079,.33),c,.016,2)
   for s in [.554,1.501]:
    box((s,2.491,-.137),(.923,.521,.111),tea,.014,1)
    box((s,2.728,.004),(.951,.064,.399),honey,.017,1)
    for side in [-1,1]:box((s+.438*side,2.471,.004),(.047,.466,.392),honey,.016,1)
    for j,c in enumerate([sky,navy,milk,'8e9db6',tea]):
     h=rand(.31,.437)
     box((s-.304+j*.15,2.237+h*.5,.027),(.128,h,.299),c,.014,9)
def study():
 with at((-13.665,H,0),tag='study'):
  ceiling(.237,.355,.292,4.35)
  reading_wall()
  desk(-1.014,-.927,lilac)
  desk(1.017,-.927,lilac)
  rug(.02,.004,4.156,2.246,'dfbea1','b79469')
  with at((-2.68,0,.19),(0,90,0)):picture(0,1.612,.04,1.45,.96,0)
  with at((2.68,0,.537),(0,-90,0)):picture(0,1.422,.04,.799,1.16,1)
  with at(tag="front",cast=False):plant(-2.304,0,1.57,.161,1)
  hit((-2.304,.451,1.57),(.42,.926,.428))
def closet():
 with at((-8.74,H,0),tag='closet'):
  ceiling(0,0,.25,3.97)
  cupboard(-1.113,-2.137,1.381,2.299,.826,'e6c3a7',2)
  for j in range(2):
   box((-1.471+j*.706,2.49,-2.142),(.641,.348,.601),[milk,'fff2d9'][j],.045,3)
   box((-1.471+j*.706,2.613,-2.142),(.656,.107,.624),paper,.029,2)
   box((-1.471+j*.706,2.544,-1.839),(.132,.067,.027),gold,.012,4)
  # Low open shelf with two independent lidded linen boxes.
  hit((.632,.324,-2.137),(1.876,.648,.788))
  box((.632,.094,-2.137),(1.876,.132,.792),oak,.035,1)
  box((.632,1.171,-2.509),(1.871,2.159,.068),'9d6747',.02,1)
  for x in [-.283,1.542]:
   box((x,1.148,-2.147),(.096,2.264,.768),oak,.029,1)
  box((.648,2.299,-2.147),(1.954,.131,.818),honey,.04,1)
  rod((-.283,2.117,-2.167),(1.544,2.117,-2.167),.024,gold,4)
  for x in [-.013,.548,1.107]:
   with at((x,2.117,-2.167),(0,27,0)):
    tube(curve((0,-.124,0),(-.017,.122,0),(.081,.053,0),(.038,-.027,0)),.009,gold,4,7,Z)
    for s in [-1,1]:rod((0,-.123,0),(s*.244,-.287,0),.021,maple,1)
    rod((-.244,-.287,0),(.244,-.287,0),.019,maple,1)
  for j,x in enumerate([-.013,.548,1.107]):
   with at((x,2.123,-2.087)):
    with scaled(1.379,2.029,1.30):miniature_uniform(0,0,0,5,j==1)
  # Matching storage boxes beneath the single uniform design
  for x in [.194,1.023]:
   box((x,.397,-2.103),(.734,.465,.633),'fff4df',.063,2,.049,6)
   box((x,.606,-2.103),(.765,.141,.678),'fff7e6',.06,2,.049,6)
   ball((x,.48,-1.763),(.091,.081,.055),gold,4)
   for i in range(10):
    box((x+(i-4.5)*.062,.239,-1.785),(.033,.005,.006),'e2c7a4',.002,2,.1,1)
  for x,c in [(.165,sea),(.933,milk)]:
   box((x,2.492,-2.171),(.711,.262,.609),c,.039,2)
   box((x,2.616,-2.171),(.721,.057,.612),tint(c,.9),.024,2)
   ball((x,2.505,-1.851),(.092,.057,.024),gold,4)
  softmat(-.285,.281,2.37,1.845,'f4d9bd',milk)
  pouf(-1.326,.297,sea,.396)
  with at((1.603,0,-.041),(0,-31,0)):
   hit((0,1.,0),(.922,2.11,.737))
   with at((0,1.044,0),(-13,0,-5)):
    box((0,0,0),(.871,2.047,.122),tea,.056,1,.075,5)
    box((0,0,.061),(.737,1.873,.043),'a3bac9',.019,4)
    for s in [-1,1]:
     rod((s*.367,-.941,.075),(s*.367,.941,.075),.013,maple,1)
     rod((-.367,s*.941,.075),(.367,s*.941,.075),.013,maple,1)
    for i in range(2):
     with at((-.116+i*.057,.492,.084),(0,0,-28)):box((0,0,0),(.013 if i else .034,.695,.003),'b9cbce',.001,4)
   for s in [-1,1]:rod((.377*s,.042,-.371),(.377*s,1.49,-.079),.022,tea,1)
  with at((-1.722,1.733,-.281),(0,90,0)):lamp(0,0,0,wall=True)
def bed(x,z,sgn):
 with at((x,0,z),(0,sgn*90,0)),scaled(.864,1.,1.):
  hit((0,.443,0),(1.004,.91,2.468),'bed')
  for s in [-1,1]:
   for t in [-1,1]:
    cylinder((s*.437,.131,t*1.034),.053,.263,tea,1,.064)
  box((0,.176,.011),(1.105,.159,2.325),honey,.073,1)
  box((0,.301,.013),(1.152,.128,2.392),paper,.062,2,.043,6)
  box((0,.648,-1.143),(1.092,1.068,.128),honey,.059,1)
  box((0,.694,-1.076),(.931,.634,.063),oak,.026,1)
  box((0,.446,0),(1.065,.242,2.21),paper,.112,2,.059,5)
  # A single soft drape. The bent surface falls down the long sides,
  # rounds over the foot and has a narrow stitched return near the edge.
  def comforter():
   a,t=np.meshgrid(np.linspace(0,pi*2,165),np.linspace(0.,1.,37))
   # Even sampling with a rounded-rectangle footprint. Keep the mattress
   # inside the hem at every height, including diagonal viewing directions.
   pwr=13.67
   k=(abs(np.sin(a))**pwr+abs(np.cos(a))**pwr)**(-1./pwr)
   u=np.sin(a)*k; v=np.cos(a)*k
   amount=np.sin(t*pi*.5)
   x=.579*u*amount
   z=.311+.912*v*amount
   side=np.clip(abs(x)/.577,0.,1.)
   fold=np.cos(8.5*z+1.3*x)+.47*np.cos(15*z+.27)+.29*np.sin(27.4*z)
   x*=1.+.002*fold*side**3
   y=.65-(1.-np.cos(t*pi*.5))**2.21*(.293-.074*np.maximum(.0,-v)**8*(1.-np.abs(u)**2))
   y+=.0031*(np.sin(7.*x+z*2.)+.66*fold)*side**2
   y+=.02*np.exp(-((z+.178)/.144)**2)
   vs=np.stack([x,y,z],-1)
   nn=unit(np.cross(np.gradient(vs,axis=0),np.gradient(vs,axis=1)))
   nn[0]=[0.,1.,0.]
   surface(vs,nn,"7398c4",2)
   tube(vs[-1],.012,'7a9cc3',2,12,Y)
   tube(vs[-2],.0025,'8aafd3',2,8,Y)
   under=vs[-1].copy()
   under[:,0]*=.84
   under[:,2]=.311+(under[:,2]-.311)*.861
   under[:,1]+=.021
   border=np.stack([vs[-1],under],axis=0)
   normal=unit(np.cross(np.gradient(border,axis=0),np.gradient(border,axis=1)))
   surface(border,normal,'88abd2',2)
  comforter()
  ball((0,.576,-.412),(1.049,.169,.367),'f6efe2',2,52,23,.431)
  pillow((0,.773,-.894),(.882,.701,.317),paper,(-23,1,0))
  action('bed',(0,.623,.874),1.446)
def bedroom():
 with at((5.585,H,0),tag='sleep'):
  ceiling(-1.406,.262,.301,4.323)
  for s in [-1,1]:
   light((1.767*s,2.806,-.78),1,.338,1.729 if s>0 else 1.103)
   # Four beds face the aisle on each side. Slim shared nightstands sit
   # in the wider two gaps, with all eight beds accessible from the foot.
   for z in [-2.023,-.757,.413,1.679]:bed(2.39*s,z,-s)
   for z in [-1.39,1.046]:
    with at((3.372*s,0,z),(0,-90*s,0)):
     hit((0,.422,0),(.284,.851,.574),'nightstand')
     box((0,.429,0),(.272,.818,.558),oak,.047,1,.073,5)
     box((0,.832,0),(.294,.071,.581),honey,.032,1,.062)
     for y in [.277,.613]:
      box((0,y,.286),(.235,.314,.067),honey,.024,1)
      ball((0,y+.033,.327),(.056,.056,.053),gold,4)
    lamp(3.372*s,1.186,z)
   with at((3.734*s,0,-.213),(0,-90*s,0)):
    picture(0,1.871,.04,.739,.891,1 if s<0 else 2)
   with at((3.734*s,0,-1.87),(0,-90*s,0)):picture(0,1.83,.045,.79,.642,0)
   plant(.871*s,1.026,-2.522,.079)
  with at((0,.016,.053)):
   # Padded wool runner with a continuous rounded hem.
   ball((0,-.003,0),(1.845,.033,4.113),'f9d7ab',2,100,26,.259)
   a,t=np.meshgrid(np.linspace(0.,2*pi,141),np.linspace(.0,1.,65))
   ss=np.sin(a);cc=np.cos(a)
   radius=(np.abs(ss)**10+np.abs(cc)**10)**(-.1)
   pp=np.stack([.932*ss*radius*t,.019-.009*t**8,2.08*cc*radius*t],axis=-1)
   nn=pp*0.;nn[:,:,1]=1.
   surface(pp,nn,'f9dec0',2)
   tube(pp[-2],.009,'f8d7b9',2,11,Y)
   tube(pp[-5],.004,'fae2cc',2,8,Y)
  with at((-.469,.114,-1.553),tag='front',cast=False):whale(.356)
def nursery():
 with at((-.765,H,0),tag='nursery'):
  petals(-.339,3.042,.089)
  light((.238,2.81,1.718),1,.35,1.336)
  for i,xc in enumerate([-1.721,-.559]):
   with at((xc,0,-1.682),(0,3 if i==0 else -3,0)):
    hit((0,.585,0),(1.116,1.176,1.089))
    box((0,.402,0),(1.104,.137,1.051),maple,.063,1)
    box((0,.537,0),(.975,.146,.936),milk,.071,2)
    box((0,.595,.092),(.944,.087,.687),sky if i==1 else '9db8de',.041,2)
    for s in [-1,1]:
     for t in [-1,1]:
      cylinder((s*.508,.536,t*.482),.068,1.069,paper,2)
      ball((s*.508,1.069,t*.482),(.155,.155,.155),paper,2)
     for x in np.linspace(-.394,.394,6):
      cylinder((x,.716,.486*s),.038,.583,paper,2)
     rod((-.508,.942,.482*s),(.508,.942,.482*s),.067,paper,2)
     for z in np.linspace(-.32,.32,5):
      rod((.51*s,.391,z),(.51*s,1.074,z),.038,paper,2)
     box((.509*s,1.063,0),(.087,.101,.965),honey,.041,1)
    for x in np.linspace(-.4,.4,5):
     cylinder((x,1.117,-.48),.022,.205-.157*(x/.471)**2,milk,1)
    tube([(.507*sin(t),1.051+.238*cos(t),-.483)for t in np.linspace(-pi*.5,pi*.5,31)],.072,paper,2,16,Z)
    pillow((-.135,.805,-.299),(.557,.468,.174),sea if i==0 else paper,(-24,0,-6))
    with at((.114,.743,.065)):whale(.327)
  light((-1.128,1.885,-.148),1,.538,1.693)
  with at((-1.257,0,-1.59)):
   rod((0,3.04,0),(0,2.355,0),.013,tea)
   ring((0,2.266,0),.534,.02,honey,1)
   for j in range(7):
    a=j*2*pi/7;v=.516*sin(a);w=.516*cos(a)
    rod((0,2.491,0),(v,2.272,w),.008,oak)
    height=1.68+.217*sin(2.57*j)
    rod((v,2.266,w),(v,height,w),.005,tea)
    if j%2==0:
     with at((v,height,w),(0,20*j,0)):whale(.19)
    else:ball((v,height,w),(.151,.152,.151),milk,2)
  with at((1.437,0,-.84),(0,-24,0)):
   hit((0,.637,0),(1.379,1.368,1.1))
   for s in [-1,1]:
    for t in [-1,1]:rod((s*.446,0,t*.38),(s*.391,.412,t*.345),.051,tea,1,.065)
    box((s*.563,.531,0),(.252,.53,1.026),sea,.122,2,.066,4)
   box((0,.415,0),(1.133,.251,.949),sky,.124,2,.061,4)
   with at((0,.864,-.376),(-10,0,0)):box((0,0,0),(1.279,1.085,.377),sea,.174,2,.064,5)
   pillow((.209,.764,-.073),(.479,.464,.196),milk,(-13,-22,-11))
   # A casually folded cotton throw rounded over the right arm.
   t,w=np.meshgrid(np.linspace(0.,1.,63),np.linspace(-1.,1.,27))
   x=np.interp(t,[0,.22,.46,.65,.90,1.],[.16,.39,.599,.723,.758,.751])
   y=np.interp(t,[0,.15,.28,.46,.595,.722,1.],[.559,.66,.791,.837,.796,.613,.201])
   for j in range(3):
    for a in [x,y]:a[:,1:-1]=.25*(a[:,:-2]+2*a[:,1:-1]+a[:,2:])
   x+=.014*np.sin(w*10+t)*t
   y+=.013*np.sin(w*10+t)*(.974-.51*t)
   z=.113+.277*w+.131*t
   pp=np.stack([x,y,z],-1)
   normals=unit(np.cross(np.gradient(pp,axis=0),np.gradient(pp,axis=1)))
   surface(pp,normals,'f5d2ad',2)
   for j in [0,26]:tube(pp[j],.012,'ffe7cf',2,8,Z)
   for j in [1,58,61]:tube(pp[:,j],.006,'e2b282',2,8,X)
   for j in range(1,26,2):rod(pp[j,-1],pp[j,-1]-Y*.061,.006,milk,2)
  cupboard(.439,-2.195,.719,.718,.668,honey,1)
  lamp(.433,1.049,-2.249)
  picture(.436,1.755,-2.61,.663,.764,2)
  with at((1.689,0,-2.318)):
   hit((0,.926,0),(.899,1.863,.455))
   for s in [-1,1]:box((s*.425,.942,0),(.065,1.883,.455),oak,.021,1,.112)
   box((0,.937,-.209),(.835,1.851,.068),tea,.019,1)
   for j in range(5):
    y=.093+j*.435
    box((0,y,0),(.893,.057,.45),honey,.021,1)
    if j<4:
     for l in range(8):
      h=rand(.201,.359)
      box((-.321+l*.089,y+.035+h*.5,.013),(.076,h,.249),choice([paper,tea,navy,sea,sky,aqua,peach]),.008,9)
   plant(.099,1.875,.005,.132,2)
  softmat(-.147,.21,3.682,2.571,'f2cfaa','ffedd1')
  pouf(1.018,.759,'e6bda5',.394)
  with at((-2.277,0,.654),(0,90,0)):picture(0,1.637,.044,.955,.811,0)
def atelier():
 import studio
 studio.build()
def generate():
 structure();stair();hall()
 for name,proc in [('bath',bathroom),('rest',rest),('kitchen',kitchen),('games',games),('study',study),('closet',closet),('nursery',nursery),('bedroom',bedroom)]:
  print('build',name,flush=True);proc()
 atelier()
 bake_room(int(sys.argv[1]) if len(sys.argv)>1 else 40)
 file=base/'src/house.json';data=json.loads(file.read_text());data['house']=True
 file.write_text(json.dumps(data,indent=1),encoding='utf8')
if __name__=='__main__':generate()
