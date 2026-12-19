extends Node
# Own one real stool, one work in progress per artist, and a sketchbook per slot.
const DB=preload("res://needs.gd")
const BOOK=preload("res://atelier_store.gd")
const EASEL="easel"
const STUDY=["paintings","artbooks","pigments","arthall","atelier"]
var g
var fam
var book
var room
var album
var current={}
var mind=preload("res://daydream.gd").new()
var rng=RandomNumberGenerator.new()
var clock=0.
var next_pick=9.
var request=-1
var hold_until=0.
var next_save=10.
var nap={}
var active=false
var first=true
var process_id=""
var message=""
var launched=false
var recently={}
var shelves={}
func init(main):
 g=main
 var flags=OS.get_cmdline_user_args()
 active="--active-art" in flags or !g.test or "--art-qa" in flags or "--smoke" in flags or "--art-film" in flags
 if g.test:rng.seed=9435241
 else:rng.randomize()
 process_id=str(OS.get_process_id())+"_"+str(int(Time.get_unix_time_from_system()))
 switch_house()
 room=preload("res://atelier_view.gd").new()
 add_child(room)
 room.init(self)
 album=load("res://album.gd").new().init(self)
func switch_house():
 if book:book.save()
 fam=g.family
 var local=!g.test
 var folder=fam.needs.folder.path_join("paintings")
 if g.test:
  var flags=OS.get_cmdline_user_args()
  # All automated tests run offline, even when the optional bridge is configured.
  local=false
  var save_test="--art-qa" in flags
  folder="res://../build/arttests/"+process_id+("/twenty" if g.guest_mode else "/five") if save_test else ""
  if !g.save_root.is_empty():folder=fam.needs.folder.path_join("paintings")
 var slot="twenty" if g.guest_mode else "five"
 # Keep the old worker under observation when switching the household.
 # Returning to that slot reuses its book, even if H3 is still running.
 if !shelves.has(slot):shelves[slot]=BOOK.new().init(fam,folder,local)
 book=shelves[slot]
 current={}
 request=-1
 nap.clear()
 recently.clear()
 clock=0.
 next_pick=rng.randf_range(7.8,15.8)
 next_save=10.
 first=true
 if room:room.refresh()
 if album:album.reset()
func available(p):
 return p.finished and p.state=="ready"
func unfinished(i):
 for p in book.works:
  if p.author==i and !p.finished:return p
 return {}
func seated():
 if !current.is_empty():return current.author
 for f in fam.people:
  if f.task=="paint" and !f.forced:return f.id
 return request
func can_choose(f):
 if f.forced or f.visit or f.brought or f.id==fam.life.chef or f.id in fam.life.menu:return false
 if f.status not in ["idle","sit"] or f.job in ["cook","toilet","owner","food","eat","cry","queue","carry","sleep"]:return false
 if f.station.begins_with("bed") or f.pet>0. or f.wait_for_owner:return false
 return ready(f)
func ready(f):
 var r=fam.needs.data[f.id]
 return r.energy>=34. and r.fullness>DB.HUNGRY and r.toilet<DB.TOILET-4 and r.stress<64. and r.mood>29.
func desire(f):
 var r=fam.needs.data[f.id]
 var score=.154+.00284*r.curiosity+.00287*r.boredom+.00206*r.mood-.0022*r.stress
 if r.mood<54. and r.security>=47.:score+=.099
 if r.security<34.:score-=.09
 if DB.night():score-=.13
 if r.habits.get("paint",{}).get("since")!=null:score+=.12
 if f.job in ["read","window","watch_art"]:score+=.094
 if f.previous=="paint":score-=.29
 if recently.has(f.id):score-=.34
 return clampf(score,.064,.974)
func offer(manual=false):
 if !active:return ""
 if !book.enabled:return "自动绘画已关。打开后可邀请。"
 if seated()>=0:return fam.NAMES[seated()]+" 已经在准备了"
 if !book.write_ok:return "请检查本机画册的可写空间"
 var best=-1
 var high=-INF
 var full=book.count_waiting()>=3
 for f in fam.people:
  if !can_choose(f) or !fam.life.vacant(f,EASEL):continue
  var restart=!unfinished(f.id).is_empty()
  if !restart and full:continue
  if !manual and clock<nap.get(f.id,0.):continue
  var will=desire(f)
  if !manual and !restart and rng.randf()>will:continue
  var value=will+rng.randf_range(0.,.492)+(1.33 if restart else 0.)
  if first:value-=.017*f.actual.distance_to(fam.stops[EASEL][3])
  if value>high:
   best=f.id
   high=value
 if best<0:
  next_pick=clock+rng.randf_range(11.,24.)
  return "有三张画还在等本机上色" if full else "大家正忙，过一会儿再试试"
 request=best
 hold_until=clock+58.
 var artist=fam.people[request]
 if artist.job in ["sit","idle","window","mirror","watch_art","care","calm"]:
  artist.left=minf(artist.left,rng.randf_range(1.24,3.67))
 next_pick=clock+6.
 if manual:first=false
 return fam.NAMES[best]+" 想画一幅，等她走到画室吧"
