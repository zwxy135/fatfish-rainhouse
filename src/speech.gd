extends Node
# Local library plus a single in-flight request. Only fixed English game descriptors
# and bounded state values ever leave the house. Model text is never an action.
const DB=preload("res://needs.gd")
const FOLDER="user://rain8"
var folder=FOLDER
const CACHE_FILE="anonymous_lines.json"
const LIMIT=2.0
var provisional=0
const ENDPOINT="https://api.deepseek.com/chat/completions"
const MODEL="deepseek-flash"
const FORBIDDEN=["我是AI","模型","扮演","根据","接口","指令","用户","扮演","提示词","作为","自杀","杀了","去死","滚开","废物","笨蛋","打死","讨厌你","棍子","鱼缸","游泳","主人命令","支付","余额","扫码","密码","私信","微信","转账","金币","红包","充值","加群","直播","主人主人主人"]
var home
var group
var prefs
var lines=[]
var cast={}
var on=true
var live=false
var costs=0.
var billed=0
var warned=false
var warning_time=0.
var day=""
var http
var rx=RegEx.new()
var pending={}
var active=[]
var cached={}
var last=[]
var memory={}
var stats={"network":0,"online":0,"local":0,"cache":0,"failed":0,"emitted":0,"muted":0,"timeout":0}
var next_call=0.
var last_voice=-30.
var clock=0.
var greeting=true
var seed=RandomNumberGenerator.new()
var last_cost=0.
var state_note=""
var seq=0
var has_key=false
func init(game,family,needs):
 home=game
 group=family
 prefs=needs
 if home.test:
  seed.seed=197
  live=true # Simulate the toggle for regression tests. All requests stay disabled.
 else:seed.randomize()
 cast=DB.json("res://voices.json")
 lines=JSON.parse_string(FileAccess.get_file_as_string("res://lines.json"))
 rx.compile("^[\\x{4e00}-\\x{9fff}，。！？、…～呀哟哦]+$")
 if !home.test:
  var settings=DB.json(folder+"/bubbles.json")
  on=settings.get("on",true)==true
  live=settings.get("live",false)==true and OS.get_environment("RAINHOUSE_ALLOW_ONLINE")=="1"
  cached=DB.json(folder+"/"+CACHE_FILE)
 has_key=!home.test and OS.get_environment("RAINHOUSE_ALLOW_ONLINE")=="1" and OS.has_environment("DEEPSEEK_API_KEY") and !OS.get_environment("DEEPSEEK_API_KEY").strip_edges().is_empty()
 http=HTTPRequest.new()
 http.timeout=9.
 http.max_redirects=0
 http.body_size_limit=196608
 http.use_threads=true
 add_child(http)
 http.request_completed.connect(received)
 refresh_date()
 for i in prefs.data.size():last.append(-100.)
func writable():
 return !home.test
func save(path,data):
 if !writable():return
 var file=FileAccess.open(folder+"/"+path,FileAccess.WRITE)
 if file:
  file.store_string(JSON.stringify(data,"",false,true))
  file.close()
func enabled():
 return on and !home.mixing and !home.in_album and !home.in_roster and !home.clean and !home.stopped and !home.help and !home.intro and !home.gallery
func forget_line(id):
 active=active.filter(func(a):return a.id!=id)
 if !pending.is_empty() and pending.id==id:pending.show=false
func change(which):
 if which=="live":live=!live
 else:on=!on
 seq+=1
 if !on:
  active.clear()
  group.cancel_visits()
 if !on or !live:
  # Already transmitted requests may incur a charge. Account for their usage
  # but don't show or cache the returned text after the setting changed.
  if !pending.is_empty():pending.show=false
 save("bubbles.json",{"on":on,"live":live})
func toggle_main():
 change("on")
 home.say("头顶气泡  ·  开" if on else "头顶气泡  ·  关")
func toggle_online():
 if !home.test and !live and !has_key:
  home.show_save("本地台词 · 联网需按 README 配置并同意可能产生的费用")
  return
 change("live")
 home.say("台词  ·  "+mode())
