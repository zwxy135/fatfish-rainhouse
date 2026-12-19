extends RefCounted
# Reproducible walkthrough and long-life simulation. Runs inside the game engine.
var home
var issues=[]
var assertions=0
var stats={}
var rooms=[]
var max_delta=0.
var prevpos=Vector2.ZERO
var worst=0.
func check(ok,what):
 assertions+=1
 if !ok:
  if issues.size()<40:print("FAILED ",what)
  issues.append(what)
func key(k,down=true,shift=false):
 var e=InputEventKey.new()
 e.keycode=k
 e.physical_keycode=k
 e.shift_pressed=shift
 e.pressed=down
 Input.parse_input_event(e)
 Input.flush_buffered_events()
func tap(k,shift=false):
 key(k,true,shift)
 key(k,false,shift)
func follow(x,z,area=""):
 var target=Vector2(x,z)
 var a=home.body
 var shift=target-a
 var n=ceili(shift.length()/.038)
 for i in n:
  var prev=home.floor_y
  var old=home.body
  home.move_body(shift/n)
  max_delta=maxf(max_delta,absf(prev-home.floor_y))
  worst=maxf(worst,old.distance_to(home.body))
 home.pos=Vector3(home.body.x,home.floor_y+1.46,home.body.y)
 home.update_name()
 if !area.is_empty():
  check(home.floor_name==area,"Expected "+area+" instead of "+home.floor_name)
  if area not in rooms:rooms.append(area)
 check(home.body.distance_to(target)<.04,"Walk failed from "+str(a)+" toward "+str(target)+" -> "+str(home.body))
func enter(x,z,name):
 follow(x,3.507)
 follow(x,z,name)
 follow(x,3.507)
func route():
 follow(-1.852,3.507,"一楼通廊")
 enter(-1.83,.717,"客厅")
 enter(5.987,.829,"游戏室")
 enter(11.527,.211,"画室")
 enter(14.488,.512,"画室")
 enter(-7.325,.156,"厨房")
 enter(-12.424,-.737,"洗手间")
 enter(-14.94,.786,"休息角")
 follow(-5.743,3.507)
 follow(-5.743,.27,"楼梯")
 follow(-5.743,-1.271)
 follow(-4.105,-1.271)
 follow(-4.105,3.507,"二楼通廊")
 check(home.plane==1 and absf(home.floor_y-3.395)<.005,"top plane")
 enter(-13.706,.13,"书房")
 enter(-8.872,-.544,"更衣室")
 enter(-1.284,.044,"繁育室")
 enter(5.585,-1.255,"卧室")
 follow(-4.105,3.507)
 follow(-4.105,-1.271)
 follow(-5.743,-1.271)
 follow(-5.743,3.507)
 follow(-1.852,3.507)
 check(home.plane==0 and absf(home.floor_y)<.005,"bottom plane")
 check(max_delta<.034,"Vertical seam "+str(max_delta))
 check(worst<.055,"Horizontal seam "+str(worst))
