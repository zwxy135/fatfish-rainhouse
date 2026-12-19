extends Node3D
# The inspection row uses separate instances of the same meshes and same pose logic.
# All positions and decisions in the live house stay untouched.
const ACTIONS=["站立","坐下","躺下","睡觉","走路"]
const SIZES=["胖","很胖","瘦","幼鱼"]
var owner_game
var row=[]
var pose=0
var smiling=false
var item_id=0
var model=-1
var drag=false
var moved=false
var yaw=0.
var target_yaw=0.
var drag_at=Vector2.ZERO
var near_view=0.
var view_pitch=0.
var previous={}
var action_buttons=[]
var body_buttons=[]
var close_button=Rect2()
var all_button=Rect2()
func start(g):
 owner_game=g
 previous={"house":g.house_mode,"stopped":g.stopped,"intro":g.intro,"clean":g.clean,"fov":g.lens.fov,"time":g.t,"level":g.light_level,"small":g.small_on,"lamps":g.mat.get_shader_parameter("lamps")}
 g.house_mode=false
 g.intro=false
 g.help=false
 g.clean=false
 g.zoom=false
 g.set_first()
 g.capture(true)
 g.family.visible=false
 g.light_level=1.
 g.small_on=true
 g.mat.set_shader_parameter("lamps",1.)
 g.mat.set_shader_parameter("pendants",1.)
 for i in 4:
  var copy=g.family.people[i].duplicate()
  var doll=load("res://plush.gd").new().init(i,g.mat.get_shader_parameter("grain"))
  g.on_doll(doll)
  doll.scale=Vector3.ONE*g.family.HEIGHT[i]
  copy.obj=doll
  copy.pos=Vector3(.25+(i-1.5)*.663,.005,1.947)
  copy.at=0
  copy.actual=copy.pos
  copy.nudge=Vector3.ZERO
  copy.rest=0.
  copy.sit=0.
  copy.blink=0.
  copy.pet=0.
  copy.motion=0.
  copy.speed=0.
  copy.tilt=0.
  copy.phase=i*.17
  copy.look=0.
  copy.clock=1.434+i*.337
  copy.station="preview"
  copy.job="preview"
  copy.turn_back=0.
  copy.preview=true
  row.append(copy)
  add_child(doll)
 move(.016,true)
func finish():
 var g=owner_game
 g.clean=previous.clean
 g.intro=previous.intro
 g.t=previous.time
 g.light_level=previous.level
 g.small_on=previous.small
 g.mat.set_shader_parameter("pendants",g.light_level)
 g.mat.set_shader_parameter("lamps",previous.lamps if previous.lamps!=null else 1.)
 g.family.visible=true
 g.family.cast_floor_shadows()
 g.house_mode=previous.house
 if g.house_mode:g.cut()
 else:
  g.set_first()
  g.lens.fov=previous.fov
 g.gallery=null
 g.sync_lights()
 g.capture(!previous.stopped)
 queue_free()
func take(index):
 model=index
 for f in row:f.obj.visible=model<0 or f.id==model
 if model<0:near_view=0.
 move(.001,true)
func move(dt,instant=false):
 var g=owner_game
 yaw=lerp_angle(yaw,target_yaw,1.-exp(-17.*dt)) if !instant else target_yaw
 var action=["idle","sit","lying","sleep","walk"][pose]
 var blend=0.
 var feet=PackedVector4Array()
 var poses=PackedVector4Array()
 for d in row:
  d.status=action
  d.pet=.59 if smiling else 0.
  var facing=yaw+atan2(.25-d.pos.x,1.59)*(1.-.54*d.rest) if model<0 else yaw
  d.target_yaw=facing
  d.obj.rotation.y=facing
  d.speed=0.
  d.clock+=dt
  if pose==4 and d.rest<.01 and d.sit<.05:
   d.speed=[.477,.391,.469,.326][d.id]
   var cycle=[.348,.276,.348,.324][d.id]*g.family.HEIGHT[d.id]
   d.phase=fposmod(d.phase+TAU*d.speed*dt/cycle,TAU)
  g.family.animate(d,dt)
  blend+=d.rest*.25
  var center=d.obj.position
  feet.append(Vector4(center.x,center.y,center.z,g.family.HEIGHT[d.id] if d.obj.visible else 0.))
  poses.append(Vector4(sin(facing),cos(facing),d.sit,d.rest))
 feet.append(Vector4.ZERO);poses.append(Vector4.ZERO)
 feet.resize(20)
 poses.resize(20)
 g.mat.set_shader_parameter("resident_count",row.size())
 g.mat.set_shader_parameter("doll_foot",feet)
 g.mat.set_shader_parameter("doll_pose",poses)
 var x=.25 if model<0 else row[model].pos.x
 var h=.56 if model<0 else g.family.HEIGHT[model]
 var aim=Vector3(x,h*lerpf(.51,.204,blend),1.947)
 var angle=lerpf(.109,1.074,smoothstep(0.,1.,blend))+view_pitch
 var range_to_eye=1.588 if model<0 else 1.111
 g.lens.position=aim+Vector3(0.,sin(angle),cos(angle))*range_to_eye
 g.lens.look_at(aim)
 var ratio=g.get_viewport().get_visible_rect().size.aspect()
 var fov=rad_to_deg(2.*atan(1.471/(range_to_eye*ratio))) if model<0 else rad_to_deg(2.*atan(.91*h/range_to_eye))
 g.lens.fov=clampf(fov/(1.+near_view),21.,88.)
