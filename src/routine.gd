extends RefCounted
# Occupations wrap the existing pathfinder. Only completed activities change needs.
const DB=preload("res://needs.gd")
const HOLD=preload("res://held.gd")
const TEXT={"paint":"画画","watch_art":"看画","read":"翻绘本","game":"玩游戏","food":"拿包子","cook":"做点心","carry":"带着包子","eat":"吃包子","write":"看手记","toilet":"洗手间","window":"看窗外","tend":"陪幼鱼","calm":"安静一会","care":"歇一会","owner":"找你说话","cuddle":"陪同伴","cry":"有点难过"}
const JOBS={"paintings":"watch_art","pigments":"watch_art","artbooks":"watch_art","atelier":"watch_art","easel":"paint","study":"read","notes":"read","books":"read","read":"read","quiet":"write","screen":"game","play":"game","fridge":"food","cook":"cook","sink":"toilet","bench":"window","tea":"window","window":"window","nurse":"care","quietplay":"care","stars":"care","mirror":"mirror","dress":"mirror","whale":"sit","toys":"antics","cushion":"sit","rug":"calm"}
const INTERVALS=[[34.,58.],[44.,73.],[76.,122.],[118.,190.],[95.,160.]]
var group
var home
var needs
var chat
var rng=RandomNumberGenerator.new()
var queue=[]
var pair_due={}
var visit_due=18.
var walking_to_owner=-1
var elapsed=0.
var counters={}
var racks=[]
var pad_mask=Vector2.ZERO
var new_meal=-120.
var chef=-1
var menu={}
var recent=[0,0,0,0,0]
var automatic=[0,0,0,0,0]
var arrived=0
func count(tag):
 counters[tag]=counters.get(tag,0)+1
func init(family):
 group=family
 home=family.home
 needs=group.needs
 chat=group.chat
 if home.test:rng.seed=83865
 else:rng.randomize()
 recent.resize(group.people.size())
 recent.fill(0)
 automatic.resize(group.people.size())
 automatic.fill(0)
 for d in group.people:
  d.owner_at=Vector3.ZERO
  d.job=""
  d.task=""
  d.previous=""
  d.food_left=0
  d.last_food=-1000.
  d.brought=false
  d.visit=false
  d.wait_for_owner=false
  d.owner_plan=""
  d.check_owner=0.
  d.retarget=0
  d.proposal=([33.,55.,16.7,82.,37.][d.id] if d.id<5 else 51.+d.id*3.1)+rng.randf_range(0.,9.)
  d.solo_due=([5.,14.,9.,34.,12.][d.id] if d.id<5 else 8.+2.7*d.id)+rng.randf_range(0.,5.)
  d.nap_due=rng.randf_range(185.,345.)+.9*needs.data[d.id].energy
  d.item_slot=-1
  d.wait_pickup=0.
  d.turn_back=0.
  d.offer_tag=""
  d.offer_delay=0.
  d.speech_timeout=0.
  d.started=0.
  d.touches=0
  d.talking_to=-1
  d.last_home=0.
 # One copy of a pocket book at each desk, two warm buns at the kitchen counter.
 for pose in [[1,Vector3(-14.365,4.326,-.682),-1.56,.747],[1,Vector3(-12.334,4.326,-.682),-1.56,.747],[2,Vector3(-9.464,.965,-1.966),0.,.835],[2,Vector3(-7.481,.965,-1.941),0.,.835],[3,Vector3(4.105,.492,-.89),-.572,1.124],[3,Vector3(5.175,.492,-.89),-.572,1.124]]:
  var toy=HOLD.new()
  group.add_child(toy)
  toy.init(home)
  toy.position=pose[1]
  toy.swap(pose[0],true)
  toy.place_at(Vector3.ZERO,Basis.from_euler(Vector3(pose[2],0.,0.)),pose[3])
  racks.append({"item":pose[0],"place":pose[1],"node":toy,"who":-1})
 # Let the opening match the study: the dolls are already sitting with a book.
 for f in group.people:
  if f.station in ["study","notes"]:
   f.job="read"
   f.task="read"
   equip(f,1,0 if f.station=="study" else 1,true)
   f.obj.hands.adjust(f,.01)
  else:
   f.job="sit" if f.status=="sit" else "idle"
 refresh()
