"""Rainy evening atelier. All dimensions match the first-person house, Y up."""
from interior import *
import shapes
PIGMENTS=['375692','72b3d5','e99e61','d85d55','ecc257','6da984','956c94','f6dec3']
PORCELAIN='ece4d6'
MOSS='598c58'
CX=12.625
EX=13.26
EZ=-.238
EASEL_YAW=-17.5
# The local plane of the stretched linen is just ahead of its painted surface.
Y=shapes.Y
def ellipse(x,z,rx,rz,y,h,c):
 a,b=np.meshgrid(np.linspace(-pi,pi,129),np.linspace(0.,1.,23))
 with at((x,y,z)):
  p=np.stack([np.cos(a)*rx*b,a*0,np.sin(a)*rz*b],axis=-1)
  surface(p,Y+np.zeros_like(p),c,2)
  t=np.linspace(0.,pi*2,185)
  tube(np.stack([np.cos(t)*rx,t*0.-.003,np.sin(t)*rz],axis=-1),h,c,2,10)
def bottle(x,y,z,k=0,r=.059):
 with at((x,y,z)):
  color=PIGMENTS[k%len(PIGMENTS)]
  cylinder((0,r*.887,0),r,r*1.754,color,0,r*.938,28,.011)
  cylinder((0,r*1.574,0),r*.711,r*.58,paper,0,r*.638)
  cylinder((0,r*2.024,0),r*.829,r*.473,sea if k%3 else tea,2,None,24)
  cylinder((0,r*.821,0),r*1.004,r*.53,cream_tube(k),9,r*.991,32,.003)
  ball((0,r*.82,r*1.003),(r*.469,r*.351,r*.052),color,9,18,12)
def cream_tube(k):return ['f6e4c3','f3dfcd','fef2d6'][k%3]
def stack(x,y,z,scale=1.,n=4):
 for i in range(n):
  with at((x+.017*sin(12*i),y+(.036+i*.071)*scale,z),(0,(-1)**i*(i+2),0)):
   box((0,0,0),(.386*scale,.072*scale,.273*scale),[sea,maple,petal,honey,aqua][i%5],.014,9)
   box((.011,0,.014),(.357*scale,.043*scale,.253*scale),paper,.008,9)
def swatch(x,y,z,w,h,color):
 with at((x,y,z)):
  box((0,0,0),(w+.021,h+.021,.045),tea,.008,1)
  box((0.,0,.019),(w-.033,h-.034,.035),color,.006,9,.109)
  for s in [-1,1]:
   box((s*(w-.016)*.5,0,.04),(.026,h,.018),honey,.007,1)
   box((0,s*(h-.016)*.5,.04),(w,.026,.018),honey,.007,1)
def ivy(x,y,z,direction):
 with at((x,y,z)):
  cylinder((0,.094,0),.114,.188,porcelain(),0,.15,22,.014)
  ring((0,.188,0),.144,.013,maple)
  for j in range(6):
   t=np.linspace(0.,1.,13)
   a=j*2.36
   v=curve(A([0,.15,0]),A([.165*sin(a),.564,.117*cos(a)]),A([.164*sin(a),.25,.198+.141*cos(a)]),A([.153*sin(a),-.321-.349*rand(.45,1.),.253+.108*cos(a)]),13)
   v[:,0]*=direction
   tube(v,.0075,'5a7631',0,6,X)
   for i in range(2,len(v)):
    k=1 if i%2 else -1
    with at(v[i]+A([.042*k,.0,.026]),(rand(-24,25),rand(-35,35),k*rand(18,61))):
     ball((0,0,0),(.108,.163,.057),choice(['79963e','7f9e43','5e823b','95a954','6c782c']),0,12,8)
def porcelain():return PORCELAIN
def cactus(x,y,z,u):
 with at((x,y,z)):
  cylinder((0,u*.6,0),u*.691,u*1.17,'edca9c',0,u*.827,30,.01)
  ring((0,u*1.13,0),.807*u,.079*u,paper)
  for j in range(21):
   a=j*2.4
   with at((.384*u*sin(a),1.264*u,.34*u*cos(a)),(0,j*137.,rand(-69,-18))):
    ball((0,.467*u,0),(.447*u,1.017*u,.389*u),choice(['44856d','669465','90a256']),0,14,8)
