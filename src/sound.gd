extends Node
# Project-only controls, independent from operating system audio.
const LABELS=["总音量","窗外雨声","房间底声","我的脚步","肥鱼动静","肥鱼叫声"]
const DEFAULTS=[79,55,58,53,62,77]
const FOLDER="user://rain11"
var folder=FOLDER
var home
var quiet=true
var enabled=true
var levels=DEFAULTS.duplicate()
var muted=[false,false,false,false,false,false]
var bank={}
var beds={}
var bed
var vocal=AudioStreamPlayer.new()
var calls={}
var bags={}
var adjustments={}
var desktop=[]
var fresh=[]
var preview_number=0
var cycles={}
var recent_clip=""
var vocal_gain=0.
var last_chirp=-20.
var last_kind=""
var hearing={}
var ambient_at=6.
var last_clip={}
var heard_count=0
var sounds=[]
var elapsed=0.
var rng=RandomNumberGenerator.new()
var active=true
var dirty_for=-1.
var event_timers=[0.,0.,0.,0.,0.]
var last_pose=["","","","",""]
var foot_next=[0.,0.,0.,0.,0.]
var heard=[false,false,false,false,false]
var last_owner_step=-10.
var incidental=0.
var local_place=""
var count_by_sound={}
var safety
var ambience={}
var prev={}
var last_steps={}
func testing():
 return !home or home.test
func _ready():
 # This acts on this project only. It catches simultaneous impacts at
 # deliberately extreme fader levels, leaving the normal mix untouched.
 if ClassDB.class_exists("AudioEffectHardLimiter"):
  safety=ClassDB.instantiate("AudioEffectHardLimiter")
  safety.ceiling_db=-1.65
  safety.pre_gain_db=0.
  AudioServer.add_bus_effect(0,safety)
 rng.seed=2309
 if !testing():rng.randomize()
 if !testing():load_settings()
 var file=FileAccess.open("res://soundbank.dat",FileAccess.READ)
 var version=file.get_32()
 if version!=8:
  push_error("Incompatible audio assets")
  return
 var rate=file.get_32()
 var count=file.get_32()
 for j in count:
  var length=file.get_8()
  var stereo=file.get_8()==2
  var loop=file.get_8()==1
  var size=file.get_32()
  var name1=file.get_buffer(length).get_string_from_ascii()
  var raw=file.get_buffer(size)
  var clip
  if loop:
   clip=AudioStreamOggVorbis.load_from_buffer(raw)
   clip.loop=true
   var player=AudioStreamPlayer.new()
   player.volume_db=-80.
   player.stream=clip
   add_child(player)
   if name1=="rain":bed=player
   beds[name1]=player
   player.play()
  else:
   clip=AudioStreamWAV.new()
   clip.mix_rate=rate
   clip.stereo=stereo
   clip.format=AudioStreamWAV.FORMAT_16_BITS
   clip.data=raw
  bank[name1]=clip
 file.close()
 add_child(vocal)
 load_calls()
 reset_people()
 # A small polyphonic pool for overlapping soft transients.
 for i in 14:
  var spatial=i>=5
  var f
  if spatial:
   f=AudioStreamPlayer3D.new()
   f.attenuation_model=AudioStreamPlayer3D.ATTENUATION_DISABLED
   f.attenuation_filter_cutoff_hz=20050.
   f.panning_strength=.73
   f.max_db=0.
  else:f=AudioStreamPlayer.new()
  add_child(f)
  sounds.append({"player":f,"space":spatial,"track":0,"volume":0.,"born":0.})
func reset_people():
 vocal.stop()
 hearing.clear()
 for a in [event_timers,last_pose,foot_next,heard]:a.resize(20)
 last_pose.fill("")
 heard.fill(false)
 foot_next.fill(0.)
 event_timers.fill(0.)
 ambient_at=elapsed+5.6
func load_calls():
 var file=FileAccess.open("res://fish_calls.dat",FileAccess.READ)
 if !file or file.get_32()!=9:
  push_error("Missing reaction bank")
  return
 var rate=file.get_32()
 var n=file.get_32()
 for j in n:
  var length=file.get_8()
  var size=file.get_32()
  var name1=file.get_buffer(length).get_string_from_ascii()
  var sample=AudioStreamWAV.new()
  sample.mix_rate=rate
  sample.format=AudioStreamWAV.FORMAT_16_BITS
  sample.data=file.get_buffer(size)
  calls[name1]=sample
 var complete=file.get_position()==file.get_length()
 file.close()
 var catalog=preload("res://needs.gd").json("res://call_index.json")
 if catalog.get("rate",0)!=rate or !complete or calls.size()!=n:
  push_error("Invalid reaction index")
  return
 adjustments=catalog.get("adjust",{})
 desktop=catalog.get("click",[])
 fresh=catalog.get("added",[])
 if calls.size()!=adjustments.size() or !calls.has_all(adjustments.keys()) or !calls.has_all(fresh) or !calls.has_all(desktop):
  push_error("Reaction catalog mismatch")