func choose_action(i):
 pose=i
 if i==2 or i==3:
  smiling=false
  hold(0)
func hold(item):
 if item and pose in [2,3]:choose_action(0)
 item_id=item
 for d in row:d.obj.hands.swap(item)
func input(e):
 var g=owner_game
 if e is InputEventKey and e.pressed and !e.echo:
  match e.keycode:
   KEY_ESCAPE,KEY_F3:finish()
   KEY_1,KEY_2,KEY_3,KEY_4,KEY_5:choose_action(e.keycode-KEY_1)
   KEY_P:hold((item_id+1)%4)
   KEY_E:
    if pose in [2,3]:choose_action(0)
    smiling=!smiling
   KEY_TAB:take((model+2)%5-1)
   KEY_LEFT:target_yaw-=PI*.5
   KEY_RIGHT:target_yaw+=PI*.5
   KEY_F2:g.clean=!g.clean
   KEY_R:
    hold(0)
    smiling=false
    target_yaw=0.
    view_pitch=0.
    near_view=0.
    take(-1)
  return
 if e is InputEventMouseMotion and drag:
  if drag_at.distance_to(e.position)>4.:moved=true
  if moved:
   target_yaw+=e.relative.x*.0109
   view_pitch=clampf(view_pitch+e.relative.y*.004,-.088,.374)
 if e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:
   if model<0:finish()
   else:take(-1)
  elif e.button_index==MOUSE_BUTTON_LEFT:
   if e.pressed:
    if !g.clean:
     if close_button.has_point(e.position):
      finish()
      return
     if all_button.has_point(e.position):
      take(-1)
      return
     for i in action_buttons.size():
      if action_buttons[i].has_point(e.position):
       choose_action(i)
       return
     for q in body_buttons:
      if q[1].has_point(e.position):
       take(q[0] if q[0]!=model else -1)
       return
    drag=true;moved=false;drag_at=e.position
   else:
    if drag and !moved:
     var closest=INF
     var which=-1
     for f in row:
      if !f.obj.visible:continue
      var p=g.lens.unproject_position(f.obj.position+Vector3.UP*g.family.HEIGHT[f.id]*(.51-.308*f.rest))
      var d=p.distance_to(e.position)
      if d<closest and d<g.hud.size.y*.213:
       which=f.id
       closest=d
     take(which if which!=model else -1)
    drag=false
  elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   near_view=clampf(near_view+.084*(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1),-.19,.12 if model<0 else .435)
func draw_on(hud):
 var g=owner_game
 var x=hud.size.x*.5
 var h=hud.size.y
 hud.whisper(28,45,"E   "+("松开" if smiling else "笑眼")+"      P   "+["道具","绘本","包子","手柄"][item_id],15,.502)
 close_button=Rect2(hud.size.x-190.,25.,163.,45.)
 hud.whisper(close_button.position.x,53,"Esc    回到小屋",15,.532,163)
 action_buttons=[]
 body_buttons=[]

 for i in 5:
  var l=x-339+i*136.
  var hot=pose==i
  var rect=Rect2(l,h-97,129,42)
  action_buttons.append(rect)
  if hot:hud.plate(l,h-97.,129.,42.,18,Color(1.,.971,.89,.502))
  if hot:hud.label(l,h-69,str(i+1)+"    "+ACTIONS[i],17,hud.cream,129,true)
  else:hud.whisper(l,h-69,str(i+1)+"    "+ACTIONS[i],16,.573,129)
 hud.whisper(x-351,h-30,"拖动转身    滚轮缩放    Tab 换体型",13,.27,702)
 all_button=Rect2()
 if model<0:
  var spacing=hud.size.x*.225*(1.+near_view)
  for i in 4:
   var l=x+(i-1.5)*spacing
   var rect=Rect2(l-77,h-174,154,36)
   hud.whisper(l-77,h-150,SIZES[i]+" · "+owner_game.family.NAMES[i],16,.691,154,true)
   body_buttons.append([i,rect])
 else:
  all_button=Rect2(x-134,26,268,43)
  hud.whisper(x-134,54,SIZES[model]+" · "+owner_game.family.NAMES[model]+"      ‹  全部",16,.691,268,true)
