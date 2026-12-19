extends Node
var home
var output=""
func run(g,flags):
 home=g
 output=flags[1] if flags.size()>1 else "user://"
 if "--bench" in flags:
  if '--meter' in flags:
   var meter=load('res://meter.gd').new()
   add_child(meter)
   await meter.run(g,flags)
   return
  await bench()
  return
 if "--smoke" in flags:
  if "--resume-check" in flags:await resume_check()
  else:await smoke()
  return
 else:home.get_tree().quit(3)
func shot(tag):
 for i in 5:await RenderingServer.frame_post_draw
 var screen=get_viewport().get_texture().get_image()
 print("playtest ",tag," ",screen.get_size()," ",error_string(screen.save_png(output+"/"+tag+".png")))
func key(k):
 var e=InputEventKey.new()
 e.keycode=k
 e.physical_keycode=k
 e.pressed=true
 Input.parse_input_event(e)
 Input.flush_buffered_events()
 e=e.duplicate()
 e.pressed=false
 Input.parse_input_event(e)
 Input.flush_buffered_events()
func mouse(b):
 var e=InputEventMouseButton.new()
 e.button_index=b
 e.pressed=true
 Input.parse_input_event(e)
 Input.flush_buffered_events()
 e=e.duplicate()
 e.pressed=false
 Input.parse_input_event(e)
 Input.flush_buffered_events()
func resume_check():
 var g=home
 print("PLAYTEST_OUTPUT ",output)
 g.simulate_input=true
 g.hud.visible=true
 g.set_first()
 g.capture(false)
 var data=preload("res://needs.gd").latest(g.family.needs.folder,20)
 if !g.restored or data.is_empty() or !data.has("scene") or data.scene.is_empty():
  push_error("packaged restart missing")
  get_tree().quit(4)
  return
 var m=0.
 var err=0.
 var tasks=0
 var poses=0
 for f in g.family.people:
  var row=data.scene.rows[f.id]
  m=maxf(m,absf(data.fish[f.id].mood-g.family.needs.data[f.id].mood))
  err=maxf(err,f.actual.distance_to(preload("res://household.gd").v3(row.actual)))
  if row.status==f.status and row.job==f.job and row.station==f.station:tasks+=1
  if row.item==f.obj.hands.item and absf(angle_difference(f.obj.rotation.y,row.yaw))<.0001:poses+=1
 g.update_hud()
 await shot("resume_intro")
 key(KEY_ENTER)
 g.update_hud()
 await shot("resume_entered")
 var ok=m<.0001 and err<.0001 and tasks==20 and poses==20 and g.floor_name=="画室" and absf(g.family.needs.data[1].mood-42.875)<.0001
 var tag="PASS" if ok else "FAIL"
 print("RESTART ",tag," Δxyz=",err," Δmood=",m," activities=",tasks," poses=",poses," location=",g.floor_name," serial=",data.serial," api=",g.family.chat.stats.network)
 for i in 50:g.drive(.02)
 key(KEY_1)
 key(KEY_Q)
