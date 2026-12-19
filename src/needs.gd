extends RefCounted
# Local state bridge. Only these numerical fields and hard-coded, known habit
# identifiers cross the boundary. No dialogue, paths, diaries or model strings.
const NAMES=["铃铛","松饼","知夏","小芽","晚星"]
const FIELDS=["fullness","toilet","energy","mood","stress","boredom","loneliness","security","guilt","owner_affection","mischief","malice","curiosity","maternal","childlike","family_baseline","family_wish","care_confidence"]
const HOBBIES=["paint","sit","game","read","write","eat","cook","mirror","sleep","care","antics","cuddle","tend"]
const COST={"paint":3,"cook":5,"carry":2,"game":4,"write":2,"read":1,"tend":3,"antics":3,"director_care":5,"director_letter":3}
const FOLDER="user://rain11"
var scene={}
var writer=preload("res://record_writer.gd").new()
var last_stamp=0
var queued_stamp=0
var recovered=false
var invalid_files=false
const LEGACY="user://rain8"
var folder=FOLDER
var visitors=[]
var guest_mode=false
const TOILET=70.
const URGENT=86.
const TIRED=27.
const HUNGRY=43.
var data=[]
var source=""
var count=0
var revision=0
var testing=false
var dirty=false
var age=0.
var elapsed=0.
var affection_time=[-90.,-90.,-90.,-90.,-90.]
var needs_time=[0.,0.,0.,0.,0.]
var trait_time=[0.,0.,0.,0.,0.]
var initial=[]
var buddy=[-60.,-60.,-60.,-60.,-60.]
static func json(path):
 if !FileAccess.file_exists(path):return {}
 var p=JSON.new()
 if p.parse(FileAccess.get_file_as_string(path))!=OK or !(p.data is Dictionary):return {}
 return p.data
static func numeric(x,alt):
 return clampf(float(x),0.,100.) if (x is int or x is float) and is_finite(float(x)) else alt
static func base(i):
 var r={}
 var defaults=[minf(76,52+6*i),15,[84,81,88,74,74][i],75,14,25,20,[79,77,86,27,86][i],0,[88,87,91,91,91][i],[74,61,25,19,25][i],[9,7,4,2,4][i],[81,64,54,57,54][i],[45,55,79,0,79][i],[0,0,0,82,82][i],[32,39,37,0,37][i],[32,39,37,0,37][i],[12,16,20,0,20][i]]
 for n in FIELDS.size():r[FIELDS[n]]=float(defaults[n])
 r.friendliness={}
 r.habits={}
 r.observed={}
 r.young=i==3
 r.family_ids=[2,1] if i==4 else []
 r.variant=[0,1,2,3,2][i]
 for m in 5:
  if m!=i:r.friendliness[str(m)]=85. if i==4 and m in [2,1] else 72.
 return r
func seed_defaults():
 # The public build never opens another application's local data.
 data.clear()
 for i in 5:data.append(base(i))
 count=0
 source="defaults"
 if !testing:dirty=true
# Each slot carries needs and transforms together. Hash the exact UTF-8 JSON
# text rather than a float round-trip via a second JSON stringification.
static func checked(path):
 if !FileAccess.file_exists(path):return {}
 var f=FileAccess.open(path,FileAccess.READ)
 if !f or f.get_length()>8*1024*1024:return {}
 var raw=f.get_as_text()
 f.close()
 var parse=JSON.new()
 if parse.parse(raw)!=OK or !(parse.data is Dictionary):return {}
 var doc=parse.data
 if doc.has("scene") or doc.has("sha256") or doc.has("schema"):
  if doc.get("schema")!=11 or !(doc.get("scene") is Dictionary):return {}
  var boundary=raw.find('",')
  if boundary!=75 or !raw.begins_with('{"sha256":"'):return {}
  if ("{"+raw.substr(boundary+2)).sha256_text()!=doc.get("sha256"):return {}
 return doc
