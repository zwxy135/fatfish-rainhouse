extends Node
# Batch run with the same room, known viewpoints and 20 residents. Process
# real game state, sample wall time and GPU timestamps, never write user data.
var samples={}
var rid
var name_tag=""
var g
func stats(xs):
 xs.sort()
 var n=xs.size()
 var sum_ms=0.
 for x in xs:sum_ms+=x
 return [snappedf(xs[n/2],.001),snappedf(xs[int(n*.95)],.001),snappedf(xs[int(n*.99)],.001),snappedf(xs[-1],.001),snappedf(sum_ms/n,.001)]
func change(mode,i=0):
 var a=sin(i*.019)
 match mode:
  "living","spin","track":
   g.yaw=-.511+(a*1.37 if mode=="spin" else 0.)
   g.pitch=-.269+.057*a if mode=="spin" else -.331
   g.body=Vector2(-1.852+(a*1.85 if mode=="track" else 0.),2.744)
  "hallway":
   g.yaw=1.547
   g.pitch=-.083
   g.body=Vector2(6.776,3.475)
  "atelier","window":
   g.body=Vector2(11.69,2.249) if mode=="atelier" else Vector2(.256,-1.536)
   g.yaw=-.44 if mode=="atelier" else .0
   g.pitch=-.216 if mode=="atelier" else -.06
  "overview":
   if !g.house_mode:g.set_overview(true)
  "towall":
   g.yaw=PI
   g.pitch=.0
   g.body=Vector2(.0,3.33)