func refresh():
 if racks.is_empty():return
 for rack in racks:
  if rack.node:
   rack.node.visible=rack.who<0 and !home.is_cutaway
   if rack.node.visible:rack.node.illuminate()
 pad_mask=Vector2(float(racks[4].who>=0),float(racks[5].who>=0))
 home.mat.set_shader_parameter("pads_busy",pad_mask if home.is_cutaway else Vector2.ONE)
func release(f):
 if f.item_slot>=0 and racks[f.item_slot].who==f.id:racks[f.item_slot].who=-1
 if f.obj.hands.item:f.obj.hands.swap(0)
 f.item_slot=-1
 f.wait_pickup=0.
 refresh()
func equip(f,which,slot,instant=false):
 var hands=f.obj.hands
 if f.item_slot>=0:release(f)
 if slot>=0 and racks[slot].who!=-1:slot=-1
 if slot>=0:
  racks[slot].who=f.id
  f.item_slot=slot
 hands.swap(which,instant)
 if slot>=0 and !instant:
  hands.source=racks[slot].place
  var delta=hands.source-f.actual
  var forward=f.obj.global_basis.z
  var flat=Vector2(delta.x,delta.z)
  hands.source_size=racks[slot].node.k
  hands.source_angle=racks[slot].node.frame
  hands.pickup=delta.length()<(3.14 if which==3 else 1.91) and flat.dot(Vector2(forward.x,forward.z))>.44
 refresh()
 count("take"+str(which))
func vacant(f,key):
 if !group.stops.has(key):return false
 var p=group.stops[key][3]
 for other in group.people:
  if other.id==f.id or other.status=="held":continue
  if other.station==key:return false
  if (other.forced or other.station=="") and p.distance_to(group.nav.get_point_position(other.goal))<.51:return false
 return true
func first(f,items):
 for key in items:
  if vacant(f,key):return key
 return ""
func zone(p):
 if p.x>9.53 and p.y<3.21:return 14
 if p.z>2.414:return 0 if p.y<2. else 7
 var cuts=[-13.76,-11.10,-6.65,-3.2,3.2,9.5] if p.y<3.21 else [-10.83,-6.65,-3.2,1.67,9.5]
 for j in cuts.size():
  if p.x<cuts[j]:return j+1+(0 if p.y<3.21 else 7)
 return -1
func near_peer(f):
 var best=-1
 var dist=2.82
 for other in group.people:
  if other.id==f.id or other.status not in ["idle","sit"] or other.job=="toilet":continue
  if zone(other.actual)!=zone(f.actual):continue
  var d=other.actual.distance_to(f.actual)
  if d<dist and needs.data[f.id].friendliness.get(str(other.id),0)>=52:
   best=other.id
   dist=d
 return best
func idle_room(f):
 if f.station.begins_with("bed") or f.station=="small":return "sleep"
 return JOBS.get(f.station,"idle")
func assign(f,target,job):
 f.task=job
 return target
