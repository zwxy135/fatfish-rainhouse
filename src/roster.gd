extends RefCounted
# Roster is a pause overlay. Both branches are real independent two-file
# saves, not a temporary visibility filter over the same living state.
const KINDS=["胖","很胖","瘦","幼鱼"]
const TINT=[Color("955437"),Color("916320"),Color("2e6580"),Color("6c568e")]
const INK=Color("653b24")
const PAPER=Color("283e52")
const GOLD=Color("975726")
const DIM=Color("486276")
const DEEP=Color(.994,.962,.907,.471)
var g
var cards=[]
var buttons={}
var focus=0
var mouse=Vector2(-1.,-1.)
var message=""
func init(game):
 g=game
 return self
func open():
 if g.gallery:return
 g.in_roster=true
 g.help=false
 g.vel=Vector2.ZERO
 g.zoom=false
 g.cut_drag=false
 focus=clampi(g.following if g.following>=0 else g.focus_fish,0,g.family.people.size()-1)
 mouse=Vector2(-1.,-1.)
 message=""
 if !g.test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
func close():
 g.in_roster=false
 if !g.test:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if !g.stopped and !g.house_mode and !g.gallery else Input.MOUSE_MODE_VISIBLE
func change(many):
 if many==g.guest_mode:return
 if g.carrier.busy():
  message="请先用右键把怀里的肥鱼放下，再换存档。"
  return
 var previous=g.family
 if !g.checkpoint():
  message="本次进度未能保存，仍留在原来的房间。"
  return
 previous.chat.finish_pending()
 previous.active=false
 previous.visible=false
 g.guest_mode=many
 g.focus_fish=-1
 g.interact=""
 g.following=-1
 g.notice_time=g.t
 g.family=load("res://residents.gd").new()
 g.add_child(g.family)
 g.family.init(g)
 if g.atelier:g.atelier.switch_house()
 g.load_session()
 if !g.test:
  var d=FileAccess.open(g.save_root+"/slot.json",FileAccess.WRITE)
  if d:
   d.store_string(JSON.stringify({"twenty":many}))
   d.close()
 if g.house_mode:
  g.cut_scale=1.
  g.cut_center=Vector2(-.39,3.23)
  g.cut()
 else:
  g.find_items()
 if g.sound:g.sound.reset_people()
 g.sync_lights()
 previous.queue_free()
 focus=0
 mouse=Vector2(-1.,-1.)
 cards.clear()
 message="已进入大班，小班进度已保存。" if many else "已进入小班，大班进度已保存。"
func select(j):
 if j<0 or j>=g.family.people.size():return
 focus=j
 if g.carrier.busy():
  message="怀里还有一条肥鱼，先按右键放下再呼唤吧。"
  return
 close()
 if g.stopped:
  g.intro=false
  g.capture(true)
 if g.house_mode:g.watch(j)
 else:g.family.call_to(j)
func button(h,key,x,y,w,txt,chosen=false):
 var r=Rect2(x,y,w,38)
 buttons[key]=r
 h.plate(x,y,w,38,17,Color(.979,.819,.596,.734) if chosen else Color(1.,.99,.953,.73 if r.has_point(mouse) else .278))
 h.label(x,y+25,txt,16,INK if chosen else PAPER,w,chosen)
