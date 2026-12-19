extends Node
# Offline game-loop probe for comparing the upper tail of the frame time
# distribution. It captures numeric timings and queue state, not user input.
func run(host,flags):
 var g=host.g
 var book=g.atelier.book
 var db=g.family.needs
 g.atelier.next_pick=99999.
 var live="--active-art" in flags
 var goal=102. if !live else 124.
 var work={}
 if live:
  work=g.atelier.mind.plan(g.family.people[2],g.family,g.rainy,[],117318,g.weather)
  book.add(work)
 var points=[]
 var secondary=[]
 var active=[]
 var peaks=[]
 var delays=[]
 var auto=[]
 var zeros=0
 var prev=Time.get_ticks_usec()
 var start=prev
 var delta=.005
 var count=0
 var segment=0
 var hz=0
 var limit=1
 var max_main=0.
 var verbose="--verbose-probe" in flags
 var reports=[]
 var phases=[]
 var beyond=0.
 var last=""
 var state=""
 while true:
  var seconds=(prev-start)*.000001
  var a=Time.get_ticks_usec()
  host.change("spin",seconds*48.)
  var pending=db.age+delta>=g.next_auto
  var poll=book.can_paint and Time.get_ticks_msec()>=book.next_poll
  g.advance_house(minf(.065,delta))
  var b=Time.get_ticks_usec()
  var dt=(b-a)*.001
  max_main=maxf(max_main,dt)
  if pending:auto.append(dt)
  await RenderingServer.frame_post_draw
  var now=Time.get_ticks_usec()
  delta=(now-prev)*.000001
  prev=now
  var ms=delta*1000.
  var gpu=RenderingServer.viewport_get_measured_render_time_gpu(host.rid)
  var cpu=RenderingServer.viewport_get_measured_render_time_cpu(host.rid)
  var main=Performance.get_monitor(Performance.TIME_PROCESS)*1000.
  state=work.get("state","offline")
  if state!=last:
   phases.append([seconds,state])
   if verbose:print("TRACE %.3fs "%seconds,state)
   last=state
  if ms>10.:
   if ms>16.7:beyond+=1.
   if peaks.size()<256 or ms>20.:
    peaks.append([seconds,ms,dt,gpu,cpu,main,pending,poll,state,(now-b)*.001])
  points.append(ms)
  secondary.append(dt)
  if live and state=="sampling":active.append(ms)
  if seconds>limit:
   if verbose and limit%10==0:
    var send0=Time.get_ticks_usec()
    print("PROBE ",limit," seconds ",points.size()," frames, serial ",db.revision," slow ",int(beyond)," max_update ",snappedf(max_main,.01))
    reports.append([seconds,(Time.get_ticks_usec()-send0)*.001])
   limit+=1
  if g.save_failed:
   push_error("Saving failed")
   break
  if seconds>=goal and (!live or state=="ready" or seconds>164.):break
 var result={"reports":reports,"phases":phases,"profile":g.display_policy.mode,"sync_only":g.display_policy.sync_only,"screen":str(DisplayServer.window_get_size()),"frames":points.size(),"duration":(prev-start)*.000001,"wall":host.stats(points),"update":host.stats(secondary),"stalls_gt16_7":int(beyond),"events":peaks,"max_update":max_main,"save_serial":db.revision,"writes_ms":auto,"queued":state,"api":g.family.chat.stats.network}
 if active.size()>0:result.painting=host.stats(active)
 var output=FileAccess.open("res://../build/"+host.name_tag+".json",FileAccess.WRITE)
 output.store_string(JSON.stringify(result," "))
 output.close()
 print("PROFILE ",points.size()," frames ",result.wall," CPU update ",result.update," serial ",db.revision," >16.7ms ",beyond," network ",result.api," H3 ",state)
 g.close_home()
