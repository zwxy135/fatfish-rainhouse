extends Node3D
const H=3.395
var NAMES=preload("res://needs.gd").NAMES.duplicate()
var KINDS=[0,1,2,3,2]
var HEIGHT=[.592,.556,.612,.409,.569]
var START=["meet","notes","cushion","bed7","study"]
var BEDS=["bed0","bed2","bed3","bed7","bed5"]
var PREF=[["play","window","landing","bench","gamehall","study","tea","rug"],["fridge","table","cook","bread","sink","cushion","dress","bench"],["notes","nurse","books","quiet","wardrobe","read","screen","welcome"],["small","stars","watch","nurse","quietplay","tea","mirror","cushion"],["screen","toys","dress","rug","whale","window","study","mirror"]]
var SPEED=[.477,.391,.469,.326,.476]
var TRAITS=["活泼爱挑战","乐于分享美食","细心爱读书","怕生要陪伴","安静爱观察"]
var profiles=[]
var nav=AStar3D.new()
var stops={}
var people=[]
var stairs=[]
var home
var rng=RandomNumberGenerator.new()
var active=true
var seconds=0.
var trips=0
var visits={}
var called=-1
var mood_time=0.
var visits_by_fish=[0,0,0,0,0]
var last_calls=[false,false,false,false,false]
var elapsed_walk=0.
var needs=preload("res://needs.gd").new()
var chat
var life
func cancel_visits():
 if life:life.cancel_visits()
func point(v):
 return Vector3(v[0],v[1],v[2])
func init(game):
 home=game
 if home.guest_mode:
  profiles=needs.json("res://guests.json").guests
  for card in profiles:
   NAMES.append(card.name)
   START.append(card.start)
   KINDS.append(preload("res://plush.gd").canonical(card.kind))
   HEIGHT.append(card.height)
   SPEED.append(maxf(.344,[.477,.391,.469,.336][int(card.kind)]*card.speed))
   BEDS.append(["bed1","bed4","bed6"][BEDS.size()%3])
   PREF.append(card.favorite)
   TRAITS.append(card.trait)
   visits_by_fish.append(0)
   last_calls.append(false)
 var layout=JSON.parse_string(FileAccess.get_file_as_string("res://paths.json"))
 if home.test:rng.seed=316
 else:rng.randomize()
 for j in layout.points.size():
  nav.add_point(j,point(layout.points[j]))
 for pair in layout.edges:nav.connect_points(int(pair[0]),int(pair[1]))
 for j in layout.stair:stairs.append(int(j))
 for a in layout.stops:stops[a[0]]=[int(a[1]),a[2],float(a[3]),point(a[4])]
 for j in NAMES.size():
  var obj=load("res://plush.gd").new().init(KINDS[j],home.mat.get_shader_parameter("grain"))
  home.on_doll(obj)
  add_child(obj)
  obj.name="Resident%d"%j
  var state=stops[START[j]]
  var current=nav.get_point_position(state[0])
  var bed=state[1]=="sleep"
  var pose="sit" if bed else state[1]
  var raised=state[3].y>current.y+.1
  obj.position=state[3] if raised else current
  obj.scale=Vector3.ONE*HEIGHT[j]
  obj.rotation.y=-.21 if bed else state[2]
  var f={"id":j,"obj":obj,"at":state[0],"station":START[j],"path":[],"goal":state[0],"pos":obj.position,"status":pose,"left":[12.,13.,19.,24.,16.][j] if j<5 else 6.+float((j*17)%23),"rest":0.,"sit":0. if pose=="idle" else 1.,"motion":0.,"blink":0.,"phase":0.,"speed":0.,"wait":0.,"clock":rng.randf_range(0.,6.),"target_yaw":obj.rotation.y,"pet":0.,"tilt":0.,"swing":0.,"hop":0.,"travel":0.,"forced":false,"next":"","look":0.,"footing":obj.position.y,"sleep_span":0.,"nudge":Vector3.ZERO,"hesitate":0.,"avoid":Vector3.ZERO,"look_wait":0.,"actual":obj.position,"side_map":{},"give_way":0.,"waited":0.}
  people.append(f)
  animate(f,0.)
 if home.test and !home.save_root.is_empty():
  var slot=home.save_root+("/twenty" if home.guest_mode else "/five")
  DirAccess.make_dir_recursive_absolute(slot)
  var fresh=needs.latest(slot,people.size()).is_empty()
  if fresh:
   for j in 5:needs.data.append(needs.base(j))
  needs.load_home(fresh,home.guest_mode,profiles,home.save_root)
  needs.testing=false
 else:needs.load_home(home.test,home.guest_mode,profiles)
 chat=preload("res://speech.gd").new()
 add_child(chat)
 chat.init(home,self,needs)
 life=preload("res://routine.gd").new()
 life.init(self)
 cast_floor_shadows()
 return self