func run(game,flags):
 g=game
 if "--uhd" in flags:
  get_window().size=Vector2i(3840,2160)
  await RenderingServer.frame_post_draw
 var index=flags.find("--meter")+1
 if index==0 or index>=flags.size() or !RegEx.create_from_string("^[A-Za-z0-9_-]{1,60}$").search(flags[index]):
  push_error("Use --meter followed by a short filename without a directory")
  get_tree().quit(2)
  return
 name_tag=flags[index]
 var vp=get_viewport()
 rid=vp.get_viewport_rid()
 RenderingServer.viewport_set_measure_render_time(rid,true)
 g.set_first()
 g.hud.visible=true
 g.capture(true)
 g.intro=false
 if "--unlimited" in flags:
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
  Engine.max_fps=0
 if "--native-vsync" in flags:
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
  Engine.max_fps=0
 if "--mailbox" in flags:
  DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_MAILBOX)
  Engine.max_fps=0
 if "--ms2" in flags:vp.msaa_3d=Viewport.MSAA_2X
 if "--no-ms" in flags:vp.msaa_3d=Viewport.MSAA_DISABLED
 if "--half" in flags:vp.scaling_3d_scale=.5
 if "--no-lake" in flags:g.coast.root.visible=false
 if "--no-dolls" in flags:g.family.visible=false
 if "--no-glow" in flags:g.environment_light.glow_enabled=false
 for i in 24:
  g.drive(.01)
  await RenderingServer.frame_post_draw
 # GPU readback allocates a staging buffer. Don't keep a 4K capture in
 # memory while profiling a concurrent H3 worker on low-commit systems.
 var measured=DisplayServer.window_get_size() if "--art-live" in flags else vp.get_texture().get_image().get_size()
 print("METER ",RenderingServer.get_video_adapter_name()," physical ",DisplayServer.window_get_size()," pixels ",measured," aspect ",vp.get_visible_rect().size," scale ",vp.scaling_3d_scale," MSAA ",vp.msaa_3d," TAA ",vp.use_taa," cap ",Engine.max_fps," sync ",g.display_policy.sync_only," display ",DisplayServer.screen_get_refresh_rate(DisplayServer.window_get_current_screen()))
 samples["config"]={"gpu":RenderingServer.get_video_adapter_name(),"actual":str(measured),"flags":Array(flags),"msaa":vp.msaa_3d,"taa":vp.use_taa,"scale":vp.scaling_3d_scale,"limit":Engine.max_fps}
 if "--timing" in flags:
  var logbook=load("res://telemetry.gd").new()
  add_child(logbook)
  await logbook.run(self,flags)
  return
 if "--write-probe" in flags:
  await cadence(flags)
  return
 if "--corners" in flags:
  await corners()
  return
 if "--views" in flags:
  await survey(flags)
  return
 if "--trail" in flags:
  g.hud.visible=false
  g.set_process(false)
  change("living")
  g.drive(.016)
  var b=g.lens.rotation
  g.lens.rotation=b+Vector3(.12,.98,0.)
  for j in 10:await RenderingServer.frame_post_draw
  var before=vp.get_texture().get_image()
  g.lens.rotation=b
  await RenderingServer.frame_post_draw
  var after=vp.get_texture().get_image()
  for j in 14:await RenderingServer.frame_post_draw
  var settled=vp.get_texture().get_image()
  var out=ProjectSettings.globalize_path("res://../build/"+name_tag)
  before.save_png(out+"_before.png")
  after.save_png(out+"_first.png")
  settled.save_png(out+"_still.png")
  print("TRAIL first matches settled ",after.get_data()==settled.get_data()," differs from original ",before.get_data()!=after.get_data())
  g.close_home()
  return
 if "--art-live" in flags:
  await painting(flags)
  return
 var quick="--short" in flags
 for mode in (["living","spin","hallway","overview"] if quick else ["living","spin","hallway","track","atelier","window","towall","overview"]):
  var ticks=[]
  var gfx=[]
  var proc=[]
  var tris=[]
  var rs=[]
  for i in 40:
   change(mode)
   g.advance_house(.01)
   await RenderingServer.frame_post_draw
  var time=Time.get_ticks_usec()
  var n=165 if quick else 330
  for i in n:
   var p=Time.get_ticks_usec()
   change(mode,i)
   g.advance_house(.01)
   proc.append((Time.get_ticks_usec()-p)*.001)
   await RenderingServer.frame_post_draw
   var now=Time.get_ticks_usec()
   ticks.append((now-time)*.001)
   time=now
   tris.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
   gfx.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
   rs.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
  if "--record" in flags:
   var raw=FileAccess.open("res://../build/"+name_tag+"_"+mode+"_samples.json",FileAccess.WRITE)
   raw.store_string(JSON.stringify({"dt":ticks,"gpu":gfx,"cpu":proc,"rs":rs}))
   raw.close()
  var a=stats(ticks)
  var b=stats(gfx)
  var c=stats(proc)
  var d=stats(tris)
  var e=stats(rs)
  samples[mode]={"frame":a,"gpu":b,"update":c,"primitives":d,"rs_cpu":e,"avg_fps":snappedf(1000./a[4],.1)}
  print("%s avg %.1f med %.2f p95 %.2f p99 %.2f max %.2f gpu %.2f cpu %.2f rs %.2f Mtri %.3f"%[mode,samples[mode].avg_fps,a[0],a[1],a[2],a[3],b[0],c[0],e[0],d[0]*1.e-6])
 samples["memory"]=Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.
 var file=FileAccess.open("res://../build/"+name_tag+".json",FileAccess.WRITE)
 if file:file.store_string(JSON.stringify(samples," "));file.close()
 print("METER COMPLETE ",samples.memory," MiB")
 g.close_home()