func scramble(clips):
 for i in range(clips.size()-1,0,-1):
  var j=rng.randi_range(0,i)
  var held=clips[i]
  clips[i]=clips[j]
  clips[j]=held
func next_voice(kind):
 # Each pool covers its entire set once before reshuffling. The first
 # audition goes through the 11 dedicated desktop clicks and 25 additions
 # first. Auditioning does not advance the three in-room pools.
 if !bags.has(kind) or bags[kind].is_empty():
  var options=[]
  var is_first=!cycles.has(kind)
  for key in calls:
   if kind=="audition":
    if !is_first or !fresh.has(key):options.append(key)
   elif key.begins_with(kind):options.append(key)
  scramble(options)
  if kind=="audition" and is_first:
   var more=fresh.filter(func(k):return k not in desktop)
   var clicks=desktop.duplicate()
   scramble(more)
   scramble(clicks)
   options.append_array(more)
   options.append_array(clicks)
  if options.is_empty():return ""
  if options.size()>1 and (options.back()==last_clip.get(kind,"") or options.back()==recent_clip):
   var last=options.size()-1
   for j in range(last-1,-1,-1):
    if options[j]!=recent_clip and options[j]!=last_clip.get(kind,""):
     var swap=options[j]
     options[j]=options[last]
     options[last]=swap
     break
  bags[kind]=options
  cycles[kind]=cycles.get(kind,0)+1
 var clip=bags[kind].pop_back()
 last_clip[kind]=clip
 if kind=="audition":preview_number=calls.size()-bags[kind].size()
 recent_clip=clip
 return clip
func reaction(id,kind="chirp",manual=false,strength=1.):
 if !active or level(5)<.0001 or calls.is_empty():return false
 if !manual:
  if elapsed<ambient_at or elapsed<hearing.get(id,-1.) or vocal.playing or home.mixing:return false
 elif kind!="audition" and vocal.playing and elapsed-last_chirp<.39 and kind==last_kind:return false
 var clip=next_voice(kind)
 if clip.is_empty():return false
 if vocal.playing:vocal.stop()
 vocal.stream=calls[clip]
 vocal_gain=(1.22 if manual else .94)*strength*db_to_linear(clampf(float(adjustments.get(clip,0.)),-4.,4.))
 vocal.volume_db=db(vocal_gain*level(5))
 vocal.play()
 last_chirp=elapsed
 last_kind=kind
 heard_count+=1
 hearing[id]=elapsed+24.
 ambient_at=elapsed+rng.randf_range(10.5,17.9)
 count_by_sound[kind]=count_by_sound.get(kind,0)+1
 return true
func spontaneous(f):
 if f.status in ["lying","sleep","down","getup","hop","held"] or home.mixing or home.stopped or home.gallery or elapsed<ambient_at:return false
 if home.house_mode:
  if home.following>=0 and home.following!=f.id:return false
  return reaction(f.id,"chirp",false,.83)
 var distance=f.actual.distance_to(home.pos)
 if distance>3.9 or !home.clear_to(f.actual+Vector3.UP*.21):return false
 return reaction(f.id,"chirp",false,1.-.45*smoothstep(1.76,3.92,distance))
func load_settings():
 var state=preload("res://needs.gd").json(folder+"/audio.json")
 if state.get("scheme",0)!=11:return
 var v=state.get("levels",[])
 var a=state.get("muted",[])
 if v is Array and v.size()==6 and a is Array and a.size()==v.size():
  for j in v.size():
   if v[j] is float or v[j] is int:levels[j]=clampi(roundi(float(v[j])),0,100)
   muted[j]=a[j]==true
 enabled=!muted[0]
func save_settings():
 if testing() or dirty_for<0.:return
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
 var file=FileAccess.open(folder+"/audio.json",FileAccess.WRITE)
 if file:
  file.store_string(JSON.stringify({"scheme":11,"levels":levels,"muted":muted}))
  file.close()
  dirty_for=-1.
func changed():
 dirty_for=.26
 enabled=!muted[0]
 if home:home.sound_on=enabled
func set_channel(i,value):
 levels[i]=clampi(roundi(value),0,100)
 if levels[i]>0:muted[i]=false
 changed()
func mute(i):
 muted[i]=!muted[i]
 if !muted[i] and levels[i]<=0:levels[i]=DEFAULTS[i]
 changed()