def radial_paint():
 # Low wooden thumb-hole palette with little squeezed dabs.
 with at((-.075,.176,.263),(-10.,-23.,7.)):
  with scaled(1.22,1.,.96):cylinder((0,0,0),.186,.026,honey,1,None,48,.011)
  for i in range(7):
   a=.49+i*.699
   x=.161*math.cos(a);z=.116*math.sin(a)
   ball((x,.019,z),(.073,.027,.057),PIGMENTS[(i+3)%7],0,20,12)
   ball((x-.009,.028,z-.007),(.037,.017,.033),tint(PIGMENTS[(i+3)%7],1.074),0,14,9)
  with at((.122,.014,-.044)):
   cylinder((0,0,0),.027,.004,choc,0,None,22,.001)
   ring((0,0,0),.029,.003,tea,1)
def brushes(x,y,z,r=.114):
 with at((x,y,z)):
  lathe((0,0,0),[(0.,0.),(r*.862,.0),(r,.027),(r,.124),(r*.839,.158),(r*.859,.18),(r*.98,.19),(r*.978,.204),(r*.844,.206),(r*.745,.189),(r*.72,.03),(.0,.034)],PORCELAIN,0,40)
  ring((0,.186,0),r*.93,.008,'77a4c5',2)
  with at((.0,.091,r*.999)):
   ball((-.006,.0,.0),(.115,.058,.013),sea,9,22,12)
   with at((.038,.012,-.003),(0,0,35)):ball((.014,0,0),(.046,.019,.014),sky,9)
   ball((-.029,.004,.007),(.009,.009,.006),ink)
  for j in range(8):
   a=rand(0,360)
   with at((0.,.082,.0),(0,45*j,rand(-29,-7))):
    L=rand(.252,.419)
    rod((0,0,0),(0,L,0),.01,[oak,tea,navy,maple,sea][j%5],1,.012)
    rod((0,L-.021,0),(0,L+.056,0),.014,gold if j%2 else 'aeb5c4',4,.017)
    ball((0,L+.083,0),(.047,.106,.04),[tea,'d6a672','efd3aa'][j%3],2,16,10)
def trolley(x,z):
 with at((x,0,z),(0,-26,0)):
  hit((0,.39,.0),(.758,.765,.497),'paint_cart')
  for y in [.145,.403,.667]:
   box((0,y,0),(.707,.066,.452),'739cb8',.026,2,.055)
   for s in [-1,1]:
    box((s*.332,y+.052,.0),(.05,.106,.458),sky,.021,2)
    box((0,y+.045,s*.206),(.683,.082,.041),'89acc8',.018,2)
  for s in [-1,1]:
   for s2 in [-1,1]:
    rod((s*.296,.064,s2*.179),(s*.296,.778,s2*.179),.026,sea,2)
    with at((s*.299,.058,s2*.165),(90,0,0)):
     cylinder((0,0,0),.055,.041,choc,0)
     cylinder((0,.019,0),.027,.017,gold,4)
   rod((s*.297,.704,0.),(s*.297,.873,0.),.021,sea,2)
  rod((-.292,.869,0.),(.292,.869,0.),.025,sky,2)
  for j in range(4):
   for t in range(2):bottle(-.207+j*.143,.696,t*.138-.078,5*j+t,.058+.007*((t+j)%3))
  for j in range(3):
   for k in range(2):
    cylinder((.193*(j-1),.239+k*.263,.035),.082,.122,[PIGMENTS[2*j+k],paper][k],0)
    cylinder((.193*(j-1),.305+k*.263,.035),.089,.034,[sea,sky,peach][j],0)
def bookcase():
 with at((10.037,0,-.741),(0,75,0)):
  hit((0,1.12,0),(1.556,2.23,.449),'art_books')
  box((0,1.123,-.187),(1.484,2.22,.055),tea,.019,1)
  for s in [-1,1]:
   box((s*.721,1.119,0),(.079,2.222,.445),oak,.029,1,.122)
   box((s*.345,.247,0),(.656,.38,.366),sky,.043,2,.061)
   ball((s*.345,.288,.201),(.063,.061,.056),gold,4)
  for j,y in enumerate([.05,.474,.911,1.343,1.786,2.222]):
   box((0,y,.0),(1.522,.079,.462),honey,.028,1,.071)
   if j in [1,2,3,4]:
    x=-.669
    for i in range(11):
     if x>.54:break
     if j in [2,4] and i==7:
      if j==2:stack(.417,y+.037,0.,.91,3)
      else:cactus(.419,y+.04,.012,.127)
      break
     w=rand(.064,.143)
     h=rand(.217,.339)
     c=choice([paper,ink,sea,sky,petal,peach,honey,aqua,'aa8877'])
     with at((x+w*.5,y+.038+h*.5,.036),(0,0,-8 if i==10 else 0)):
      box((0,0,0),(w,h,.263),c,.01,9)
      if i%3:
       for s in [-1,1]:box((0,h*.29*s,.132),(w*.93,.013,.004),maple,.001,9,.1,1)
     x+=w+.01
  ivy(.469,2.265,.064,1)
  stack(-.332,2.265,0,1.,3)