func mode():
 if !on:return "气泡已关"
 if !live:return "只用本地台词"
 if !has_key:return "本地台词 · 未检测到密钥"
 if state_note!="" and clock<next_call:return state_note
 return "DeepSeek 及本地台词"
static func day_key():
 return Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system())+28800)
static func price(usage,stamp):
 var date=Time.get_datetime_dict_from_unix_time(int(stamp)+28800)
 var busy=date.weekday in [1,2,3,4,5] and ((date.hour>=9 and date.hour<12) or (date.hour>=14 and date.hour<18))
 var inp=maxi(int(usage.get("prompt_tokens",0)),0)
 var hit=clampi(int(usage.get("prompt_cache_hit_tokens",0)),0,inp)
 var out=maxi(0,int(usage.get("completion_tokens",0)))
 return (float(inp-hit)+float(hit)*.02+float(out)*4.)*(2. if busy else 1.)*.000001
func refresh_date():
 var key=day_key()
 if day==key:return
 day=key
 costs=0.
 billed=0
 warned=false
 warning_time=0.
 provisional=0
 if writable():
  var today=DB.json(folder+"/usage_"+day+".json")
  costs=float(today.get("estimated_cny",0.))
  billed=int(today.get("requests",0))
  provisional=int(today.get("unconfirmed",0))
  if costs>=LIMIT:warn()
func warn():
 if warned:return
 warned=true
 warning_time=18.
func bill(amount,uncertain=false):
 refresh_date()
 last_cost=amount
 billed+=1
 costs+=amount
 if uncertain:provisional+=1
 save("usage_"+day+".json",{"date":day,"model":MODEL,"estimated_cny":costs,"requests":billed,"unconfirmed":provisional})
 if costs>=LIMIT:warn()
func clean_line(message,i):
 if !(message is String):return ""
 var s=message.strip_edges().trim_prefix("“").trim_suffix("”").trim_prefix("\"").trim_suffix("\"")
 if s.length()<2 or s.length()>(8 if prefs.data[i].young else 14) or !rx.search(s):return ""
 for t in FORBIDDEN:
  if s.contains(t):return ""
 return s
func context_key(id,event):
 var r=prefs.data[id]
 var mood="low" if r.mood<55 or r.stress>=61 else ("happy" if r.mood>=82 else "calm")
 return str(id)+"_"+event+"_"+mood
func query_for(id,event):
 var r=prefs.data[id]
 var mood="shy" if r.security<40 else ("sad" if r.mood<55 else ("excited" if r.mood>=82 else "calm"))
 var pitch="young, use a coo and one or two simple words only" if r.young else "warm, natural conversational tone"
 var context="Voice: "+cast.voices[id]+" Current scene: "+cast.events[event]+". Mood: "+mood+". "+pitch+". "
 if r.stress>56.:context+="Tense, keep it very brief. "
 if r.guilt>28.:context+="Speak more gently. "
 if event in ["invite","game","idle"] and r.mischief+r.malice>65 and r.mood>61.:context+="Playful but harmless. "
 if event in ["read","window","share"] and r.curiosity>=65.:context+="Curious. "
 if event=="friend" and r.maternal>=65. and !r.young:context+="Caring, considerate. "
 if r.energy<35.:context+="Drowsy. "
 if r.fullness<55. and event in ["idle","hungry","food","carry","eat"]:context+="A little hungry. "
 if r.owner_affection>=80. and event in ["visit","pet","company","call","share","invite"]:context+="Very fond of the owner. "
 if DB.night():context+="Quiet hours, soft voice. "
 context+="Return one plausible spoken line from the doll, only 3 to "+("7" if r.young else "12")+" Simplified Chinese characters including punctuation. Cute but specific, do not narrate. No names, meta commentary, quotes, stage directions, links, commands, stats, absent people or invented past. Stay in the given moment."
 return {"model":MODEL,"messages":[{"role":"user","content":context}],"stream":false,"max_tokens":58,"thinking":{"type":"disabled"},"temperature":1.12}
func can_use_api():
 return !home.test and !home.away and enabled() and live and has_key and pending.is_empty() and clock>=next_call and OS.get_environment("RAINHOUSE_ALLOW_ONLINE")=="1"