func smoke():
 var g=home
 print("PLAYTEST_OUTPUT ",output)
 g.simulate_input=true
 g.hud.visible=true
 g.capture(false)
 g.set_first()
 g.update_hud()
 await shot("opening")
 key(KEY_F8)
 g.update_hud()
 await shot("twenty")
 if !g.in_roster or g.family.people.size()!=20:push_error("20 visitors mode")
 key(KEY_1)
 g.update_hud()
 await shot("five")
 if g.family.people.size()!=5:push_error("five normal mode")
 key(KEY_2)
 key(KEY_F8)
 if g.in_roster or g.family.people.size()!=20:push_error("roster close")
 key(KEY_ENTER)
 g.drive(.016)
 g.update_hud()
 await shot("entered")
 var checkpoint=g.family.seconds
 key(KEY_1)
 if !g.stopped or g.family.called>=0:push_error("1 must pause without summoning")
 g.window_focus(false)
 g.advance_house(.03)
 g.window_focus(true)
 if !g.stopped or g.family.seconds!=checkpoint:push_error("manual pause was lost on focus change")
 key(KEY_KP_1)
 if g.stopped or g.sound.quiet:push_error("numeric resume failed")
 g.window_focus(false)
 for j in 8:
  await get_tree().process_frame
  g.advance_house(.016)
 if g.stopped or g.family.seconds<=checkpoint or g.sound.quiet:push_error("background activity failed")
 g.window_focus(true)
 g.ignore_pointer_until=0
 print("FOCUS INPUT CHECK background time ",g.family.seconds-checkpoint)
 key(KEY_O)
 g.update_hud()
 await shot("sound")
 if !g.mixing:push_error("audio panel did not open")
 key(KEY_T)
 if g.sound.calls.size()!=57 or g.sound.heard_count!=1 or g.sound.recent_clip not in g.sound.desktop:push_error("voice audition")
 var first_call=g.sound.recent_clip
 g.update_hud()
 await shot("desktop_voice")
 key(KEY_T)
 if g.sound.recent_clip==first_call or g.sound.preview_number!=2:push_error("next preview voice")
 print("DESKTOP REACTIONS ",g.sound.calls.size()," total ",g.sound.fresh.size()," additions ",g.sound.desktop.size()," first clicks")
 key(KEY_DOWN)
 key(KEY_LEFT)
 if g.sound.levels[1]!=g.sound.DEFAULTS[1]-2:push_error("rain fader")
 key(KEY_M)
 g.update_hud()
 await shot("silence")
 if g.sound.enabled:push_error("mute")
 key(KEY_M)
 key(KEY_RIGHT)
 key(KEY_F7)
 if g.mixing or !g.sound.enabled or g.sound.bank.size()!=44:push_error("audio restore")
 key(KEY_B)
 if g.family.chat.on:push_error("B toggle")
 key(KEY_B)
 key(KEY_F6)
 if g.family.chat.live:push_error("local switch")
 g.notice_time=0.
 for j in 115:g.drive(.016)
 g.update_hud()
 await shot("hello")
 key(KEY_F6)
 key(KEY_TAB)
 g.update_hud()
 await shot("help")
 key(KEY_TAB)
 key(KEY_C)
 for i in 52:g.drive(1./60.)
 g.pitch=-.137
 g.drive(.016)
 g.update_hud()
 await shot("kneel")
 var f=g.family.people[0]
 var pilot=g.lens.rotation
 g.lens.look_at(f.actual+Vector3.UP*.29)
 g.pitch=g.lens.rotation.x
 g.yaw=g.lens.rotation.y
 g.find_items()
 mouse(MOUSE_BUTTON_RIGHT)
 if g.carrier.id!=0:push_error("actual RMB pickup")
 if !f.obj.head.ignore_occlusion_culling or !f.obj.doll.ignore_occlusion_culling:push_error("held overlay")
 for i in 72:g.drive(1./60.)
 g.pitch=-.186
 g.yaw=0.
 g.drive(.016)
 g.update_hud()
 await shot("hug")
 mouse(MOUSE_BUTTON_LEFT)
 for i in 21:g.drive(1./60.)
 if f.pet<=0:push_error("held pet")
 g.update_hud()
 await shot("pat")
 g.yaw=pilot.y
 g.pitch=pilot.x
 g.drive(.016)
 mouse(MOUSE_BUTTON_RIGHT)
 for i in 46:g.drive(1./60.)
 if g.carrier.busy():push_error("actual RMB release")
 if f.obj.head.ignore_occlusion_culling or f.obj.doll.ignore_occlusion_culling:push_error("released occlusion")
 g.notice_time=0.
 key(KEY_F4)
 g.update_hud()
 await shot("f4_original")
 if g.surface_detail:push_error("F4 failed to disable the material layer")
 key(KEY_F4)
 g.update_hud()
 await shot("f4_detail")
 if !g.surface_detail:push_error("F4 failed to restore the material layer")
 g.notice_time=0.
 key(KEY_V)
 g.update_hud()
 await shot("house")
 key(KEY_3)
 g.drive(.055)
 g.update_hud()
 await shot("follow")
 key(KEY_V)
 key(KEY_R)
 key(KEY_F3)
 for j in range(5):
  key(KEY_1+j)
  for i in 143:g.gallery.move(1./60.)
  g.update_hud()
  await shot("pose"+str(j))
 key(KEY_TAB)
 key(KEY_RIGHT)
 for i in 61:g.gallery.move(1./60.)
 g.update_hud()
 await shot("pose_side")
 key(KEY_R)
 key(KEY_1)
 key(KEY_E)
 key(KEY_P)
 for i in 86:g.gallery.move(1./60.)
 g.update_hud()
 await shot("feel")
 key(KEY_F5)
 if g.soft:push_error("old lights")
 key(KEY_F5)
 if !g.soft:push_error("new lights")
 if g.gallery.item_id!=1 or !g.gallery.smiling:push_error("preview controls")
 key(KEY_ESCAPE)
 key(KEY_R)
 await lake_and_album()
 key(KEY_R)
 key(KEY_ESCAPE)
 g.update_hud()
 await shot("pause")
 await saves_and_performance()
 print("SMOKE ", "PASS" if g.stopped and !g.house_mode and !g.intro and g.family.people.size()==20 and g.groups.has_all(["living","play","study","nursery","dining","walls0","walls1","closet","kitchen","bath","rest","sleep","stair","front","island","piping","turn"]) and g.sound and g.sound.bed.playing else "FAIL"," renderer ",RenderingServer.get_video_adapter_name())
 g.get_window().close_requested.emit()

