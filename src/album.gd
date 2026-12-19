extends RefCounted
# Drawn with the house's Chinese UI fonts. Only finished pages show the whole PNG.
const INK=Color("293c55")
const MID=Color("63727f")
const BLUE=Color("355675")
const IVORY=Color("fff7e8")
const PALE=Color("ede5d5")
const GOLD=Color("f6cc91")
const WARM=Color("965634")
var studio
var g
var target=""
var note=""
var show_prompt=false
var cover=true
var group_index=0
var sorted_works=[]
var groups=[]
var indexed=-1
var buttons={}
var pointer=Vector2(-1.,-1.)
var note_until=0
var wet_paper:TextureRect
func init(a):
 studio=a
 g=a.g
 wet_paper=TextureRect.new()
 wet_paper.name="CurrentPainting"
 wet_paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
 wet_paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 wet_paper.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 wet_paper.material=ShaderMaterial.new()
 wet_paper.material.shader=preload("res://art_page.gdshader")
 wet_paper.hide()
 g.hud.add_child(wet_paper)
 return self
func reset():
 wet_paper.hide()
 wet_paper.texture=null
 indexed=-1
 cover=true
 target=""
 show_prompt=false
 note=""
 buttons.clear()
 pointer=Vector2(-1.,-1.)
func time_of(p):
 var stamp=p.get("created_at",p.get("finished_at",0))
 var bias=p.get("zone",480)
 return int(stamp)+60*clampi(int(bias),-720,840)
func calendar(p):
 return Time.get_datetime_dict_from_unix_time(time_of(p))
func date_text(p):
 if p.get("sample",false):return "示例画册"
 var t=calendar(p)
 return "%d 年 %d 月 %d 日"%[t.year,t.month,t.day]
func hour_text(p):
 if p.get("sample",false):return "示例作品"
 var t=calendar(p)
 return "%02d:%02d"%[t.hour,t.minute]
func prepare():
 if indexed==studio.book.works.size()+studio.book.samples.size():return
 var drawings=studio.book.works+studio.book.samples
 drawings.sort_custom(func(a,b):
  if a.get("sample",false)!=b.get("sample",false):return a.get("sample",false)
  if time_of(a)==time_of(b):return a.id<b.id
  return time_of(a)<time_of(b))
 indexed=drawings.size()
 sorted_works=drawings
 groups.clear()
 var last=""
 for p in drawings:
  var stamp=date_text(p)
  var category="试画" if p.get("sample",false) else "画作"
  var group_name=category+stamp
  if groups.is_empty() or last!=group_name or groups.back().items.size()==6:
   groups.append({"day":stamp,"name":category,"items":[]})
   last=group_name
  groups.back().items.append(p)
func pages():
 prepare()
 return sorted_works
func locate(work_id):
 prepare()
 for j in groups.size():
  for p in groups[j].items:
   if p.id==work_id:return j
 return maxi(0,groups.size()-1)
func show_latest():
 prepare()
 group_index=maxi(groups.size()-1,0)
 target=sorted_works.back().id if !sorted_works.is_empty() else ""
func open_page(work):
 cover=false
 target=work.id
 group_index=locate(work.id)
 show_prompt=false
 note=""
func find(items):
 for j in items.size():
  if items[j].id==target:return j
 return 0
func open(which=-1,grid=false):
 if g.gallery or g.mixing or g.in_roster:return
 g.in_album=true
 g.help=false
 g.vel=Vector2.ZERO
 g.zoom=false
 g.cut_drag=false
 reset()
 show_latest()
 cover=grid
 if which>=0 and which<studio.room.pinned.size():open_page(studio.room.pinned[which])
 elif !grid and !studio.current.is_empty():open_page(studio.current)
 elif !grid and !studio.room.pinned.is_empty():open_page(studio.room.pinned[0])
 if !g.test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 if g.sound:g.sound.ordinary("page",null,.385,2)
func close():
 wet_paper.hide()
 wet_paper.texture=null
 g.in_album=false
 if !g.test:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if !g.stopped and !g.house_mode and !g.gallery else Input.MOUSE_MODE_VISIBLE
func tell(msg):
 note=msg
 note_until=Time.get_ticks_msec()+4200