func painting(flags):
 var studio=g.atelier
 var work=studio.mind.plan(g.family.people[2],g.family,g.rainy,[],117318,g.weather)
 studio.book.add(work)
 studio.next_pick=4000.
 var start=Time.get_ticks_usec()
 var prev=start
 var until=start+4000000
 var ticks=[]
 var gpu=[]
 var parts=[]
 var all=[]
 var mode=""
 var ready=0
 var timer=start
 print("studio begin ",studio.book.app_ready," ",studio.book.root)
 while prev-start<340000000:
  var secs=(prev-start)*.000001
  if g.has_method("test_activity"):g.test_activity(secs)
  change("spin",secs*48. if secs<30. or (secs>48. and secs<66.) else 0.)
  g.advance_house(minf(.05,(prev-timer)*.000001) if prev>timer else .008)
  timer=prev
  var level="drawing" if studio.book.occupied() else "waiting"
  if mode!=level:
   g.focus_probe=true
   g.refresh_rate()
   g.focus_probe=false
   mode=level
  await RenderingServer.frame_post_draw
  var now=Time.get_ticks_usec()
  var ms=(now-prev)*.001
  prev=now
  all.append(ms)
  ticks.append(ms)
  gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
  if now>until:
   var a=stats(ticks)
   var b=stats(gpu)
   parts.append({"seconds":secs,"frame":a,"gpu":b,"cap":Engine.max_fps,"state":work.state})
   print("H3 %.1f s %s cap %d avg %.1f med %.2f p95 %.2f p99 %.2f max %.2f gpu %.2f"%[secs,work.state,Engine.max_fps,1000./a[4],a[0],a[1],a[2],a[3],b[0]])
   ticks=[]
   gpu=[]
   until=now+4000000
  if work.state=="ready" or (work.state in studio.book.FAILED and !(work.state=="ram" and secs<50.)):
   if ready==0:ready=now
   if now-ready>4500000:break
 var file=FileAccess.open("res://../build/"+name_tag+".json",FileAccess.WRITE)
 var report={"parts":parts,"all":stats(all),"state":work.state,"frames":all.size(),"elapsed":(prev-start)*.000001,"api":g.family.chat.stats.network}
 if file:file.store_string(JSON.stringify(report," "));file.close()
 print("H3 COMPLETED ",report.all," ",work.state," ",all.size()," API ",report.api)
 g.close_home()
func survey(flags):
 g.set_process(false)
 g.hud.visible=false
 g.clockhands[0].rotation.z=-.534
 g.clockhands[1].rotation.z=-1.02
 var base=ProjectSettings.globalize_path("res://../build/"+name_tag)
 DirAccess.make_dir_recursive_absolute(base)
 var places=[[-1.852,1.46,2.744,-.511,-.331],[6.776,1.46,3.475,1.547,-.083],[11.69,1.46,2.249,-.44,-.216],[.256,1.46,-1.536,.0,-.06],[.36,1.164,-2.047,-PI,-.122],[-.122,.525,2.629,-.19,.01],[-3.716,1.46,3.853,-.785,-.04],[4.24,1.46,4.07,.849,-.1],[4.24,1.46,3.097,.92,.0],[2.88,1.46,-1.729,1.16,-.08],[12.288,1.46,-1.5,.0,-.38],[9.79,1.46,3.49,-.6,.0],[15.137,1.46,3.897,.67,-.08],[9.02,1.46,3.916,-.83,.013],[-5.74,2.22,1.027,-.951,-.11],[-5.412,3.154,-1.973,-2.921,-.231],[-4.064,4.11,1.271,1.41,-.124],[-4.101,4.851,2.981,-1.427,-.398],[-13.55,4.849,3.854,-1.411,-.118],[-16.091,4.85,4.082,-.82,-.14],[5.188,4.855,3.815,-.022,-.1],[5.687,4.855,-1.766,.34,-.416],[1.101,4.855,3.841,-.82,.02],[2.202,4.855,1.69,-.85,-.31],[8.879,4.855,3.116,.58,-.28],[-14.881,1.46,3.305,-1.305,-.187],[-8.11,1.46,2.81,.105,-.138],[-2.981,1.46,4.024,-1.453,-.067],[12.772,1.46,3.869,1.632,-.096],[5.133,1.46,.321,.026,-.172],[.37,1.46,-1.259,.0,-.026],[.372,1.366,-.449,.0,-.24],[.227,.56,-1.447,.0,.266],[.022,1.46,2.775,.0,.01]]
 var n=0
 for place in places:
  g.lens.position=Vector3(place[0],place[1],place[2])
  g.lens.rotation=Vector3(place[4],place[3],0.)
  g.lens.fov=36. if n in [30,31,33] else 67.
  g.weather=n%5
  g.coast.apply(true)
  g.sync_lights()
  for i in 5:await RenderingServer.frame_post_draw
  var pic=get_viewport().get_texture().get_image()
  pic.save_png(base+"/%02d.png"%n)
  n+=1
 g.set_overview(true)
 g.coast.refresh(0.,true)
 for i in 7:await RenderingServer.frame_post_draw
 get_viewport().get_texture().get_image().save_png(base+"/%02d.png"%n)
 print("SURVEY ",n+1," poses, ",base)
 g.close_home()
