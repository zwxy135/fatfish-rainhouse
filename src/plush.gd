extends Node3D
static var cached={}
static var shader=preload("res://plush.gdshader")
var fabric=ShaderMaterial.new()
var doll=MeshInstance3D.new()
var head=MeshInstance3D.new()
var kind=0
var hands
static var heads=[]
const DOLLS=["res://fish0","res://fish1","res://fish2","res://fish3"]
static func canonical(k):
 if (k is int or k is float) and k>=0 and k<DOLLS.size() and k==int(k):return int(k)
 return 0
static func part(file):
 var nv=file.get_32()
 var ni=file.get_32()
 var a=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=file.get_buffer(12*nv).to_vector3_array()
 a[Mesh.ARRAY_NORMAL]=file.get_buffer(12*nv).to_vector3_array()
 a[Mesh.ARRAY_TEX_UV]=file.get_buffer(8*nv).to_vector2_array()
 a[Mesh.ARRAY_INDEX]=file.get_buffer(4*ni).to_int32_array()
 a[Mesh.ARRAY_CUSTOM0]=file.get_buffer(4*nv)
 a[Mesh.ARRAY_CUSTOM1]=file.get_buffer(16*nv).to_float32_array()
 a[Mesh.ARRAY_CUSTOM2]=file.get_buffer(4*nv)
 assert(a[Mesh.ARRAY_CUSTOM2].size()==nv*4)
 var mesh=ArrayMesh.new()
 var fmt=(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},fmt)
 return mesh
func init(k,grain):
 kind=canonical(k)
 var key=DOLLS[kind]
 if !cached.has(kind):
  var file=FileAccess.open("res://joint%d.dat"%kind,FileAccess.READ)
  var sig=file.get_buffer(4).get_string_from_ascii()
  var id=file.get_32()
  assert(sig=="RIG1" and id==kind)
  var hinge=Vector2(file.get_float(),file.get_float())
  var mesh=part(file)
  var skull=part(file)
  assert(file.get_position()==file.get_length())
  file.close()
  var img=Image.new()
  var result=img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(key+".texdata"))
  assert(result==OK)
  if img.get_format()!=Image.FORMAT_RGBA8:img.convert(Image.FORMAT_RGBA8)
  img.generate_mipmaps()
  cached[kind]=[mesh,ImageTexture.create_from_image(img),skull,hinge]
 if heads.is_empty():heads=JSON.parse_string(FileAccess.get_file_as_string("res://landmarks.json"))
 fabric.shader=shader
 for k0 in ["shell","eye","mouth","span"]:
  var a1=heads[kind][k0]
  fabric.set_shader_parameter(k0,Vector4(a1[0],a1[1],a1[2],a1[3]))
 fabric.set_shader_parameter("grain",grain)
 fabric.set_shader_parameter("bodytype",float(kind))
 fabric.set_shader_parameter("textile",cached[kind][1])
 fabric.set_shader_parameter("hinge",cached[kind][3])
 doll.mesh=cached[kind][0]
 head.mesh=cached[kind][2]
 head.name="Head"
 doll.name="Body"
 for piece in [doll,head]:
  piece.material_override=fabric
  piece.custom_aabb=AABB(Vector3(-.65,-.24,-.68),Vector3(1.3,1.5,1.4))
  add_child(piece)
 return self