func choose(f):
 if f.next!="":
  var choice=f.next
  f.next=""
  return assign(f,choice,JOBS.get(choice,"idle"))
 var r=needs.data[f.id]
 if f.brought:
  var seating=first(f,["table","cushion","meet","watch","bread","welcome","gamehall"])
  if seating!="":return assign(f,seating,"eat")
  f.brought=false
  release(f)
 if r.toilet>=DB.TOILET:
  if f.id not in queue:queue.append(f.id)
  if queue[0]==f.id and vacant(f,"sink"):return assign(f,"sink","toilet")
  var wait_at=first(f,["rug","gallery","welcome","bread"])
  if wait_at!="":return assign(f,wait_at,"queue")
 var bed=group.BEDS[f.id]
 if f.id>=5 and !vacant(f,bed):bed=first(f,["bed1","bed4","bed6","small","bed0","bed3","bed7","bed2","bed5"])
 var kitchen=first(f,["cook","fridge"])
 if r.energy<=DB.TIRED and (r.fullness>28 or r.energy<=16):
  if vacant(f,bed):return assign(f,bed,"sleep")
 if chef==f.id and vacant(f,"cook"):return assign(f,"cook","cook")
 if menu.has(f.id) and r.fullness<88:
  var place=first(f,["table","cushion","meet","watch","bread","welcome"])
  if place!="":return assign(f,place,"eat")
 if r.fullness<=DB.HUNGRY and kitchen!="" and chef<0:return assign(f,kitchen,"food")
 if r.fullness<=DB.HUNGRY and chef>=0 and chef!=f.id:
  var rest_at=first(f,["cushion","meet","bread","welcome"])
  if rest_at!="":return assign(f,rest_at,"sit")
 if r.stress>=64.:
  var refuge=first(f,["quietplay","stars","rug"] if r.young else ["rug","quiet","bench"])
  if refuge!="":return assign(f,refuge,"cry" if r.mood<=30. else "calm")
 if home.atelier and home.atelier.wants(f):return assign(f,"easel","paint")
 if elapsed>=f.nap_due and vacant(f,bed):return assign(f,bed,"sleep")
 if r.energy>31 and r.fullness>36:
  # A first free choice that reflects the individual interests, when possible.
  if f.id==0 and home.tv_on and !recent[0] and DB.can_play(r) and vacant(f,"screen"):
   recent[0]=1
   return assign(f,"screen","game")
  if f.id==1 and kitchen!="" and !recent[1] and r.fullness<80.:
   recent[1]=1
   return assign(f,kitchen,"food")
  if f.id==2 and !recent[2] and vacant(f,"study"):
   recent[2]=1
   return assign(f,"study","read")
  if f.id==4 and !recent[4] and vacant(f,"stars"):
   recent[4]=1
   return assign(f,"stars","care")
 var pref=needs.preferences(f.id,f.previous)
 var best=-INF
 var target=""
 var job=""
 for key in group.stops:
  if key=="easel":continue
  if key in ["sink","table","bread","meet",f.station] or !vacant(f,key):continue
  var activity=JOBS.get(key,"idle")
  if key.begins_with("bed") or key=="small":
   if key!=bed and !(key=="small" and r.young):continue
   if !pref.has("sleep") or elapsed-f.last_home<173.:continue
   activity="sleep"
  if activity in ["game","antics"] and !DB.can_play(r):continue
  if activity=="game" and (!home.tv_on or elapsed-f.last_home<13.):continue
  if activity=="write" and r.young:continue
  if activity in ["cook","food"]:
   if r.fullness>=81 or elapsed-f.last_food<171.:continue
   if activity=="cook" and (r.young or r.energy<32 or (chef!=-1 and chef!=f.id)):continue
  var p=group.stops[key][3]
  var distance=p.distance_to(f.pos)
  var score=rng.randf_range(.0,.963)+.0125*float(pref.get(activity,12.))
  if key in group.PREF[f.id]:score+=.309
  if activity==f.previous:score-=.326
  if activity in ["cook","food"]:score+=.246+maxf(0.,67.-r.fullness)*.039+(.436 if f.id==1 else 0.)
  if key=="screen" and f.id==0:score+=.285
  if activity=="watch_art":score+=.0025*r.curiosity+(.245 if f.previous in ["write","read"] else 0.)
  if key=="study" and f.id==2:score+=.268
  if r.young and activity=="care":score+=.213
  if activity=="game" and DB.night():score-=.234
  if activity=="sleep":score-=.174
  if key in ["welcome","landing","gallery","corridor","gamehall","sleepy"]:score-=.195
  var nearby=0.
  for other in group.people:
   if other.id==f.id or other.status not in ["idle","sit"]:continue
   if zone(p)==zone(other.actual) and other.actual.distance_to(p)<2.34:
    var fship=r.friendliness.get(str(other.id),0)
    var desire=(r.loneliness+.55*maxf(0.,62.-r.security))*.009*(fship/100.)
    if r.young and fship>=68:desire+=r.childlike*(100.-r.security+r.loneliness)/14500.
    if other.id==3 and !r.young and activity in ["sit","care"]:desire+=r.maternal*.0034
    nearby=maxf(nearby,desire)
  score+=nearby-minf(.31,distance*.016)
  if distance<1.:score-=.419
  if score>best:
   best=score
   target=key
   job=activity
 if target=="":target=first(f,["landing","welcome","gallery","gamehall","corridor","sleepy"])
 return assign(f,target,job)