static func latest(directory,size):
 var best={}
 for letter in ["a","b"]:
  var c=checked(directory+"/life_"+letter+".json")
  if c.get("format",0)!=(9 if size==20 else 8):continue
  if typeof(c.get("serial")) not in [TYPE_INT,TYPE_FLOAT] or c.serial<=best.get("serial",0):continue
  var rows=c.get("fish",[])
  if !(rows is Array) or rows.size()!=size:continue
  var valid=true
  for r in rows:
   if !(r is Dictionary) or !r.has_all(FIELDS+["habits","friendliness","observed","young","variant"]):
    valid=false
    break
   if !(r.habits is Dictionary and r.friendliness is Dictionary and r.observed is Dictionary):
    valid=false
    break
   for key in FIELDS:
    if numeric(r[key],-1.)<0:valid=false
  if valid:best=c
 return best
func add_guests():
 for v in visitors:
  var r=base(int(v.kind))
  r.variant=int(v.kind)
  r.friendliness={}
  for key in v.traits:
   if key in FIELDS:r[key]=numeric(v.traits[key],r[key])
  r.young=r.variant==3
  data.append(r)
 for i in data.size():
  for j in data.size():
   if i==j:continue
   if !data[i].friendliness.has(str(j)):
    data[i].friendliness[str(j)]=float(59+(i*j+11*(i+j))%25)
 dirty=true
func load_home(is_test,many=false,profiles=[],store_root=FOLDER,previous=LEGACY):
 testing=is_test
 guest_mode=many
 visitors=profiles
 var custom=folder!=FOLDER
 if !custom:folder=store_root+("/twenty" if many else "/five")
 if !testing:
  var best=latest(folder,20 if many else 5)
  if !best.is_empty():
   data=best.fish
   scene=best.get("scene",{})
   last_stamp=int(scene.get("when",0))
   var alternate=folder+("/life_a.json" if int(best.serial)%2==0 else "/life_b.json")
   recovered=FileAccess.file_exists(alternate) and checked(alternate).is_empty()
   count=int(best.get("imported",0))
   revision=int(best.serial)
   source="rain8" if custom else ("twenty" if many else "five")
  elif !custom:
   invalid_files=FileAccess.file_exists(folder+"/life_a.json") or FileAccess.file_exists(folder+"/life_b.json")
   # Fork once. No writes to the P8 folder. The five-fish fork is
   # materialized even when the first launch is the visitor build.
   var five=latest(store_root+"/five",5) if many else {}
   var fallback20={}
   if store_root==FOLDER:
    if five.is_empty():
     five=latest("user://rain9/five",5)
     if !five.is_empty():source="rain9"
    if many:fallback20=latest("user://rain9/twenty",20)
   if five.is_empty():
    five=latest(previous,5)
    source="rain8"
   elif source!="rain9":source="five"
   if five.is_empty():seed_defaults()
   else:
    data=five.fish.duplicate(true)
    count=int(five.get("imported",0))
   dirty=true
   if many and source!="five" and !FileAccess.file_exists(store_root+"/five/life_a.json") and !FileAccess.file_exists(store_root+"/five/life_b.json"):
    var seed=get_script().new()
    seed.folder=store_root+"/five"
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(seed.folder))
    seed.data=data.duplicate(true)
    seed.count=count
    seed.dirty=true
    seed.save()
   if many and !fallback20.is_empty():
    data=fallback20.fish.duplicate(true)
    count=int(fallback20.get("imported",0))
    source="rain9"
 if data.is_empty():seed_defaults()
 if many and data.size()==5:
  assert(visitors.size()==15)
  add_guests()
 var n=data.size()
 for arr in [affection_time,trait_time,needs_time,buddy]:arr.resize(n)
 affection_time.fill(-90.)
 trait_time.fill(0.)
 needs_time.fill(0.)
 buddy.fill(-60.)
 initial=data.duplicate(true)
 if !testing:
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
  save()
func finish_save():
 if !writer.pending():return true
 if !writer.join():
  dirty=true
  age=1.e6
  return false
 revision+=1
 last_stamp=queued_stamp
 return true
