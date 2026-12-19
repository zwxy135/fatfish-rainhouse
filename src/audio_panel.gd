extends RefCounted
# Mouse controls use the same reference canvas as the other Godot overlays.
var g
var s
var focus=0
var drag=-1
var buttons={}
var lanes=[]
var mx=Vector2(-12,-12)
var audition=0.
const ACTIVE=Color("935528")
const PAPER=Color("273f56")
const COLD=Color("4f6172")
const LIGHT=Color("46788d")
const DARK=Color("a9c4d3")
const INK=Color("65472f")
const DIM=Color("7e8387")
func init(game):
 g=game
 s=g.sound
 return self
func open():
 g.mixing=true
 g.vel=Vector2.ZERO
 g.zoom=false
 g.cut_drag=false
 drag=-1
 mx=Vector2(-20,-20)
 if g.gallery:g.gallery.drag=false
 if !g.test:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 s.quiet=false
func close():
 drag=-1
 g.mixing=false
 s.save_settings()
 if !g.test:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if !g.stopped and !g.house_mode and !g.gallery else Input.MOUSE_MODE_VISIBLE
 s.quiet=g.stopped
 g.rain.set_shader_parameter("rain",float(g.rainy))
func draw_button(h,key,x,y,w,t,hot=false):
 var r=Rect2(x,y,w,32.)
 buttons[key]=r
 var over=r.has_point(mx)
 h.plate(x,y,w,32,13,Color(.967,.812,.584,.668) if hot else Color(1.,.996,.973,.71 if over else .434))
 h.label(x,y+22,t,15,INK if hot else (PAPER if over else COLD),w,hot)
func speaker(h,x,y,color,muted):
 var shape=PackedVector2Array()
 for v in [Vector2(-10,-3.8),Vector2(-6,-3.8),Vector2(.8,-9.),Vector2(.8,9.),Vector2(-6,3.8),Vector2(-10,3.8)]:
  shape.append(Vector2(x,y)+v)
 h.draw_colored_polygon(shape,color)
 if muted:
  for sign1 in [-1,1]:h.draw_line(Vector2(x+5,y-3*sign1),Vector2(x+11,y+3*sign1),color,1.9,true)
 else:
  for radius in [7.,11.]:h.draw_arc(Vector2(x-1.,y),radius,-.723,.723,15,color,1.56,true)
func draw_on(h):
 var w=h.size.x
 var height=h.size.y
 var x=roundf(w*.5)-330
 var y=roundf(height*.5)-247
 h.plate(x,y,660,494,25,Color(1.,.98,.932,.836))
 buttons.clear()
 lanes.clear()
 h.emblem(x+43,y+45)
 h.label(x+82,y+53,"小屋声音",24,PAPER,-1,true)
 h.label(x+207,y+52,s.context()+"   ·   "+g.weather_name(),15,COLD)
 draw_button(h,"close",x+491,y+27,136,"Esc   回到小屋")
 for i in s.LABELS.size():
  var cy=y+106+i*42.
  var off=s.muted[i] or !s.levels[i]
  var muted_grey=i>0 and s.muted[0] or (i==1 and !g.rainy)
  var r=Rect2(x+183,cy-18.,342,36.)
  lanes.append(r)
  var mr=Rect2(x+31,cy-18,138,36)
  buttons["mute"+str(i)]=mr
  var focus_here=i==focus or r.has_point(mx) or mr.has_point(mx)
  if focus_here:h.plate(x+29,cy-20,602,40,15,Color(.34,.46,.64,.125))
  var col=DIM if off or muted_grey else (ACTIVE if i==0 or focus_here else LIGHT)
  speaker(h,x+50,cy,col,off)
  h.label(x+76,cy+6,s.LABELS[i],16,DIM if off else PAPER,-1,i==0)
  var left=Vector2(r.position.x,cy)
  var knob=left+Vector2(s.levels[i]*r.size.x*.01,0.)
  h.draw_line(left,left+Vector2(r.size.x,0.),Color(.38,.424,.464,.215),6.,true)
  h.draw_line(left,knob,col,6.,true)
  h.draw_circle(knob,10. if focus_here else 8.,Color(.998,.993,.985,.813),true,-1,true)
  h.draw_circle(knob,8. if focus_here else 6.,PAPER if !off else DIM,true,-1,true)
  var note="静音" if off else ("停雨" if i==1 and !g.rainy else (str(s.levels[i])+"%"))
  h.label(x+550,cy+6,note,16,col,69,i==0)
 for i in 4:
  var px=x+31+153*i
  if i==3 and s.prev.is_empty():
   h.plate(px,y+364,139,32,13,Color(.94,.933,.931,.354))
   h.label(px,y+386,"撤回预设",15,DIM,139)
  else:
   var active=i==1 and s.muted==[false,false,true,true,true,true] and g.rainy
   draw_button(h,"preset"+str(i),px,y+364,139,["柔和推荐","只听雨","只听叫声","撤回预设"][i],active)
 var foot="已静音   ·   按 M 恢复" if s.muted[0] else ("切到雨天后可听雨" if !g.rainy else "")
 if s.levels[0]==0:foot="总音量为零   ·   拖动第一行滑杆恢复"
 elif (s.muted[5] or s.levels[5]==0) and !s.muted[0]:foot="叫声已关   ·   拖动最后一行恢复"
 elif s.preview_number>0:foot="蓝色大肥鱼    ·    试听  %02d / %02d"%[s.preview_number,s.calls.size()]
 elif foot=="":foot="蓝色大肥鱼    ·    %d 段叫声"%s.calls.size()
 h.label(x+31,y+432,foot,15,ACTIVE if s.muted[0] or !g.rainy else COLD)
 draw_button(h,"voice",x+431,y+410,195,"下一声   T" if s.preview_number>0 else "听听肥鱼叫声   T",s.vocal.playing)
 h.label(x+20,y+463,"↑ ↓  选择      ← →  调节      M  总静音      N  天气",14,COLD,620)
