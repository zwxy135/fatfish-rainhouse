extends RefCounted
# Persistent simulation state only. No Nodes, cached meshes, dialogue, prompts,
# input events or serialised engine Objects go into a life record.
const VECTORS=["pos","actual","owner_at","avoid","nudge"]
const INTS=["at","goal","item_slot","food_left","retarget","talking_to","touches"]
const FLAGS=["forced","brought","visit","wait_for_owner"]
const STRINGS=["station","status","next","job","task","previous","offer_tag","owner_plan"]
const VALUES=["left","rest","sit","motion","blink","phase","speed","wait","clock","target_yaw","pet","tilt","swing","hop","travel","look","footing","sleep_span","hesitate","look_wait","give_way","waited","last_food","check_owner","proposal","solo_due","nap_due","wait_pickup","turn_back","offer_delay","speech_timeout","started","last_home"]
const POSES=["idle","sit","lying","sleep","walk","getup","down","hop","held","listen"]
const TIMERS=["affection_time","needs_time","trait_time","buddy"]
const VERSION=2
static var topology=""
static func map_id():
 if topology.is_empty():topology=FileAccess.get_sha256("res://paths.json")
 return topology
static func vec(p):
 return [p.x,p.y,p.z]
static func v3(a):
 return Vector3(a[0],a[1],a[2])
static func number(x,lo=-1.e10,hi=1.e10):
 return (x is float or x is int) and is_finite(x) and x>=lo and x<=hi
static func integer(x,lo,hi):
 return number(x,lo,hi) and x==int(x)
static func values(v,n):
 if !(v is Array) or v.size()!=n:return false
 for x in v:
  if !number(x):return false
 return true
static func record(g):
 var fam=g.family
 var life=fam.life
 var db=fam.needs
 var studio=g.atelier
 var rows=[]
 for f in fam.people:
  var a={"resident_id":f.id,"kind":fam.KINDS[f.id],"yaw":f.obj.rotation.y,"item":f.obj.hands.item,"path":f.path,"side_map":f.side_map}
  for key in VECTORS:a[key]=vec(f[key])
  for key in INTS:a[key]=f[key]
  for key in FLAGS:a[key]=f[key]
  for key in STRINGS:a[key]=f[key]
  for key in VALUES:a[key]=f[key]
  rows.append(a)
 var player={"pos":vec(g.pos),"body":[g.body.x,g.body.y],"plane":g.plane,"floor_y":g.floor_y,"pitch":g.pitch,"yaw":g.yaw,"kneel":g.hold_low,"seat":g.is_seated,"return":vec(g.saved_seat),"lights":g.lights_on,"lamp":g.gallery.previous.small if g.gallery else g.small_on,"tv":g.tv_on}
 var plan={"seconds":fam.seconds,"needs_elapsed":db.elapsed,"clock":life.elapsed,"queue":life.queue,"menu":life.menu,"chef":life.chef,"meal":life.new_meal,"visit":life.walking_to_owner,"visit_due":life.visit_due,"called":fam.called,"rng":str(fam.rng.state),"planner_rng":str(life.rng.state)}
 for key in TIMERS:plan[key]=db[key]
 var art={"clock":studio.clock,"next":studio.next_pick,"request":studio.request,"until":studio.hold_until,"first":studio.first,"page":studio.current.get("id",""),"nap":studio.nap}
 var carry={"id":g.carrier.id,"awake":g.carrier.awake,"age":g.carrier.age}
 return {"version":VERSION,"map":map_id(),"when":int(Time.get_unix_time_from_system()),"rows":rows,"player":player,"plan":plan,"art":art,"carry":carry}
