extends Node3D
# One shoreline, physically behind all three windows. Layer 2 has no indoor
# actors. Its single panorama camera is used only for the toy-house overview.
const SHORE=preload("res://shore.gdshader")
const SKIES=preload("res://back_sky.gdshader")
const POOL=preload("res://water.gdshader")
const AIR=preload("res://precip.gdshader")
const MODES=[Vector4(1,0,0,0),Vector4(0,1,0,0),Vector4(0,0,1,0),Vector4(0,0,0,1),Vector4.ZERO]
const OUTDOORS=2
var g
var materials=[]
var shapes=[]
var screen
var panorama
var precip
var weather=Vector4.ZERO
var chosen=0
var last_t=-1.
var last_map=-4.
var cut=false
var geometry_count=0
var faces=0
var day=0.
var night=0.
var loaded=false
var root
var cells=[]
var last_place=Vector3.INF
var last_pane=-2
var pending=-1
var tiled=false
var raw_shore=false
# Room boundaries at the common entrance to the corridor. The margin is
# inside the solid dividers, so an edge-on window stays visible.
const DOORS=[Vector2(-3.2,3.2),Vector2(1.67,9.5),Vector2(9.5,15.75)]
func read_mesh(key,block=null):
 var file=block if block else FileAccess.open("res://coast_"+key+".dat",FileAccess.READ)
 var n=file.get_32()
 var ni=file.get_32()
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=file.get_buffer(12*n).to_vector3_array()
 a[Mesh.ARRAY_NORMAL]=file.get_buffer(12*n).to_vector3_array()
 a[Mesh.ARRAY_CUSTOM0]=file.get_buffer(4*n)
 a[Mesh.ARRAY_CUSTOM1]=file.get_buffer(4*n)
 a[Mesh.ARRAY_INDEX]=file.get_buffer(4*ni).to_int32_array()
 if !block:assert(file.get_position()==file.get_length())
 var mesh=ArrayMesh.new()
 var bits=(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},bits)
 geometry_count+=n
 faces+=int(ni/3)
 return mesh
func create(shader,layer=0):
 var m=ShaderMaterial.new()
 m.shader=shader
 m.render_priority=layer
 materials.append(m)
 return m
func place(mesh,mat,id):
 var part=MeshInstance3D.new()
 part.name=id
 part.mesh=mesh
 part.material_override=mat
 part.layers=OUTDOORS
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(part)
 shapes.append(part)
 return part
func init(game):
 g=game
 if DisplayServer.get_name()=="headless":return
 loaded=true
 g.lens.far=277.
 root=Node3D.new()
 root.name="Lake"
 add_child(root)
 var scenery=create(SHORE)
 var image=create(SHORE)
 image.set_shader_parameter("mirrored",true)
 for m in [scenery,image]:
  m.set_shader_parameter("fibre",g.nap_texture)
  m.set_shader_parameter("noise_map",g.mat.get_shader_parameter("grain"))
 var spec=preload("res://needs.gd").json("res://lakeshore.json")
 raw_shore=g.test and "--raw-shore" in OS.get_cmdline_user_args()
 tiled=FileAccess.file_exists("res://shoreline_tiles.000.dat") or (FileAccess.file_exists("res://shoreline_tiles.dat") and !raw_shore)
 var stream=preload("res://mesh_stream.gd").open("res://shoreline_tiles.dat") if tiled else null
 if tiled:
  var header=stream.get_buffer(4).get_string_from_ascii()
  assert(header=="FFL1")
 for group in spec.groups:
  var amount=stream.get_32() if tiled else 1
  for page in amount:
   var mesh=read_mesh(group.key,stream)
   var margin=5.28 if group.key=="puffs" else .26
   for flipped in [false,true]:
    var geo=place(mesh,image if flipped else scenery,group.key+str(page)+("_reflection" if flipped else ""))
    if group.key=="skiff":geo.set_instance_shader_parameter("floating",true)
    geo.extra_cull_margin=margin
    var b=mesh.get_aabb()
    if flipped:
     b.position.y=2.*float(spec.water)-b.end.y
     geo.custom_aabb=b
    cells.append([geo,b.get_center(),b.size*.5+Vector3.ONE*margin])
 if stream:
  assert(stream.get_position()==stream.get_length())
  stream.close()
 var dome=QuadMesh.new()
 dome.size=Vector2.ONE*2.
 var sky=place(dome,create(SKIES,-123),"Cloudlight")
 sky.extra_cull_margin=502.
 var lake=PlaneMesh.new()
 lake.size=Vector2(103.,71.4)
 var water=place(lake,create(POOL,-89),"Ripple")
 water.position=Vector3(4.75,spec.water,-38.72)
 var flurry=MultiMesh.new()
 flurry.transform_format=MultiMesh.TRANSFORM_3D
 var drop=QuadMesh.new()
 drop.size=Vector2.ONE*2.
 flurry.mesh=drop
 flurry.instance_count=2314
 for i in flurry.instance_count:flurry.set_instance_transform(i,Transform3D.IDENTITY)
 flurry.custom_aabb=AABB(Vector3(-16,-1,-36),Vector3(45,14,34))
 precip=MultiMeshInstance3D.new()
 precip.multimesh=flurry
 precip.layers=OUTDOORS
 precip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 precip.material_override=create(AIR,9)
 root.add_child(precip)
 g.rain.render_priority=61
 screen=SubViewport.new()
 screen.size=Vector2i(864,344)
 screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
 screen.world_3d=g.get_world_3d()
 screen.name="LakeThroughWindows"
 add_child(screen)
 panorama=Camera3D.new()
 panorama.cull_mask=OUTDOORS
 panorama.fov=39.
 panorama.near=.08
 panorama.far=277.
 panorama.position=Vector3(5.28,2.68,-4.086)
 screen.add_child(panorama)
 panorama.current=true
 g.rain.set_shader_parameter("panorama",screen.get_texture())
 apply(true)