func try_sound(index):
 if s.elapsed<audition or s.muted[index]:return
 if index==3:s.ordinary("wood",null,.765,3)
 if index==4:s.ordinary("cloth",null,.654,4)
 if index==5 and !s.vocal.playing:s.reaction(-1,"audition",true)
 audition=s.elapsed+.429
func set_fader(i,x):
 if i<0 or i>=lanes.size():return
 focus=i
 var lane=lanes[i]
 s.set_channel(i,(x-lane.position.x)/lane.size.x*100.)
 try_sound(i)
func clicked(key):
 match key:
  "close":close()
  "voice":
   if s.muted[0] or s.levels[0]==0 or s.muted[5] or s.levels[5]==0:
    focus=0 if s.muted[0] or s.levels[0]==0 else 5
    return
   s.reaction(-1,"audition",true)
  _:
   if key.begins_with("mute"):
    focus=int(key.trim_prefix("mute"))
    s.mute(focus)
    try_sound(focus)
   if key.begins_with("preset"):s.set_preset(int(key.trim_prefix("preset")))
func input(e):
 if e is InputEventKey and e.pressed:
  if e.echo and e.keycode not in [KEY_LEFT,KEY_RIGHT]:return
  match e.keycode:
   KEY_ESCAPE,KEY_F7,KEY_O:close()
   KEY_M:s.mute(0)
   KEY_T:clicked("voice")
   KEY_N:g.step_weather(-1 if e.shift_pressed else 1)
   KEY_UP:focus=posmod(focus-1,s.LABELS.size())
   KEY_DOWN,KEY_TAB:focus=(focus+1)%s.LABELS.size()
   KEY_SPACE,KEY_ENTER:s.mute(focus);try_sound(focus)
   KEY_RIGHT,KEY_LEFT:
    s.set_channel(focus,s.levels[focus]+(2 if e.keycode==KEY_RIGHT else -2))
    try_sound(focus)
 if e is InputEventMouseMotion:
  mx=e.position
  if drag>=0:set_fader(drag,mx.x)
 if e is InputEventMouseButton:
  mx=e.position
  if e.button_index==MOUSE_BUTTON_LEFT:
   drag=-1
   if !e.pressed:return
   for key in buttons:
    if buttons[key].has_point(mx):clicked(key);return
   for j in lanes.size():
    if lanes[j].grow(6.).has_point(mx):
     drag=j
     set_fader(j,mx.x)
     return
  if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
   for j in lanes.size():
    if lanes[j].has_point(mx):
     focus=j
     s.set_channel(j,s.levels[j]+(3 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -3))
     try_sound(j)
     return