func demand(f):
 return life.choose(f)
func set_target(f,key):
 var id=stops[key][0]
 f.goal=id
 f.station=key
 f.forced=false
 f.status="getup"
 f.left=0.
func call_to(j,voluntary=false,replan=false):
 if !active:return false
 var f=people[j]
 if f.status=="held":return false
 if home.plane==2:
  if !voluntary:home.say("先走到楼梯平台外，再叫她过来")
  return false
 var origin=Vector3(home.pos.x,home.floor_y,home.pos.z)
 var forward=Vector3(-sin(home.yaw),0,-cos(home.yaw))
 var dest=origin+forward*.96
 var score=INF
 var node=-1
 for candidate in nav.get_point_ids():
  var location=nav.get_point_position(candidate)
  if absf(location.y-origin.y)>.068 or candidate in stairs:continue
  var distance=location.distance_to(origin)
  if distance<.656 or distance>1.91:continue
  var alignment=forward.dot((location-origin).normalized())
  var cost=location.distance_to(dest)+maxf(0.,.664-alignment)*.58+absf(distance-.985)*.62
  # Keep the single lane through door jambs available for through traffic.
  if people.size()>5:
   cost+=1.22*(1.-smoothstep(.249,.732,absf(location.z-2.56)))
   if location.z>2.07 and location.z<3.125 and (absf(location.x+5.743)<.61 or absf(location.x+4.105)<.61):cost+=.77
  if cost>=score:continue
  var occupied=false
  for other in people:
   if other.id==j or other.status=="held":continue
   var limit=.443*(HEIGHT[other.id]+HEIGHT[j])
   if location.distance_to(nav.get_point_position(other.goal))<limit or (other.status!="walk" and location.distance_to(other.pos)<limit):
    occupied=true
    break
  if occupied or !home.clear_to(location+Vector3.UP*.254):continue
  score=cost
  node=candidate
 if node<0:
  if !voluntary:home.say("附近站不下了，换个宽敞的地方再叫她吧")
  return false
 if !replan:
  if !voluntary:life.cancel_visits()
  life.interrupt(f)
 if voluntary:
  f.visit=true
  life.walking_to_owner=j
 else:
  last_calls[j]=false
  called=j
 f.next=""
 f.goal=node
 f.pet=0.
 f.forced=true
 f.look=0.
 if f.status in ["walk","listen"]:
  f.status="listen"
  f.target_yaw=atan2(home.pos.x-f.pos.x,home.pos.z-f.pos.z)
  f.left=.598
  f.speed=0.
 elif f.status=="hop" or f.status=="down":
  f.left=0.
 else:
  f.status="getup"
  f.left=0.
 if !voluntary:home.say(NAMES[j]+" 听见啦")
 return true