static func valid_row(fam,i,a,version=VERSION):
 if !(a is Dictionary) or a.get("kind")!=fam.KINDS[i]:return false
 # Version 1 used row order and display text. Never load that text into the UI.
 if version==1:
  if !(a.get("name") is String) or a.name.is_empty() or a.name.length()>64 or a.has("resident_id"):return false
 elif version!=VERSION or !integer(a.get("resident_id"),i,i):return false
 if !integer(a.get("item"),0,3) or !number(a.get("yaw")):return false
 for key in VECTORS:
  if !values(a.get(key),3):return false
  if v3(a[key]).length()>30.:return false
 for key in STRINGS:
  if !(a.get(key) is String) or a[key].length()>64:return false
 for key in FLAGS:
  if !(a.get(key) is bool):return false
 for key in INTS:
  if !integer(a.get(key),-1,1000000000):return false
 for key in VALUES:
  if !number(a.get(key)):return false
 if a.status not in POSES or (a.station!="" and !fam.stops.has(a.station)):return false
 if a.status in ["hop","down"] and a.station=="":return false
 if !fam.nav.has_point(int(a.at)) or !fam.nav.has_point(int(a.goal)):return false
 if !(a.get("path") is Array) or a.path.size()>fam.nav.get_point_count():return false
 for node in a.path:
  if !integer(node,0,100000000) or !fam.nav.has_point(int(node)):return false
 if a.item_slot>=fam.life.racks.size() or a.talking_to>=fam.people.size():return false
 if a.item_slot>=0 and fam.life.racks[int(a.item_slot)].item!=a.item:return false
 if !id_map(a.get("side_map"),fam.people.size()):return false
 if a.status!="held":
  var p=v3(a.actual)
  if !number(p.x,-16.8,16.) or !number(p.y,-.1,5.8) or !number(p.z,-3.,4.8):return false
 return true
static func id_map(data,n):
 if !(data is Dictionary):return false
 for key in data:
  if !str(key).is_valid_int() or !integer(int(key),0,n-1) or !number(data[key]):return false
 return true
static func int_keys(data):
 var out={}
 for key in data:out[int(key)]=data[key]
 return out
static func valid(fam,doc):
 var n=fam.people.size()
 if !integer(doc.get("version"),1,VERSION) or doc.get("map")!=map_id():return false
 if !(doc.get("rows") is Array) or doc.rows.size()!=n:return false
 for key in ["player","plan","art","carry"]:
  if !(doc.get(key) is Dictionary):return false
 var c=doc.carry
 if !integer(c.get("id"),-1,n-1) or !number(c.get("age"),0) or !(c.get("awake") is bool):return false
 var occupied={}
 for i in n:
  var row=doc.rows[i]
  if !valid_row(fam,i,row,doc.version) or (row.status=="held")!=(i==c.id):return false
  if row.item_slot>=0:
   if occupied.has(int(row.item_slot)):return false
   occupied[int(row.item_slot)]=true
 var player=doc.player
 if !values(player.get("pos"),3) or !values(player.get("body"),2) or !values(player.get("return"),3):return false
 if !number(player.body[0],-16.5,15.75) or !number(player.body[1],-2.8,4.55):return false
 if !integer(player.get("plane"),0,2) or !number(player.get("floor_y"),-.01,3.41):return false
 if !number(player.get("yaw"),-3.2,3.2) or !number(player.get("pitch"),-1.51,1.5):return false
 if v3(player.pos).length()>22. or v3(player["return"]).length()>22.:return false
 for key in ["seat","kneel","lamp","lights","tv"]:
  if !(player.get(key) is bool):return false
 var p=doc.plan
 for k in TIMERS:
  if !values(p.get(k),n):return false
 for k in ["clock","seconds","needs_elapsed","meal","visit_due"]:
  if !number(p.get(k)):return false
 for k in ["chef","visit","called"]:
  if !integer(p.get(k),-1,n-1):return false
 for k in ["rng","planner_rng"]:
  if !(p.get(k) is String) or !p[k].is_valid_int():return false
 if !id_map(p.get("menu"),n) or !(p.get("queue") is Array) or p.queue.size()>n:return false
 for id in p.queue:
  if !integer(id,0,n-1):return false
 var a=doc.art
 for key in ["clock","next","until"]:
  if !number(a.get(key)):return false
 return integer(a.get("request"),-1,n-1) and a.get("page") is String and a.get("first") is bool and id_map(a.get("nap"),n)
