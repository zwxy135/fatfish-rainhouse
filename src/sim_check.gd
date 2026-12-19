extends RefCounted
const DB=preload("res://needs.gd")
var suite
var g
var v
var m
var c
var story
func check(cond,desc):
 suite.check(cond,desc)
func wall():
 check(m.source=="defaults" and m.count==0,"bundled defaults, no personal data import")
 check(m.data.size()==5 and m.data[3].young,"five profiles including permanent young")
 check(m.data[4].variant==2,"home-born profile")
 check(m.data[4].family_ids.size()==2,"two parents mapped")
 for i in 5:
  var resident=m.initial[i]
  check(resident.has_all(DB.FIELDS) and resident.friendliness.size()==4,"complete profile")
  check(!resident.has("chat") and !resident.has("memories") and !resident.has("diary"),"excluded private fields")
  for field in DB.FIELDS:check(resident[field]==DB.base(i)[field],"default "+field)
 suite.stats["legacy"]={"source":m.source,"imported":m.count}
func speech_checks():
 var f=v.people[0]
 g.reset_home()
 g.set_first()
 g.pos=Vector3(-1.275,.59,2.98)
 g.lens.position=g.pos
 g.lens.look_at(f.actual+Vector3.UP*.29)
 g.intro=false
 g.stopped=false
 g.house_mode=false
 g.clean=false
 g.help=false
 check(c.visible_to_me(f),"speaker in sight")
 check(!c.visible_to_me(v.people[4]),"speaker upstairs hidden")
 check(c.lines.size()==20 and c.cast.voices.size()==20 and c.cast.events.size()==21,"speech catalogue")
 check(!c.can_use_api() and !c.has_key and c.http.max_redirects==0,"offline test and no credential redirects")
 var selected=0
 var only_english=true
 var ok=true
 for i in 5:
  for event in c.cast.events:
   var body=JSON.stringify(c.query_for(i,event))
   for label in v.NAMES:
    if body.contains(label):ok=false
   if body.to_utf8_buffer().size()>1440:ok=false
   if body.length()!=body.to_utf8_buffer().size():only_english=false
   for text in c.lines[i][event]:
    selected+=1
    if text!=c.clean_line(text,i):ok=false
   check(c.lines[i][event].size()>0,"lines "+str(i)+"/"+event)
 check(only_english,"English-only fixed voice and state prompts")
 check(ok,"library, lengths and request bounds")
 check(c.clean_line("https://example.invalid",0)=="" and c.clean_line("我是AI",0)=="","meta and link rejection")
 check(c.clean_line("呀呀呀呀呀呀呀呀呀",3)=="","young resident line limit")
 var rates={"prompt_tokens":1000000,"completion_tokens":1000000,"prompt_cache_hit_tokens":200000}
 var t=Time.get_unix_time_from_datetime_string("2026-12-18T03:00:00")
 check(is_equal_approx(c.price(rates,t),9.608),"peak rate")
 check(is_equal_approx(c.price(rates,t+86400),4.804),"weekend rate")
 check(is_equal_approx(c.price(rates,t+7200),4.804),"midday rate")
 c.bill(1.99995)
 check(!c.warned,"below soft threshold")
 c.bill(.00009)
 check(c.warned and c.warning_time>16 and c.on and c.live,"soft threshold and visible warning")
 c.bill(.1)
 check(c.billed==3 and c.costs>2.09,"continue counting beyond soft threshold")
 c.day="old"
 c.refresh_date()
 check(!c.warned and c.costs==0 and c.billed==0,"new day")
 check(c.say(f,"hello",true,true) and c.active.size()==1,"greeting")
 c.pending={"seq":c.seq,"id":0,"event":"read","after":c.clock+3.,"show":true,"key":"test"}
 var fake='{"choices":[{"message":{"content":"小鲸鱼睡着啦"}}],"usage":{"prompt_tokens":123,"completion_tokens":12}}'.to_utf8_buffer()
 suite.tap(KEY_B)
 check(!c.on and c.active.is_empty() and !c.pending.show,"B mutes, cancels display")
 check(!c.say(f,"hello",true,true) and !c.can_use_api(),"no requests while muted")
 c.received(HTTPRequest.RESULT_SUCCESS,200,[],fake)
 check(c.active.is_empty() and c.costs>0 and !c.cached.has("test"),"late result billed, not delivered")
 suite.tap(KEY_B)
 check(c.on,"B resumes")
 suite.tap(KEY_F6)
 check(!c.live and c.on and c.enabled(),"F6 stays local")
 c.update(2.)
 c.active.clear()
 check(c.say(f,"pet",true,true) and c.active.size()==1,"offline interaction")
 c.active.clear()
 var old=f.status
 f.status="sleep"
 c.pending={"seq":c.seq,"id":0,"event":"pet","after":c.clock+3.,"show":true,"key":"old"}
 c.received(HTTPRequest.RESULT_SUCCESS,200,[],fake)
 check(c.active.is_empty() and !c.say(f,"pet",true,true),"sleep silences speech")
 f.status=old
 suite.tap(KEY_F6)
 check(c.live and c.on and c.stats.network==0,"no network in replay")
 var preserved=f.job
 f.job="idle"
 c.pending={"seq":c.seq,"id":0,"event":"read","after":c.clock+3.,"show":true,"key":"past"}
 c.received(HTTPRequest.RESULT_SUCCESS,200,[],fake)
 check(c.active.is_empty(),"changed occupation suppresses obsolete reply")
 c.pending={"seq":c.seq,"id":0,"event":"idle","after":c.clock+.1,"show":true,"key":"late"}
 c.update(.25)
 check(c.active.size()==1 and !c.pending.show,"local fallback before long timeout")
 c.received(HTTPRequest.RESULT_TIMEOUT,0,[],PackedByteArray())
 check(c.active.size()==1 and c.stats.timeout==1,"timeout never duplicates a line")
 f.job=preserved
 c.active.clear()
 suite.stats["local_lines"]=selected