func commands():
 var p=home.body
 tap(KEY_ENTER)
 check(!home.stopped and !home.intro,"enter")
 var yaw=home.yaw
 var mouse=InputEventMouseMotion.new()
 mouse.relative=Vector2(127,-46)
 Input.parse_input_event(mouse)
 Input.flush_buffered_events()
 check(absf(yaw-home.yaw)>.215,"look with mouse")
 home.yaw=0
 key(KEY_W)
 for j in 17:home.drive(1./60.)
 key(KEY_W,false)
 for j in 11:home.drive(1./60.)
 check(home.body.y<p.y-.35 and absf(home.body.x-p.x)<.04,"forward "+str(home.body))
 key(KEY_D)
 for j in 25:home.drive(1./60.)
 key(KEY_D,false)
 check(home.body.x>p.x+.54,"strafe right")
 key(KEY_A)
 for i in 61:home.drive(1./60.)
 key(KEY_A,false)
 check(home.body.x<p.x-.44,"strafe left")
 var before_back=home.body
 key(KEY_S)
 for i in 28:home.drive(1./60.)
 key(KEY_S,false)
 check(home.body.y>before_back.y+.532,"backward "+str(before_back)+" / "+str(home.body))
 tap(KEY_C)
 for j in 47:home.drive(1./60.)
 check(home.pos.y<.55,"crouch")
 tap(KEY_L);tap(KEY_N);tap(KEY_M)
 check(!home.lights_on and !home.rainy and !home.sound_on,"toggles")
 tap(KEY_L);tap(KEY_N);tap(KEY_M)
 tap(KEY_V)
 check(home.house_mode and home.is_cutaway and !home.groups.front.visible,"cutaway")
 tap(KEY_V)
 check(!home.house_mode and !home.is_cutaway and home.groups.front.visible,"first person")
 tap(KEY_TAB)
 check(home.help,"toggle help")
 tap(KEY_ESCAPE)
 tap(KEY_ESCAPE)
 check(!home.help and home.stopped,"pause")
 tap(KEY_ESCAPE)
 tap(KEY_R)
 check(home.body.is_equal_approx(p) and !home.hold_low and !home.stopped,"reset")
func collision():
 home.reset_home()
 home.move_body(Vector2(-2.32,-3.6))
 check(home.body.x> -3.01,"left wall")
 home.reset_home()
 home.move_body(Vector2(2.102,0.))
 home.move_body(Vector2(0.,-5.))
 var front_chair=-10.
 for b in home.boxes:
  if b[5]=="chair" and absf(b[0].x-.25)<.04:front_chair=maxf(front_chair,b[0].y+b[1].y)
 check(absf(home.body.y-front_chair-home.RADIUS)<.002,"contact at nearest chair "+str(home.body))
 home.reset_home()
 home.move_body(Vector2(0.,3.))
 check(home.body.y>3.74 and home.body.y<4.05,"vestibule bench")
 home.reset_home()
 home.move_body(Vector2(0.,-.33))
 home.move_body(Vector2(0.,-7.51))
 check(home.body.y> -1.9,"back of room")
 home.reset_home()
 follow(-1.852,3.435)
 follow(-5.745,3.435)
 home.move_body(Vector2(0.,-1.164))
 home.move_body(Vector2(3.6,0.))
 check(home.plane==2 and home.body.x< -5.29,"stair rail")
 home.reset_home()
 follow(-1.846,-1.41)
 follow(.325,-1.41)
 home.lens.position=home.pos
 home.lens.look_at(Vector3(.366,.74,-1.918))
 home.find_items()
 check(home.interact=="seat","nook "+home.interact)
 tap(KEY_E)
 check(home.is_seated,"seat")
 tap(KEY_E)
 check(!home.is_seated and home.body.distance_to(Vector2(.325,-1.41))<.02,"stand")
 home.reset_home()
