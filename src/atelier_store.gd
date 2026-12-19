extends RefCounted
# The sketchbooks and renders belong to a single household. Only the three
# fields in the local job file enter the isolated MiniMax process.
const DB=preload("res://needs.gd")
const RUNNING=["starting","sampling"]
const FAILED=["busy","inference","ram","no_runtime","game_closed","timeout","input","isolation","local_error","not_image","file_busy","missing","damaged"]
var works=[]
var samples=[]
var textures={}
var root=""
var enabled=true
var write_ok=true
var writer=preload("res://record_writer.gd").new()
var can_paint=false
var app_ready=false
var revision=0
var running={}
var worker=-1
var launcher:Thread
var next_poll=0
var started=0
var retry_after=0
var discover_at=0
var residents=5
var program=""
var helper=""
var install=""
var verified={}
var dirty=false
var path_guard=RegEx.new()
func init(house,folder="",local=false):
 path_guard.compile("^p_[0-9]{9,14}_[0-9]{1,10}$")
 root=ProjectSettings.globalize_path(folder) if !folder.is_empty() else ""
 residents=house.people.size()
 can_paint=false
 install=OS.get_environment("RAINHOUSE_H3_HOME").strip_edges().replace("\\","/")
 var local_allowed=OS.get_name()=="Windows" and install.is_absolute_path() and OS.get_environment("RAINHOUSE_ENABLE_H3")=="1"
 program=install.path_join("runtime/ComfyUI-source-0.45/.venv/Scripts/pythonw.exe")
 helper=OS.get_executable_path().get_base_dir().path_join("bridge/atelier.py")
 if FileAccess.file_exists("res://verify.gd"):helper=ProjectSettings.globalize_path("res://../bridge/atelier.py").simplify_path()
 app_ready=local_allowed and FileAccess.file_exists(program) and FileAccess.file_exists(helper) and FileAccess.file_exists(helper.get_base_dir().path_join("paint_h3.py"))
 if app_ready:
  for weight in ["text_encoders/qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors","diffusion_models/MiniMax_H3_FL2VA_pruned_nvfp4-clean.safetensors","vae/minimax_h3_video_vae_int8_convrot.safetensors"]:
   if !FileAccess.file_exists(install.path_join("models").path_join(weight)):app_ready=false
 can_paint=local and root!="" and app_ready
 if root!="":
  write_ok=DirAccess.make_dir_recursive_absolute(root)==OK
  for leaf in ["book_a.json","book_b.json"]:
   var data=DB.json(root.path_join(leaf))
   if !(data.get("works") is Array) or int(data.get("serial",0))<=revision:continue
   var good=true
   var keys={}
   for p in data.works:
    if !valid(p) or keys.has(p.id):
     good=false
     break
    keys[p.id]=true
   if !good:continue
   revision=int(data.serial)
   works=data.works
   enabled=data.get("automatic",true)==true
  for p in works:
   p.author=int(p.author)
   # An album belongs to a resident index, even after a display name change.
   p.name=house.NAMES[p.author]
   p.seed=int(p.seed)
   p.duration=int(p.duration)
   p.tries=int(p.get("tries",0))
   p.elapsed=clampf(p.elapsed,0.,p.duration)
   if p.state=="ready" and !FileAccess.file_exists(image_path(p)):
    p.state="missing"
    dirty=true
   elif p.state!="ready":
    var old=DB.json(path(p,".state.json"))
    if old.get("state")=="finished" and load_result(p,old):continue
    if p.state in RUNNING or p.state in ["busy","game_closed","no_runtime","ram"]:
     p.state="queued"
     p.tries=0
 if FileAccess.file_exists("res://gallery_demo.json"):
  for p in DB.json("res://gallery_demo.json").get("works",[]):
   p.author=int(p.author)
   if p.author<0 or p.author>=residents:continue
   p.name=house.NAMES[p.author]
   p.sample=true
   samples.append(p)
 return self
