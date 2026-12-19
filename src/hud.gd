extends Control
var game
var sound_area=Rect2()
var roster_area=Rect2()
var art_area=Rect2()
var weather_area=Rect2()
var bubbles_only=false
var font=SystemFont.new()
var heavy=SystemFont.new()
const cream=Color("253c51")
const gold=Color("95592e")
const blue=Color("516778")
const panel=Color(1.,.978,.932,.755)
const verbs={"easel":"翻开画册","art0":"看这幅画","art1":"看这幅画","art2":"看这幅画","tv":"开关电视","bed":"查看床铺","seat":"坐到窗边","stand":"起身","main":"切换吊灯","toy":"看看鲸鱼","book":"翻开绘本","fruit":"看看果盘","lamp":"切换小灯","rain":"切换天气","leave":"从屋外看","door":"查看门口"}
func _ready():
 font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei"])
 heavy.font_names=font.font_names
 heavy.font_weight=700
 mouse_filter=MOUSE_FILTER_IGNORE
func label(x,y,t,sz=17,c=cream,w=-1,bold=false):
 draw_string(heavy if bold else font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_CENTER if w>0 else HORIZONTAL_ALIGNMENT_LEFT,w,sz,c)
func plate(x,y,w,h,rad=14,c=panel):
 var st=StyleBoxFlat.new()
 st.bg_color=c
 st.set_corner_radius_all(rad)
 st.border_color=Color(1.,.984,.911,.267)
 st.set_border_width_all(1)
 st.anti_aliasing=true
 draw_style_box(st,Rect2(x,y,w,h))
func emblem(x,y):
 var p=Vector2(x,y)
 draw_circle(p,11,blue,true,-1,true)
 draw_circle(p+Vector2(-4,-1),1.9,panel)
 draw_arc(p+Vector2(10,-10),14,.08,1.64,18,blue,5,true)
 draw_colored_polygon(PackedVector2Array([p+Vector2(23,-8),p+Vector2(16,-15),p+Vector2(23,-14),p+Vector2(26,-19),p+Vector2(27,-12)]),blue)
 draw_arc(p+Vector2(-4,0),7,1.14,2.36,14,cream,1.5,true)
 draw_circle(p+Vector2(-8,-16),2,gold)
func whisper(x,y,text,px=14,opacity=.34,width=-1,bold=false):
 var type=heavy if bold else font
 var align=HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT
 draw_string_outline(type,Vector2(x,y),text,align,width,px,3,Color(.135,.087,.051,opacity*.48))
 draw_string(type,Vector2(x,y),text,align,width,px,Color(.997,.982,.936,opacity))
func _draw():
 draw_room()
 var g=game
 if bubbles_only or !g:return
 if g.display_policy.show_stats and !g.clean:whisper(22,size.y-24,g.display_policy.stats,14,.76)
 if g.save_note!="" and Time.get_ticks_msec()<g.save_note_until:
  whisper(0,34 if (g.in_album or g.in_roster or g.help or g.mixing) else 48,g.save_note,16,.91,size.x,true)