func dock(f):
 match f.job:
  "food","cook":
   equip(f,2,2 if f.station=="cook" else 3)
   f.offer_tag="food"
  "read":
   var primary=1 if f.station=="notes" else 0
   if f.station not in ["notes","study"]:primary=-1
   equip(f,1,primary)
   if primary>=0:f.turn_back=1.12
   f.offer_tag="read"
  "game":
   var main=4 if f.station=="screen" else 5
   if racks[main].who!=-1:main=9-main
   equip(f,3,main)
   f.offer_tag="game"
 f.offer_delay=1.21
 f.wait_pickup=0.
func settle(f):
 var job=f.task if f.task!="" else idle_room(f)
 f.task=""
 f.talking_to=-1
 f.job=job
 f.started=elapsed
 if f.status=="lying":
  f.job="sleep"
  return
 match job:
  "paint":home.atelier.begin(f)
  "watch_art":f.left=rng.randf_range(14.,33.)
  "cook","food":
   f.target_yaw=atan2(racks[2 if f.station=="cook" else 3].place.x-f.actual.x,-1.)
   f.wait_pickup=3.24 if job=="cook" else .76
   f.left=f.wait_pickup+2.47
  "eat":
   if f.station=="table":f.target_yaw=.582
   f.food_left=needs.portions(f.id)
   menu.erase(f.id)
   if f.food_left<=0:
    f.brought=false
    release(f)
    f.job="sit"
    f.left=5.
    return
   if f.brought:needs.finish(f.id,"carry")
   if f.obj.hands.item!=2:equip(f,2,-1)
   f.brought=false
   f.last_food=elapsed
   f.left=3.3+f.food_left*3.54
   f.offer_tag="eat"
   f.offer_delay=.948
  "read":
   f.left=rng.randf_range(22.,39.)
   if f.station in ["study","notes"]:f.target_yaw=PI
   f.wait_pickup=.87
  "game":
   if !home.tv_on:
    f.job="sit"
    f.left=6.
   else:
    f.target_yaw=atan2(4.81-f.pos.x,-2.41-f.pos.z)
    f.left=rng.randf_range(18.,34.)
    f.wait_pickup=.72
  "toilet":
   f.left=8.86
  "queue":f.left=4.
  "sit","care","idle","window","calm":
   var peer=near_peer(f)
   var r=needs.data[f.id]
   if peer>=0 and job!="calm":
    if needs.data[peer].young and !r.young and rng.randf()<r.maternal*.01:
     f.job="tend"
     f.talking_to=peer
    elif rng.randf()<(r.loneliness+.56*maxf(0.,62.-r.security)+.14*r.mood)*.012:
     f.job="cuddle"
     f.talking_to=peer
   if f.talking_to>=0:
    var dir=group.people[peer].actual-f.actual
    f.target_yaw=atan2(dir.x,dir.z)
 count("at_"+f.job)