static func resume(g):
 var fam=g.family
 var db=fam.needs
 var doc=db.scene
 if doc.is_empty():return false
 if !valid(fam,doc):
  db.recovered=true
  return false
 var life=fam.life
 var player=doc.player
 g.pos=v3(player.pos)
 g.body=Vector2(player.body[0],player.body[1])
 g.plane=int(player.plane)
 g.floor_y=player.floor_y
 g.pitch=player.pitch
 g.yaw=player.yaw
 g.hold_low=player.kneel
 g.is_seated=player.seat
 g.saved_seat=v3(player["return"])
 g.lights_on=player.lights
 g.small_on=player.lamp
 g.tv_on=player.tv
 g.mat.set_shader_parameter("tv_on",g.tv_on)
 g.mat.set_shader_parameter("lamps",float(g.small_on))
 g.light_level=float(g.lights_on)
 g.mat.set_shader_parameter("pendants",g.light_level)
 g.vel=Vector2.ZERO
 if doc.carry.id>=0:g.house_mode=false
 if !g.house_mode:g.set_first()
 g.update_name()
 var p=doc.plan
 fam.seconds=p.seconds
 db.elapsed=p.needs_elapsed
 for key in TIMERS:db[key]=p[key]
 life.elapsed=p.clock
 life.queue=[]
 for j in p.queue:life.queue.append(int(j))
 life.menu=int_keys(p.menu)
 life.chef=int(p.chef)
 life.new_meal=p.meal
 life.walking_to_owner=int(p.visit)
 life.visit_due=p.visit_due
 fam.called=int(p.called)
 fam.rng.state=int(p.rng)
 life.rng.state=int(p.planner_rng)
 for rack in life.racks:rack.who=-1
 for i in fam.people.size():
  var f=fam.people[i]
  var a=doc.rows[i]
  for key in INTS:f[key]=int(a[key])
  for key in VALUES:f[key]=float(a[key])
  for key in STRINGS:f[key]=a[key]
  for key in FLAGS:f[key]=a[key]
  for key in VECTORS:f[key]=v3(a[key])
  f.path=[]
  for node in a.path:f.path.append(int(node))
  f.side_map=int_keys(a.side_map)
  f.obj.position=f.actual
  f.obj.rotation.y=a.yaw
  if f.item_slot>=0:life.racks[f.item_slot].who=i
  f.obj.hands.swap(int(a.item),true)
  if f.status!="held":
   fam.animate(f,0.)
   f.actual=v3(a.actual)
   f.obj.position=f.actual
 life.refresh()
 if doc.carry.id>=0:
  # Resume either transfer phase once the plush is safely in the arms.
  # Avoid replaying affection, release events or a second pick-up sound.
  var c=g.carrier
  c.id=int(doc.carry.id)
  c.in_arms(fam.people[c.id],true)
  c.awake=doc.carry.awake
  c.age=doc.carry.age
  c.progress=1.
  c.prior=fam.people[c.id].obj.global_transform
  c.lowering=false
  c.sway=0.
  c.goal_node=-1
  c.update(0.)
 var studio=g.atelier
 var a=doc.art
 studio.clock=a.clock
 studio.next_pick=a.next
 studio.request=int(a.request)
 studio.hold_until=a.until
 studio.next_save=a.clock+13.
 studio.first=a.first
 studio.nap=int_keys(a.nap)
 for f in fam.people:
  if f.job!="paint":continue
  var page=studio.unfinished(f.id)
  if !page.is_empty() and page.id==a.page and f.station==studio.EASEL and studio.book.enabled:
   studio.current=page
   f.left=maxf(.01,float(page.duration)-page.elapsed)
  else:
   f.job="watch_art"
   f.left=2.
 if studio.room:
  studio.room.refresh()
  studio.room.update_paper()
  studio.room.animate()
 fam.cast_floor_shadows()
 g.sync_lights()
 db.scene={}
 return true