func draw_room():
 var w=size.x
 var h=size.y
 var x=w*.5
 var y=h*.5
 var g=game
 sound_area=Rect2()
 roster_area=Rect2()
 art_area=Rect2()
 weather_area=Rect2()
 if g.in_album:
  g.atelier.album.draw_on(self)
  return
 if g.in_roster:
  g.roster.draw_on(self)
  return
 if g.mixing:
  g.sound_panel.draw_on(self)
  return
 if bubbles_only:
  draw_chat()
  return
 if g.gallery and !g.stopped:
  if !g.clean:g.gallery.draw_on(self)
  return
 if g.help:
  plate(x-302,y-264,604,528,24,Color(1.,.978,.933,.839))
  label(x-256,y-221,"在家里走走",23,cream,-1,true)
  label(x-109,y-222,"Tab 收起",13,blue)
  label(x-256,y-185,"Shift+1 %s    2 %s    3 %s    4 %s    5 %s"%g.family.NAMES.slice(0,5),13,blue)
  label(x+24,y-219,"F3 动作    F4 材质    F5 光照",15,gold,-1,true)
  label(x+78,y-185,"F9 画册    F10 去画室",15,blue)
  var rows=[["W A S D","行走","Shift","快走"],["鼠标 / Z","环视 / 拉近","右键","抱起或放下"],["C / Ctrl","蹲下","E / 左键","互动 / 摸摸"],["V","全屋视角","滚轮 / 拖动","缩放与平移"],["B","气泡开关","F6","实时 / 仅本地"],["G","名字与心情","F / 2–5","呼唤或跟看"],["L","主灯","N / Shift N","天气 / 上一种"],["R / F8","回家 / 住客","[   ]","鼠标灵敏度"],["O / M","声音 / 静音","F2 / F11","隐藏 / 全屏"],["1","暂停 / 继续","暂停后 Q","保存退出"],["Ctrl + S","立即存档","F12","性能档位"]]
  for j in rows.size():
   var v=y-151+j*34
   draw_line(Vector2(x-256,v-25),Vector2(x+252,v-25),Color(.19,.24,.31,.087))
   for k in 2:
    label(x-256+k*268,v,rows[j][2*k],15,gold,-1,true)
    label(x-145+k*268,v,rows[j][2*k+1],15,cream)
  if g.family:
   var s=g.family.chat
   label(x-256,y+232,s.mode(),15,blue)
   label(x-37,y+232,"今日约 ¥%.4f  ·  满 2 元提醒"%s.costs,15,gold if s.warned else blue)
  return
 if g.stopped:
  if g.intro:
   whisper(0,h-66,"点击继续小屋生活" if g.restored else "点击进入小屋",21,.87,w,true)
   whisper(0,h-36,"Tab    操作",13,.41,w)
  else:
   whisper(0,y-6,"按 1 或点击继续",20,.88,w,true)
   whisper(0,y+25,"Tab   操作       Q   退出",14,.57,w)
  if !g.gallery:shortcuts(w,h,.68)
  return
 if g.clean:return
 draw_chat()
 if g.house_mode:shortcuts(w,h,.277)
 if g.family and ((g.show_names and g.house_mode) or (g.reveal and !g.house_mode)):name_tags()
 var carrying=g.carrier and g.carrier.busy()
 if !g.house_mode and !carrying and g.interact!="":
  draw_circle(Vector2(x,y),1.38,Color(1.,.99,.95,.461),true,-1,true)
  if g.interact=="desk":
   plate(x-78,h-91,156,37,18,Color(1.,.971,.899,.64))
   label(x-78,h-66,"E    打开画板",16,cream,156,true)
  elif g.interact=="pet":whisper(x-103,h-44,"左键摸摸     右键抱起",13,.236,206)
  elif g.interact in verbs:whisper(x-98,h-44,"E   "+verbs[g.interact],14,.318,196)
 if g.t<g.notice_time and !g.notice.begins_with("轻轻摸") and !g.notice.ends_with("听见啦") and !g.notice.ends_with("睡得正香"):
  var a=clampf((g.notice_time-g.t)/.63,0.,1.)
  whisper(0,46,g.notice,16,a*.671,w)
 usage_alert()
func shortcuts(w,h,alpha):
 var y=h-40.
 var x=w-370.
 weather_area=Rect2(x,y-25,95,36)
 art_area=Rect2(x+95,y-25,85,36)
 roster_area=Rect2(x+180,y-25,85,36)
 sound_area=Rect2(x+265,y-25,85,36)
 for pair in [[weather_area,"N  "+game.weather_name()],[art_area,"F9  画册"],[roster_area,"F8  住客"],[sound_area,"O  声音"]]:
  var m=pair[0]
  var hot=m.has_point(get_local_mouse_position())
  whisper(m.position.x,y,pair[1],14,.94 if hot else alpha,m.size.x,hot)