func complete(f):
 var job=f.job
 if job.is_empty():return
 if job=="paint":home.atelier.finish(f)
 f.previous=job
 f.last_home=elapsed if job=="sleep" else f.last_home
 f.offer_tag=""
 f.wait_pickup=0.
 f.task=""
 f.wait_for_owner=false
 f.look=0.
 if f.visit:cancel_one(f,false)
 if job=="sleep":
  f.nap_due=elapsed+rng.randf_range(283.,438.)
 if job=="toilet":queue.erase(f.id)
 if job in ["tend","cuddle"]:
  var peer=near_peer(f)
  if peer<0 or peer!=f.talking_to:job="sit"
  else:
   needs.heard(f.id,peer)
   if job=="tend":
    DB.shift(needs.data[peer],"security",4.)
    DB.shift(needs.data[peer],"stress",-5.)
 if job=="cook" and chef==f.id:
  chef=-1
  new_meal=elapsed
  for j in needs.data.size():
   if j!=f.id and needs.data[j].fullness<88.:menu[j]=elapsed+178.
 if job=="eat":needs.finish(f.id,job,f.food_left)
 elif job not in ["owner","queue"]:needs.finish(f.id,job)
 count("done_"+job)
 if job in ["food","cook"] and f.obj.hands.item==2:
  f.brought=true
  f.job="carry"
  f.offer_tag="carry"
  f.offer_delay=1.37
  return
 f.job=""
 if f.item_slot>=0 or f.obj.hands.item:release(f)
func interrupt(f):
 if home.atelier:home.atelier.pause(f)
 if f.visit:cancel_one(f,false)
 if chef==f.id:chef=-1
 if f.item_slot>=0 or f.obj.hands.item:release(f)
 if f.id in queue:queue.erase(f.id)
 f.wait_for_owner=false
 f.offer_tag=""
 f.wait_pickup=0.
 f.brought=false
 f.food_left=0
 f.turn_back=0.
 f.task=""
 f.job=""
 f.talking_to=-1
 f.proposal=maxf(f.proposal,elapsed+63.)
 f.speech_timeout=elapsed+2.
 chat.forget_line(f.id)
func attend(f):
 f.started=elapsed
 f.job="owner"
 f.wait_for_owner=true
 f.speech_timeout=elapsed+.42
 f.left=12.4 if f.visit else 19.
 f.look=f.left
 if f.visit:
  arrived+=1
  count("approached")
 else:f.owner_plan="call"
func cancel_one(f,reroute):
 f.visit=false
 f.wait_for_owner=false
 if walking_to_owner==f.id:
  walking_to_owner=-1
  visit_due=maxf(visit_due,elapsed+48.)
 if !reroute:return
 f.look=0.
 if f.forced:
  f.forced=false
  if f.status in ["walk","listen"]:
   group.set_target(f,choose(f))
   # A visit that gets called off needs a beat to turn towards the new room.
   # Reuse the listening pose instead of walking through a U-turn.
   var destination=group.nav.get_point_position(f.goal)
   f.target_yaw=atan2(destination.x-f.pos.x,destination.z-f.pos.z)
   f.status="listen"
   f.speed=0.
   f.left=.63
 elif f.job=="owner":f.left=minf(f.left,1.5)
func cancel_visits():
 for f in group.people:
  if f.visit:cancel_one(f,true)
  f.wait_for_owner=false
  f.offer_tag=""
func visit_rate(f):
 var r=needs.data[f.id]
 var warmth=.0044*r.owner_affection+.002*r.security+.0027*r.mood
 var pull=.0052*r.loneliness+.0024*r.boredom+.002*r.mischief
 var reserve=.0035*r.stress+.0019*maxf(0.,60.-r.energy)
 var chance=(warmth+pull-reserve)*([1.,.85,.81,.53,.74][f.id] if f.id<5 else group.profiles[f.id-5].initiative)
 if r.young and r.security<45:chance*=.51
 if DB.night():chance*=.66
 return clampf(chance,.06,.94)