func physiology():
 var model=DB.new()
 model.testing=true
 for i in 5:model.data.append(DB.base(i))
 var r=model.data[1]
 var before=r.fullness
 model.needs(1,29.,"read",false)
 check(r.fullness==before,"wallpaper needs timer")
 model.needs(1,1.,"read",false)
 check(absf(r.fullness-before+30./330.)<.00001 and absf(r.toilet-15.-30./105.)<.0001,"active needs")
 r.fullness=42.
 r.toilet=19.
 r.energy=16.
 r.stress=75.
 check(!DB.can_play(r),"low energy blocks game")
 model.finish(1,"eat",2)
 check(r.fullness==76. and r.toilet==25.,"mouthfuls count")
 model.finish(1,"toilet")
 check(r.toilet==8. and r.stress==63.,"restroom")
 model.finish(1,"sleep")
 check(r.energy==54. and r.stress==46. and DB.can_play(r),"restores energy")
 r.fullness=90.
 check(model.portions(1)==0,"satiated")
 var tiny=model.data[3]
 var safe=tiny.security
 model.touch(3)
 check(tiny.security==safe+7. and model.mood(3)=="被宠爱","young resident feels safe")
 var score=model.preferences(1,"").read
 r.habits.read={"since":1.,"period":"adult"}
 check(is_equal_approx(model.preferences(1,"").read-score,8.),"old hobby preference")
 for i in 5:
  var r1=m.data[i]
  r1.toilet=10.
  r1.energy=76.
  r1.stress=9.
  r1.fullness=75.
 var a=v.people[0]
 var b=v.people[1]
 var d=v.people[2]
 var tiny2=v.people[3]
 m.data[1].fullness=39.
 m.data[3].fullness=36.
 m.data[0].toilet=78.
 m.data[2].toilet=93.
 story.plan_house()
 check(story.queue==[2,0] and story.choose(d)=="sink","urgent first")
 check(story.choose(a)!="sink" and story.chef==1 and story.choose(b)=="cook","one place and an adult chef")
 m.data[0].toilet=8.
 m.data[2].toilet=8.
 m.data[2].energy=21.
 story.plan_house()
 check(story.queue.is_empty() and story.choose(d)==v.BEDS[2],"priority sleep")
 m.data[2].energy=86.
 m.data[2].stress=83.
 m.data[2].mood=27.
 story.choose(d)
 check(d.task=="cry" and c.topic(d)=="uneasy","calm over play")
 m.data[3].security=81.
 var high=story.visit_rate(tiny2)
 m.data[3].security=23.
 check(story.visit_rate(tiny2)<high and !("write" in m.preferences(3,"")),"shy young resident")
 for f in v.people:
  m.data[f.id]=DB.base(f.id)
  f.task=""
 story.chef=-1