func name_tags():
 var g=game
 var covered=[]
 for f in g.family.people:
  if f.id in ids_drawn or f.status=="held":continue
  var p=f.obj.position
  var height=g.family.HEIGHT[f.id]
  var tag=g.family.NAMES[f.id]
  if g.house_mode:
   p=g.Plan.position_for(p)
   if g.following==f.id:tag+="  ·  "+g.family.activity(f)+"  ·  "+g.family.needs.mood(f.id)
  else:
   p.y+=(1.-.48*f.rest)*height
   if g.lens.is_position_behind(p) or p.distance_to(g.pos)>6.4 or !g.clear_to(p):continue
   tag+="  ·  "+g.family.activity(f)+"  ·  "+g.family.needs.mood(f.id)
  var center=g.lens.unproject_position(p)
  var x=center.x
  var y=center.y+14 if g.house_mode else center.y-14
  var width=heavy.get_string_size(tag,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+18.
  if x<width*.5 or x>size.x-width*.5 or y<48 or y>size.y-34:continue
  var r=Rect2(x-width*.5,y-13,width,26)
  for tries in 3:
   if !covered.any(func(prev):return prev.intersects(r)):break
   r.position.y-=29
  if r.position.y<50 or covered.any(func(prev):return prev.intersects(r)):continue
  if balloons.any(func(other):return other.intersects(r)):continue
  covered.append(r)
  whisper(r.position.x,r.position.y+18,tag,14,.874,width,true)



var balloons=[]
var ids_drawn=[]
func bubble_box(f,content):
 var g=game
 var sz=15 if !g.house_mode or g.following>=0 else 14
 var height=g.family.HEIGHT[f.id]
 var p=f.actual
 if g.house_mode:
  p=g.Plan.position_for(p)
  height*=2.953
 p.y+=height*(1.031-.061*f.sit)
 if f.status=="held":
  if g.carrier.progress<.94 or g.carrier.lowering:return {}
  p=g.carrier.top
 if g.lens.is_position_behind(p):return {}
 var v=g.lens.unproject_position(p)
 if v.x<4 or v.x>size.x-4 or v.y>size.y-8 or v.y<43:return {}
 var w=ceilf(font.get_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x)+26.
 var h=sz+15.
 var mid=clampf(v.x,w*.5+9.,size.x-w*.5-9.)
 if absf(mid-v.x)>w*.38:return {}
 var box=Rect2(roundf(mid-w*.5),roundf(v.y-h-14.),w,h)
 if box.position.y<7:return {}
 if box.intersects(Rect2(17,16,190,58)):return {}
 if g.t<g.notice_time and box.intersects(Rect2(size.x*.5-180,16,360,58)) and !g.notice.begins_with("轻轻摸"):return {}
 if box.intersects(Rect2(size.x-359,size.y-66,344,53)):return {}
 # Two short replies may coexist in overview, never on top of one another.
 for old in balloons:
  if old.intersects(box.grow(5.)):return {}
 for other in g.family.people:
  if other.id==f.id or !other.obj.visible:continue
  var other_high=g.family.HEIGHT[other.id]
  var where=other.actual
  if g.house_mode:
   where=g.Plan.position_for(where)
   other_high*=2.953
  elif !g.clear_to(where+Vector3.UP*.21):continue
  var face=where+Vector3.UP*other_high*(.59-.39*other.rest)
  if g.lens.is_position_behind(face):continue
  var head=g.lens.unproject_position(face)
  var scale=(g.lens.unproject_position(face+g.lens.global_basis.y*other_high*.18)-head).length()
  if box.grow(minf(scale,63.)).has_point(head):return {}
 return {"box":box,"pt":v,"sz":sz}
func draw_chat():
 var g=game
 balloons.clear()
 ids_drawn.clear()
 if !g.family:return
 var speech=g.family.chat
 if !speech.enabled():return
 for j in range(speech.active.size()-1,-1,-1):
  if !g.house_mode and !balloons.is_empty():break
  var a=speech.active[j]
  var f=g.family.people[a.id]
  if !speech.visible_to_me(f):continue
  var layout=bubble_box(f,a.line)
  if layout.is_empty():continue
  var opacity=smoothstep(.0,.15,speech.clock-a.start)*(1.-smoothstep(a.expiry-.245,a.expiry,speech.clock))
  var r=layout.box
  r.position.y+=roundf(2.*(1.-opacity))
  balloons.append(r)
  ids_drawn.append(a.id)
  var st=StyleBoxFlat.new()
  st.bg_color=Color(.999,.969,.884,.732*opacity)
  st.set_corner_radius_all(14)
  st.shadow_color=Color(.071,.098,.169,.077*opacity)
  st.shadow_size=2
  st.shadow_offset=Vector2(0,2)
  st.border_color=Color(.96,.802,.554,.35*opacity)
  st.set_border_width_all(1)
  st.anti_aliasing=true
  draw_style_box(st,r)
  var pivot=Vector2(clampf(layout.pt.x,r.position.x+15.,r.end.x-15.),r.end.y-2.)
  draw_colored_polygon(PackedVector2Array([pivot+Vector2(-8,1),pivot+Vector2(1,9),pivot+Vector2(7,1)]),st.border_color)
  draw_colored_polygon(PackedVector2Array([pivot+Vector2(-8,-1),pivot+Vector2(1,7.6),pivot+Vector2(7,-1)]),st.bg_color)
  label(r.position.x,r.position.y+layout.sz+5,a.line,layout.sz,Color(.12,.167,.251,opacity*.965),r.size.x)
func usage_alert():
 if !game.family:return
 var s=game.family.chat
 if !s.warned:return
 var msg="气泡今日预计 ¥%.2f  ·  已到 2 元，继续生成  ·  F6 切到本地"%s.costs
 if !s.live or !s.on:msg="气泡今日预计 ¥%.2f  ·  已到 2 元，实时生成已关"%s.costs
 if s.warning_time>0.:
  var width=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+43.
  plate(size.x-width-24,21,width,43,19,Color(1.,.961,.875,.81))
  label(size.x-width-24,49,msg,16,gold,width)
 else:
  whisper(size.x-217,47,"今日气泡  ≥  ¥2  ·  Tab",14,.68,193)