func propose(f):
 if f.job=="paint" or (home.atelier and home.atelier.request==f.id):return
 if !chat.enabled() or home.house_mode or home.plane==2:return
 if elapsed<visit_due or walking_to_owner>=0 or group.called>=0:return
 if f.forced or f.status not in ["sit","idle"] or f.pet>0. or f.job in ["sleep","toilet","queue","cook","food","carry","eat","owner","read","game","cry"]:return
 if f.station.begins_with("bed") or f.id in menu or chef==f.id:return
 var r=needs.data[f.id]
 if r.energy<=31. or r.toilet>=DB.TOILET or r.fullness<=DB.HUNGRY or r.stress>76.:return
 if absf(f.actual.y-home.floor_y)>1.06 and rng.randf()>.281:
  f.proposal=elapsed+11.
  return
 f.proposal=elapsed+rng.randf_range(76.,148.)
 if rng.randf()>visit_rate(f):return
 var topic="visit"
 if r.loneliness>=28. or r.security<51. or r.mood<62.:topic="company"
 elif r.boredom>40. or r.mischief>62.:topic="invite"
 elif f.previous=="read":topic="share"
 if group.call_to(f.id,true):
  f.owner_plan=topic
  f.owner_at=home.pos
  f.retarget=0
  f.check_owner=elapsed+3.7
  automatic[f.id]+=1
  visit_due=elapsed+rng.randf_range(49.,86.)
  count("sets_out")
func owner_visit(f):
 if f.visit and (!chat.on or home.house_mode or home.clean):
  cancel_one(f,true)
  return
 if f.visit and f.forced and elapsed>=f.check_owner:
  f.check_owner=elapsed+3.65
  var drift=Vector2(home.pos.x-f.owner_at.x,home.pos.z-f.owner_at.z).length()
  if drift>1.34 or absf(home.floor_y-group.nav.get_point_position(f.goal).y)>.32:
   if f.retarget>=2 or home.plane==2 or !group.call_to(f.id,true,true):
    cancel_one(f,true)
    return
   f.owner_at=home.pos
   f.retarget+=1
 if !f.wait_for_owner or elapsed<f.speech_timeout:return
 if f.visit and !chat.close_to_owner(f) and elapsed-f.started>2.1:
  cancel_one(f,true)
  return
 if !chat.enabled() or !chat.close_to_owner(f) or !chat.visible_to_me(f):return
 if chat.say(f,f.owner_plan,true,!f.visit):
  f.wait_for_owner=false
  if f.visit:count("hello_owner")
  DB.shift(needs.data[f.id],"loneliness",-2.)
  needs.dirty=true
func plan_house():
 # Simultaneous entries use urgency. Once enqueued, the order never changes.
 var urgent=[]
 var hungry=false
 var maker=-1
 var lowest=101.
 for f in group.people:
  if f.status=="held":continue
  var r=needs.data[f.id]
  if menu.has(f.id) and (elapsed>menu[f.id] or r.fullness>=88):menu.erase(f.id)
  if r.toilet>=DB.TOILET and f.id not in queue:urgent.append(f.id)
  if r.toilet<DB.TOILET and f.id in queue:queue.erase(f.id)
  if r.fullness<=DB.HUNGRY and !menu.has(f.id) and !f.brought and f.job!="eat":hungry=true
  if f.job!="paint" and f.task!="paint" and !r.young and r.energy>=32. and r.toilet<DB.TOILET and r.fullness<lowest and f.status not in ["sleep","lying"] and !f.forced:
   maker=f.id
   lowest=r.fullness
 urgent.sort_custom(func(a,b):return needs.data[a].toilet>needs.data[b].toilet)
 queue.append_array(urgent)
 if hungry and chef<0 and maker!=-1 and elapsed-new_meal>117.:
  chef=maker
 if chef!=-1 and needs.data[chef].energy<32 and group.people[chef].job!="cook":chef=-1