func life():
 var village=home.family
 var s=Time.get_ticks_msec()
 var modes={}
 var floor_changes=0
 var byfish=[{},{},{},{},{}]
 var prev=[]
 for f in village.people:prev.append(int(f.pos.y>3.))
 var max_step=0.
 var closest=2.
 var tight=0
 var ticks=0
 var last=[]
 for f in village.people:last.append(f.pos)
 for i in 21600:
  village.update(1./24.)
  for f in village.people:
   modes[f.status]=modes.get(f.status,0)+1
   byfish[f.id][f.status]=true
   max_step=maxf(max_step,f.pos.distance_to(last[f.id]))
   last[f.id]=f.pos
   if f.at not in village.stairs:
    var level=int(f.pos.y>3.)
    if level!=prev[f.id]:floor_changes+=1
    prev[f.id]=level
   if i%3==0:
    for other in village.people:
     if f.id>=other.id:continue
     var dist=f.actual.distance_to(other.actual)
     ticks+=1
     closest=minf(closest,dist)
     if dist<.226:
      tight+=1
      if tight<=36:print("near ",i," ",f.id," ",f.status," ",f.pos," ",other.id," ",other.status," ",other.pos,"  d=",dist)
   if !f.pos.is_finite() or f.pos.y<0. or f.pos.y>4.24:
    check(false,"invalid position for "+str(f.id))
    return
 for i in village.people.size():
  check(village.visits_by_fish[i]>=7,"inactive "+str(i))
 for k in ["idle","walk","sit","lying","sleep","getup","hop","down"]:check(modes.has(k),k)
 check(floor_changes>=6,"stairs use")
 check(max_step<.26,"jumps "+str(max_step))
 stats["life_counters"]=village.life.counters.duplicate()
 stats["speech"]=village.chat.stats.duplicate()
 stats["visitors"]=village.life.automatic.duplicate()
 stats["simulation"]={"duration_s":900,"movement_m":village.elapsed_walk,"trips":village.trips,"by_resident":village.visits_by_fish.duplicate(),"storey_changes":floor_changes,"max_step_m":max_step,"nearest_m":closest,"close_samples":tight,"pairs":ticks,"actions":modes,"unique_spots":village.visits.size(),"elapsed_ms":Time.get_ticks_msec()-s}
 print(stats.simulation)
 for i in 5:
  var start=village.people[i].pos
  tap(KEY_1+i,i==0)
  var elapsed=0
  while !village.last_calls[i] and elapsed<3000:
   village.update(1./24.)
   elapsed+=1
  var target=village.people[i].pos
  check(village.last_calls[i] and target.distance_to(Vector3(home.pos.x,home.floor_y,home.pos.z))<1.72,"call "+str(i)+" from "+str(start)+" to "+str(target))
  home.lens.position=home.pos
  home.lens.look_at(target+Vector3.UP*.225)
  home.find_items()
  check(home.focus_fish==i,"focus "+str(i)+" instead "+str(home.focus_fish))
  tap(KEY_E)
  check(village.people[i].pet>1.,"touch "+str(i))
  for j in 24*20:village.update(1./24.)
func commands_extra():
 var village=home.family
 home.reset_home()
 tap(KEY_V)
 for k in 5:
  tap(KEY_1+k,k==0)
  check(home.following==k and home.cut_scale>3.,"watching "+str(k))
  var center=home.lens.unproject_position(home.Plan.position_for(village.people[k].obj.position))
  var rect=home.get_viewport().get_visible_rect()
  check(rect.has_point(center),"location visible "+str(k)+" "+str(center))
 check(!home.show_names,"name tags start hidden")
 tap(KEY_G)
 check(home.show_names,"G reveals names")
 tap(KEY_G)
 check(!home.show_names,"hide overhead names")
 home.house_pick(Vector2(-5000,-5000))
 check(home.cut_scale==1. and home.following==-1,"unfollow")
 # The live night routine can place two residents behind one another.
 # Check an unobstructed click and a deliberately occluded click separately.
 var anchors=[]
 for f in village.people:
  anchors.append([f.obj.position,f.rest])
  f.obj.position=Vector3(-.35 if f.id==0 else 3.45+f.id, .043, .75)
  f.rest=0.
 var p=village.people[0]
 var target_point=home.Plan.position_for(p.obj.position)+Vector3.UP*.78
 home.house_pick(home.lens.unproject_position(target_point))
 check(home.following==0,"mouse follow")
 home.watch(-1)
 village.people[4].obj.position=p.obj.position+Vector3.BACK*.28
 home.house_pick(home.lens.unproject_position(target_point))
 check(home.following==4,"mouse follows the resident in front")
 for f in village.people:
  f.obj.position=anchors[f.id][0]
  f.rest=anchors[f.id][1]
 tap(KEY_V)
 var targets=[]
 for k in 5:
  tap(KEY_1+k,k==0)
  var goal=village.people[k].goal
  var q=village.nav.get_point_position(goal)
  check(village.people[k].forced,"simultaneous request "+str(k))
  for t in targets:check(t.distance_to(q)>.406,"two callers share point "+str(t)+" / "+str(q))
  targets.append(q)
 var count=0
 for j in 2880:
  village.update(1./24.)
  count=village.last_calls.count(true)
  if count==5:break
 check(count==5,"simultaneous callers arrived "+str(count))
 stats["callers"]=count