func valid(p):
 if !(p is Dictionary) or !p.has_all(["id","author","seed","prompt","name","title","elapsed","duration","size","finished","state","view","medium","palette","trail","feeling","theme"]):return false
 if !(p.id is String) or path_guard.search(p.id)==null or p.has("sample"):return false
 for key in ["seed","author","elapsed","size","duration","variant","tries","created_at","zone"]:
  if key in ["created_at","zone"] and !p.has(key):continue
  if typeof(p.get(key)) not in [TYPE_INT,TYPE_FLOAT] or !is_finite(p[key]):return false
 for key in ["prompt","name","title","state","view","medium","palette","trail","feeling","theme"]:
  if !(p[key] is String) or p[key].length()>1650:return false
 if p.seed<0 or p.seed>2147483647 or p.seed!=int(p.seed) or p.tries<0 or p.elapsed<0 or p.elapsed>p.duration+.01:return false
 if p.get("created_at",0)<0 or p.get("created_at",0)>253402214400. or !(p.get("sha256","") is String):return false
 if p.author!=int(p.author) or p.author<0 or p.author>=residents or p.size!=512 or p.duration<300 or p.duration>600 or p.prompt.length()<21 or !(p.finished is bool):return false
 return p.state in RUNNING or p.state in FAILED or p.state in ["queued","ready"]
func finish_save():
 if !writer.pending():return true
 write_ok=writer.join()
 if write_ok:revision+=1
 else:dirty=true
 return write_ok
func save(background=false):
 if root.is_empty():return true
 if writer.pending():
  if background and !writer.done():return true
  finish_save()
 if !dirty:return true
 var next=revision+1
 var leaf=root.path_join("book_a.json" if next%2==1 else "book_b.json")
 write_ok=writer.write(leaf,{"serial":next,"automatic":enabled,"works":works},false,background)
 if !write_ok:return false
 if !writer.pending():revision=next
 dirty=false
 return true
func path(p,suffix):
 return root.path_join(p.id+suffix)
func image_path(p):
 if p.get("sample",false):return "res://"+p.id+".dat"
 return path(p,".png")
func view(p):
 if p.is_empty() or p.state!="ready":return null
 if textures.has(p.id):return textures[p.id]
 var file=image_path(p)
 if !FileAccess.file_exists(file):return null
 var src=FileAccess.open(file,FileAccess.READ)
 if !src or src.get_length()<1200 or src.get_length()>12582912:return null
 var buf=src.get_buffer(src.get_length())
 src.close()
 if !p.get("sample",false) and !verified.has(p.id) and !p.get("sha256","").is_empty():
  if FileAccess.get_sha256(file)!=p.sha256:
   p.state="damaged"
   dirty=true
   return null
  verified[p.id]=true
 if buf[0]!=137 or buf[1]!=80 or buf[2]!=78 or buf[3]!=71:return null
 if buf.slice(16,24)!=PackedByteArray([0,0,2,0,0,0,2,0]):return null
 var im=Image.new()
 if im.load_png_from_buffer(buf)!=OK or im.get_width()!=512 or im.get_height()!=512:return null
 im.generate_mipmaps()
 if textures.size()>=13:textures.erase(textures.keys()[0])
 textures[p.id]=ImageTexture.create_from_image(im)
 return textures[p.id]
func load_result(p,state):
 var image=image_path(p)
 if state.get("model","")!="MiniMax-H3-FL2VA" or !FileAccess.file_exists(image) or FileAccess.get_sha256(image)!=state.get("sha256",""):return false
 p.state="ready"
 verified[p.id]=true
 p.sha256=state.sha256
 p.model=state.model
 p.seconds=state.get("seconds",0.)
 if view(p)==null:
  p.state="damaged"
  return false
 dirty=true
 return true
func add(p):
 p.created_at=int(Time.get_unix_time_from_system())
 p.zone=int(Time.get_time_zone_from_system().bias)
 p.id="p_%d_%d"%[p.created_at,p.seed]
 p.state="queued"
 p.tries=0
 works.push_front(p)
 dirty=true
 save()
func count_waiting():
 var total=0
 for p in works:
  if p.state!="ready":total+=1
 return total