func set_preset(i):
 if i!=3:
  prev={"levels":levels.duplicate(),"muted":muted.duplicate(),"rain":home.rainy,"weather":home.weather}
 if i==0:
  levels=DEFAULTS.duplicate()
  muted=[false,false,false,false,false,false]
  home.rainy=true
 elif i==1:
  # Keep the user's master level whenever it is audible.
  levels[0]=levels[0] if levels[0]>0 else DEFAULTS[0]
  levels[1]=levels[1] if levels[1]>0 else DEFAULTS[1]
  muted=[false,false,true,true,true,true]
  home.rainy=true
 elif i==2:
  muted=[false,true,true,true,true,false]
  if levels[5]==0:levels[5]=DEFAULTS[5]
  if levels[0]==0:levels[0]=DEFAULTS[0]
 elif !prev.is_empty():
  levels=prev.levels.duplicate()
  muted=prev.muted.duplicate()
  home.choose_weather(prev.weather,false)
  prev={}
 changed()
func channel(i):
 return 0. if muted[i] else pow(.01*levels[i],1.425)
func level(i):
 return channel(0)*channel(i) if active and enabled and !quiet else 0.
func db(value):
 return maxf(-80.,linear_to_db(maxf(value,.0001)))
func smooth(player,target,dt,rate):
 var cur=db_to_linear(player.volume_db)
 player.volume_db=db(lerpf(cur,target,1.-exp(-dt*rate)))
func context():
 if home.house_mode:return "全屋"
 if home.gallery:return "动作室"
 return home.floor_name
func map_dist(pos,source):
 return Vector2(pos.x-source.x,pos.z-source.y).length()
func room_targets():
 var area=context()
 var p=home.pos
 var cut=home.house_mode
 var glass=0.
 if area=="客厅":glass=1.-smoothstep(.41,4.499,map_dist(p,Vector2(.279,-2.55)))
 if area=="画室":glass=1.-smoothstep(.41,5.942,map_dist(p,Vector2(12.31,-2.578)))
 if area=="卧室":glass=1.-smoothstep(.36,5.828,map_dist(p,Vector2(5.58,-2.55)))
 if cut:glass=.253
 var rain_away=.364
 if area in ["休息角","书房","更衣室","繁育室","洗手间"]:rain_away=.284
 if area in ["客厅","卧室","全屋","画室"]:rain_away=.427
 var drafts=area in ["楼梯","一楼通廊","二楼通廊"]
 var dream=0.
 if !cut and !home.gallery and home.family:
  for f in home.family.people:
   if f.status=="sleep" and f.actual.distance_to(p)<2.74 and home.clear_to(f.actual+Vector3.UP*.195):
    dream=maxf(dream,1.-smoothstep(.51,2.74,f.actual.distance_to(p)))
 return {"rain":(rain_away+.152*glass if home.rainy else 0.),
  "pane":(.058+.549*glass if home.rainy else 0.),"air":.127 if area!="更衣室" else .178,
  "stove":.393 if area=="厨房" else (.043 if cut else 0.),
  "water":.284 if area=="洗手间" else 0.,
  "draft":.214 if drafts else (.079 if area in ["休息角","卧室","繁育室"] else .0),
  "clock":.26 if area=="客厅" else (.136 if area=="书房" else 0.),"sleep":.356*dream}
func ordinary(kind,pos=null,weight=1.,track=4):
 if !active or level(track)<.0001:return
 var spatial=pos!=null and !home.house_mode
 if spatial:
  var d=pos.distance_to(home.pos)
  if d>4.42 or !home.clear_to(pos):return
  weight*=1.-smoothstep(.58,4.42,d)
 elif pos!=null:
  if home.following<0:weight*=.224
  elif home.family.people[home.following].actual.distance_to(pos)>1.97:return
  else:weight*=.639
 if weight<.033:return
 var entry={}
 for item in sounds:
  if spatial!=item.space:continue
  if !item.player.playing:
   entry=item
   break
 if entry.is_empty():return
 var index=rng.randi_range(0,4 if kind in ["wood","rug","stair","plush"] else 3)
 if last_steps.get(kind,-1)==index:index=posmod(index+1,5 if kind in ["wood","rug","stair","plush"] else 4)
 last_steps[kind]=index
 var key=kind+str(index)
 var player=entry.player
 if !bank.has(key):return
 player.stream=bank[key]
 if spatial:player.global_position=pos
 player.pitch_scale=rng.randf_range(.929,1.051)
 entry.volume=rng.randf_range(.872,1.023)*weight
 entry.track=track
 entry.born=elapsed
 player.volume_db=db(entry.volume*level(track))
 player.play()
 count_by_sound[kind]=count_by_sound.get(kind,0)+1