func press(action):
 var all=pages()
 var id=find(all)
 if action.begins_with("page_") and !groups.is_empty():
  open_page(groups[group_index].items[int(action.trim_prefix("page_"))])
  return
 match action:
  "index":
   group_index=locate(target)
   cover=true
   note=""
  "back":close()
  "left","right":
   if all.is_empty():return
   if cover:group_index=posmod(group_index+(-1 if action=="left" else 1),groups.size())
   else:target=all[posmod(id+(-1 if action=="left" else 1),all.size())].id
   note=""
   if g.sound:g.sound.ordinary("page",null,.397,2)
  "info":
   if cover and !groups.is_empty():open_page(groups[group_index].items[0])
   show_prompt=!show_prompt
   note=""
  "send":
   if !cover and !all.is_empty() and all[id].state in studio.book.FAILED:
    if studio.book.retry(all[id]):
     if !studio.book.enabled:studio.toggle()
     tell("已重新排队，仍用这张画原来的构思。")
    else:tell("当前无法重试，请检查本机 H3 和目录。")
   elif studio.seated()>=0:
    if !studio.current.is_empty():
     open_page(studio.current)
    tell(studio.status_line())
   else:tell(studio.offer(true))
  "switch":
   studio.toggle()
   tell("有了灵感就会去画室。" if studio.book.enabled else "不再开新画。已经开始的本机渲染会跑完。")
  "home":
   show_latest()
   show_prompt=false
func input(e):
 if e is InputEventKey and e.pressed and !e.echo:
  var keys={KEY_ESCAPE:("back" if cover else "index"),KEY_F9:"back",KEY_LEFT:"left",KEY_RIGHT:"right",KEY_TAB:"info",KEY_ENTER:"send",KEY_HOME:"home"}
  if e.keycode in keys:press(keys[e.keycode])
 if e is InputEventMouseMotion:pointer=e.position
 if e is InputEventMouseButton and e.pressed:
  pointer=e.position
  if e.button_index==MOUSE_BUTTON_RIGHT:press("back" if cover else "index")
  elif e.button_index==MOUSE_BUTTON_WHEEL_UP:press("left")
  elif e.button_index==MOUSE_BUTTON_WHEEL_DOWN:press("right")
  elif e.button_index==MOUSE_BUTTON_LEFT:
   for key in buttons:
    if buttons[key].has_point(pointer):
     press(key)
     return
func button(ui,key,x,y,w,h,text,filled=false):
 var r=Rect2(x,y,w,h)
 buttons[key]=r
 var hot=r.has_point(pointer)
 var bg=Color(GOLD,.91 if hot else .78) if filled else Color(.911,.87,.784,.85 if hot else .532)
 ui.plate(x,y,w,h,h*.45,bg)
 ui.label(x,y+h*.5+5.,text,15,INK,w,filled)