func saves_and_performance():
 var g=home
 var e=InputEventKey.new()
 e.keycode=KEY_S
 e.physical_keycode=KEY_S
 e.pressed=true
 e.ctrl_pressed=true
 var before=g.family.needs.revision
 g.command(e)
 await shot("manual_save")
 if g.family.needs.revision<=before or g.save_failed:push_error("manual save")
 var first_mode=g.display_policy.mode
 for _n in 3:
  key(KEY_F12)
  await shot("graphics_"+str(g.display_policy.mode))
 if g.display_policy.mode!=first_mode:push_error("quality cycle")
 e.ctrl_pressed=false
 e.shift_pressed=true
 e.keycode=KEY_F12
 e.physical_keycode=KEY_F12
 g.command(e)
 if !g.display_policy.show_stats:push_error("frame counter")
 g.command(e)
 key(KEY_1)
 g.save_note=""
 for i in 1050:g.drive(1./40.)
 g.enter_atelier()
 for i in 20:g.drive(.025)
 g.family.needs.data[1].mood=42.875
 var frozen=preload("res://household.gd").record(g)
 g.checkpoint(false,true)
 key(KEY_F8)
 key(KEY_1)
 key(KEY_2)
 key(KEY_F8)
 if !g.restored or g.family.needs.data[1].mood!=42.875 or g.floor_name!="画室":push_error("return after slot swap")
 var err=0.
 for f in g.family.people:
  var prev=frozen.rows[f.id]
  err=maxf(err,f.actual.distance_to(preload("res://household.gd").v3(prev.actual)))
  if prev.status!=f.status or prev.job!=f.job:push_error("resident continuity")
 if err>.00001:push_error("resume positions")
 g.notice_time=0.
 g.save_note=""
 g.update_hud()
 await shot("continued")
 key(KEY_1)
 if !g.stopped:push_error("pause after return")
 print("SAVE AND PERFORMANCE ",g.family.people.size()," residents max_delta=",err," reached ",g.floor_name," profile ",g.display_policy.mode," fps cap ",g.display_policy.active_cap)