func routine_checks():
 var p=v.people[0]
 var r=m.data[0]
 r.owner_affection=96.
 r.security=99.
 r.mood=90.
 r.boredom=75.
 r.loneliness=45.
 c.greeting=false
 story.visit_due=-1.
 for j in 10:
  story.propose(p)
  if p.visit:break
 check(p.forced and p.visit and story.walking_to_owner==0,"autonomous approach")
 suite.tap(KEY_B)
 check(!p.forced and !p.visit and story.walking_to_owner<0,"B cancels unrequested approach")
 suite.tap(KEY_B)
 g.yaw=0.
 g.pos=Vector3(-1.275,.556,3.205)
 g.lens.position=g.pos
 g.lens.look_at(Vector3(-1.29,.34,1.885))
 p.status="idle"
 p.forced=false
 p.visit=false
 p.job="idle"
 p.pet=0.
 story.visit_due=-1.
 for j in 10:
  story.propose(p)
  if p.visit:break
 check(p.visit,"new proposal")
 for i in 1100:
  v.update(1./24.)
  if story.counters.get("hello_owner",0)>0:break
 check(story.arrived>0 and story.counters.get("hello_owner",0)==1 and c.close_to_owner(p),"reaches owner and speaks once")
 check(c.active.size()==1 and c.active[0].event=="company","lonely request for company")
 suite.tap(KEY_B)
 var previous=c.stats.emitted
 for i in 24*108:v.update(1./24.)
 check(previous==c.stats.emitted and c.stats.network==0 and story.walking_to_owner<0,"muted world keeps living")
 suite.tap(KEY_B)
 # Exercise exactly the production paths between kitchen, table and game room.
 var completed={}
 var faults=0
 var held=0
 var checked=0
 var moved=0.
 var last_pos={}
 var occ={}
 for j in 24*530:
  v.update(1./24.)
  if j%3!=0:continue
  for f in v.people:
   var toy=f.obj.hands
   var key=f.job
   if f.item_slot!=-1 and story.racks[f.item_slot].who!=f.id:faults+=1
   if toy.item:
    held+=1
    if f.status in ["lying","sleep"]:faults+=1
    if toy.item==1 and key!="read":faults+=1
    if toy.item==3 and key!="game":faults+=1
    if toy.item==2 and key not in ["cook","food","carry","eat"]:faults+=1
    if key=="carry" and f.status=="walk":
     moved+=last_pos.get(f.id,f.actual).distance_to(f.actual)
     last_pos[f.id]=f.actual
    else:last_pos.erase(f.id)
    if key not in occ:occ[key]=0
    occ[key]+=1
    if toy.timer>.981 and toy.offset.z<=.07:faults+=1
   else:last_pos.erase(f.id)
   checked+=1
  for rack in story.racks:
   if rack.who>=0 and rack.node and rack.node.visible:faults+=1
 check(held>0 and checked>=20000 and !faults,"props stay in right hands")
 check(story.counters.get("done_eat",0)>0 and moved>.51,"actual trip with food")
 check(story.counters.get("done_game",0)>0 and story.counters.get("done_read",0)>0,"game and reading")
 check(c.stats.network==0,"all synthetic tests offline")
 suite.stats["jobs"]={"samples":checked,"carrying":held,"faults":faults,"distance_with_bun_m":moved,"by_item":occ,"events":story.counters,"emitted":c.stats.emitted}
class FileChat extends "res://speech.gd":
 func writable():
  return folder.contains("/qa_saves/")
class FileSound extends "res://sound.gd":
 func testing():
  return !folder.contains("/qa_saves/")
func persistence():
 var dir=ProjectSettings.globalize_path("res://../build/qa_saves/"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec()))
 check(DirAccess.make_dir_recursive_absolute(dir)==OK,"isolated scratch space")
 var db1=DB.new()
 db1.folder=dir
 for i in 5:db1.data.append(DB.base(i))
 db1.dirty=true
 db1.save()
 db1.finish(0,"read")
 db1.data[0].energy=39.
 db1.dirty=true
 db1.save()
 var db2=DB.new()
 db2.folder=dir
 db2.load_home(false)
 check(db2.source=="rain8" and db2.revision==2 and db2.data[0].energy==39. and db2.data[0].habits.read.times==1,"newest complete save")
 var file=FileAccess.open(dir+"/life_b.json",FileAccess.WRITE)
 file.store_string('{"format":8,')
 file.close()
 var db3=DB.new()
 db3.folder=dir
 db3.load_home(false)
 check(db3.revision==1 and db3.data[0].energy==84.,"interrupted write recovers from older save")
 var mock={"test":false}
 var original=FileChat.new()
 original.folder=dir
 v.add_child(original)
 original.init(mock,v,db3)
 original.bill(2.07125)
 original.live=true
 original.change("live")
 original.change("on")
 var after=FileChat.new()
 after.folder=dir
 v.add_child(after)
 after.init(mock,v,db3)
 check(!after.live and !after.on and after.warned and is_equal_approx(after.costs,2.07125) and after.billed==1,"day total, notice, B and F6 persist")
 check(after.stats.network==0 and original.stats.network==0,"storage test is offline")
 after.queue_free()
 original.queue_free()
 var x=FileSound.new()
 x.folder=dir
 x.set_channel(0,71)
 x.set_channel(4,21)
 x.mute(3)
 x.set_channel(5,64)
 x.mute(5)
 x.save_settings()
 var second=FileSound.new()
 second.folder=dir
 second.load_settings()
 check(second.levels[0]==71 and second.levels[4]==21 and second.muted[3] and second.levels[5]==64 and second.muted[5] and second.levels.size()==6,"speaker levels and mute persist")
 x.free()
 second.free()
 suite.stats["persistence"]="synthetic data only, isolated, 2 generations + torn write, audio, chat and day total"
func run(parent):
 suite=parent
 g=parent.home
 g.family.visible=false
 v=preload("res://residents.gd").new()
 g.add_child(v)
 g.family=v
 v.init(g)
 c=v.chat
 m=v.needs
 story=v.life
 wall()
 speech_checks()
 persistence()
 physiology()
 routine_checks()