func ask(id,event,show):
 if !can_use_api() or !cast.events.has(event):return false
 var body=JSON.stringify(query_for(id,event))
 if body.to_utf8_buffer().size()>1440:return false
 var secret=OS.get_environment("DEEPSEEK_API_KEY").strip_edges()
 if secret.is_empty() or secret.contains("\n") or secret.contains("\r"):return false
 var headers=PackedStringArray(["Content-Type: application/json","Authorization: Bearer "+secret])
 var rc=http.request(ENDPOINT,headers,HTTPClient.METHOD_POST,body)
 if rc!=OK:
  next_call=clock+40.
  state_note="正在使用本地台词"
  stats.failed+=1
  return false
 pending={"id":id,"event":event,"key":context_key(id,event),"after":clock+2.45,"seq":seq,"show":show,"bound":(body.to_utf8_buffer().size()+64+4*58)*.000002,"job":group.people[id].job}
 next_call=clock+12.
 stats.network+=1
 return true
func finish_pending():
 if pending.is_empty():return
 # The API may have processed this even if the local window closes first.
 var last_request=pending
 pending={}
 http.cancel_request()
 bill(last_request.get("bound",.0035),true)
func received(result,code,_headers,body):
 var p=pending
 pending={}
 if p.is_empty():return
 var msg=""
 var confirmed=false
 if result==HTTPRequest.RESULT_SUCCESS and code==200:
  var packet=JSON.new()
  if packet.parse(body.get_string_from_utf8())==OK and packet.data is Dictionary:
   var answer=packet.data
   if answer.get("usage") is Dictionary and answer.usage.has_all(["prompt_tokens","completion_tokens"]):
    bill(price(answer.usage,Time.get_unix_time_from_system()))
    confirmed=true
   var choices=answer.get("choices",[])
   if choices is Array and choices.size()>0 and choices[0] is Dictionary and choices[0].get("message") is Dictionary:
    msg=clean_line(choices[0].message.get("content",""),p.id)
 if result==HTTPRequest.RESULT_TIMEOUT:stats.timeout+=1
 if !confirmed and p.has("bound") and (result==HTTPRequest.RESULT_TIMEOUT or code==200 or result==HTTPRequest.RESULT_CONNECTION_ERROR):
  bill(p.bound,true)
 if msg.is_empty():
  stats.failed+=1
  next_call=clock+(180. if code in [401,402,403,429] else 46.)
  state_note="正在使用本地台词"
 else:
  stats.online+=1
  state_note=""
 if !on or !live or seq!=p.seq:return
 if !msg.is_empty():
  if !cached.has(p.key) or !(cached[p.key] is Array):cached[p.key]=[]
  if !cached[p.key].has(msg):
   cached[p.key].append(msg)
   cached[p.key]=cached[p.key].slice(-5)
   save(CACHE_FILE,cached)
 if valid(p):
  show_line(p.id,p.event,msg if !msg.is_empty() else pick(p.id,p.event))
func valid(p):
 if !p.show or !enabled() or seq!=p.seq:return false
 var f=group.people[p.id]
 if f.status in ["sleep","lying","down","hop","walk","getup"] or !visible_to_me(f):return false
 if p.event in ["game","read","food","carry","eat"] and f.job!=p.event:return false
 if p.has("job") and f.job!=p.job:return false
 if p.event=="friend" and group.life.near_peer(f)<0:return false
 if p.event in ["visit","invite","share","company","call"] and !close_to_owner(f):return false
 return true
func options_for(id,event):
 var key=context_key(id,event)
 var choices=[]
 if cached.has(key) and cached[key] is Array:
  for proposal in cached[key]:
   var line=clean_line(proposal,id)
   if !line.is_empty() and line not in memory.get(id,[]):choices.append(line)
 return choices
func pick(id,event):
 var choices=options_for(id,event)
 if choices.size()>0:stats.cache+=1
 else:
  stats.local+=1
  for line in lines[id][event]:
   if line not in memory.get(id,[]):choices.append(line)
  if choices.is_empty():choices=lines[id][event]
 return choices[seed.randi_range(0,choices.size()-1)]
