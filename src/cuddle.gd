extends Node3D
# The same resident stays in the scene. Transfer her transform smoothly into
# the camera's coordinate frame, retaining the real mesh and expression.
const PALM=preload("res://palm.gdshader")
const FRACTION=[.48,.517,.448,.33]
const STANDARD=[.592,.556,.612,.409]
const PALM_X=[.232,.257,.207,.211]
const PALM_Y=[.02,.016,.009,.012]
const PALM_Z=[.044,.063,.048,.039]
const LIFT=.624
const LOWER=.481
var g
var id=-1
var age=0.
var progress=0.
var lowering=false
var goal_node=-1
var land
var prior
var start_sit=0.
var start_rest=0.
var start_moving=0.
var start_blink=0.
var awake=true
var hands=[]
var theta=0.
var sway=0.
var face_center=Vector3.ZERO
var top=Vector3.ZERO
func init(game):
 g=game
 for sign1 in [-1.,1.]:
  var mitten=MeshInstance3D.new()
  mitten.mesh=preload("res://held.gd").body_mesh(4)
  var m=ShaderMaterial.new()
  m.shader=PALM
  m.set_shader_parameter("grain",g.mat.get_shader_parameter("grain"))
  m.set_shader_parameter("nap",g.nap_texture)
  m.set_shader_parameter("hand",sign1)
  mitten.material_override=m
  mitten.custom_aabb=AABB(Vector3(-.63,-.72,-.45),Vector3(1.26,1.45,.96))
  mitten.ignore_occlusion_culling=true
  mitten.visible=false
  add_child(mitten)
  hands.append(mitten)
 return self
func busy():
 return id>=0
func hint():
 if busy():g.say("先用右键把"+g.family.NAMES[id]+"放下吧")
 return busy()
func toggle():
 if busy():
  put_down()
  return
 if g.is_seated:
  g.say("按 E 站起来，再抱她吧")
  return
 var j=g.family.aim()
 if j<0:
  g.say("走近一点，瞄准肥鱼按右键")
  return
 take(j)
func in_arms(f,held):
 # The vertex shader brings the doll into the first-person depth range.
 # Its ordinary world-space bounds can be on the far side of a wall.
 f.obj.doll.ignore_occlusion_culling=held
 f.obj.head.ignore_occlusion_culling=held
func take(j):
 if busy() or g.house_mode or g.gallery or j<0 or j>=g.family.people.size():return false
 var fam=g.family
 var f=fam.people[j]
 if f.status in ["hop","down"]:
  g.say("等她站稳就可以抱啦")
  return false
 id=j
 in_arms(f,true)
 prior=f.obj.global_transform
 start_sit=f.sit
 start_rest=f.rest
 start_moving=f.motion
 start_blink=f.blink
 awake=f.status not in ["lying","sleep"] and f.rest<.57
 fam.life.interrupt(f)
 if fam.called==j:fam.called=-1
 f.status="held"
 f.station=""
 f.job="cuddle"
 f.pet=0.
 f.forced=false
 f.brought=false
 f.path.clear()
 f.next=""
 f.visit=false
 f.sleep_span=0.
 f.nudge=Vector3.ZERO
 f.avoid=Vector3.ZERO
 f.speed=0.
 f.waited=0.
 f.hesitate=0.
 f.give_way=0.
 f.side_map.clear()
 f.obj.hands.swap(0,true)
 age=0.
 progress=0.
 lowering=false
 theta=0.
 sway=0.
 goal_node=-1
 g.zoom=false
 g.focus_fish=-1
 g.interact=""
 g.notice_time=g.t
 if awake:
  fam.needs.touch(j)
  if g.sound:g.sound.reaction(j,"lift",true)
 elif g.sound:g.sound.ordinary("cloth",null,.52)
 update(0.)
 return true
func pet():
 if !busy() or lowering:return
 if !awake:
  g.say(g.family.NAMES[id]+" 睡得正香")
  if g.sound:g.sound.ordinary("cloth",null,.32)
  return
 g.family.pet(id)
func safe_position(j,p):
 var fam=g.family
 if !fam.clearance(p):return false
 for other in fam.people:
  if other.id==j:continue
  var clearance=.437*(fam.HEIGHT[j]+fam.HEIGHT[other.id])
  if absf(other.actual.y-p.y)<.49 and p.distance_to(other.actual)<clearance+.065:return false
  if other.status=="walk" and other.path.size() and p.distance_to(fam.nav.get_point_position(other.path[0]))<clearance+.09:return false
  if p.distance_to(fam.nav.get_point_position(other.goal))<clearance:return false
 return true