func save(snapshot=null,background=false):
 if testing:return true
 # A manual save, household swap or exit drains the previous write before
 # choosing the next slot. A failed write is retried with the latest state.
 if writer.pending():
  if background and !writer.done():return true
  finish_save()
 if snapshot==null and !dirty:return true
 if invalid_files or data.size()!=(20 if guest_mode else 5):return false
 var serial=revision+1
 var leaf=folder+"/life_"+("a" if serial%2 else "b")+".json"
 var next_scene=scene if snapshot==null else snapshot
 var doc={"schema":11,"format":9 if guest_mode else 8,"serial":serial,"imported":count,"fish":data,"scene":next_scene}
 if !writer.write(leaf,doc,true,background):return false
 queued_stamp=int(next_scene.get("when",0))
 if !writer.pending():
  revision=serial
  last_stamp=queued_stamp
 dirty=false
 age=0.
 return true
func tick(dt):
 age+=dt
 elapsed+=dt
static func shift(r,key,n):
 r[key]=clampf(r[key]+n,0.,100.)
func needs(i,dt,kind,walking):
 needs_time[i]+=dt
 trait_time[i]+=dt
 var r=data[i]
 if trait_time[i]>=35.:
  if i==4 and r.has("born"):r.young=(Time.get_unix_time_from_system()-r.born)<604800.
  if r.young:r.childlike=maxf(74.,r.childlike)
  else:
   var wish=clampf(r.family_baseline+.35*r.maternal+.16*(r.security-50.)+.21*(r.mood-65.)+.16*r.care_confidence-.30*r.stress,0.,100.)
   shift(r,"family_wish",(wish-r.family_wish)*minf(120.,trait_time[i])/21600.)
  trait_time[i]=0.
  dirty=true
 if needs_time[i]<30.:return
 var d=minf(120.,needs_time[i])
 needs_time[i]=0.
 var sleeping=kind=="sleep"
 var calm=kind in ["sit","calm","care","cuddle","nursery_watch"]
 var active=walking or COST.has(kind)
 shift(r,"fullness",-d/(630. if sleeping else (330. if active else 440.)))
 shift(r,"toilet",d/(170. if sleeping else 105.))
 if !sleeping:shift(r,"energy",-d/(340. if active else 510.))
 if !active and !calm and !sleeping:shift(r,"boredom",d/105.)
 var pressure=.45*maxf(0.,47.-r.fullness)+.6*maxf(0.,r.toilet-62.)+.55*maxf(0.,45.-r.energy)+.14*maxf(0.,55.-r.security)
 var target=clampf(9.+pressure+.16*r.guilt,0.,100.)
 shift(r,"stress",(target-r.stress)*minf(1.,d/450.))
 target=77.+.15*(r.security-68.)-.42*pressure-.32*r.stress-.16*r.loneliness-.11*r.boredom
 shift(r,"mood",(target-r.mood)*minf(1.,d/720.))
 shift(r,"loneliness",d/(2400. if sleeping else 1600.))
 shift(r,"guilt",-d/1700.)
 dirty=true
