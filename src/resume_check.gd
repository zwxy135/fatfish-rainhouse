extends Node
const DB=preload("res://needs.gd")
const SESSION=preload("res://household.gd")
var faults=[]
var checks=0
var g
func check(ok,detail):
 checks+=1
 if !ok:
  if faults.size()<12:print("RESUME FAIL ",detail)
  faults.append(detail)
func expect(label):
 var file=FileAccess.open(g.save_root+"/"+label+".json",FileAccess.WRITE)
 var mark=SESSION.record(g)
 mark.fish=g.family.needs.data
 file.store_string(JSON.stringify(mark,"",false,true))
 file.close()
func compare(label):
 var old=DB.json(g.save_root+"/"+label+".json")
 check(g.restored,"restored "+label)
 if !g.restored or old.is_empty():return
 var now=SESSION.record(g)
 var mx=0.
 var moving=0
 var different=0
 for i in old.rows.size():
  var row=old.rows[i]
  var f=g.family.people[i]
  for field in DB.FIELDS:check(absf(old.fish[i][field]-g.family.needs.data[i][field])<.00001,"life "+str(i)+field)
  if f.status=="walk":moving+=1
  if f.station!=g.family.START[i]:different+=1
  var dist=SESSION.v3(row.actual).distance_to(f.actual)
  mx=maxf(mx,dist)
  check(dist<.0001,"actual "+str(i)+" drift "+str(dist))
  check(SESSION.v3(row.pos).distance_to(f.pos)<.0001,"position "+str(i))
  check(row.job==f.job and row.status==f.status and row.station==f.station,"task "+str(i))
  check(row.item==f.obj.hands.item and row.item_slot==f.item_slot,"prop "+str(i))
  check(f.path.size()==row.path.size(),"route "+str(i))
  if f.status!="held":check(absf(angle_difference(f.obj.rotation.y,row.yaw))<.0001,"yaw "+str(i))
 check(now.carry.id==old.carry.id,"held")
 for f in g.family.people:check(f.obj.head.ignore_occlusion_culling==(f.id==now.carry.id) and f.obj.doll.ignore_occlusion_culling==(f.id==now.carry.id),"held visibility "+str(f.id))
 check(now.art.page==old.art.page,"painting")
 check(g.pos.distance_to(SESSION.v3(old.player.pos))<.00001 and g.plane==old.player.plane,"player")
 check(absf(angle_difference(g.yaw,old.player.yaw))<.0001 and absf(g.pitch-old.player.pitch)<.0001,"view")
 check(now.plan.chef==old.plan.chef and now.plan.queue.size()==old.plan.queue.size(),"queue")
 print("MATCH ",label," n=",old.rows.size()," walking=",moving," changed=",different," max_delta=",mx," hand=",now.carry.id," painting=",now.art.page!="")
func advance(seconds):
 for i in int(seconds*20.):g.advance_house(.05)