func route(f):
 f.path=Array(nav.get_id_path(f.at,f.goal))
 if f.path.is_empty():
  f.forced=false
  f.status="idle"
  f.left=3.
  return
 if f.pos.distance_to(nav.get_point_position(f.at))<.055:f.path.pop_front()
 f.status="walk"
 f.left=0.
func arrive(f):
 f.speed=0.
 f.travel=0.
 if f.forced:
  f.target_yaw=atan2(home.pos.x-f.pos.x,home.pos.z-f.pos.z)
  if !f.visit:
   last_calls[f.id]=true
   if called==f.id:called=-1
  f.station=""
  f.status="idle"
  f.left=19.
  f.look=19.
  f.forced=false
  if home.sound and !f.visit:home.sound.reaction(f.id,"chirp",true)
  life.attend(f)
  return
 if !stops.has(f.station):
  f.status="idle"
  f.left=4.
  return
 var s=stops[f.station]
 trips+=1
 visits_by_fish[f.id]+=1
 visits[f.station]=visits.get(f.station,0)+1
 f.target_yaw=s[2]
 if s[3].y>f.pos.y+.08:
  f.status="hop"
  f.hop=0.
  return
 settle(f)
func settle(f):
 var s=stops[f.station]
 f.target_yaw=s[2]
 f.status=s[1]
 f.left=rng.randf_range(8.,18.) if f.status=="idle" else rng.randf_range(16.,32.)
 if f.status=="sleep":
  f.status="lying"
  f.left=rng.randf_range(5.,10.)
  f.sleep_span=rng.randf_range(39.,74.)
 life.settle(f)
func walk(f,dt):
 if f.pet>.015:
  f.speed=0.
  return
 if f.path.is_empty():
  arrive(f)
  return
 var target=nav.get_point_position(f.path[0])
 var d=target-f.pos
 var dist=d.length()
 var angle=atan2(d.x,d.z)
 var delta=wrapf(angle-f.obj.rotation.y,-PI,PI)
 f.obj.rotation.y+=clampf(delta,-dt*5.17,dt*5.17)
 var speed=SPEED[f.id]*(1.24 if f.forced else 1.)
 if absf(d.y)>.049:speed*=.74
 if absf(delta)>.754:speed*=.033
 if f.path.size()==1:speed=minf(speed,.15+dist*2.6)
 # Slow for the resident in front, but let approaching pairs pass on their right.
 if f.hesitate>0.:speed*=.44
 if f.give_way>.0:
  speed=0.
  f.waited+=dt
 else:f.waited=maxf(0.,f.waited-2.*dt)
 f.speed=move_toward(f.speed,speed,dt*2.65)
 var step=minf(f.speed*dt,dist)
 if dist>.00001:
  elapsed_walk+=step
  f.pos+=d*step/dist
  f.phase+=TAU*step/(HEIGHT[f.id]*(.276 if KINDS[f.id]==1 else (.324 if KINDS[f.id]==3 else .348)))
  f.phase=fposmod(f.phase,TAU)
  f.travel+=step
 if dist-step<.0001:
  f.at=f.path.pop_front()
  f.pos=target
 if f.travel>140.:
  f.travel=0.
  route(f)