func show_line(id,event,s):
 if !on or s.is_empty():return
 var duration=clampf(2.18+.149*s.length(),2.82,4.68)
 active=active.filter(func(a):return a.id!=id)
 while active.size()>=(2 if home.house_mode else 1):active.pop_front()
 active.append({"id":id,"line":s,"start":clock,"expiry":clock+duration,"event":event})
 if home.sound and event not in ["pet","call"] and id<home.family.people.size():home.sound.spontaneous(home.family.people[id])
 last[id]=clock
 last_voice=clock
 if !memory.has(id):memory[id]=[]
 memory[id].append(s)
 memory[id]=memory[id].slice(-6)
 stats.emitted+=1
func close_to_owner(f):
 var p=Vector3(home.pos.x,home.floor_y,home.pos.z)
 return !home.house_mode and f.actual.distance_to(p)<2.18 and home.clear_to(f.actual+Vector3.UP*.245)
func visible_to_me(f):
 if !f.obj.visible:return false
 if f.status=="held":return true
 var p=f.actual+Vector3.UP*group.HEIGHT[f.id]*.535
 if home.house_mode:p=home.Plan.position_for(f.actual)+Vector3.UP*group.HEIGHT[f.id]*1.556
 elif p.distance_to(home.pos)>7.8 or !home.clear_to(p):return false
 if home.lens.is_position_behind(p):return false
 var loc=home.lens.unproject_position(p)
 var area=home.get_viewport().get_visible_rect().size
 return loc.x>4. and loc.x<area.x-4. and loc.y>4. and loc.y<area.y
func say(f,event,priority=false,immediate=false):
 if !enabled() or f.status in ["sleep","lying","hop","down","getup","listen"] or !visible_to_me(f):
  stats.muted+=1
  return false
 if !priority and (clock-last_voice<(4.85 if home.house_mode else 6.7) or clock-last[f.id]<12. or (!pending.is_empty() and pending.show)):return false
 if priority:
  if clock-last[f.id]<1.2 and event!="pet":return false
  if !pending.is_empty():pending.show=false
 if event not in cast.events:return false
 var local_now=immediate or event in ["hello","call","pet","carry","food","eat"] or f.status=="walk"
 var stocked=!options_for(f.id,event).is_empty()
 if !local_now and !stocked and ask(f.id,event,true):
  last_voice=clock
  return true
 show_line(f.id,event,pick(f.id,event))
 if local_now and !stocked and event in ["pet","call","food"]:ask(f.id,event,false)
 return true
func topic(f):
 var r=prefs.data[f.id]
 if f.job in ["read","game","eat","carry","food"]:return f.job
 if r.stress>=56. or r.security<45.:return "uneasy"
 if r.mood<55.:return "low"
 if r.fullness<55.:return "hungry"
 if r.energy<35.:return "sleepy"
 if f.station in ["window","bench","tea"]:return "window"
 if r.boredom>63.:return "bored"
 return "quiet" if DB.night() else "idle"
func still_speaking(a):
 var f=group.people[a.id]
 if a.expiry<=clock or f.status in ["sleep","down","hop","lying"]:return false
 if a.event in ["read","game","food","carry","eat"] and f.job!=a.event:return false
 if a.event=="friend" and group.life.near_peer(f)<0:return false
 if a.event in ["visit","company","call","share","invite"] and f.job=="owner" and !close_to_owner(f):return false
 return true
func update(dt):
 clock+=dt
 if warning_time>0.:warning_time=maxf(0.,warning_time-dt)
 if int(clock)%20==0 and (clock-dt<0. or int(clock-dt)!=int(clock)):refresh_date()
 active=active.filter(still_speaking)
 if !pending.is_empty() and pending.show and clock>=pending.after:
  if valid(pending):show_line(pending.id,pending.event,pick(pending.id,pending.event))
  pending.show=false
 if !enabled():return
 if greeting and clock>=1.18:
  greeting=false
  for f in group.people:
   if f.status in ["idle","sit"] and visible_to_me(f):
    if say(f,"hello",false,true):break