func run(main,flags):
 g=main
 var db=g.family.needs
 g.set_first()
 g.intro=false
 g.capture(true)
 # The save identifies a resident by slot. Display labels are never identities.
 var snapshot=SESSION.record(g)
 var identity=snapshot.rows[0].duplicate(true)
 check(identity.get("resident_id")==0 and !identity.has("name"),"no resident label in snapshot")
 identity.resident_id=1
 check(!SESSION.valid_row(g.family,0,identity),"reject mismatched resident index")
 identity.erase("resident_id")
 identity.name="Legacy"
 check(SESSION.valid_row(g.family,0,identity,1) and !SESSION.valid_row(g.family,0,identity),"legacy labels only in v1")
 if "--soak" in flags:
  DB.time_test=1 if "--qa-night" in flags else 0
  var jobs={}
  var poses={}
  var tools={}
  var checks_at=0
  var busy=false
  var residents=g.family.people.size()
  for i in 1800:
   if i%127==40:g.family.call_to(i%residents)
   if i%233==31:g.enter_atelier()
   if i%233==117:g.reset_home()
   if i%57==17:g.family.pet(i%residents)
   advance(1.)
   for f in g.family.people:
    jobs[f.job]=true
    poses[f.status]=true
    tools[f.obj.hands.item]=true
   if i%2==0:
    var saved=SESSION.record(g)
    if !SESSION.valid(g.family,saved):
     for j in residents:
      if !SESSION.valid_row(g.family,j,saved.rows[j]):print("BAD ROW ",j," ",saved.rows[j].status," station ",saved.rows[j].station)
     check(false,"invalid snapshot at "+str(i))
     break
    checks_at+=1
   if i%157==31:
    check(g.checkpoint(),"snapshot complete")
    var row=DB.latest(db.folder,residents)
    check(!row.is_empty() and SESSION.valid(g.family,row.scene),"readback")
   if g.save_failed:
    check(false,"autosave, time "+str(i))
    break
  check(g.checkpoint(),"last save")
  check(checks_at==900,"30 minute soak")
  print("SOAK ",residents," snapshots ",checks_at," poses ",poses.keys()," jobs ",jobs.keys()," items ",tools.keys())
  expect("exit")
  g.checkpoint(false,true)
 elif "--failure" in flags:
  advance(19.)
  check(g.checkpoint(),"seed valid")
  var last=db.folder
  var seq=db.revision
  var good=DB.latest(last,g.family.people.size())
  db.folder=last+"/life_a.json/no_folder_here"
  check(!g.checkpoint() and db.revision==seq,"failed destination did not advance revision")
  db.folder=last
  check(DB.latest(last,g.family.people.size()).serial==good.serial,"older slot intact")
  check(g.checkpoint() and db.revision==seq+1,"retry")
  expect("exit")
 elif "--read" in flags:
  compare("exit")
  for i in range(180):
   var before=[]
   for f in g.family.people:before.append(f.actual)
   g.advance_house(.02)
   for f in g.family.people:check(before[f.id].distance_to(f.actual)<.24,"first steps "+str(f.id))
 elif "--recover" in flags:
  compare("safety")
  check(db.recovered,"recovery report")
 elif "--slots" in flags:
  compare("exit")
  g.roster.open()
  g.roster.change(false)
  check(g.family.people.size()==5,"five")
  g.roster.close()
  advance(24.)
  g.family.needs.data[2].mood=11.221
  expect("five")
  g.roster.open()
  g.roster.change(true)
  compare("exit")
  g.roster.change(false)
  compare("five")
  g.roster.change(true)
  g.roster.close()
  compare("exit")
 else:
  check(!g.restored,"start isolated")
  g.enter_atelier()
  advance(17.)
  check(db.finish_save() and db.revision>0,"autosaved")
  g.family.needs.data[1].mood=48.822
  var event=InputEventKey.new()
  event.keycode=KEY_S
  event.ctrl_pressed=true
  event.pressed=true
  g.command(event)
  check(!g.save_failed and db.revision>=2,"manual")
  check(!DB.latest(db.folder,g.family.people.size()).is_empty(),"digest")
  if "--artist" in flags:
   for j in 140:
    if !g.atelier.current.is_empty():break
    advance(1.)
   check(!g.atelier.current.is_empty(),"artist painting")
   advance(3.)
  else:advance(37.)
  if "--hug" in flags:
   g.reset_home()
   for f in g.family.people:
    if f.status=="walk" and g.carrier.take(f.id):break
   advance(2.)
   check(g.carrier.busy(),"pick up")
  if "--stairs" in flags:
   g.plane=2
   g.body=Vector2(-5.625,1.34)
   g.stairs(g.body)
   advance(.5)
  expect("safety")
  check(g.checkpoint(),"write safety")
  advance(1.65)
  g.family.needs.data[1].mood=82.338
  g.family.needs.dirty=false
  expect("exit")
  g.capture(false)
  check(SESSION.valid(g.family,SESSION.record(g)),"valid on pause")
 check(g.family.chat.stats.network==0,"offline")
 print("RESUME ",checks," checks, ",faults.size()," faults, serial ",g.family.needs.revision)
 if faults.size():g.get_tree().quit(8)
 else:g.close_home()