func hop(f,dt):
 var up=f.status=="hop"
 var a=nav.get_point_position(f.at)
 var b=stops[f.station][3]
 var gap=Vector2(b.x-a.x,b.z-a.z).length()
 var edge=minf(.768 if f.station!="small" else 1.273,gap)
 var remaining=gap-edge
 var climb=.928+maxf(edge-.765,0.)*.59
 var on_blanket=remaining/.413
 var length=climb+on_blanket
 f.hop=minf(1.,f.hop+dt/length)
 var t=(f.hop if up else 1.-f.hop)*length
 if !up and t<=climb and t+dt>=climb-.001 and f.wait<2.14:
  for guest in people:
   if guest.id!=f.id and guest.status!="held" and guest.actual.distance_to(a)<.478:
    f.hop=clampf(1.-climb/length,0.,1.)
    f.wait+=dt
    f.speed=0.
    return
 var r=clampf(t/climb,0.,1.)
 var lift=smoothstep(.076,.702,r)
 var to_edge=a.lerp(b,edge/gap)
 to_edge.y=b.y
 var old=f.pos
 if t<climb:
  f.pos=a.lerp(to_edge,smoothstep(.218,1.,r))
  f.pos.y=lerpf(a.y,b.y,lift)+.107*sin(r*PI)**2
  f.footing=lerpf(a.y,b.y,lift)
  f.speed=0.
 else:
  var walk_portion=clampf((t-climb)/maxf(on_blanket,.01),0.,1.)
  f.pos=to_edge.lerp(b,smoothstep(0.,1.,walk_portion))
  f.footing=b.y
  var distance=f.pos.distance_to(old)
  f.phase=fposmod(f.phase+TAU*distance/(.35*HEIGHT[f.id]),TAU)
  f.speed=minf(.454,distance/dt)
 var aim=b-a if up else a-b
 f.target_yaw=atan2(aim.x,aim.z)
 if f.hop>=1.:
  if up:
   f.pos=b
   if f.forced:f.status="getup"
   else:settle(f)
  else:
   f.pos=a
   if !f.forced:set_target(f,demand(f))
   route(f)
func wake(f):
 if f.rest>.02 or f.sit>.025:return
 var current=nav.get_point_position(f.at)
 if f.pos.y>current.y+.082 and stops.has(f.station):
  f.status="down"
  f.wait=0.
  f.hop=0.
 else:
  if !f.forced:set_target(f,demand(f))
  route(f)
func slide_around(f,center,direction,span):
 # A table corner can block a radial push. Slide along the free side of
 # the occupied circle, preferring the arc nearest the last rendered pose.
 if f.status!="walk":return
 center.y=f.pos.y
 var from=center.direction_to(Vector3(f.actual.x,center.y,f.actual.z))
 if from.length_squared()<.01:from=direction
 var start=(from*.77+direction*.23).normalized()
 var hand=1. if start.cross(direction).y>0. else -1.
 var radius=maxf(.285,minf(span,.434))
 for angle in [0.,.219,-.219,.436,-.436,.698,-.698,1.,-1.,1.35,-1.35,1.79,-1.79]:
  var spot=center+start.rotated(Vector3.UP,angle*hand)*radius
  if spot.distance_squared_to(f.pos)<.186 and clearance(spot):
   f.nudge=spot-f.pos
   return