func draw_on(h):
 var width=1090.
 var height=674. if g.guest_mode else 353.
 var x=roundf((h.size.x-width)*.5)
 var y=roundf((h.size.y-height)*.5)
 var fam=g.family
 var low=y+height-108.
 cards.clear()
 buttons.clear()
 h.plate(x,y,width,height,25,Color(1.,.977,.928,.845))
 h.emblem(x+44,y+48)
 h.label(x+85,y+56,"小屋住客",25,PAPER,-1,true)
 h.label(x+211,y+54,"共 %d 条肥鱼"%fam.people.size(),16,DIM)
 button(h,"five",x+517,y+29,176,"小班   ·   5",!g.guest_mode)
 button(h,"twenty",x+702,y+29,177,"大班   ·   20",g.guest_mode)
 button(h,"close",x+922,y+29,137,"Esc    关闭")
 var stamp=fam.needs.last_stamp
 var detail="首次关闭前会自动保存" if stamp<=0 else "上次保存  "+Time.get_datetime_string_from_unix_time(stamp+int(Time.get_time_zone_from_system().bias)*60,true).substr(5,14)
 h.label(x+35,y+98,"两份进度和画册分别保存。     "+detail+"      ·      Ctrl+S 立即保存",15,DIM)
 for j in fam.people.size():
  var f=fam.people[j]
  var cx=x+32.+206.8*(j%5)
  var cy=y+118.+floorf(float(j)*.2)*107.
  var r=Rect2(cx,cy,197,96)
  cards.append(r)
  var active=j==focus
  var kind=fam.KINDS[j]
  var tone=TINT[kind]
  var bg=Color(1.,.90,.736,.78) if active else (Color(1.,.993,.984,.521) if j<5 else DEEP)
  h.plate(cx,cy,197,96,16,bg)
  if active:
   var bd=StyleBoxFlat.new()
   bd.draw_center=false
   bd.border_color=Color(GOLD,.347)
   bd.set_border_width_all(2)
   bd.set_corner_radius_all(16)
   h.draw_style_box(bd,r)
  h.label(cx+15,cy+28,fam.NAMES[j],20,GOLD if active else PAPER,-1,true)
  h.plate(cx+105,cy+10,78,23,11,Color(tone,.126))
  h.label(cx+105,cy+27,KINDS[kind]+"  "+str(roundi(100.*fam.HEIGHT[j]))+" cm",13,tone,78,true)
  h.label(cx+15,cy+56,fam.TRAITS[j],16,PAPER)
  h.draw_circle(Vector2(cx+19,cy+77),3.25,tone,true,-1,true)
  h.label(cx+31,cy+82,fam.activity(f)+"   ·   "+fam.needs.mood(j),14,DIM)
 if fam.people.is_empty():return
 var m=fam.needs.data[focus]
 h.plate(x+32,low,1026,48,16,Color(1.,.996,.982,.379))
 h.label(x+49,low+31,fam.NAMES[focus],18,GOLD,-1,true)
 var i=0
 for key in ["fullness","energy","mood","security","owner_affection"]:
  var xx=x+159+i*181
  var value=m[key]
  h.label(xx,low+30,["饱腹","精力","心情","安心","亲近"][i],15,DIM)
  h.draw_line(Vector2(xx+46,low+25),Vector2(xx+124,low+25),Color(.386,.425,.45,.235),6.)
  h.draw_line(Vector2(xx+46,low+25),Vector2(xx+46+value*.78,low+25),GOLD if value<42 else Color("5c8e9d"),6.)
  h.label(xx+132,low+30,str(roundi(value)),15,PAPER)
  i+=1
 var hint="点击卡片"+("跟看" if g.house_mode else "呼唤")+"肥鱼    ·    方向键选择    Enter 确认    F8 返回"
 h.label(x+35,low+83,message if !message.is_empty() else hint,15,GOLD if !message.is_empty() else DIM)

func input(e):
 if e is InputEventKey and e.pressed:
  if e.echo and e.keycode not in [KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP]:return
  match e.keycode:
   KEY_ESCAPE,KEY_F8:close()
   KEY_1:change(false)
   KEY_2:change(true)
   KEY_LEFT:focus=posmod(focus-1,g.family.people.size())
   KEY_RIGHT:focus=posmod(focus+1,g.family.people.size())
   KEY_UP:focus=posmod(focus-5,g.family.people.size())
   KEY_DOWN:focus=posmod(focus+5,g.family.people.size())
   KEY_ENTER,KEY_SPACE:select(focus)
 if e is InputEventMouseMotion:
  mouse=e.position
  for j in cards.size():
   if cards[j].has_point(mouse):focus=j
 if e is InputEventMouseButton and e.pressed:
  if e.button_index==MOUSE_BUTTON_RIGHT:close();return
  if e.button_index!=MOUSE_BUTTON_LEFT:return
  mouse=e.position
  for key in buttons:
   if buttons[key].has_point(mouse):
    if key=="close":close()
    else:change(key=="twenty")
    return
  for j in cards.size():
   if cards[j].has_point(mouse):select(j);return