func step(speed,stair):
 if quiet or !enabled or speed<.15 or elapsed-last_owner_step<.109:return
 last_owner_step=elapsed
 var soft=home.family.surface_at(home.body.x,home.body.y,home.plane==1)>.023
 var kind="stair" if stair else ("rug" if soft else "wood")
 var weight=.773 if stair else (.56 if soft else .71)
 ordinary(kind,null,weight*clampf(.449+speed*.219,.424,1.12),3)
func residents():
 if !home.family or home.gallery or home.stopped or home.mixing or home.in_roster:return
 for f in home.family.people:
  var j=f.id
  if elapsed>=ambient_at and !f.status in ["held","sleep","lying","walk","hop","down","getup"] and (hearing.get(j,-1.)<elapsed):
   spontaneous(f)
  var p=f.actual+Vector3.UP*.173
  var state="pet" if f.pet>0. and f.status!="sleep" else (f.status if f.status in ["walk","hop","sleep","down","lying","getup"] else f.job)
  var changed_state=state!=last_pose[j]
  if changed_state:
   last_pose[j]=state
   event_timers[j]=elapsed+rng.randf_range(.26,1.11)
   if state=="pet":ordinary("cloth",p,.631)
   elif state in ["lying","getup","hop","down"]:ordinary("cloth",p,.37)
   elif state in ["food","cook"]:ordinary("cloth",p,.427)
  if state=="walk":
   var half=cos(f.phase)>.0
   if half!=heard[j] and elapsed>=foot_next[j] and f.motion>.337:
    foot_next[j]=elapsed+.18
    ordinary("plush",p,.327*f.motion)
   heard[j]=half
  elif event_timers[j]<=elapsed:
   match state:
    "game":
     event_timers[j]=elapsed+rng.randf_range(.62,2.232)
     if f.obj.hands.item==3:ordinary("button",p,.458)
    "eat":
     event_timers[j]=elapsed+2.192
     if f.left>.814:ordinary("bun",p,.478)
    "paint":
     event_timers[j]=elapsed+rng.randf_range(3.7,7.2)
     ordinary("page",p,.233)
    "read","write":
     event_timers[j]=elapsed+rng.randf_range(6.5,13.7)
     ordinary("page",p,.517 if state=="read" else .284)
    "sleep","care","mirror","cuddle":
     event_timers[j]=elapsed+rng.randf_range(12.,22.)
     ordinary("cloth",p,.278)
    _:event_timers[j]=elapsed+3.18
func update_room():
 var room=context()
 if room!=local_place:
  local_place=room
  incidental=elapsed+rng.randf_range(1.43,5.48)
 if elapsed>incidental and !home.mixing:
  incidental=elapsed+rng.randf_range(8.97,19.)
  match room:
   "更衣室":ordinary("cloth",null,.512,2)
   "繁育室","卧室","休息角":ordinary("cloth",null,.251,2)
   "画室":ordinary("cloth",null,.159,2)
   "书房":ordinary("page",null,.218,2)
   "游戏室":
    if home.tv_on:ordinary("button",null,.215,2)
func _process(dt):
 if !active or !home:return
 elapsed+=dt
 if dirty_for>=0.:
  dirty_for=maxf(0.,dirty_for-dt)
  if dirty_for==0.:save_settings()
 ambience=room_targets()
 for key in beds:
  var gain=level(1 if key in ["rain","pane"] else (4 if key=="sleep" else 2))
  var target=ambience[key]*gain
  var player=beds[key]
  if target>.0001 and player.stream_paused:player.stream_paused=false
  if player.stream_paused:continue
  var gated=gain<.0001 or (key in ["rain","pane"] and !home.rainy)
  smooth(player,target,dt,21. if gated else (2.66 if key=="pane" else 1.838))
  if target<.0001 and player.volume_db< -69.:player.stream_paused=true
 for player in sounds:
  if player.player.playing:
   var target=player.volume*level(player.track)
   smooth(player.player,target,dt,26.)
   if target<.0001 and player.player.volume_db< -69.:player.player.stop()
 if vocal.playing:
  if level(5)<=.0001:vocal.stop()
  else:smooth(vocal,vocal_gain*level(5),dt,38.)
 if quiet or !enabled:return
 residents()
 update_room()
func playback_refs():
 var draining=[]
 for p in beds.values()+[vocal]+sounds.map(func(a):return a.player):
  if p.playing and p.has_stream_playback():draining.append(weakref(p.get_stream_playback()))
 return draining
func shutdown():
 if !active:return
 save_settings()
 active=false
 quiet=true
 set_process(false)
 for p in beds.values()+[vocal]+sounds.map(func(a):return a.player):
  p.stop()
  p.stream=null
 if safety:
  for i in AudioServer.get_bus_effect_count(0):
   if AudioServer.get_bus_effect(0,i)==safety:
    AudioServer.remove_bus_effect(0,i)
    break
func _exit_tree():
 shutdown()