func avoid_others(dt):
 for f in people:
  f.hesitate=maxf(0.,f.hesitate-dt)
  f.give_way=maxf(0.,f.give_way-dt)
  f.avoid=Vector3.ZERO
  if f.status!="walk" or f.path.is_empty():continue
  var forward=nav.get_point_position(f.path[0])-f.pos
  forward.y=0.
  forward=forward.normalized()
  for g in people:
   if f.id==g.id or g.status=="held":continue
   # Reserve the landing as the occupant walks to the edge of a cushion or bed.
   var obstacle=g.pos
   if g.status=="down" or (g.status=="hop" and g.hop<.38):
    obstacle=nav.get_point_position(g.at)
   if absf(obstacle.y-f.pos.y)>.334:continue
   var apart=f.pos-obstacle
   apart.y=0.
   var distance=apart.length()
   var touch=.325*(HEIGHT[f.id]+HEIGHT[g.id])
   if distance>touch+.62:
    f.side_map.erase(g.id)
    continue
   var side=Vector3(-forward.z,0.,forward.x)
   if g.status=="walk" and !g.path.is_empty():
    if g.path.size()==1 and stops.has(g.station) and stops[g.station][3].y>g.pos.y+.08 and f.waited<1.52:
     var landing=nav.get_point_position(g.goal)-f.actual
     if absf(landing.y)<.42 and landing.dot(forward)>.035 and landing.length()<touch+.24:f.give_way=.092
    var other=(nav.get_point_position(g.path[0])-g.pos).normalized()
    var alignment=other.dot(forward)
    if alignment>.1 or (alignment>-.46 and f.id>g.id):
     if apart.dot(forward)<-.001 and (alignment>.68 or apart.dot(other)>-.02 or f.id>g.id):
      f.hesitate=.118
      if distance<touch+.181 and f.waited<2.35:f.give_way=.084
     elif alignment>.61:continue
   else:
    # Only one doll can use the narrow strip between the sofa and the chairs
    # while climbing. Yield along the path until the cushion clears the lane.
    if g.status=="hop" and f.waited<1.52:
     var landing=nav.get_point_position(g.at)
     var offset=landing-f.actual
     if absf(offset.y)<.42 and offset.dot(forward)>.035 and offset.length()<touch+.24:
      f.give_way=.092
    if !f.side_map.has(g.id):
     # When a walker becomes a sitter, keep passing on the side the
     # rendered bodies already occupy. Their route points can coincide.
     var option=1. if (f.actual-g.actual).dot(side)>0. else -1.
     for shift in [.145,.286,.377]:
      if !clearance(obstacle+side*option*shift) and clearance(obstacle-side*option*shift):
       option*=-1.
       break
     f.side_map[g.id]=option
    side*=f.side_map[g.id]
   var extent=(.639 if g.status=="walk" else 1.17)*touch
   var intensity=1.-smoothstep(.221,touch+.505,distance)
   f.avoid+=side*extent*intensity
  f.avoid=f.avoid.limit_length(.454)
 for f in people:
  var blend=f.nudge.lerp(f.avoid,1.-exp(-8.6*dt))
  if blend.length_squared()>.00001 and !clearance(f.pos+blend):
   blend=safe_displacement(f.pos,blend)
  f.nudge=blend
 # Keep the soft bodies apart in narrow corners during a turn.
 for pass_id in 2:
  for f in people:
   for g in people:
    if f.id>=g.id or g.status=="held" or f.status=="held":continue
    var a=f.pos+f.nudge
    var b=g.pos+g.nudge
    # Give walkers room to steer before a resident touches the floor.
    # Render positions have a speed limit, so reacting only at ankle
    # height leaves too little time in a narrow aisle.
    if f.status=="down" and g.status=="walk" and f.hop>.40:a=nav.get_point_position(f.at)
    if g.status=="down" and f.status=="walk" and g.hop>.40:b=nav.get_point_position(g.at)
    if absf(a.y-b.y)>.27:continue
    var span=.343*(HEIGHT[f.id]+HEIGHT[g.id])
    var delta=a-b
    delta.y=0.
    if delta.length_squared()>=span*span:continue
    var distance=delta.length()
    var dir=delta.normalized() if distance>.005 else Vector3.RIGHT
    var step=dir*(span-distance)
    var okf=f.status=="walk" and clearance(a+step*.6)
    var okg=g.status=="walk" and clearance(b-step*.6)
    if okf and okg:
     f.nudge+=step*.5
     g.nudge-=step*.5
    elif okf and clearance(a+step):f.nudge+=step
    elif okg and clearance(b-step):g.nudge-=step
    elif distance<minf(.307,span-.003):
     if g.status!="walk":slide_around(f,b,dir,span)
     elif f.status!="walk":slide_around(g,a,-dir,span)
     elif okf:slide_around(f,b,dir,span)
     else:slide_around(g,a,-dir,span)