func target():
 if g.plane==2:return -1
 var fam=g.family
 var origin=Vector3(g.pos.x,g.floor_y,g.pos.z)
 var forward=Vector3(-sin(g.yaw),0.,-cos(g.yaw))
 var best=INF
 var chosen=-1
 var want=.946 if g.hold_low else 1.192
 for node in fam.nav.get_point_ids():
  if node in fam.stairs:continue
  var p=fam.nav.get_point_position(node)
  if absf(p.y-g.floor_y)>.04:continue
  var d=p-origin
  var distance=d.length()
  if distance<.668 or distance>1.823:continue
  var facing=d.dot(forward)/distance
  if facing<-.074:continue
  var score=absf(distance-want)+(.985-facing)*1.25
  score+=1.24*(1.-smoothstep(.245,.671,absf(p.z-2.56)))
  if score>=best:continue
  if !g.clear_to(p+Vector3.UP*.195) or !safe_position(id,p):continue
  best=score
  chosen=node
 return chosen
func put_down():
 if lowering or !busy():return false
 goal_node=target()
 if goal_node<0:
  g.say("走出楼梯再放下吧" if g.plane==2 else "前面放不下，转向空地试试")
  return false
 var p=g.family.nav.get_point_position(goal_node)
 p.y+=g.family.surface_at(p.x,p.z,p.y>2.)
 var yaw=atan2(g.pos.x-p.x,g.pos.z-p.z)
 var size=g.family.HEIGHT[id]
 land=Transform3D(Basis(Vector3.UP,yaw).scaled_local(Vector3.ONE*size),p)
 lowering=true
 if g.sound:g.sound.ordinary("cloth",null,.593)
 return true
func release(f):
 in_arms(f,false)
 var fam=g.family
 f.obj.global_transform=land
 f.obj.fabric.set_shader_parameter("hug",0.)
 f.obj.fabric.set_shader_parameter("front",0.)
 f.obj.fabric.set_shader_parameter("dream",0.)
 f.obj.fabric.set_shader_parameter("joy",0.)
 f.at=goal_node
 f.goal=goal_node
 f.pos=fam.nav.get_point_position(goal_node)
 f.actual=land.origin
 f.target_yaw=f.obj.rotation.y
 f.footing=land.origin.y
 f.look=4.1
 f.pet=0.
 f.job="idle"
 f.status="idle"
 f.left=4.8
 f.sit=0.
 f.rest=0.
 f.blink=0.
 f.tilt=0.
 f.motion=0.
 f.proposal=fam.life.elapsed+65.
 f.nudge=Vector3.ZERO
 f.solo_due=fam.life.elapsed+17.
 f.turn_back=0.
 fam.chat.forget_line(id)
 for hand in hands:hand.visible=false
 id=-1
 progress=0.
 lowering=false
 goal_node=-1
 fam.animate(f,0.)
 fam.cast_floor_shadows()