func finish(i,kind,portions=1):
 var r=data[i]
 shift(r,"energy",-float(COST.get(kind,0)))
 match kind:
  "eat":
   shift(r,"fullness",17.*portions)
   shift(r,"toilet",3.*portions)
   shift(r,"mood",3)
  "sleep":
   shift(r,"energy",38)
   shift(r,"stress",-17)
  "toilet":
   r.toilet=8.
   shift(r,"stress",-12)
  "game","antics":
   shift(r,"boredom",-24)
   shift(r,"mood",8 if kind=="game" else 5)
  "happy","calm","cuddle":
   shift(r,"stress",-12)
   shift(r,"mood",8 if kind=="happy" else 4)
   if kind=="cuddle":
    shift(r,"loneliness",-5)
    shift(r,"security",3)
  "cry":
   shift(r,"stress",-9)
   shift(r,"mood",2)
  "paint":
   shift(r,"mood",7.)
   shift(r,"stress",-10.)
   shift(r,"boredom",-22.)
  "watch_art":
   shift(r,"boredom",-3.)
  "write","read":
   shift(r,"boredom",-9)
   shift(r,"stress",-5)
  "tend":
   shift(r,"maternal",1)
   shift(r,"care_confidence",3)
   shift(r,"loneliness",-4)
 dirty=true
 if kind not in HOBBIES:return
 var state=r.habits.get(kind,{"times":0,"days":[],"since":null,"period":null})
 if state.since!=null:return
 var date=int(Time.get_unix_time_from_system()/86400.)
 state.times+=1
 if date not in state.days:state.days.append(date)
 state.days=state.days.slice(-8)
 if state.days.size()>=(2 if r.young else 3) and state.times>=(3 if r.young else 6):
  state.since=Time.get_unix_time_from_system()
  state.period="young" if r.young else "adult"
 r.habits[kind]=state
 var adults=r.habits.keys().filter(func(k):return r.habits[k].get("since")!=null and r.habits[k].get("period")=="adult")
 if adults.size()>10:
  adults.sort_custom(func(a,b):return r.habits[a].since<r.habits[b].since)
  r.habits.erase(adults[0])
func touch(i):
 if elapsed-affection_time[i]<5.:return
 affection_time[i]=elapsed
 var r=data[i]
 shift(r,"owner_affection",2)
 shift(r,"security",7 if r.young else 3)
 shift(r,"loneliness",-8)
 shift(r,"stress",-7)
 finish(i,"happy")
func heard(i,j):
 if i==j:return
 for pair in [[i,j],[j,i]]:
  var r=data[pair[0]]
  shift(r.friendliness,str(pair[1]),.35)
  shift(r,"loneliness",-1.5)
 dirty=true
func portions(i):
 var r=data[i]
 if r.fullness>=88.:return 0
 var appetite=(r.mood-70.)/50.-maxf(0.,r.stress-50.)/50.
 return clampi(roundi((100.-r.fullness)/19.+appetite),1,3)
static var time_test=-1
static func night():
 if time_test>=0:return time_test==1
 var t=(int(Time.get_unix_time_from_system())/60+480)%1440
 return t>=1350 or t<390
static func can_play(r):
 return r.energy>=32. and r.toilet<TOILET and r.fullness>28. and r.stress<83.
func preferences(i,last):
 var r=data[i]
 var prefs={"sleep":38.+1.6*maxf(0.,55.-r.energy)+.3*r.stress,"game":24.+.66*r.boredom+.2*r.mischief-.45*r.stress,"window":37.+.38*r.curiosity+.35*r.stress,"sit":31.+.88*(r.loneliness+.55*maxf(0.,62.-r.security)),"care":31.+.6*maxf(0.,67.-r.security)+.44*r.stress,"read":30.+.45*r.boredom+.16*r.curiosity,"mirror":30.+.33*r.boredom+.16*r.security}
 if !r.young:prefs.write=35.+.38*r.boredom+.32*r.stress
 if !can_play(r):prefs.erase("game")
 if night():
  prefs.sleep+=11
  prefs.care+=5
  if prefs.has("game"):prefs.game-=14
 elif r.energy>=55:prefs.erase("sleep")
 var hobbies=[{"game":12,"sit":8},{"cook":9,"sit":6},{"write":12,"care":8},{"care":10,"window":7},{}][i] if i<5 else {}
 if i>=5:hobbies[visitors[i-5].hobby]=22.
 for key in prefs:
  prefs[key]+=hobbies.get(key,0)
  if r.habits.get(key,{}).get("since")!=null:prefs[key]+=8.
 prefs.erase(last)
 return prefs
func mood(i):
 var r=data[i]
 if r.young and elapsed-affection_time[i]<5.:return "被宠爱"
 if r.mood<37:return "难过"
 if r.mood<55:return "有点低落"
 if r.security<40:return "有些忐忑"
 if r.stress>=61:return "有些紧绷"
 if r.mood>=93:return "兴致勃勃"
 if r.mood>=82:return "开心"
 return "平静"