func apply(instant=false):
 chosen=g.weather
 if instant:weather=MODES[chosen]
 last_map=-2.
 refresh(.0,true)
func refresh(dt,force=false):
 if !loaded:return
 var before=weather
 if chosen!=g.weather:chosen=g.weather
 var goal=MODES[chosen]
 weather=weather.lerp(goal,1.-exp(-3.73*dt))
 if (goal-weather).length()<.002:weather=goal
 var changed=before!=weather or force
 if changed:
  for m in materials:m.set_shader_parameter("climate",weather)
  g.rain.set_shader_parameter("climate",weather)
  precip.visible=weather.x+weather.z+weather.w>.002
  day=weather.y+.361*weather.x+.462*weather.w+.624*(1.-weather.x-weather.y-weather.z-weather.w)
  night=weather.z
  for mat in [g.mat,g.trim]:
   if mat:mat.set_shader_parameter("atmosphere",weather)
 if last_t!=g.t or force:
  for m in materials:m.set_shader_parameter("when",g.t)
  last_t=g.t
 var mask=!g.is_cutaway and can_see_lake()
 if g.is_cutaway and (!cut or force):select_tiles(-1)
 elif mask:select_tiles(pending)
 if g.lens.get_cull_mask_value(2)!=mask:g.lens.set_cull_mask_value(2,mask)
 if g.is_cutaway and (force or !cut or absf(g.t-last_map)>(.17 if changed else .488)):
  screen.render_target_update_mode=SubViewport.UPDATE_ONCE
  last_map=g.t
 cut=g.is_cutaway
func select_tiles(pane):
 if !tiled:return
 var p=g.lens.global_position
 if last_pane==pane and (pane<0 or p.distance_squared_to(last_place)<.0016):return
 last_pane=pane
 last_place=p
 if pane<0:
  for cell in cells:cell[0].visible=true
  return
 # Test every cell against the four side planes going through the opening.
 # This is in world coordinates, so turning the camera needs no rebinning.
 var w=g.layout.windows[pane]
 var dz=p.z-w[2]
 var extra=.21+(.06*(absf(p.x-w[0])+absf(p.y-w[1])+2.)/dz)
 var left=(w[0]-.5*w[3]-extra-p.x)/dz
 var right=(w[0]+.5*w[3]+extra-p.x)/dz
 var bottom=(w[1]-.5*w[4]-extra-p.y)/dz
 var top=(w[1]+.5*w[4]+extra-p.y)/dz
 for cell in cells:
  var d:Vector3=cell[1]-p
  var b:Vector3=cell[2]
  var on=d.x+b.x>=-d.z*left-absf(left)*b.z and d.x-b.x<=-d.z*right+absf(right)*b.z and d.y+b.y>=-d.z*bottom-absf(bottom)*b.z and d.y-b.y<=-d.z*top+absf(top)*b.z
  if cell[0].visible!=on:cell[0].visible=on
func can_see_lake():
 pending=-1
 var p=g.lens.global_position
 if p.z< -2.69:return true
 var planes=g.lens.get_frustum()
 var inside=p-g.lens.global_basis.z
 for i in g.layout.windows.size():
  var a=g.layout.windows[i]
  if !raw_shore:
   if (i==1 and p.y<3.03) or (i!=1 and p.y>3.39):continue
   var aperture=DOORS[i]
   var walk=maxf(p.z-2.254,0.)/(p.z-a[2])
   var l=lerpf(p.x,a[0]-.5*a[3]-.12,walk)
   var r=lerpf(p.x,a[0]+.5*a[3]+.12,walk)
   if r<aperture.x-.018 or l>aperture.y+.018:continue
  var center=Vector3(a[0],a[1],a[2])
  var half=Vector3(.5*a[3]+.062,.5*a[4]+.062,.072)
  var seen=true
  for side in planes:
   if signf(side.distance_to(inside))*side.distance_to(center)<-side.normal.abs().dot(half):
    seen=false
    break
  if seen:
   if pending>=0:
    pending=-1
    return true
   pending=i
 if pending<0:return false
 if p.z< -2.28:pending=-1
 return true
