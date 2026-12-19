extends MeshInstance3D
# One mesh per resident, in the same local coordinate frame as her pose.
const ITEMS=["","book","bun","pad","mitten"]
const LABELS=["空手","绘本","包子","手柄"]
static var models={}
static var grips={}
static var shader=preload("res://held.gdshader")
var mat=ShaderMaterial.new()
var item=0
var owner_doll
var game
var timer=0.
var amount=0.
var source=Vector3.ZERO
var source_size=1.
var source_angle=Basis.IDENTITY
var pickup=false
var tag=""
var current_slot=-1
var offset=Vector3.ZERO
var frame=Basis.IDENTITY
var k=0.
static func body_mesh(i):
 if models.has(i):return models[i]
 var file=FileAccess.open("res://toy_"+ITEMS[i]+".dat",FileAccess.READ)
 var nv=file.get_32()
 var ni=file.get_32()
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=file.get_buffer(12*nv).to_vector3_array()
 arrays[Mesh.ARRAY_NORMAL]=file.get_buffer(12*nv).to_vector3_array()
 var data=file.get_buffer(nv*4)
 var colors=PackedColorArray()
 colors.resize(nv)
 for j in nv:colors[j]=Color8(data[j*4],data[j*4+1],data[j*4+2],data[j*4+3])
 arrays[Mesh.ARRAY_COLOR]=colors
 arrays[Mesh.ARRAY_INDEX]=file.get_buffer(4*ni).to_int32_array()
 var model=ArrayMesh.new()
 model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 models[i]=model
 return model
func init(g,doll=null):
 game=g
 owner_doll=doll
 if grips.is_empty():grips=JSON.parse_string(FileAccess.get_file_as_string("res://grips.json"))
 mat.shader=shader
 mat.set_shader_parameter("grain",g.mat.get_shader_parameter("grain"))
 mat.set_shader_parameter("inside_light",g.indoor)
 material_override=mat
 custom_aabb=AABB(Vector3(-.58,-.1,-.37),Vector3(1.16,1.27,1.5))
 visible=false
 return self
func illuminate():
 mat.set_shader_parameter("soft_light",game.soft)
 mat.set_shader_parameter("circuits",Vector2(game.light_level,game.lamps_value()))
 var small=game.is_cutaway and owner_doll!=null
 mat.set_shader_parameter("showcase",small)
 extra_cull_margin=16. if small else 0.
func place_at(p,b,size):
 offset=p
 frame=b
 k=size
 mat.set_shader_parameter("place",p)
 mat.set_shader_parameter("turn",b)
 mat.set_shader_parameter("size_k",size)
func swap(next,instant=false):
 if owner_doll:owner_doll.fabric.set_shader_parameter("hands_full",1. if next>0 else 0.)
 if next==item and !instant:return
 item=next
 timer=.91 if instant else .0
 pickup=false
 visible=item>0
 if item:
  mesh=body_mesh(item)
  illuminate()
func adjust(f,dt):
 if item==0:return
 timer+=dt
 var cfg=grips[ITEMS[item]][owner_doll.kind]
 var sit=smoothstep(0.,1.,f.sit)
 var rocking=f.motion*sin(f.phase)
 var roll=.052*rocking+.006*sin(f.clock*2.88)
 var bob=.007*(1.-cos(f.phase*2.))*f.motion
 var base=Vector3(cfg[0]+.014*rocking,cfg[1]+bob+.004*sin(f.clock*2.88),cfg[2])
 var pitch=float(cfg[3])
 var spin=0.
 var size_factor=cfg[4]
 var deep=[.005,.019,.007,.01][owner_doll.kind]
 base.y-=[.046,.022,.036,.034][owner_doll.kind]*sit
 base.z+=deep*sit
 if item==2:base.z-=.011*sit
 if item==1:
  pitch+=.032*sin(f.clock*1.68)
 elif item==2:
  if f.get("job","")=="eat":
   var bite=smoothstep(0.,1.,.5-.5*cos(f.clock*2.87))
   var target=[.471,.411,.476,.428][owner_doll.kind]
   base.y=lerpf(base.y,target-.058*sit,bite*.817)
   base.x*=1.-.87*bite
   base.z+=.059*bite
   var portion=clampf(f.left/7.,0.,1.)
   size_factor*=.59+.41*portion
   if f.left<1.:size_factor*=smoothstep(.035,.713,f.left)
  if f.status=="walk":base.z+=.013
 elif item==3:
  roll+=.057*sin(f.clock*4.1)+.027*cos(f.clock*7.31)
  pitch+=.076*sin(f.clock*3.46)
  # Local +Y is the shoulder edge. Aim that forward, handles toward the
  # body (-Z) and the button surface up and back toward the player doll.
  spin=PI+.031*sin(f.clock*3.11)
 var angle=Basis.from_euler(Vector3(pitch,spin,roll))
 if pickup and timer<.79 and !game.is_cutaway:
  var t=smoothstep(0.,.79,timer)
  var dock=owner_doll.to_local(source)
  var grip_end=base
  # A short arc leaves the shelf before descending to the paws.
  var corner=Vector3(base.x,maxf(dock.y,base.y)+(.47 if item==1 else .345),maxf(.68,base.z+.217))
  base=dock.lerp(corner,t).lerp(corner.lerp(base,t),t)
  if item==2:
   # Clear the round chin first. Move in toward the paws only once the
   # bottom of the bun is below the mouth (especially the shorter bodies).
   var throat=smoothstep(.002,.088,base.y-grip_end.y)
   var guard=grip_end.z+throat*[.092,.136,.084,.149][owner_doll.kind]
   base.z=maxf(base.z,guard)
  var rel=owner_doll.global_basis.orthonormalized().inverse()*source_angle
  angle=rel.slerp(angle,smoothstep(.076,.92,t))
  size_factor=lerpf(source_size/owner_doll.scale.x,size_factor,smoothstep(.0,.76,t))
 else:
  size_factor*=smoothstep(.0,.279,timer)
 place_at(base,angle,size_factor)
 illuminate()