func update(dt):
 if !active:return
 seconds+=dt
 life.tick(dt)
 avoid_others(dt)
 for f in people:
  f.clock+=dt
  f.pet=maxf(0.,f.pet-dt)
  f.look=maxf(0.,f.look-dt)
  if f.status=="held":
   needs.needs(f.id,dt,"cuddle",false)
   continue
  life.advance(f,dt)
  match f.status:
   "walk":walk(f,dt)
   "listen":
    f.left-=dt
    if f.left<=0.:route(f)
   "hop","down":hop(f,dt)
   "getup":wake(f)
   _:
    f.left-=dt
    if f.left<=0. and f.pet<=0.:
     if f.status=="sit" and f.station.begins_with("bed") and !f.forced:
      f.target_yaw=stops[f.station][2]
      f.status="lying"
      f.job="sleep"
      f.left=6.
      f.sleep_span=rng.randf_range(38.,59.)
     elif f.status=="lying" and f.sleep_span>0.:
      f.status="sleep"
      f.left=f.sleep_span
      f.sleep_span=0.
     elif f.status=="sleep":
      f.status="lying"
      f.left=2.07
     else:
      life.complete(f)
      f.status="getup"
  animate(f,dt)
 if home.atelier:home.atelier.refresh(dt)
 cast_floor_shadows()
func cast_floor_shadows():
 var feet=PackedVector4Array()
 var state=PackedVector4Array()
 for f in people:
  var p=f.obj.position
  var y=f.obj.rotation.y
  feet.append(Vector4(p.x,p.y,p.z,0. if f.status=="held" else HEIGHT[f.id]))
  state.append(Vector4(sin(y),cos(y),f.sit,f.rest))
 feet.resize(20)
 state.resize(20)
 home.mat.set_shader_parameter("resident_count",people.size())
 home.mat.set_shader_parameter("doll_foot",feet)
 home.mat.set_shader_parameter("doll_pose",state)
 if home.trim and home.is_cutaway:
  var shadow_points=PackedVector4Array()
  var contacts=PackedVector4Array()
  for f in people:
   var p=f.actual
   var q=home.Plan.position_for(p)
   var mask=1. if p.x>=-6.458 and p.x<=-3.466 and p.z<3.318 else 0.
   shadow_points.append(Vector4(q.x,q.y,q.z,mask*HEIGHT[f.id]))
   contacts.append(Vector4(q.x,q.y,q.z,HEIGHT[f.id]))
  contacts.resize(20)
  shadow_points.resize(20)
  home.trim.set_shader_parameter("resident_count",people.size())
  home.mat.set_shader_parameter("mini_feet",contacts)
  home.trim.set_shader_parameter("doll_foot",shadow_points)
func pet(j):
 var f=people[j]
 if f.status in ["hop","down"]:return
 f.pet=1.23
 f.look=4.9
 if home.sound and f.status not in ["lying","sleep"]:home.sound.reaction(j,"pat",true)
 life.pat(f)
 if f.status=="walk":f.speed=0.
 if f.status!="sleep" and f.job!="paint":f.left=maxf(4.,f.left)
 home.say(NAMES[j]+" 睡得正香" if f.status=="sleep" else "轻轻摸了摸"+NAMES[j])