func wants(f):
 if !active or !book.enabled or request!=f.id:return false
 if !ready(f) or !fam.life.vacant(f,EASEL):
  request=-1
  next_pick=clock+12.
  return false
 request=-1
 return true
func tick(dt):
 if !active:return
 clock+=dt
 if request>=0 and (clock>hold_until or !book.enabled):
  request=-1
  next_pick=clock+4.
 if clock>=next_pick and book.enabled and seated()<0:
  next_pick=clock+17.
  offer()
 if clock>=next_save:
  next_save=clock+13.
  if book.dirty:book.save(!g.save_root.is_empty())
func begin(f):
 if !active or !book.enabled or !current.is_empty() or f.station!=EASEL:
  f.job="watch_art"
  f.left=8.
  return
 var draft=unfinished(f.id)
 var resume=!draft.is_empty()
 if !resume:
  var serial=rng.randi_range(1,2147483600)
  draft=mind.plan(f,fam,g.rainy,book.works.slice(0,8),serial,g.weather)
  book.add(draft)
 current=draft
 first=false
 f.target_yaw=fam.stops[EASEL][2]
 f.left=maxf(.01,float(draft.duration)-float(draft.elapsed))
 f.look=0.
 f.nap_due=maxf(f.nap_due,fam.life.elapsed+f.left+24.)
 f.proposal=fam.life.elapsed+f.left+21.
 if fam.chat.enabled() and fam.chat.close_to_owner(f):
  fam.chat.show_line(f.id,"paint","接着画啦。" if resume else "我想画"+draft.title.split(" · ")[0]+"！")
 room.update_paper()
func progress(f,dt):
 if current.is_empty() or current.author!=f.id:return
 current.elapsed=minf(current.duration,current.elapsed+dt)
 book.dirty=true
 if !book.enabled or fam.needs.data[f.id].toilet>=DB.URGENT:
  pause(f)
  f.job="watch_art"
  f.left=1.7
  return
 f.left=maxf(dt,float(current.duration-current.elapsed)+dt)
func finish(f):
 if current.is_empty() or current.author!=f.id:return
 if current.elapsed<current.duration-.1:
  pause(f)
  return
 current.elapsed=float(current.duration)
 current.finished=true
 current.finished_at=int(Time.get_unix_time_from_system())
 book.dirty=true
 book.save()
 var title=current.title
 var ready_now=available(current)
 if g.floor_name=="画室":g.say(fam.NAMES[f.id]+(" 画完啦" if ready_now else " 画完，等本机上色"))
 if fam.chat.enabled() and fam.chat.close_to_owner(f) and ready_now:
  fam.chat.show_line(f.id,"paint","挂好啦，来看看呀！")
 current={}
 recently.clear()
 recently[f.id]=title
 nap[f.id]=clock+rng.randf_range(597.,1246.)
 next_pick=clock+rng.randf_range(44.,129.)
 room.refresh()
func pause(f):
 if request==f.id or f.task=="paint":
  request=-1
  next_pick=clock+12.
 if current.is_empty() or current.author!=f.id:return
 book.dirty=true
 book.save()
 current={}
 nap[f.id]=clock+28.
 next_pick=clock+17.
 room.brush.visible=false
 room.update_paper()
func refresh(dt):
 if !active:return
 var occupied=false
 for old in shelves.values():
  if old!=book and old.occupied():
   old.poll(false)
   occupied=occupied or old.occupied()
 if book.poll(!occupied and !g.stopped and !g.gallery and (g.away or (!g.help and !g.mixing and !g.in_roster))):
  room.refresh()
 var coloring=occupied or book.occupied()
 if g.painting_busy!=coloring:
  g.painting_busy=coloring
  g.refresh_rate()
 room.update_paper()
 room.animate()
func flush_jobs():
 var ok=true
 for old in shelves.values():
  old.join_launcher()
  if !old.save():ok=false
 return ok
func status_line():
 if !book.write_ok:return "画册暂时无法写入"
 if book.enabled:
  var next=book.next_work()
  if next.get("state","") in ["busy","ram"]:return next.name+" 的画稿已保存，等本机空闲后自动上色"
 if !current.is_empty():
  var remain=ceili(current.duration-current.elapsed)
  return "%s  ·  还要 %d 分 %02d 秒"%[current.name,remain/60,remain%60]
 var id=seated()
 if id>=0:return fam.NAMES[id]+" 正要来画画"
 if !book.enabled:return "自动绘画已关"
 return "等一个好点子"
func toggle():
 book.enabled=!book.enabled
 book.dirty=true
 if book.enabled:next_pick=clock+2.
 else:request=-1
 book.save()