func cadence(flags):
 var db=g.family.needs
 var total=3050
 g.next_auto=.4
 if "--ordinary" in flags:
  total=7650
  g.next_auto=15.
 var write_frames=[]
 var other=[]
 var saves=[]
 var per_frame=[]
 var v=0
 var old=Time.get_ticks_usec()
 var start=old
 var tail=0
 for i in total:
  change("spin",i)
  var delta=.01 if total==3050 else .005
  var t=Time.get_ticks_usec()
  var writing=db.age+delta>=g.next_auto
  g.advance_house(delta)
  var dt=(Time.get_ticks_usec()-t)*.001
  if g.save_failed:
   print("SAVE FAULT ",i)
   g.get_tree().quit(5)
   return
  if db.revision>v:v=db.revision
  if writing:
   saves.append(dt)
   tail=4
  await RenderingServer.frame_post_draw
  var now=Time.get_ticks_usec()
  var ms=.001*(now-old)
  if i>20:
   per_frame.append(ms)
   if tail>0:
    write_frames.append(ms)
    tail-=1
   else:other.append(ms)
  old=now
 db.finish_save()
 v=db.revision
 var result={"saves":saves.size(),"serial":v,"save_update":stats(saves),"save_frames":stats(write_frames),"rest":stats(other),"all":stats(per_frame),"wall":(old-start)*.000001,"requests":g.family.chat.stats.network}
 print("CADENCE ",result)
 var file=FileAccess.open("res://../build/"+name_tag+".json",FileAccess.WRITE)
 file.store_string(JSON.stringify(result," "))
 file.close()
 g.close_home()

func corners():
 var base=ProjectSettings.globalize_path("res://../build/"+name_tag)
 DirAccess.make_dir_recursive_absolute(base)
 g.set_process(false)
 g.hud.visible=false
 g.clockhands[0].rotation.z=-.45
 g.clockhands[1].rotation.z=-2.1
 var points=[[2.889,1.46,.25,-PI*.5,0.],[-2.89,1.46,.76,PI*.5,0.],[6.202,.525,1.71,.0,-1.31],[-4.047,3.16,-.728,-PI*.5,.16],[2.857,1.46,.25,-PI*.5,.61],[2.889,1.46,.25,-PI*.5,-.78],[11.25,1.46,-2.18,.0,-.25]]
 var n=0
 var holder=g.carrier
 for i in 4:
  if i!=0:
   holder.id=-1
   g.family.people[i-1].obj.visible=false
  holder.take(i)
  for p in points:
   g.pos=Vector3(p[0],p[1],p[2])
   g.lens.position=g.pos
   g.yaw=p[3]
   g.pitch=p[4]
   g.lens.rotation=Vector3(p[4],p[3],0.)
   g.hold_low=p[1]<.66
   g.coast.refresh(.0,true)
   holder.age=1.36
   holder.progress=1.
   holder.update(.0)
   for j in 7:await RenderingServer.frame_post_draw
   get_viewport().get_texture().get_image().save_png(base+"/%02d.png"%n)
   n+=1
 print("HOLD BY WALL ",n)
 g.close_home()
