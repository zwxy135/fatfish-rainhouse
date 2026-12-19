extends Node3D
const PAINT=preload("res://artcanvas.gdshader")
var main
var atelier
var sheets=[]
var wall=[]
var canvas
var brush=Node3D.new()
var tools=[]
var board=Transform3D.IDENTITY
var pinned=[]
var visible_id=""
var last_ready=false
var last_light=Vector2(-2.,-2.)
var last_cut=false
var brush_grip=Vector3.ZERO
var brush_tip=Vector3.ZERO
func init(manager):
 atelier=manager
 main=manager.g
 var mount=Transform3D(Basis(Vector3.UP,deg_to_rad(-17.5)),Vector3(13.26,0.,-.238))
 board=mount*Transform3D(Basis(Vector3.RIGHT,deg_to_rad(-8.)),Vector3(0.,.937,.091))*Transform3D(Basis.IDENTITY,Vector3(0,0,.0388))
 canvas=paper(board,.992)
 for j in 3:
  var at=Vector3(15.554,1.649+[.051,-.052,.083][j],.194+(j-1)*1.127)
  wall.append(paper(Transform3D(Basis(Vector3.UP,-PI*.5),at),.824))
 add_child(brush)
 brush.name="Paintbrush"
 brush.visible=false
 section(-.048,.315,.012,.009,"b06835")
 section(-.052,-.035,.004,.012,"d9974d")
 section(.31,.348,.011,.015,"deb172")
 section(.34,.362,.017,.016,"f3c976")
 section(.36,.394,.014,.017,"54302c")
 section(.394,.42,.017,.002,"345b97")
 lighting()
 refresh()
func paper(p,side):
 var node=MeshInstance3D.new()
 node.transform=p
 var surface=QuadMesh.new()
 surface.size=Vector2.ONE*side
 surface.subdivide_width=18
 surface.subdivide_depth=16
 node.mesh=surface
 node.material_override=ShaderMaterial.new()
 node.material_override.shader=PAINT
 node.material_override.set_shader_parameter("pigment",Color.WHITE)
 node.visible=false
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 sheets.append(node)
 add_child(node)
 return node
func section(lo,hi,r0,r1,shade):
 var part=MeshInstance3D.new()
 var shape=CylinderMesh.new()
 shape.bottom_radius=r0
 shape.top_radius=r1
 shape.height=hi-lo
 shape.radial_segments=18
 shape.rings=1
 part.mesh=shape
 part.position.y=(hi+lo)*.5-.42
 part.material_override=ShaderMaterial.new()
 part.material_override.shader=PAINT
 part.material_override.set_shader_parameter("tool",true)
 part.material_override.set_shader_parameter("pigment",Color(shade))
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 tools.append(part)
 brush.add_child(part)
func lighting():
 var level=Vector2(main.light_level,main.lamps_value())
 var cut=main.is_cutaway
 if last_light.is_equal_approx(level) and cut==last_cut:return
 for s in sheets+tools:
  s.material_override.set_shader_parameter("lights",level)
  s.material_override.set_shader_parameter("showcase",cut)
  s.extra_cull_margin=16. if cut else 0.
 last_light=level
 last_cut=cut
func set_pic(node,p,ratio):
 node.visible=!p.is_empty()
 if !node.visible:return
 var m=node.material_override
 var img=atelier.book.view(p)
 m.set_shader_parameter("picture",img)
 m.set_shader_parameter("has_image",img!=null)
 m.set_shader_parameter("progress",ratio)
 m.set_shader_parameter("seed",float(int(p.seed)%83))
func refresh():
 pinned.clear()
 for p in atelier.book.works+atelier.book.samples:
  if p.finished and p.state=="ready" and atelier.book.view(p):
   pinned.append(p)
   if pinned.size()==3:break
 for j in 3:set_pic(wall[j],pinned[j] if j<pinned.size() else {},1.)
 visible_id=""
 update_paper()
func update_paper():
 var p=atelier.current
 if p.is_empty():
  for pending in atelier.book.works:
   if !pending.finished:
    p=pending
    break
 if p.is_empty() and !pinned.is_empty():p=pinned[0]
 if p.is_empty():
  canvas.visible=false
  visible_id=""
  return
 var ratio=clampf(float(p.elapsed)/p.duration,0.,1.)
 if visible_id!=p.id or last_ready!=(p.state=="ready"):
  set_pic(canvas,p,ratio)
  visible_id=p.id
  last_ready=p.state=="ready"
  tools.back().material_override.set_shader_parameter("pigment",Color(atelier.mind.colors(p)[int(p.seed)%3]))
 else:canvas.material_override.set_shader_parameter("progress",ratio)
func animate():
 var p=atelier.current
 brush.visible=false
 if p.is_empty():return
 var f=main.family.people[p.author]
 if f.status!="sit" or f.job!="paint" or f.sit<.87 or absf(angle_difference(f.obj.rotation.y,f.target_yaw))>.44:return
 var k=f.obj.kind
 var t=float(p.elapsed)
 # Static paws. Keep the handle just forward of the sleeve, never through the chin.
 var hand=Vector3([.161,.111,.173,.112][k],[.254,.291,.226,.281][k],[.288,.324,.246,.298][k])
 var grip=f.obj.to_global(hand)
 var cycle=fmod(t,7.41)
 var lift=smoothstep(5.42,6.28,cycle)*(1.-smoothstep(6.31,7.41,cycle))
 var reach=board.affine_inverse()*grip
 var x=reach.x-.039+.074*sin(t*2.446)+.034*sin(t*.686)
 var y=reach.y+.216+.038*cos(t*3.64)+.024*sin(t*.99)+.021*lift
 var z=.0016+lift*.038
 var tip=board*Vector3(clampf(x,-.379,.21),clampf(y,-.36,.39),z)
 var shaft=tip-grip
 var direction=shaft.normalized()
 var right=direction.cross(board.basis.x).normalized()
 var rotation=Basis(right,direction,right.cross(direction))
 # Use the same brush length for a whole sitting. The paint end is pinned to
 # the canvas while a little of the wooden handle slides between the paws.
 var neutral=main.family.stops["easel"][3]+Basis(Vector3.UP,f.target_yaw)*(hand*f.obj.scale.x)
 var gap=(board.affine_inverse()*neutral).z
 var length_scale=(sqrt(gap*gap+.223*.223)+.023)/.472
 brush.transform=Transform3D(rotation.scaled_local(Vector3.ONE*length_scale),tip)
 brush_grip=grip
 brush_tip=tip
 brush.visible=true