def easel():
 with at((EX,0,EZ),(0,EASEL_YAW,0)):
  for s in [-1.,1.]:
   base=(s*.449,.031,.066)
   rod(base,(s*.281,1.614,-.14),.041,oak,1,.044,18)
   ball(base,(.103,.046,.105),tea,1,18,12)
   rod((s*.334,1.146,-.112),(s*.294,.149,-.49),.022,honey,1)
  rod((0.,1.37,-.102),(0.,.034,-.592),.044,tea,1,.054)
  hit((0,.719,-.176),(.958,1.438,.619),'art_stand')
  with at((0,.937,.091),(-8.,0.,0.)):
   box((0,.064,-.126),(.115,1.706,.106),honey,.031,1,.063)
   for s in [-1,1]:
    box((0,.541*s,-.029),(1.201 if s<0 else .567,.079,.239),oak,.023,1,.068)
    box((0,.549*s,.085),(1.204 if s<0 else .588,.056,.061),honey,.018,1,.058)
    if s>0:
     ball((.0,.631,.069),(.098,.098,.092),tea,1,22)
     cylinder((0.,.61,-.044),.037,.121,gold,4)
   box((0,0,0),(1.021,1.021,.072),'f4deb9',.021,2,.051)
  action('easel',(0,.857,.119),2.19)
  # The stool and brushes scale to the height of a seated doll.
  with at((0,.0,.683)):
   for a in range(4):
    with at((0,0,0),(0,a*90+45,0)):
     rod((0,.036,.179),(0,.263,.119),.032,tea,1,.041)
   cylinder((0,.238,0),.233,.067,oak,1,None,44,.02)
   ball((0,.301,0),(.476,.112,.477),'f6d5a6',2,52,16,.646)
   with scaled(1.,.95,1.):ring((0,.321,0),.232,.008,'ca9065',2,52)
   hit((0,.163,0),(.424,.325,.424),'art_seat')
  with at((-.65,0,.209)):
   cylinder((0,.11,0),.246,.178,oak,1,None,42,.031)
   cylinder((0,.20,0),.259,.042,honey,1,None,48,.012)
   brushes(0,.22,.007)
   radial_paint()
   hit((0,.228,.04),(.427,.452,.49),'brushes')
def wall():
 # Hanging rails and three real picture frames. Surfaces get their images in Godot.
 with at((15.638,0,.194),(0,-90,0)):
  rod((-2.408,2.488,0.),(2.374,2.488,0.),.029,honey,1)
  for s in [-1,1]:
   rod((s*2.21,2.488,-.093),(s*2.21,2.488,.019),.024,tea,1)
   ball((s*2.381,2.488,0.),(.117,.094,.094),gold,4)
  for j in range(3):
   x=(j-1)*1.127
   y=1.649+[.051,-.052,.083][j]
   for s in [-1,1]:
    rod((x+.084*s,2.48,0.),(x+s*.24,y+.356,.04),.0082,tea,1)
    with at((x+.084*s,2.488,0.),(0,0,90)):ring((0,0,0),.047,.012,gold,4,18)
   swatch(x,y,.042,.954,.954,paper)
   action("art"+str(j),(x,y,.139),2.96)
  ivy(-2.023,2.193,.021,1)
  box((-2.041,2.178,.024),(.496,.073,.244),oak,.015,1)
  for t in range(3):
   with at((1.923-t*.138,.0,.086+.105*t),(-9.-t*3.,0,0)):
    swatch(0,.47-t*.077,.011,.626-t*.043,.936-t*.154,[milk,paper,'dbdfda'][t])
  hit((1.871,.423,.192),(.91,.92,.496),'artboards')
def drawers():
 with at((12.313,0,-2.252)):
  box((0,.453,.0),(4.018,.871,.588),oak,.032,1,.109)
  box((0,.919,0),(4.104,.089,.71),honey,.025,1,.065)
  for i in range(4):
   for j in range(2):
    x=i*.988-1.482
    box((x,.256+j*.398,.316),(.959,.378,.071),honey,.038,1,.067)
    ball((x,.311+j*.398,.369),(.096,.09,.077),gold,4,16,9)
  hit((0,.46,-.01),(4.095,.92,.728),'art_cabinet')
  stack(-1.392,.966,0.,.8,3)
  cactus(-.896,.965,.006,.143)
  stack(-.341,.965,.003,.686,2)
  plant(1.46,.972,.032,.104,2)
  brushes(1.01,.962,.068,.093)
  for j in range(4):bottle(.17+j*.149,.963,.121,j+2)
  lamp(-1.85,1.216,.047,.73)