func poses():
 home.reset_home()
 var place=home.pos
 var f=home.family.people
 var original=[]
 for d in f:original.append([d.actual,d.status,d.left,d.phase])
 tap(KEY_F3)
 var view=home.gallery
 check(view!=null and !home.family.visible,"preview isolates live characters")
 if !view:return
 check(home.surface_detail and home.textile_channels.size()==4,"material set loaded")
 for key in home.textile_channels:
  var t=home.textile_channels[key]
  check(t!=null and t.get_size()==Vector2(2048,2048),"2K surface map "+key)
 for target in [false,true]:
  tap(KEY_F4)
  check(home.surface_detail==target,"F4 material switch")
  check(home.mat.get_shader_parameter("surface_detail")==target and home.trim.get_shader_parameter("surface_detail")==target,"room and cutaway synchronized")
  for d in f+view.row:
   check(d.obj.fabric.get_shader_parameter("surface_detail")==target,"fabric follows toggle")
  check(home.gallery==view and home.pos==place,"no mode change")
 for target in [false,true]:
  tap(KEY_F5)
  check(home.soft==target,"F5 lighting")
  check(home.mat.get_shader_parameter("soft_light")==target and home.indoor!=null,"volume loaded")
  for d in f+view.row:
   check(d.obj.fabric.get_shader_parameter("soft_light")==target,"F5 lighting reaches all cloth")
 tap(KEY_E)
 for u in 24:view.move(1./60.)
 for d in view.row:check(d.blink>.99 and d.obj.fabric.get_shader_parameter("joy")>.98,"smile held")
 tap(KEY_E)
 for n in [1,2,3,0]:
  tap(KEY_P)
  for u in 25:view.move(1./60.)
  for d in view.row:
   var grip=d.obj.hands
   check(grip.item==n and grip.visible==(n!=0),"held object "+str(n))
   check(grip.k>.55 and grip.offset.z>.16,"front of torso")
 for j in [0,1,2,3,4,0]:
  tap(KEY_1+j)
  for index in 172:view.move(1./60.)
  check(view.pose==j,"preview "+str(j))
  for k in 4:
   var character=view.row[k]
   check(character.obj.kind==k and character.obj.scale.y>0.,"model kind "+str(k))
   check(character.actual.is_finite(),"preview model finite")
   var correct=false
   if j==0:correct=character.sit<.01 and character.rest<.01 and character.motion<.01
   elif j==1:correct=character.sit>.99 and character.rest<.01
   elif j==2:correct=character.rest>.99
   elif j==3:correct=character.blink>.999 and character.rest>.99
   elif j==4:correct=character.motion>.87 and character.sit<.01 and character.rest<.01
   check(correct,"pose "+str(j)+" in body "+str(k))
 for k in 4:
  tap(KEY_TAB)
  check(view.model==k and view.row[k].obj.visible,"selected body "+str(k))
 tap(KEY_LEFT)
 for i in 92:view.move(1./60.)
 check(absf(view.yaw+PI*.5)<.004,"quarter turn")
 tap(KEY_R)
 check(view.model==-1,"show all")
 tap(KEY_ESCAPE)
 check(home.gallery==null and home.family.visible and home.pos.is_equal_approx(place),"leaves preview")
 for j in f.size():
  check(original[j]==[f[j].actual,f[j].status,f[j].left,f[j].phase],"preserves resident "+str(j))
 tap(KEY_V)
 tap(KEY_4)
 var start=home.cut_center
 tap(KEY_F3);tap(KEY_F3)
 check(home.gallery==null and home.house_mode and home.following==3 and home.cut_center==start,"return to tracking")
 tap(KEY_V)
 stats["gallery"]="5 poses on 4 body types"