func animate(f,dt):
 var obj=f.obj
 var d=home.pos-f.pos
 var near=Vector2(d.x,d.z).length()
 var moving=f.status=="walk"
 var lying=f.status in ["lying","sleep"]
 var eye=0.
 var head=0.
 if !moving:
  if f.status not in ["hop","down"]:f.speed=0.
  var goal=f.target_yaw
  if f.status=="idle" and f.look<=0.:goal+=.119*sin(.81*f.clock)+.04*sin(1.391*f.clock+.22)
  var occupied=f.get("job","") in ["read","game","eat","food","cook","paint"]
  if occupied and f.status in ["idle","sit"] and !f.get("preview",false):
   head=.092 if f.job=="read" else .045
  if f.get("job","")=="paint":head=-.136+.052*sin(f.clock*2.12)+.027*cos(f.clock*.591)
  if f.get("job","")!="paint" and f.get("turn_back",0.)<=0. and !(f.obj.hands and f.obj.hands.pickup and f.obj.hands.timer<.82) and (f.look>0 or (!occupied and near<1.48 and absf(d.y)<1.87)) and !lying and f.status in ["idle","sit"] and !home.house_mode and !f.get("preview",false):
   goal=atan2(d.x,d.z)
   # Match the actual viewing elevation. Never tilt toward a camera at eye
   # height, and keep the head centered on the collar even in close-up.
   var eye_y=[.564,.511,.560,.515][f.obj.kind]-.061*f.sit
   var elevation=atan2(d.y-HEIGHT[f.id]*eye_y,maxf(.16,near))
   head=-clampf(elevation*.718,-.104,.512)
  obj.rotation.y=lerp_angle(obj.rotation.y,goal,1.-exp(-4.7*dt))
 f.motion=move_toward(f.motion,minf(1.,f.speed*2.92),dt*6.45)
 f.tilt=lerpf(f.tilt,head,1.-exp(-4.24*dt))
 f.swing=lerpf(f.swing,cos(f.phase-.84)*f.motion+.296*sin(f.clock*2.05),1.-exp(-11.*dt))
 var resting=f.status=="sit" or lying or f.rest>.04
 f.sit=move_toward(f.sit,float(resting),dt*1.374)
 f.rest=move_toward(f.rest,float(lying and f.sit>.98),dt*.767)
 var blink_tick=fmod(f.clock+f.id*.655,4.14+(f.id%5)*.373)
 eye=1.-smoothstep(.016,.131,absf(blink_tick-.233))
 if f.status=="sleep":eye=smoothstep(.73,.97,f.rest)
 elif f.pet>0:eye=smoothstep(.032,.35,f.pet)
 f.blink=move_toward(f.blink,eye,dt*14.)
 var breathing=sin(f.clock*(1.75 if lying else 2.88))
 var pat=sin(f.pet*PI/1.23)
 var mat=obj.fabric
 mat.set_shader_parameter("phase",f.phase)
 mat.set_shader_parameter("step_weight",f.motion)
 mat.set_shader_parameter("sit",smoothstep(0.,1.,f.sit))
 mat.set_shader_parameter("rest",smoothstep(0.,1.,f.rest))
 mat.set_shader_parameter("blink",f.blink)
 mat.set_shader_parameter("joy",1. if f.pet>0. and f.status!="sleep" else 0.)
 mat.set_shader_parameter("dream",smoothstep(.13,.98,f.rest))
 mat.set_shader_parameter("swing",f.swing)
 mat.set_shader_parameter("breath",breathing)
 mat.set_shader_parameter("tilt",f.tilt+.063*pat)
 mat.set_shader_parameter("level",home.light_level*.71+(.29 if home.small_on else 0.))
 if f.nudge.length_squared()>.000005 and !clearance(f.pos+f.nudge):
  f.nudge=safe_displacement(f.pos,f.nudge)
 var p=f.pos+f.nudge
 if dt>0. and f.status not in ["hop","down"] and !f.actual.is_equal_approx(Vector3.ZERO):
  var nearest=Vector2(f.actual.x,f.actual.z)
  var reach=nearest.move_toward(Vector2(p.x,p.z),.975*dt)
  var soft=Vector3(reach.x,p.y,reach.y)
  if p.distance_squared_to(soft)>.0000002:
   if !clearance(soft) and moving:
    # A straight step can cross the inside of a rounded chair leg.
    # Follow its tangent until the direct step becomes safe again.
    var base=Vector3(nearest.x,p.y,nearest.y)
    for angle in [.28,-.28,.55,-.55,.826,-.826,1.12,-1.12,1.46,-1.46]:
     var along=base+(soft-base).rotated(Vector3.UP,angle)
     if clearance(along):
      soft=along
      break
   if clearance(soft):
    p=soft
    f.nudge=p-f.pos
 if f.status not in ["hop","down"]:
  f.footing=p.y
  if f.at in stairs and absf(f.pos.x+4.925)<1.64 and f.pos.z<=2.7 and f.pos.z>-.785:
   var low=p.x< -4.925
   var elevation=(2.39-p.z)/.288 if low else (p.z+.49)/.288
   var rise=floorf(elevation)+smoothstep(.434,.988,fposmod(elevation,1.))+1.
   var offset=0. if low else 1.6975
   p.y=offset+clampf(rise,0.,10.)*.16975+.004
   f.footing=p.y
  elif p.y<.06 or (p.y>=H and p.y<H+.06):
   var upstairs=p.y>2.
   var plane=H if upstairs else 0.
   p.y=plane+surface_at(p.x,p.z,upstairs)
   f.footing=p.y
 f.actual=p
 obj.position=p
 if obj.hands:obj.hands.adjust(f,dt)