def build():
 import house
 with at(tag='studio'):
  house.slab(9.51,15.861,-2.849,4.599,-.056,.117,'e5b88f',8,.069)
  house.slab(9.571,15.86,-2.859,4.601,3.127,.172,'efc7a1',7,.096)
  box((15.751,1.542,.843),(.187,3.149,7.439),'edc39f',.032,7,.083)
  for x in [9.60,15.641]:
   box((x,.086,-.166),(.064,.162,5.028),maple,.021,1,.092)
  box((15.632,.087,3.404),(.064,.162,2.13),maple,.017,1,.117)
  box((15.71,1.535,2.265),(.231,3.064,.213),peach,.038,2)
  # Clear opening from the game-room corridor. Timber jambs and lintel.
  for z in [2.475,4.409]:
   box((9.514,1.208,z),(.218,2.417,.123),honey,.029,1,.088)
   hit((9.514,1.19,z),(.224,2.38,.14),'art_entry')
  box((9.514,2.731,3.438),(.216,.737,2.097),'f3cbad',.032,7,.12)
  box((9.514,2.344,3.438),(.241,.141,2.098),oak,.042,1,.098)
  # Rear wall and rain window.
  with at((11.95,0,0)):
   for x1,x2 in [(9.535-11.95,-1.32),(2.04,3.846)]:
    box(((x1+x2)*.5,1.531,-2.773),(x2-x1,3.102,.16),'efc6a4',.003,7,.062,1)
   for y,h in [(.504,1.008),(2.828,.55)]:box((.36,y,-2.773),(3.36,h,.16),'efc6a4',.003,7,.064,1)
   windows()
  box((12.639,.08,-2.664),(6.134,.16,.068),maple,.02,1)
  box((12.639,3.013,-2.65),(6.151,.125,.119),maple,.028,1)
  for x,z in [(11.28,.094),(14.119,.466)]:
   with at((x,.226,z)):pendant(0.)
  house.ceiling(11.036,3.537,.159,1.931)
  house.ceiling(14.336,3.537,.159,1.596)
  drawers()
  bookcase()
  plant(10.117,0,1.029,.226,0)
  hit((10.117,.408,1.048),(.53,.803,.506),'plant')
  ellipse(12.78,.306,1.733,1.371,.021,.016,'587397')
  ellipse(12.78,.306,1.624,1.269,.025,.009,'f3debb')
  ellipse(12.78,.306,1.533,1.182,.027,.007,'d6af85')
  ellipse(12.78,.306,1.516,1.166,.029,.006,'f6dfbc')
  wall()
  trolley(15.145,-.839)
  easel()
  for j in range(3):
   box((8.481+j*2.996,.013,3.466),(2.993,.023,1.048),'c9966f',.011,2,.065)
   box((8.481+j*2.996,.024,3.466),(2.962,.019,.97),'edd2aa',.009,2,.068)
   for s in [-1,1]:box((8.481+j*2.996,.035,3.467+s*.427),(2.948,.006,.019),oak,.001,2)
  with at(tag='front',cast=False):
   box((12.632,1.536,4.605),(6.275,3.176,.176),'edc6a7',.022,7,.086)
   box((12.631,.084,4.486),(6.266,.176,.088),maple,.021,1)
   box((12.631,2.99,4.463),(6.266,.122,.159),maple,.027,1)
   with at((12.833,0,4.517),(0,180,0)):
    for j in range(3):picture(-1.441+j*1.416,1.546,.036,1.125,.845,[1,2,0][j])
  # A short plinth and the dark blue outside of the extension.
  box((12.703,-.192,.905),(6.68,.372,7.935),ink,.171,3,.163,6)
  box((15.931,1.471,.909),(.361,3.55,7.898),navy,.171,3,.164,6)
  box((12.648,3.269,.881),(6.563,.149,7.822),navy,.069,3,.173,6)
  box((12.691,-.134,4.614),(6.762,.267,.284),navy,.131,3,.16,5)
  box((12.69,.003,4.527),(6.741,.084,.175),maple,.041,2,.13)