func near_plush():
 var girl=home.family.people[0]
 home.reset_home()
 var current=girl.actual
 var loc=Vector2(current.x,current.z)
 home.hold_low=true
 home.body=loc+Vector2(0,.871)
 home.move_body(Vector2(0,-.812))
 var near=home.body.distance_to(loc)
 check(near>.327 and near<.373,"crouch stops before the plush")
 home.body=loc
 check(home.low_height()>.659,"lifting the viewpoint above a toy")
 home.move_body(Vector2(0,.55))
 check(home.body.distance_to(loc)>.544 and is_equal_approx(home.low_height(),.525),"step back from toy")
 home.reset_home()
 for display in [true,false]:
  home.set_overview(display)
  check(home.groups.bath_entry.visible!=display,"bath aperture")
 home.reset_home()
 stats["lowest_camera_distance"]=near

func eight_beds():
 var village=home.family
 var mattresses=home.boxes.filter(func(q):return q[5]=="bed")
 check(mattresses.size()==8,"eight modeled beds")
 var here=village.stops["landing"][0]
 var nap=village.people[3]
 for index in 8:
  var key="bed%d"%index
  var s=village.stops[key]
  var foot=village.nav.get_point_position(s[0])
  var idx=village.nav.get_id_path(here,s[0])
  check(idx.size()>1 and idx[-1]==s[0],key+" from gallery")
  var matched=0
  var center=Vector2(s[3].x,s[3].z)
  for support in mattresses:
   var dist=(center-support[0]).rotated(support[2]).abs()
   if dist.x<support[1].x-.19 and dist.y<support[1].y-.19:matched+=1
  check(matched==1,key+" over one mattress")
  nap.pos=foot
  nap.at=s[0]
  nap.station=key
  nap.goal=s[0]
  nap.actual=foot
  nap.nudge=Vector3.ZERO
  nap.status="idle"
  nap.forced=false
  nap.rest=0.
  nap.sit=0.
  nap.travel=0.
  nap.wait=0.
  village.arrive(nap)
  for i in 375:
   if nap.status!="hop":break
   village.hop(nap,1./60.)
   village.animate(nap,1./60.)
  check(nap.status=="lying" and nap.actual.distance_to(s[3])<.003,key+" climb")
  for i in 160:village.animate(nap,1./60.)
  check(nap.rest>.99,key+" lie")
  nap.status="getup"
  for i in 160:village.animate(nap,1./60.)
  village.wake(nap)
  for i in 380:
   if nap.status!="down":break
   village.hop(nap,1./60.)
   village.animate(nap,1./60.)
  check(nap.status=="walk" and nap.actual.distance_to(foot)<.04,key+" leave")
 stats["checked_beds"]=8
func run(h):
 var args=OS.get_cmdline_user_args()
 var need_type=preload("res://needs.gd")
 if "--qa-day" in args:need_type.time_test=0
 if "--qa-night" in args:need_type.time_test=1
 home=h
 home.simulate_input=true
 home.set_first()
 home.capture(false)
 commands()
 near_plush()
 route()
 collision()
 life()
 commands_extra()
 poses()
 eight_beds()
 var extra=load("res://sim_check.gd").new()
 extra.run(self)
 stats["issues"]=issues
 stats["checks"]=assertions
 stats["rooms"]=rooms
 stats["max_vertical_seam_m"]=max_delta
 stats["max_horizontal_step_m"]=worst
 stats["complete"]=issues.is_empty()
 print("Rooms ",rooms,". Checks ",assertions,". Issues ",issues.size())
 var file=FileAccess.open(ProjectSettings.globalize_path("res://../build/verify.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(stats,"  "))
 file.close()
 home.get_tree().quit(0 if issues.is_empty() else 1)