func update(dt):
 if !busy():return
 var fam=g.family
 var f=fam.people[id]
 age+=dt
 progress=move_toward(progress,0. if lowering else 1.,dt/(LOWER if lowering else LIFT))
 if lowering and progress<=.000001:
  if !safe_position(id,land.origin):
   var next=target()
   if next<0:
    lowering=false
    prior=land
    start_sit=0.
    start_rest=0.
    g.say("有肥鱼经过，换块空地放下吧")
    return
   goal_node=next
   var place=fam.nav.get_point_position(goal_node)
   place.y+=fam.surface_at(place.x,place.z,place.y>2.)
   land.origin=place
  release(f)
  return
 var k=fam.KINDS[id]
 var height=fam.HEIGHT[id]
 var size=Vector3.ONE*height
 var a=smoothstep(0.,1.,progress)
 var forward=smoothstep(.22,.746,progress)
 var span=minf(.505,FRACTION[k]*pow(height/STANDARD[k],.64))
 var deep=height/span
 # The rig follows the vertical field of view so zooming keeps the road visible.
 var d=deep/(2.*tan(deg_to_rad(g.lens.fov)*.5))
 var pace=minf(1.,g.vel.length()*.572)
 sway=lerpf(sway,pace,1.-exp(-dt*6.25))
 var rock=sin(age*1.99+float(id)*.347)
 var happy=(1.-smoothstep(1.86,2.89,age))*smoothstep(.04,.5,age)
 var pet=smoothstep(.03,.41,f.pet)
 var calm=[.051,.107,.032,.072][k]+.014*rock
 if age>3.12:
  var tick=fmod(age-3.12,4.483+float(id%4)*.253)
  calm=lerpf(calm,1.,1.-smoothstep(.016,.16,absf(tick-1.87)))
 var focus=clampf(maxf(maxf(pet,happy),calm),0.,1.)
 f.blink=lerpf(0. if lowering else start_blink,focus if awake else 1.,smoothstep(.0,.624,progress))
 f.rest=lerpf(0. if lowering else start_rest,0.,a)
 f.sit=lerpf(0. if lowering else start_sit,1.,a)
 f.motion=lerpf(0. if lowering else start_moving,0.,a)
 var bob=sin(age*2.424+f.phase*.096)
 var roll=.018*rock+sway*.021*cos(g.walk_phase)+.044*happy
 var tilt=-.317-.014*bob
 var wish=Vector3(.009*rock+.021*sway*sin(g.walk_phase),-.22*deep+.005*bob+.009*sway*sin(g.walk_phase*2.)+.011*happy,-d)
 wish.y-=deep*maxf(0.,.439-span)*.317
 wish.y+=deep*smoothstep(.471,.504,span)*.018
 var frame=g.lens.global_basis*Basis.from_euler(Vector3(tilt,.025*rock,roll))
 var goal=g.lens.to_global(wish)-frame*Vector3(0.,.45*height,.089*height)
 var center=Transform3D(frame.scaled_local(size),goal)
 var from_pose=land if lowering else prior
 var pose=from_pose.interpolate_with(center,a)
 pose.origin.y+=sin(a*PI)*.089
 f.obj.global_transform=pose
 f.actual=pose.origin
 f.pos=f.actual
 face_center=f.obj.to_global(Vector3(0.,.479,.223))
 top=f.obj.to_global(Vector3(.0,.958,.011))
 var m=f.obj.fabric
 m.set_shader_parameter("hug",a)
 m.set_shader_parameter("front",forward)
 m.set_shader_parameter("step_weight",f.motion)
 m.set_shader_parameter("sit",f.sit)
 m.set_shader_parameter("rest",f.rest)
 m.set_shader_parameter("blink",f.blink)
 m.set_shader_parameter("joy",a if awake else 0.)
 m.set_shader_parameter("dream",0. if awake else (1. if !lowering else a))
 # Align the rigid face with the eye-to-camera ray, also while zooming.
 var rel=Vector3(.0,[.564,.511,.56,.515][k]-[.072,.041,.061,.072][k]-.45,[.2476,.2637,.2103,.2504][k]-.089)
 var at=wish+Basis(Vector3.RIGHT,tilt)*(rel*height)
 var pitch_to_owner=atan2(at.y,-at.z)
 var pitch_local=clampf(pitch_to_owner-tilt-.004+.012*bob+.02*pet,-.123,.173)
 m.set_shader_parameter("tilt",lerpf(0. if lowering else f.tilt,pitch_local,a))
 m.set_shader_parameter("swing",.33*rock)
 m.set_shader_parameter("breath",.66*bob)
 m.set_shader_parameter("level",g.light_level*.71+g.lamps_value()*.29)
 # The player's hand size remains near constant even with the smallest baby.
 var grip=smoothstep(.126,.529,progress)
 var reach=smoothstep(.016,.464,progress)
 var factor=clampf(.499/height,.819,1.278)
 for i in 2:
  var hand=hands[i]
  var sign1=-1. if i==0 else 1.
  hand.visible=progress>.014
  # Extend full-size forearms from below the viewport. Use the owner's
  # orientation throughout the catch, even when the doll starts facing away.
  var offset=Vector3((PALM_X[k]+.051*(factor-1.)+.049*(1.-grip))*sign1,PALM_Y[k]-.036*(1.-grip)-.03*(factor-1.),PALM_Z[k])
  var basis=frame*Basis.from_euler(Vector3(-.216,.0,(.49+.076*(1.-grip))*sign1))
  var target_hand=g.lens.to_local(pose.origin+frame*offset*height)
  var near_depth=minf(-.366,target_hand.z)
  var half=-near_depth*tan(deg_to_rad(g.lens.fov)*.5)
  var rim=Vector3(sign1*(.205+.172*half),-half-.162,near_depth)
  var wrist=rim.lerp(target_hand,reach)
  hand.global_transform=Transform3D(basis.scaled_local(Vector3.ONE*height*factor),g.lens.to_global(wrist))
  hand.material_override.set_shader_parameter("front",forward)
  hand.material_override.set_shader_parameter("grip",grip)
  hand.material_override.set_shader_parameter("lamp",g.light_level*.68+g.lamps_value()*.32)