func retry(p):
 if !can_paint or p.is_empty() or p.get("sample",false) or p.state=="ready" or p.state in RUNNING:return false
 if p.state=="damaged" and FileAccess.file_exists(image_path(p)):return false
 if !app_ready:return false
 p.state="queued"
 p.tries=0
 retry_after=0
 dirty=true
 save()
 return true
# Process creation can block on memory pressure. Only the game thread owns
# the painting record; the launch thread sees one immutable local job.
static func launch_local(program_path,args,filename,job):
 var out=FileAccess.open(filename,FileAccess.WRITE)
 if !out:return -2
 out.store_string(job)
 out.flush()
 var ok=out.get_error()==OK
 out.close()
 if !ok or FileAccess.get_file_as_string(filename)!=job:return -2
 return OS.create_process(program_path,args,false)
func occupied():
 return launcher!=null or worker>0
func join_launcher():
 if !launcher:return
 worker=launcher.wait_to_finish()
 launcher=null
 if worker<=0:
  running.state="file_busy" if worker==-2 else "no_runtime"
  worker=-1
  running={}
  dirty=true
func send(p):
 if !app_ready:
  p.state="no_runtime"
  dirty=true
  return
 if !valid(p) or !save():
  p.state="input" if write_ok else "file_busy"
  dirty=true
  return
 var filename=path(p,".job.json")
 var job=JSON.stringify({"prompt":p.prompt,"seed":int(p.seed),"size":512})
 var args=PackedStringArray(["-I","-S","-B","-X","utf8",helper,filename,"--local",install,"--game",str(OS.get_process_id())])
 launcher=Thread.new()
 if launcher.start(launch_local.bind(program,args,filename,job),Thread.PRIORITY_LOW)!=OK:
  launcher=null
  retry_after=Time.get_ticks_msec()+15000
  return
 p.tries=int(p.tries)+1
 running=p
 p.state="starting"
 started=Time.get_ticks_msec()
 dirty=true
 save(true)
func reread():
 # An offline worker may have completed while we were in the other slot.
 # Claim only a matching local H3 PNG. Do not start any jobs here.
 for piece in works:
  if piece.state=="ready" or !FileAccess.file_exists(image_path(piece)):continue
  var state=DB.json(path(piece,".state.json"))
  if state.get("state")=="finished" and load_result(piece,state):
   save()
   return true
 return false
func retryable(piece):
 if piece.state in ["queued","busy","ram","game_closed"]:return true
 return piece.state in ["inference","timeout"] and piece.tries<2
func next_work():
 # Oldest first, including a drawing resumed from an earlier release.
 for j in range(works.size()-1,-1,-1):
  if retryable(works[j]):return works[j]
 return {}
func poll(allow_new):
 if !can_paint:return false
 if launcher:
  if launcher.is_alive():return false
  join_launcher()
  if worker<=0:
   save()
   return true
 var now=Time.get_ticks_msec()
 if now<next_poll:return false
 next_poll=now+1140
 if !running.is_empty():
  var status=DB.json(path(running,".state.json"))
  var state=str(status.get("state",""))
  if OS.is_process_running(worker):
   if state in RUNNING:running.state=state
   return false
  if now-started<1300:return false
  if state!="finished" or !load_result(running,status):
   running.state=state if state in FAILED else ("damaged" if state=="finished" else "local_error")
   # An admission check that found the GPU occupied or insufficient
   # commit is not an inference attempt. Wait, then probe again cheaply.
   var delay=118000
   if state=="busy" or (state=="ram" and !status.get("launched",false)):
    delay=24000 if state=="busy" else 31000
    running.tries=maxi(0,int(running.tries)-1)
   elif state=="ram":delay=132000
   retry_after=now+delay
  running={}
  worker=-1
  dirty=true
  save()
  return true
 if now>=discover_at:
  discover_at=now+5040
  if reread():return true
 if !allow_new or !enabled or now<retry_after:return false
 var next=next_work()
 if next.is_empty():return false
 if FileAccess.file_exists(image_path(next)):
  if reread():return true
  # Preserve a mismatched or incomplete existing file for inspection.
  next.state="damaged"
  dirty=true
  save()
  return true
 send(next)
 return true