func tick(dt):
 elapsed+=dt
 if home.atelier:home.atelier.tick(dt)
 needs.tick(dt)
 chat.update(dt)
 if elapsed-dt<.01 or int(elapsed)!=int(elapsed-dt):plan_house()
func spontaneous(f):
 if f.job=="paint":
  f.solo_due=elapsed+rng.randf_range(69.,120.)
  if !home.atelier.current.is_empty() and chat.close_to_owner(f) and chat.visible_to_me(f):
   var p=home.atelier.current
   chat.show_line(f.id,"paint",("想再添点"+p.palette.split("、")[0]+"。" if f.left>92. else "再补最后几笔。"))
  return
 if f.wait_for_owner or f.forced or f.pet>0. or f.status not in ["idle","sit"] or f.job in ["owner","toilet","queue","cook","cry"] or f.left<3.4:return
 var r=needs.data[f.id]
 var factor=1. if r.mood>61 else 1.46
 if r.stress>58.:factor*=1.32
 if DB.night():factor*=1.33
 var slot=INTERVALS[f.id] if f.id<5 else group.profiles[f.id-5].interval
 var span=rng.randf_range(slot[0],slot[1])*factor
 var desire=clampf(.341+.0048*r.mood+.0019*r.mischief-.0027*r.stress+.0013*r.loneliness,.097,.962)
 if r.young and r.security<55.:desire*=.63
 if rng.randf()>=desire:
  f.solo_due=elapsed+span
  return
 var peer=near_peer(f)
 var topic=chat.topic(f)
 if peer>=0 and !f.obj.hands.item:
  var key="%d-%d"%[mini(peer,f.id),maxi(peer,f.id)]
  if elapsed>=pair_due.get(key,0.) and rng.randf()<.27+.005*r.friendliness[str(peer)]:
   pair_due[key]=elapsed+62.
   topic="friend"
   needs.heard(f.id,peer)
   count("peers")
 if chat.say(f,topic):f.solo_due=elapsed+span
 else:f.solo_due=elapsed+minf(span,rng.randf_range(9.,19.))
func advance(f,dt):
 var kind="sleep" if f.status=="sleep" else (f.job if f.job!="sleep" else "sit")
 needs.needs(f.id,dt,kind,f.status=="walk")
 if f.job=="paint":home.atelier.progress(f,dt)
 if f.turn_back>0.:
  f.turn_back-=dt
  if f.turn_back<=0. and f.job=="read" and f.station in group.stops:f.target_yaw=group.stops[f.station][2]
 if f.wait_pickup>0.:
  f.wait_pickup-=dt
  if f.wait_pickup<=0.:dock(f)
 if f.job=="game" and !home.tv_on:
  release(f)
  f.job="sit"
  f.left=minf(f.left,3.5)
  f.offer_tag=""
  chat.forget_line(f.id)
 if f.job=="owner" and needs.data[f.id].toilet>=DB.URGENT:
  f.left=minf(f.left,1.)
  f.wait_for_owner=false
 if f.visit or f.wait_for_owner:owner_visit(f)
 if f.offer_tag!="":
  f.offer_delay-=dt
  if f.offer_delay<=0.:
   if (f.offer_tag=="carry" and f.status=="walk") or (f.offer_tag!="carry" and f.status in ["sit","idle"]):
    if f.offer_tag!="carry" or rng.randf()>.32:chat.say(f,f.offer_tag)
    f.offer_tag=""
   elif f.offer_delay< -3.:f.offer_tag=""
 if chat.enabled() and !f.forced:
  if f.proposal<=elapsed and !f.visit:propose(f)
  if f.solo_due<=elapsed and elapsed>=f.speech_timeout:spontaneous(f)
func pat(f):
 if f.status in ["lying","sleep"]:return
 f.touches+=1
 needs.touch(f.id)
 f.speech_timeout=elapsed+6.
 f.wait_for_owner=false
 chat.say(f,"pet",true,true)
