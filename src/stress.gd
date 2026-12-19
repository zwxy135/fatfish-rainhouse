extends RefCounted
var house
var report=[]
func run(g):
 var args=OS.get_cmdline_user_args()
 var need_type=preload("res://needs.gd")
 if "--qa-day" in args:need_type.time_test=0
 if "--qa-night" in args:need_type.time_test=1
 house=g
 g.set_first()
 g.hud.visible=false
 var ok=true
 var idx=0
 for seed_value in [41,199,1719,3781]:
  var village=g.family
  village.rng.seed=seed_value
  var before=village.trips
  var walks=village.elapsed_walk
  var start=Time.get_ticks_msec()
  var time=0.
  var count_near=0
  var min_dist=100.
  var jumps=0
  var highest=0.
  var unsafe=0
  var stops_seen={}
  var busy=[0.,0.,0.,0.,0.]
  var last_goal=[-1,-1,-1,-1,-1]
  var leg=[0.,0.,0.,0.,0.]
  var longest=0.
  var calls_log=[]
  var wait_max=0.
  var trace=[0.,0.,0.,0.,0.]
  var max_route=0.
  var before_count=village.visits_by_fish.duplicate()
  var per_doll=[{},{},{},{},{}]
  var previous=[]
  var called=0
  var answers=0
  var overlap=[]
  var need_trace=0
  var worst=[]
  for f in village.people:previous.append(f.actual)
  var dt=1./24.
  for i in 43200:
   time+=dt
   if i%5400==0:
    var n=int(i/5400.)
    var id=(seed_value+n)%5
    var target=["play","landing","bread","study","cushion","sleepy","corridor","watch"][n]
    var near=village.nav.get_point_position(village.stops[target][0])
    g.pos=near+Vector3.UP*1.46
    g.floor_y=3.395 if near.y>2. else 0.
    g.plane=int(near.y>2.)
    g.yaw=1.345+n*.502
    var start_at=[time,id,str(village.people[id].pos),village.people[id].station,busy[id]]
    village.call_to(id)
    calls_log.append([start_at,str(village.nav.get_point_position(village.people[id].goal))])
    called+=int(village.people[id].forced)
   var old=[]
   for f in village.people:old.append(f.forced)
   village.update(dt)
   for f in village.people:
    if old[f.id] and !f.forced:answers+=1
    if f.status not in ["walk","getup","down","hop"]:stops_seen[f.station]=true
    var travel=f.actual.distance_to(previous[f.id])
    if travel>highest:
     highest=travel
     worst=[f.id,str(previous[f.id]),str(f.actual),f.status]
    if travel>.16:jumps+=1
    previous[f.id]=f.actual
    busy[f.id]=busy[f.id]+dt if f.status=="walk" else 0.
    max_route=maxf(busy[f.id],max_route)
    if f.goal!=last_goal[f.id]:
     leg[f.id]=0.
     last_goal[f.id]=f.goal
    leg[f.id]=leg[f.id]+dt if f.status=="walk" else 0.
    longest=maxf(longest,leg[f.id])
    trace[f.id]=trace[f.id]+dt if f.status=="walk" and travel<.0008 else 0.
    wait_max=maxf(wait_max,trace[f.id])
    if busy[f.id]>137. and i%288==0:print("trace ",time," ",f.id," ",f.station," ",f.forced," ",str(f.pos)," ",busy[f.id]," ",leg[f.id]," ",f.speed," ",f.path.size())
    per_doll[f.id][f.status]=true
    if !f.actual.is_finite() or f.actual.y<-.001 or f.actual.y>4.249 or f.actual.x< -16.35 or f.actual.x>(9.395 if f.actual.y>3.22 else 15.648) or f.actual.z>4.483:unsafe+=1
    if i%3==0:
     for b in village.people:
      if f.id>=b.id:continue
      var dist=f.actual.distance_to(b.actual)
      if dist<min_dist:
       min_dist=dist;overlap=[f.id,f.status,str(f.actual),b.id,b.status,str(b.actual),time]
      if dist<.224:count_near+=1
  var events=[]
  var primary=true
  for j in village.people.size():
   events.append(village.visits_by_fish[j]-before_count[j])
   for k in ["idle","sit","walk","lying","sleep"]:
    if !per_doll[j].has(k):primary=false
  if max_route>139.:print("calls ",calls_log)
  var res={"leg_s":longest,"max_halt_s":wait_max,"seed":seed_value,"seconds":time,"trips":village.trips-before,"calls":called,"arrivals":answers,"dolls":events,"stations":stops_seen.size(),"all5poses_all5dolls":primary,"max_walk_seconds":max_route,"min_separation":min_dist,"near_samples":count_near,"nearest":overlap,"jump_count":jumps,"max_delta":highest,"worst":worst,"outside":unsafe,"wall_ms":Time.get_ticks_msec()-start}
  if unsafe>0 or answers!=called or events.min()<4 or max_route>150 or longest>146 or jumps>0 or wait_max>5. or !primary or count_near>0:ok=false
  print(JSON.stringify(res))
  report.append(res)
  var path=ProjectSettings.globalize_path("res://../build/stress.json")
  var f=FileAccess.open(path,FileAccess.WRITE)
  f.store_string(JSON.stringify({"runs":report,"pass":ok},"  "))
  f.close()
 print("STRESS ","PASS" if ok else "FAIL")
 g.get_tree().quit(0 if ok else 1)