func lake_and_album():
 var g=home
 if !g.coast.loaded or g.coast.shapes.size()<15:push_error("coast missing")
 if !g.atelier.book.app_ready and g.atelier.book.can_paint:push_error("H3 should be optional")
 if g.atelier.book.can_paint:push_error("worker should be isolated during smoke test")
 if g.family.chat.stats.network!=0:push_error("smoke test attempted network")
 key(KEY_F10)
 g.drive(.016)
 if g.floor_name!="画室" or g.body.distance_to(Vector2(10.707,3.816))>.05:push_error("F10 studio start")
 g.notice_time=-1.
 g.update_hud()
 await shot("atelier")
 g.hold_low=false
 g.plane=0
 g.floor_y=0.
 g.vel=Vector2.ZERO
 g.body=Vector2(11.62,-1.048)
 g.pos=Vector3(g.body.x,1.46,g.body.y)
 g.yaw=-.068
 g.pitch=-.341
 g.set_first()
 g.drive(.016)
 g.notice_time=-1.
 g.update_hud()
 await shot("desk")
 if g.interact!="desk":push_error("missing album button")
 mouse(MOUSE_BUTTON_LEFT)
 if !g.in_album or !g.atelier.album.cover:push_error("desk click did not open album")
 g.update_hud()
 await shot("album")
 key(KEY_TAB)
 g.update_hud()
 await shot("prompt")
 if !g.in_album or !g.atelier.album.show_prompt:push_error("album detail")
 key(KEY_ESCAPE)
 key(KEY_ESCAPE)
 if g.in_album:push_error("album close")
 key(KEY_E)
 if !g.in_album:push_error("desk keyboard open")
 key(KEY_F9)
 if g.in_album:push_error("album shortcut close")
 for i in 5:
  if i>0:key(KEY_N)
  if g.weather!=i:push_error("N weather cycle "+str(i))
  g.coast.apply(true)
  g.pitch=-.069
  g.drive(.016)
  g.notice_time=-1.
  g.update_hud()
  if !g.lens.get_cull_mask_value(2):push_error("lake visibility on floor 1")
  await shot("weather"+str(i))
 key(KEY_N)
 if !g.rainy:push_error("weather wrapping")
 g.coast.apply(true)
 key(KEY_F2)
 if !g.clean:push_error("F2 hides hints")
 g.update_hud()
 await shot("no_hud")
 key(KEY_F2)
 g.body=Vector2(.44,-1.546)
 g.pos=Vector3(.44,1.46,-1.546)
 g.yaw=.07
 g.pitch=.0
 g.set_first()
 g.drive(.016)
 g.update_hud()
 await shot("lake")
 g.lens.rotation.y=PI
 g.coast.refresh(.0,true)
 if g.lens.get_cull_mask_value(2):push_error("behind camera still rendering")
 print("LAKE INDEX CHECK ",g.coast.geometry_count," vertices, ",g.atelier.book.samples.size()," local tests, ",g.family.chat.stats.network," external calls")
func bench():
 var g=home
 if "--uhd" in OS.get_cmdline_user_args():
  get_window().size=Vector2i(3840,2160)
  await RenderingServer.frame_post_draw
 g.set_first()
 g.hud.visible=true
 g.capture(true)
 g.intro=false
 print("Loading time ",Time.get_ticks_msec()," ms, virtual ",get_viewport().get_visible_rect().size," rendered ",DisplayServer.window_get_size()," actual ",get_viewport().get_texture().get_image().get_size()," target ",g.display_policy.active_cap," sync ",g.display_policy.sync_only," GPU ",RenderingServer.get_video_adapter_name())
 for mode in ["living","hallway","atelier","window","overview"]:
  if mode=="hallway":
   g.yaw=1.547
   g.pitch=-.083
   g.body=Vector2(6.776,3.475)
  if mode in ["atelier","window"]:
   g.body=Vector2(11.69,2.249) if mode=="atelier" else Vector2(.256,-1.536)
   g.yaw=-.44 if mode=="atelier" else .0
   g.pitch=-.216 if mode=="atelier" else -.06
  if mode=="overview":
   g.set_overview(true)
  for i in 20:
   g.drive(.016)
   await RenderingServer.frame_post_draw
  var time=Time.get_ticks_usec()
  var ticks=[]
  for i in 240:
   g.t+=1./60.
   g.drive(1./60.)
   g.update_hud()
   await RenderingServer.frame_post_draw
   var now=Time.get_ticks_usec()
   ticks.append((now-time)*.001)
   time=now
  ticks.sort()
  print(mode,"  ms median / p95 / p99 ",ticks[120]," / ",ticks[228]," / ",ticks[237]," FPS ",snappedf(240000./ticks.reduce(func(acc,ms):return acc+ms,0.),.1)," triangles ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," draw_calls ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
 print("Memory ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.," MiB")
 g.close_home()
