extends RefCounted
# The 3D image always has a 1:1 pixel grid. Keep temporal AA and any history
# reconstruction disabled. The HUD is drawn independently at window resolution.
const MODES=["高刷","细腻","节能"]
var mode=0
var active_cap=200
var enabled=false
var show_stats=false
var unlimited=false
var stats=""
var last_tick=0
var last_update=0
var frames=0
var longest=0.
var target_hz=200
var sync_only=false
var next_screen=0
var screen_id=-1
func start(g,flags):
 unlimited=g.test and "--unlimited" in flags
 enabled=!g.test or "--bench" in flags or "--smoke" in flags
 if !g.test:
  var prefs=preload("res://needs.gd").json(g.save_root+"/graphics.json")
  var index=prefs.get("mode",0)
  if index is float or index is int:mode=clampi(int(index),0,MODES.size()-1)
 if "--detail" in flags:mode=1
 if "--quiet" in flags:mode=2
 if DisplayServer.get_name()=="headless":return
 if enabled:
  g.get_window().size_changed.connect(configure.bind(g))
  configure(g)
func configure(g):
 var vp=g.get_viewport()
 var pixels=DisplayServer.window_get_size()
 screen_id=DisplayServer.window_get_current_screen()
 var refresh=DisplayServer.screen_get_refresh_rate(screen_id)
 target_hz=clampi(roundi(refresh),60,200) if refresh>1 else 144
 active_cap=mini(target_hz,[200,120,60][mode])
 # At the panel rate, let present determine frame time. A second sleep
 # limiter at the same frequency caused 15-16 ms waits on a 200 Hz display.
 sync_only=refresh>=40. and refresh<=active_cap+.5 and DisplayServer.window_get_vsync_mode()==DisplayServer.VSYNC_ENABLED
 var large=pixels.x*pixels.y>=5500000
 var aa=Viewport.MSAA_2X if mode==2 or (mode==0 and large) else Viewport.MSAA_4X
 if vp.msaa_3d!=aa:vp.msaa_3d=aa
 if vp.use_taa:vp.use_taa=false
 if enabled or g.focus_probe:g.refresh_rate()
func cycle(g):
 mode=(mode+1)%MODES.size()
 configure(g)
 var msg=MODES[mode]+"  ·  原生分辨率  ·  %d× MSAA  ·  上限 %d 帧"%[2 if g.get_viewport().msaa_3d==Viewport.MSAA_2X else 4,active_cap]
 if !g.test:
  var f=FileAccess.open(g.save_root+"/graphics.json",FileAccess.WRITE)
  if f:
   f.store_string(JSON.stringify({"mode":mode}))
   f.close()
  else:msg+="  ·  仅本次有效"
 g.show_save(msg,2.5)
func sample(g):
 if enabled and !g.test and Time.get_ticks_msec()>=next_screen:
  next_screen=Time.get_ticks_msec()+1800
  if screen_id!=DisplayServer.window_get_current_screen():configure(g)
 if !show_stats:return
 var now=Time.get_ticks_usec()
 if last_tick>0:longest=maxf(longest,(now-last_tick)*.001)
 last_tick=now
 frames+=1
 if now-last_update>=550000:
  var fps=frames*1000000./(now-last_update)
  stats="%s  ·  %.0f FPS  ·  %.1f ms  ·  峰值 %.1f ms"%[MODES[mode],fps,1000./maxf(fps,1.),longest]
  if g.painting_busy:stats+="  ·  本机上色"
  last_update=now
  frames=0
  longest=0.
func toggle():
 show_stats=!show_stats
 stats=""
 frames=0
 last_update=Time.get_ticks_usec()
 last_tick=0
 longest=0.