func surface_at(x,z,upper):
 var rugs=[[-13.645,.004,2.078,1.123],[5.585,.053,.932,2.08]] if upper else [[-12.43,-.599,.865,.505]]
 var ovals=[[-9.025,.281,1.185,.9225],[-.912,.21,1.841,1.2855]] if upper else [[-15.13,1.086,.949,.736],[7.085,.943,1.926,1.1965],[12.78,.306,1.729,1.366]]
 for oval in ovals:
  if ((x-oval[0])/oval[2])**2+((z-oval[1])/oval[3])**2<1.:return .031
 if !upper and absf(x-.25)<1.965 and absf(z+.08)<1.42:return .043
 for rect in rugs:
  if absf(x-rect[0])<rect[2] and absf(z-rect[1])<rect[3]:return .032
 if absf(z-3.46)<.52 and x>-15.94 and (x<6.98 or (!upper and x<15.35)):return .035 if x>=6.98 else .032
 return .005
func aim():
 var nearest=-1
 var best=.935
 for f in people:
  if f.status=="held":continue
  var dir=f.obj.position+Vector3.UP*(.491-f.rest*.157)*HEIGHT[f.id]-home.pos
  var k=dir.normalized().dot(-home.lens.global_basis.z)
  if dir.length()<1.855 and k>best and absf(dir.y)<1.574 and home.clear_to(home.pos+dir):
   nearest=f.id
   best=k
 return nearest

func safe_displacement(base,shift):
 var low=0.
 var high=1.
 for j in 6:
  var ratio=(low+high)*.5
  if clearance(base+shift*ratio):low=ratio
  else:high=ratio
 return shift*low
func clearance(p):
 if p.z>4.21 or p.z< -2.435 or p.x< -16.157 or p.x>(9.138 if p.y>=3.07 else 15.416):return false
 if p.z<2.456 and p.x> -6.722 and p.x< -3.14:
  if p.x< -6.226 or p.x> -3.612:return false
  if p.z>-.769 and absf(p.x+4.925)<.363:return false
  return true
 var a2=Vector2(p.x,p.z)
 for b in home.boxes:
  if b[4]<=p.y+.068 or b[3]>=p.y+.59:continue
  var v=(a2-b[0])
  if v.length_squared()>(b[6]+.05)**2:continue
  v=v.rotated(b[2])
  if (v-v.clamp(-b[1],b[1])).length_squared()<.0484:return false
 return true
func activity(f):
 if f.task=="paint" and f.status=="walk":return "去画画"
 if f.status in ["idle","sit","walk"] and life:
  if f.visit and f.status=="walk":return "来找你"
  if f.job in life.TEXT:return life.TEXT[f.job]
 match f.status:
  "held":return "在怀里"
  "sit":return "坐着"
  "listen":return "听见啦"
  "walk":return "过来啦" if f.forced else "散步"
  "lying":return "躺着"
  "sleep":return "睡觉"
  "getup","down":return "起身"
  "hop":return "上床" if f.station.begins_with("bed") or f.station=="small" else "落座"
  _:return "歇脚"
