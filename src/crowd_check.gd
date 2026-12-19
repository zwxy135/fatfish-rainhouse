extends RefCounted
# Offline QA only, isolated synthetic saves. No writes to user:// or calls.
const DB=preload("res://needs.gd")
var failures=[]
var stats={}
var checks=0
var g
var fam
func check(ok,reason):
 checks+=1
 if !ok:
  failures.append(reason)
  if failures.size()<26:print("FAILED ",reason)
func saves():
 var dir=ProjectSettings.globalize_path("res://../build/qa_saves/crowd_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec()))
 var original=dir+"/prior"
 var branch=dir+"/new"
 DirAccess.make_dir_recursive_absolute(original)
 var old=DB.new()
 old.folder=original
 for i in 5:old.data.append(DB.base(i))
 old.data[1].energy=22.55
 old.dirty=true
 old.save()
 old.data[1].energy=67.75
 old.dirty=true
 old.save()
 var old_a=FileAccess.get_sha256(original+"/life_a.json")
 var old_b=FileAccess.get_sha256(original+"/life_b.json")
 var test=DB.new()
 test.load_home(false,true,fam.profiles,branch,original)
 check(test.data.size()==20 and test.data[1].energy==67.75,"fork latest valid pre-test save")
 check(test.data[1].friendliness.size()==19,"visitor friendships seeded")
 test.data[1].energy=1.832
 test.data[12].mood=83.
 test.dirty=true
 test.save()
 var five=DB.new()
 five.load_home(false,false,[],branch,original)
 check(five.data.size()==5 and five.data[1].energy==67.75,"5 kept intact")
 check(five.data[1].friendliness.size()==4,"no guest relationships in 5")
 five.data[1].energy=44.
 five.dirty=true
 five.save()
 var second=DB.new()
 second.load_home(false,true,fam.profiles,branch,original)
 check(second.revision==2 and second.data[1].energy==1.832 and second.data[12].mood==83.,"20 has independent history")
 var broken=FileAccess.open(branch+"/twenty/life_b.json",FileAccess.WRITE)
 broken.store_string('{"fish":')
 broken.close()
 var third=DB.new()
 third.load_home(false,true,fam.profiles,branch,original)
 check(third.revision==1 and third.data.size()==20 and third.data[1].energy==67.75,"recover 20 after interrupted save")
 var clean=DB.latest(branch+"/five",5)
 check(clean.serial==2 and clean.fish[1].energy==44.,"5 history not overwritten")
 check(old_a==FileAccess.get_sha256(original+"/life_a.json") and old_b==FileAccess.get_sha256(original+"/life_b.json"),"P8 source unchanged")
 stats["save_test"]="fork 20, pristine 5, alternate saves, interrupted write and rollback"
func profiles():
 check(fam.people.size()==20 and fam.needs.data.size()==20,"scene and state")
 var names={}
 var shapes={}
 var count=0
 for f in fam.people:
  var i=f.id
  var name=fam.NAMES[i]
  check(!names.has(name) and fam.TRAITS[i].length()>1,"unique name + trait "+str(i))
  names[name]=true
  shapes[fam.KINDS[i]]=shapes.get(fam.KINDS[i],0)+1
  check(fam.needs.data[i].friendliness.size()==19 and fam.needs.data[i].has_all(DB.FIELDS),"state "+name)
  check(f.obj.scale.is_equal_approx(Vector3.ONE*fam.HEIGHT[i]),"scale "+name)
  check(f.obj.kind in [0,1,2,3] and f.obj.doll.mesh==fam.people[f.obj.kind].obj.doll.mesh and f.obj.head.mesh==fam.people[f.obj.kind].obj.head.mesh and f.obj.head.mesh!=f.obj.doll.mesh,"canonical mesh "+name)
  check(fam.chat.cast.voices[i].length()>30 and fam.chat.lines[i].size()==21,"dialogue "+name)
  for event in fam.chat.cast.events:
   var lines=fam.chat.lines[i][event]
   check(lines is Array and lines.size()>0,"lines "+str(i)+event)
   for line in lines:
    check(fam.chat.clean_line(line,i)==line,"line output "+str(i)+event+" "+line)
    count+=1
  for event in ["hello","game","eat","friend","read","pet"]:
   var query=fam.chat.query_for(i,event)
   check(query.messages.size()==1 and query.messages[0].content.is_valid_identifier()==false and query.model=="deepseek-flash","wire "+name)
 stats["shapes"]=shapes
 stats["offline_lines"]=count
func carries():
 var original=g.pos
 var t=g.carrier
 var heights_seen=[]
 for f in fam.people:
  var i=f.id
  var k=fam.KINDS[i]
  var item=f.obj.hands.item
  var source=f.obj.global_position
  check(t.take(i),"lift "+str(i))
  check(f.obj.hands.item==0 and f.item_slot<0 and !f.forced and !f.visit,"put away "+str(i))
  for j in 50:
   t.update(.01667)
   check(f.obj.global_basis.get_scale().is_equal_approx(Vector3.ONE*fam.HEIGHT[i]),"uniform pickup "+str(i))
  check(t.busy() and f.status=="held" and f.sit>.997 and f.rest<.01,"pose "+str(i))
  check(t.hands[0].visible and t.hands[1].visible,"mittens "+str(i))
  var vp=g.get_viewport().get_visible_rect().size
  var pt=g.lens.unproject_position(t.face_center)/vp
  var top=g.lens.unproject_position(t.top)/vp
  check(pt.y>.575 and pt.y<.829 and abs(pt.x-.5)<.051 and top.y>.41,"face stable "+str(i)+" "+str(pt))
  heights_seen.append([i,top.y,pt.y])
  t.pet()
  check(f.pet>0.,"pet while held")
  g.plane=2
  check(!t.put_down() and t.busy(),"never drop on stairs")
  g.plane=0
  g.body=Vector2(-.525,3.68)
  g.pos=Vector3(g.body.x,1.46,g.body.y)
  g.lens.position=g.pos
  g.lens.rotation=Vector3(-.16,0.,0.)
  g.yaw=0.
  check(t.put_down(),"floor space "+str(i))
  for j in 33:
   t.update(.01667)
   check(f.obj.global_basis.get_scale().is_equal_approx(Vector3.ONE*fam.HEIGHT[i]),"uniform release "+str(i))
  check(!t.busy() and !t.hands[0].visible and fam.clearance(f.pos) and f.status=="idle","safe drop "+str(i))
  # Vacate the test pad between trials.
  f.pos=source
  f.actual=source
  f.obj.global_position=source
  f.at=fam.nav.get_closest_point(source)
  f.goal=f.at
 g.pos=original
 stats["screen_y_by_fish"]=heights_seen
func simulate(seconds):
 var dt=1./24. if seconds>=900. else 1./15.
 var position=[]
 var last=[]
 var waits=[]
 var count_near=0
 var out=0
 var least=10.
 var longest=0.
 var jump=0.
 var max_jump=[]
 var long_trip=[]
 var durations=[]
 var next_goal=[]
 var duration_max=0.
 var example=[]
 var busy=0.
 var calls=0
 var arrivals=0
 var actions={}
 var before=fam.trips
 var after={}
 var swaps=0
 var risky={}
 for f in fam.people:
  position.append(f.actual)
  last.append(0.)
  waits.append(0.)
  durations.append(0.)
  next_goal.append(f.goal)
 for tick in int(seconds/dt):
  if tick%roundi(120./dt)==0:
   var j=int(tick*dt/120.)
   var slot=[18,11,6,19,8,13,16,12,7,17,5,14,15,9,10][j%15]
   var target=["bread","landing","watch","gamehall","corridor","sleepy","rug","study"][j%8]
   var p=fam.nav.get_point_position(fam.stops[target][0])
   g.pos=p+Vector3.UP*1.46
   g.lens.position=g.pos
   g.floor_y=p.y
   g.plane=int(p.y>2.)
   g.yaw=j*.312-1.
   if fam.call_to(slot):calls+=1
  var prior=fam.called
  fam.update(dt)
  if prior>=0 and fam.called<0:arrivals+=1
  for f in fam.people:
   var q=f.actual
   var delta=position[f.id].distance_to(q)
   if (q.y>1.691)!=(position[f.id].y>1.691):swaps+=1
   if delta>jump:max_jump=[f.id,f.status,f.station,str(position[f.id]),str(q),str(f.pos),str(f.nudge),tick*dt]
   jump=maxf(jump,delta)
   position[f.id]=q
   last[f.id]=last[f.id]+dt if f.status=="walk" else 0.
   waits[f.id]=waits[f.id]+dt if f.status=="walk" and delta<.00083 else 0.
   if last[f.id]>busy:long_trip=[f.id,f.station,f.status,f.forced,str(f.pos),tick*dt]
   busy=maxf(busy,last[f.id])
   if next_goal[f.id]!=f.goal:
    next_goal[f.id]=f.goal
    durations[f.id]=0.
   durations[f.id]=durations[f.id]+dt if f.status=="walk" else 0.
   duration_max=maxf(duration_max,durations[f.id])
   longest=maxf(longest,waits[f.id])
   if !q.is_finite() or q.y<-.003 or q.y>4.249 or q.x< -16.35 or q.x>(9.395 if q.y>3.22 else 15.648) or q.z>4.483:out+=1
   if !f.job.is_empty():actions[f.job]=actions.get(f.job,0)+1
   if tick%3!=0:continue
   for b in fam.people:
    if b.id<=f.id:continue
    var d=q.distance_to(b.actual)
    if d<least:
     least=d
     example=[f.id,f.status,f.station,str(q),b.id,b.status,b.station,str(b.actual),tick*dt]
    if d<.224:
     count_near+=1
     var code=f.status+"_"+b.status
     risky[code]=risky.get(code,0)+1
 if g.atelier.active and seconds>=900.:
  check(actions.get("paint",0)>0,"at least one real easel visit")
  stats["art"]=g.atelier.book.works.map(func(p):return [p.author,p.title,p.elapsed,p.duration,p.finished])
 check(out==0,"outside playable area "+str(out))
 check(calls>0 and calls==arrivals,"calls "+str([calls,arrivals]))
 check(jump<.16,"teleport "+str(jump))
 check(longest<5.,"blocked "+str(longest))
 check(least>=.224,"overlap "+str(example))
 check(busy<155.,"long walk "+str(busy))
 check(fam.visits_by_fish.min()>=2,"every visitor free to move")
 check(fam.chat.stats.network==0,"no network")
 stats["life"]={"seconds":seconds,"visits":fam.visits_by_fish,"trips":fam.trips-before,"storey_changes":swaps,"jobs":actions,"calls":calls,"answers":arrivals,"min_dist":least,"longest_wait":longest,"longest_walk":busy,"near":count_near,"near_roles":risky,"worst":example,"max_step":jump,"outside":out,"jump":max_jump,"long_trip":long_trip,"leg":duration_max}
func run(game,flags):
 g=game
 DB.time_test=1 if "--qa-night" in flags else 0
 g.capture(true)
 g.intro=false
 g.set_first()
 fam=g.family
 profiles()
 saves()
 carries()
 g.roster.open()
 g.roster.change(false)
 check(!g.guest_mode and g.family.people.size()==5,"switch to 5")
 g.roster.change(true)
 g.roster.close()
 fam=g.family
 check(g.guest_mode and fam.people.size()==20,"switch back to 20")
 if "--static" not in flags:simulate(1800. if "--extended" in flags else 600.)
 stats["checks"]=checks
 stats["issues"]=failures
 var file=FileAccess.open("res://../build/visitors.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(stats," "))
 file.close()
 print("CROWD ",checks," issues ",failures.size()," ",JSON.stringify(stats.get("life",{})))
 g.get_tree().quit(0 if failures.is_empty() else 1)