func linewrap(ui,x,y,body,w,px,step,limit,color):
 var line=""
 var lines=0
 for word in body.split(" "):
  if ui.font.get_string_size(line+word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
   ui.label(x,y,line,px,color)
   line=""
   y+=step
   lines+=1
   if lines==limit:return
  line+=word+" "
 if line!="":ui.label(x,y,line,px,color)
func state_for(p):
 if p.is_empty():return "新画纸"
 if p.get("sample",false):return "示例"
 if p.state=="ready":return "已装裱" if p.finished else ("正在画" if p==studio.current else "续画中")
 if p.state in studio.book.RUNNING:return "本机上色中"
 return {"queued":"等待上色","ram":"等内存空闲","busy":"本机正忙","inference":"等待重试","no_runtime":"找不到 H3","file_busy":"未能写盘","missing":"原图缺失","damaged":"画稿需检查"}.get(p.state,"等待重试")
func draw_on(ui):
 wet_paper.visible=false
 var all=pages()
 var i=find(all)
 var p={} if all.is_empty() else all[i]
 var book=studio.book
 var x=round(ui.size.x*.5-512.)
 var y=round(ui.size.y*.5-304.)
 var rx=x+559
 buttons.clear()
 if cover:
  draw_cover(ui,x,y)
  return
 ui.plate(x,y,1024,608,26,Color(1.,.979,.923,.89))
 ui.plate(x+17,y+17,508,574,17,Color(.926,.879,.798,.687))
 ui.draw_line(Vector2(x+536,y+35),Vector2(x+536,y+572),Color("d7c6aa"),1.2,true)
 for j in 8:
  ui.plate(x+519,y+54+j*70,29,7,3,Color("b59b76"))
 button(ui,"index",x+36,y+26,119,33,"‹   回画册")
 if !p.is_empty():ui.label(x+166,y+51,date_text(p)+"     "+hour_text(p),15,INK,341)
 ui.plate(x+35,y+71,474,474,5,Color(.29,.225,.151,.156))
 ui.plate(x+33,y+67,474,474,5,Color("fffdf6"))
 var pic=Rect2(x+45,y+79,450,450)
 var img=book.view(p)
 if img!=null:
  if p.finished:ui.draw_texture_rect(img,pic,false)
  else:
   # Draw the same washes as the 3-D easel, without a horizontal cut.
   wet_paper.position=pic.position
   wet_paper.size=pic.size
   wet_paper.texture=img
   wet_paper.material.set_shader_parameter("progress",clampf(p.elapsed/p.duration,0.,1.))
   wet_paper.material.set_shader_parameter("seed",float(int(p.seed)%83))
   wet_paper.visible=true
 elif !p.is_empty():
  ui.label(x+45,y+275,"她先把想法写在了右页",22,INK,450,true)
  ui.label(x+45,y+312,"原稿和进度会留在这本画册里",16,MID,450)
 else:ui.label(x+45,y+294,"等第一张画",22,INK,450,true)
 button(ui,"left",x+36,y+550,114,32,"←  上一幅")
 button(ui,"right",x+391,y+550,114,32,"下一幅  →")
 ui.label(x+150,y+572,"%02d   /   %02d"%[mini(i+1,all.size()),all.size()],16,INK,241,true)
 ui.label(rx,y+51,"大班画册" if g.guest_mode else "小班画册",15,MID)
 button(ui,"back",x+878,y+22,122,38,"F9  收起")
 if !p.is_empty():
  ui.label(rx,y+108,p.title,25 if p.title.length()<16 else 21,INK,-1,true)
  ui.label(rx,y+146,p.name+"   ·   "+p.medium+"   ·   "+state_for(p),17,WARM,-1,true)
  ui.draw_line(Vector2(rx,y+167),Vector2(rx+428,y+167),Color("e0d4bf"),1.)
  if show_prompt:
   ui.label(rx,y+194,"给本机 MiniMax H3 的画面描述",15,BLUE,-1,true)
   linewrap(ui,rx,y+219,p.prompt,438,13,17,15,INK)
  else:
   ui.label(rx,y+204,"落笔时的心情",15,MID)
   ui.label(rx,y+235,p.feeling+"   ·   "+p.view,19,INK,-1,true)
   ui.label(rx,y+277,"她想到了什么",15,MID)
   ui.label(rx,y+309,p.trail,17,INK,-1,true)
   ui.label(rx,y+348,"画里的颜色",15,MID)
   ui.label(rx,y+379,p.palette,18,INK,-1,true)
   for j in 3:ui.draw_circle(Vector2(rx+363+25*j,y+373),8.,Color(studio.mind.colors(p)[j]),true,-1,true)
   var elapsed=int(p.elapsed)
   var secs=int(p.duration)
   if p.get("sample",false):
    ui.label(rx,y+422,"示例作品   ·   MiniMax H3",15,MID)
    ui.label(rx,y+449,"住客正式作画时，每幅约需 5 到 10 分钟。",15,MID)
   else:
    ui.label(rx,y+418,"作画时间   %02d:%02d  /  %02d:%02d"%[elapsed/60,elapsed%60,secs/60,secs%60],16,BLUE)
    ui.plate(rx,y+433,426,7,3,PALE)
    ui.plate(rx,y+433,maxf(6.,426.*elapsed/secs),7,3,BLUE)
    if p.state in book.FAILED:
     var tip="画稿已保留，等本机空闲可重试。"
     if p.state in ["ram","busy"] and book.enabled:tip="本机空闲后会自动上色，画稿已保留。"
     elif p.state in ["damaged","missing"]:tip="请检查画册原图，已保留构思和进度。"
     ui.label(rx,y+464,tip,15,WARM)
 var action="重试上色" if !p.is_empty() and p.state in book.FAILED else ("看当前画稿" if studio.seated()>=0 else "邀请来画画")
 button(ui,"info",rx,y+483,124,40,"看联想" if show_prompt else "看提示词")
 button(ui,"send",rx+133,y+483,130,40,action,true)
 button(ui,"switch",rx+272,y+483,156,40,"自动绘画   "+("开" if book.enabled else "关"))
 var msg=note if Time.get_ticks_msec()<note_until and note!="" else studio.status_line()
 ui.label(rx,y+551,msg,15,WARM if msg==note else BLUE,-1,true)


func draw_cover(ui,x,y):
 prepare()
 buttons.clear()
 ui.plate(x,y,1024,608,27,Color(1.,.979,.931,.886))
 ui.label(x+38,y+52,"小屋画册",24,INK,-1,true)
 button(ui,"back",x+880,y+22,111,39,"收起")
 if groups.is_empty():
  ui.label(x,y+288,"今天的第一张画，会是谁的呢？",23,MID,1024)
 else:
  group_index=clampi(group_index,0,groups.size()-1)
  var page=groups[group_index]
  var tag="画室示例" if page.name=="试画" else "小屋作品"
  ui.label(x+171,y+49,tag,15,MID)
  button(ui,"left",x+300,y+22,72,39,"←")
  button(ui,"right",x+652,y+22,72,39,"→")
  ui.label(x+376,y+50,page.day,20,INK,269,true)
  ui.label(x+738,y+49,"%d / %d"%[group_index+1,groups.size()],15,MID,125)
  for j in page.items.size():
   var p=page.items[j]
   var col=j%3
   var row=j/3
   var xx=x+34+321*col
   var yy=y+78+222*row
   var rect=Rect2(xx,yy,308,211)
   var hot=rect.has_point(pointer)
   buttons["page_"+str(j)]=rect
   ui.plate(xx,yy,308,211,14,Color(1.,.998,.985,.842 if hot else .421))
   var pos=Rect2(xx+11,yy+11,161,161)
   var img=studio.book.view(p)
   ui.plate(xx+8,yy+8,167,167,5,Color(1.,.998,.977,.88))
   if img and p.finished:ui.draw_texture_rect(img,pos,false)
   else:
    var text=state_for(p) if p.finished else str(floori(100.*p.elapsed/p.duration))+" %"
    ui.label(xx+11,yy+90,text,19,BLUE,161,true)
    if !p.finished:
     ui.label(xx+11,yy+117,"作画中" if p==studio.current else "待续画",14,MID,161)
     for sw in 3:ui.draw_circle(Vector2(xx+72.+sw*20,yy+52),5.,Color(studio.mind.colors(p)[sw]),true,-1,true)
     ui.plate(xx+37,yy+138,109,4,2,PALE)
     ui.plate(xx+37,yy+138,maxf(4.,109.*p.elapsed/p.duration),4,2,BLUE)
   ui.label(xx+186,yy+40,p.name,19,INK,-1,true)
   ui.label(xx+186,yy+70,p.medium,14,MID)
   ui.label(xx+186,yy+95,hour_text(p),14,MID)
   ui.label(xx+186,yy+149,p.feeling,15,WARM)
   ui.label(xx+14,yy+198,p.title,15 if p.title.length()<18 else 14,BLUE,-1,hot)
 ui.draw_line(Vector2(x+36,y+526),Vector2(x+989,y+526),Color(.451,.352,.28,.162),1.)
 var msg=note if Time.get_ticks_msec()<note_until and note!="" else studio.status_line()
 if !studio.book.app_ready and !studio.g.test:msg="本机上色未启用，画稿和构思会留在画册里。"
 ui.label(x+39,y+571,msg,16,BLUE)
 button(ui,"home",x+499,y+543,139,41,"最新一页")
 button(ui,"send",x+649,y+543,153,41,"看当前画稿" if studio.seated()>=0 else "邀请来画画",true)
 button(ui,"switch",x+814,y+543,173,41,"自动绘画   "+("开" if studio.book.enabled else "关"))
