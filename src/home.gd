extends Node3D
var mat=ShaderMaterial.new()
var trim
var mini_groups=[]
var rain=ShaderMaterial.new()
var coast
var solid_partition
var lens=Camera3D.new()
var groups={}
var panes=[]
var is_cutaway=false
var layout:Dictionary
var clockhands=[]
var test=false
var t=0.
var house_mode=false
var yaw=-.515
var pitch=-.095
var pos=Vector3(-1.746,1.46,1.954)
var stopped=false
var away=false
var background_clock=0
var ignore_pointer_until=0
var painting_busy=false
var display_policy=preload("res://display_policy.gd").new()
var focus_probe=false
var blocked_keys={}
var closing=false
const DB=preload("res://needs.gd")
const SESSION=preload("res://household.gd")
var save_root=""
var restored=false
var save_failed=false
var save_note=""
var save_note_until=0
var retry_save_after=0
var last_close_attempt=0
var next_auto=15.

var ui=CanvasLayer.new()
var note=Label.new()

# Local, linear-data material maps. The four original PNG byte streams
# remain unchanged in the package. See the third-party asset note.
var surface_detail=true
var nap_texture
var textile_channels={}
# Ambient field and broad lamp lobes are baked offline from the traversable house.
var indoor
var soft=true
var environment_light
func read_probes():
 var slices:Array[Image]=[]
 var chunk=780*28*8
 var source=FileAccess.open("res://lightgrid.dat",FileAccess.READ)
 if !source or source.get_length()!=31*chunk:
  push_error("Missing light field")
  return
 for i in 31:
  slices.append(Image.create_from_data(780,28,false,Image.FORMAT_RGBAH,source.get_buffer(chunk)))
 var volume=ImageTexture3D.new()
 if volume.create(Image.FORMAT_RGBAH,780,28,31,false,slices)==OK:indoor=volume
 else:push_error("Failed to create the light field")
 source.close()
func set_soft(value):
 soft=value and indoor!=null
 for m in [mat,trim]:
  if m:
   m.set_shader_parameter("inside_light",indoor)
   m.set_shader_parameter("soft_light",soft)
 if environment_light:
  environment_light.glow_intensity=.653 if soft else .857
  environment_light.glow_hdr_threshold=1.108 if soft else .984
  environment_light.glow_bloom=.028 if soft else .057
 if family:
  for d in family.people:on_doll(d.obj)
 if gallery:
  for d in gallery.row:on_doll(d.obj)
 sync_lights()
func lamps_value():
 var small=mat.get_shader_parameter("lamps")
 return 1. if small==null else float(small)
func sync_lights():
 if atelier and atelier.room:atelier.room.lighting()
 var state=Vector2(light_level,lamps_value())
 if family:
  for d in family.people:
   d.obj.fabric.set_shader_parameter("circuits",state)
   if coast:d.obj.fabric.set_shader_parameter("daylight",coast.day)
   if d.obj.hands and d.obj.hands.item:d.obj.hands.illuminate()
  if family.life:
   for rack in family.life.racks:
    if rack.node and rack.node.visible:rack.node.illuminate()
 if gallery:
  for d in gallery.row:d.obj.fabric.set_shader_parameter("circuits",state)
func read_micro(name,normal_map=false):
 var data=FileAccess.get_file_as_bytes("res://"+name+".texdata")
 var im=Image.new()
 var result=im.load_png_from_buffer(data)
 if result!=OK or im.get_size()!=Vector2i(2048,2048):
  push_error("Unable to load the surface map "+name)
  return null
 if normal_map:im.convert(Image.FORMAT_RGB8)
 else:im.convert(Image.FORMAT_R8)
 im.generate_mipmaps(false)
 return ImageTexture.create_from_image(im)
func surface_maps():
 for name in ["fabric_weave_height","fabric_weave_normal","fabric_pilling_fuzz","wood_grain_pores"]:
  var texture=read_micro(name,name=="fabric_weave_normal")
  textile_channels[name]=texture
  if texture:mat.set_shader_parameter(name,texture)
  else:surface_detail=false
 nap_texture=textile_channels.get("fabric_pilling_fuzz")
 mat.set_shader_parameter("surface_detail",surface_detail)
func on_doll(doll):
 if !doll.hands:
  var grip=load("res://held.gd").new()
  doll.add_child(grip)
  doll.hands=grip.init(self,doll)
 doll.fabric.set_shader_parameter("inside_light",indoor)
 doll.fabric.set_shader_parameter("soft_light",soft)
 if coast:doll.fabric.set_shader_parameter("daylight",coast.day)
 doll.fabric.set_shader_parameter("circuits",Vector2(light_level,lamps_value()))
 doll.fabric.set_shader_parameter("fabric_pilling_fuzz",nap_texture)
 doll.fabric.set_shader_parameter("surface_detail",surface_detail)
func set_detail(value):
 surface_detail=value and nap_texture!=null
 mat.set_shader_parameter("surface_detail",surface_detail)
 if trim:trim.set_shader_parameter("surface_detail",surface_detail)
 if family:
  for f in family.people:on_doll(f.obj)
 if gallery:
  for f in gallery.row:on_doll(f.obj)
func load_group(key):
 var file=preload("res://mesh_stream.gd").open("res://"+key+".dat")
 var nv=file.get_32()
 var ni=file.get_32()
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=file.get_buffer(12*nv).to_vector3_array()
 arrays[Mesh.ARRAY_NORMAL]=file.get_buffer(12*nv).to_vector3_array()
 var colors=file.get_buffer(4*nv)
 var palette=PackedColorArray()
 palette.resize(nv)
 for i in nv:
  palette[i]=Color8(colors[4*i],colors[4*i+1],colors[4*i+2],colors[4*i+3])
 arrays[Mesh.ARRAY_COLOR]=palette
 arrays[Mesh.ARRAY_CUSTOM0]=file.get_buffer(16*nv).to_float32_array()
 arrays[Mesh.ARRAY_INDEX]=file.get_buffer(4*ni).to_int32_array()
 assert(file.get_position()==file.get_length())
 var geo=ArrayMesh.new()
 geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
 var node=MeshInstance3D.new()
 node.mesh=geo
 node.material_override=mat
 add_child(node)
 groups[key]=node
 node.name=key
 var rooms=["living","kitchen","play","closet","study","sleep","nursery","bath","rest","dining","island","media","castle","whale","sofa","padset","dining_chair","side_chair","table_leg","studio"]
 node.set_instance_shader_parameter("section",rooms.find(key)+1)
func build():
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("101d34")
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_white=4.
 env.tonemap_exposure=1.06
 env.glow_enabled=true
 env.glow_intensity=.857
 env.glow_bloom=.057
 env.glow_hdr_threshold=.984
 env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
 var world=WorldEnvironment.new()
 environment_light=env
 world.environment=env
 add_child(world)
 var img=Image.create_from_data(512,512,false,Image.FORMAT_L8,FileAccess.get_file_as_bytes("res://fiber.dat"))
 img.generate_mipmaps()
 mat.shader=load("res://cloth.gdshader")
 mat.set_shader_parameter("grain",ImageTexture.create_from_image(img))
 surface_maps()
 read_probes()
 set_soft(true)
 rain.shader=load("res://rain.gdshader")
 layout=JSON.parse_string(FileAccess.get_file_as_string("res://house.json"))
 for key in layout.groups:
  load_group(key)
 if FileAccess.file_exists("res://overview.json"):
  trim=mat.duplicate()
  trim.set_shader_parameter("trim_only",true)
  mini_groups=JSON.parse_string(FileAccess.get_file_as_string("res://overview.json")).groups
  for key in mini_groups:
   load_group(key)
   groups[key].material_override=trim
   groups[key].visible=false
 for data in layout.windows:
  var glass=MeshInstance3D.new()
  glass.mesh=QuadMesh.new()
  glass.mesh.size=Vector2(data[3],data[4])
  glass.position=Vector3(data[0],data[1],data[2])
  glass.material_override=rain
  add_child(glass)
  panes.append(glass)
 for a in [0,1]:
  var parent=Node3D.new()
  parent.position=Vector3(2.673,2.075,-2.52+a*.008)
  add_child(parent)
  var hand=MeshInstance3D.new()
  hand.mesh=BoxMesh.new()
  hand.mesh.size=Vector3(.018-.006*a,.109+.061*a,.008)
  hand.position.y=hand.mesh.size.y*.5
  hand.material_override=StandardMaterial3D.new()
  hand.material_override.albedo_color=Color("583927")
  hand.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  parent.add_child(hand)
  clockhands.append(parent)
 add_child(lens)
 lens.near=.028
 lens.far=90.
 lens.current=true
 coast=preload("res://lakeshore.gd").new()
 add_child(coast)
 coast.init(self)
 if DisplayServer.get_name()!="headless" and !(test and "--no-occlusion" in OS.get_cmdline_user_args()):
  solid_partition=preload("res://room_occlusion.gd").new().install(self)
  get_viewport().use_occlusion_culling=true
var guest_mode=false
var roster
var in_roster=false
var in_album=false
var atelier
var carrier
func _ready():
 get_window().title="肥鱼幼儿园 · 湖畔画室   P11.1 · 开源版"
 var flags=OS.get_cmdline_user_args()
 if "--smoke" in flags or !FileAccess.file_exists("res://verify.gd"):
  if "--smoke" in flags:
   var restart=""
   if "--resume-check" in flags:
    var idx=flags.find("--resume-check")+1
    var leaf=flags[idx] if idx<flags.size() else ""
    if !RegEx.create_from_string("^playtest_[0-9]+_[0-9]+$").search(leaf):
     get_tree().quit(7)
     return
    restart="user://rain_checks/"+leaf+"/saves"
   var shots=ProjectSettings.globalize_path("user://rain_checks/playtest_"+str(OS.get_process_id())+"_"+str(int(Time.get_unix_time_from_system())))
   DirAccess.make_dir_recursive_absolute(shots)
   flags=PackedStringArray(["--smoke",shots])
   if restart!="":
    if !preload("res://upgrade.gd").prepare(restart,shots+"/saves"):
     get_tree().quit(8)
     return
    flags.append("--resume-check")
  elif "--bench" in flags:flags=PackedStringArray(["--bench","--uhd"] if "--uhd" in flags else ["--bench"])
  else:flags=PackedStringArray()
 test="--persist" in flags or "--stress" in flags or "--verify" in flags or "--bench" in flags or "--smoke" in flags
 if !test:
  save_root=DB.FOLDER
 elif "--smoke" in flags:
  save_root=flags[1].path_join("saves")
 elif "--write-probe" in flags and "--bench" in flags:
  save_root=ProjectSettings.globalize_path("res://../build/session/perf_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec()))
 elif "--persist" in flags:
  var idx=flags.find("--persist")+1
  var id=flags[idx] if idx<flags.size() else ""
  if !id.is_valid_identifier():
   get_tree().quit(2)
   return
  save_root=ProjectSettings.globalize_path("res://../build/session/"+id)
 if test and FileAccess.file_exists("res://verify.gd"):
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build"))
 if test:guest_mode="--crowd" in flags or "--smoke" in flags or "--bench" in flags
 else:guest_mode=DB.json(save_root+"/slot.json").get("twenty",true)==true
 if !test:weather=clampi(int(DB.json(save_root+"/weather.json").get("mode",0)),0,CLIMATES.size()-1)
 Engine.max_fps=90
 display_policy.start(self,flags)
 build()
 add_child(ui)
 ui.add_child(note)
 setup_controls()
 get_tree().auto_accept_quit=false
 get_window().close_requested.connect(close_home)
 if test:
  hud.visible=false
  t=3.6
  if "--persist" in flags:
   var lab=load("res://resume_check.gd").new()
   add_child(lab)
   lab.run(self,flags)
  elif "--stress" in flags:
   load("res://stress.gd").new().run(self)
  elif "--verify" in flags and guest_mode:
   load("res://crowd_check.gd").new().run(self,flags)
  elif "--verify" in flags:
   load("res://verify.gd").new().run(self)
  elif "--smoke" in flags or "--bench" in flags:
   var director=load("res://replay.gd").new()
   add_child(director)
   director.run(self,flags)
  return
 get_window().focus_exited.connect(window_focus.bind(false))
 get_window().focus_entered.connect(window_focus.bind(true))
 set_first()
 capture(false)
func prepare_cutaway(show):
 is_cutaway=show
 if solid_partition:get_viewport().use_occlusion_culling=!show
 if coast:coast.refresh(0.,true)
 if atelier and atelier.room:atelier.room.lighting()
 if family and family.life:family.life.refresh()
 mat.set_shader_parameter("showcase",show)
 rain.set_shader_parameter("showcase",show)
 for g in groups.values()+panes:
  g.extra_cull_margin=14. if show else 0.
 for key in mini_groups:groups[key].visible=show
 if groups.has("stair"):groups.stair.visible=!show or mini_groups.is_empty()
 if groups.has("bath_entry"):groups.bath_entry.visible=!show
 for h in clockhands:h.visible=!show
 if family:
  for f in family.people:
   if f.obj.hands:f.obj.hands.illuminate()
   f.obj.fabric.set_shader_parameter("showcase",show)
   f.obj.doll.extra_cull_margin=14. if show else 0.
   f.obj.head.extra_cull_margin=f.obj.doll.extra_cull_margin
func set_first():
 prepare_cutaway(false)
 groups.front.visible=true
 lens.projection=Camera3D.PROJECTION_PERSPECTIVE
 lens.fov=67
 lens.position=pos
 lens.rotation=Vector3(pitch,yaw,0)
func cut():
 if !is_cutaway:prepare_cutaway(true)
 groups.front.visible=false
 if full:
  lens.projection=Camera3D.PROJECTION_ORTHOGONAL
  lens.size=maxf(15.64,35.36*get_viewport().get_visible_rect().size.aspect()**-1.)/cut_scale
  lens.position=Vector3(cut_center.x,cut_center.y*1.698,31.)
  lens.rotation=Vector3.ZERO
  return
 lens.projection=Camera3D.PROJECTION_PERSPECTIVE
 lens.position=Vector3(0,1.834,10.78)
 lens.look_at(Vector3(0,1.45,0))
 lens.fov=28./cut_scale
 if !full and house_mode:
  lens.position+=Vector3(cut_center.x+3.5,cut_center.y-3.23,0)
func advance_house(delta):
 # Keep time independently of rendering when covered or minimized. Split
 # delayed frames into small steps for stairs, object pickup and hand-offs.
 var dt=delta
 if away:
  var now=Time.get_ticks_usec()
  if background_clock>0:dt=clampf((now-background_clock)*.000001,0.,2.)
  background_clock=now
 var overlay=help or mixing or in_roster
 if !stopped and (!overlay or away):
  if gallery:
   t+=dt
   gallery.move(minf(dt,.065))
  else:
   var remaining=dt if away else minf(dt,.065)
   while remaining>.000001:
    var part=minf(remaining,.05 if away else .065)
    t+=part
    drive(part)
    remaining-=part
 if atelier and (stopped or (overlay and !away) or gallery):atelier.refresh(0.)
 if save_root!="" and family:
  var db=family.needs
  var ok=true
  if db.writer.done():ok=db.finish_save()
  if atelier and atelier.book.writer.done():ok=atelier.book.finish_save() and ok
  if !ok:
   save_failed=true
   retry_save_after=Time.get_ticks_msec()+10000
   show_save("自动存档未完成，将重试。",4.)
  if db.age>=next_auto and Time.get_ticks_msec()>=retry_save_after:checkpoint(false,true)
 update_hud()
func _process(delta):
 if closing:return
 display_policy.sample(self)
 if !test or focus_probe:advance_house(delta)
 if coast:coast.refresh(delta)
 rain.set_shader_parameter("tick",t)
 mat.set_shader_parameter("time_s",t)
 var now=Time.get_time_dict_from_system()
 clockhands[0].rotation.z=-(now.hour+now.minute/60.)*PI/6.
 clockhands[1].rotation.z=-(now.minute+now.second/60.)*PI/30.
const RADIUS=.206
var body=Vector2.ZERO
var floor_y=0.0
var plane=0
var vel=Vector2.ZERO
var walk_phase=0.0
var hold_low=false
var is_seated=false
var saved_seat=Vector3.ZERO
var zoom=false
var family
var gallery
var focus_fish=-1
var simulate_input=false
var reveal=false
var show_names=false
const Plan=preload("res://map.gd")
var following=-1
var drag_start=Vector2.ZERO
var dragged=false
var tv_on=true
var hud
var help=false
var clean=false
var intro=true
var light_level=1.0
var lights_on=true
var small_on=true
const CLIMATES=["雨天","晴天","夜晚","雪天","雾天"]
var weather=0
var rainy:bool:
 get:return weather==0
 set(v):
  if v:choose_weather(0,false)
  elif weather==0:choose_weather(1,false)
func weather_name():
 return CLIMATES[weather]
func choose_weather(index,notify=true):
 weather=posmod(int(index),CLIMATES.size())
 if coast:coast.apply(false)
 if notify:say(weather_name())
 if !test and is_node_ready():
  var file=FileAccess.open(save_root+"/weather.json",FileAccess.WRITE)
  if file:
   file.store_string(JSON.stringify({"mode":weather}))
   file.close()
func step_weather(direction=1):
 choose_weather(weather+direction)

var interact=""
var item_pt=Vector3.ZERO
var notice=""
var notice_time=0.
var last_time=""
var start_marker=Vector2.ZERO
var boxes=[]
var sound
var floor_name="客厅"
var full=false
var sound_on=true
var mixing=false
var sound_panel
var sensitivity=.00212
var fov_base=67.
var bounds=Vector4(-3.165,-2.689,3.165,2.687)
var cut_center=Vector2(-.39,3.23)
var cut_scale=1.0
var cut_drag=false
var cut_rot=0.
var cut_tip=0.
func setup_controls():
 full=layout.has("house")
 if full:
  bounds=Vector4(-16.396,-2.682,15.64,4.478)
  pos=Vector3(-1.852,1.46,2.744)
  yaw=-.511
  pitch=-.331
 body=Vector2(pos.x,pos.z)
 start_marker=body
 for r in layout.coll:
  var center=Vector2(r[1],r[3])
  var half=Vector2(r[4],r[6])*.5
  boxes.append([center,half,r[7],r[2]-r[5]*.5,r[2]+r[5]*.5,r[0],half.length()+RADIUS])
 hud=load("res://hud.gd").new()
 hud.game=self
 ui.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 if full:
  family=load("res://residents.gd").new()
  add_child(family)
  family.init(self)
  carrier=load("res://cuddle.gd").new()
  add_child(carrier)
  carrier.init(self)
  roster=load("res://roster.gd").new().init(self)
  atelier=preload("res://atelier.gd").new()
  add_child(atelier)
  atelier.init(self)
  load_session()
 var args=OS.get_cmdline_user_args()
 if !test or "--smoke" in args or "--art-qa" in args or "--sounds" in args or "--bench" in args or "--walk-audio" in args or "--sound-capture" in args:
  sound=load("res://sound.gd").new()
  sound.home=self
  add_child(sound)
  sound_on=sound.enabled
  sound_panel=load("res://audio_panel.gd").new().init(self)
func update_cursor():
 if test:return
 var looking=!away and !stopped and !house_mode and !gallery and !in_album and !mixing and !in_roster and !help
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if looking else Input.MOUSE_MODE_VISIBLE
func refresh_rate():
 if test and !focus_probe and !display_policy.enabled:return
 var play_limit=0 if display_policy.sync_only else display_policy.active_cap
 Engine.max_fps=20 if away else (30 if stopped else play_limit)
 if test and display_policy.unlimited:Engine.max_fps=0
func capture(on):
 stopped=!on
 refresh_rate()
 if !on:
  vel=Vector2.ZERO
  cut_drag=false
  zoom=false
 if away:background_clock=Time.get_ticks_usec()
 update_cursor()
 if sound:sound.quiet=stopped
func window_focus(focused):
 if closing or away==(!focused):return
 away=!focused
 vel=Vector2.ZERO
 zoom=false
 cut_drag=false
 dragged=false
 if gallery:gallery.drag=false
 if sound_panel:sound_panel.drag=-1
 if away:
  for code in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_CTRL,KEY_SHIFT]:
   if Input.is_physical_key_pressed(code):blocked_keys[code]=true
 background_clock=Time.get_ticks_usec() if away else 0
 # Swallow only the focus click and initial cursor warp, not a pause key.
 ignore_pointer_until=Time.get_ticks_msec()+126 if focused else 0
 update_cursor()
 if focused and display_policy.enabled:display_policy.configure(self)
 refresh_rate()
func _notification(what):
 if (test and !focus_probe) or !is_node_ready():return
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:window_focus(false)
 elif what==NOTIFICATION_APPLICATION_FOCUS_IN and get_window().has_focus():window_focus(true)
func say(s):
 notice=s
 notice_time=t+2.5
func set_overview(state):
 house_mode=state
 cut_drag=false
 zoom=false
 following=-1
 if house_mode:
  cut_scale=1.
  cut_rot=0.
  cut_tip=0.
  cut_center=Vector2(-.39,3.23)
  cut()
 else:
  set_first()
 vel=Vector2.ZERO
 capture(true)
func _input(e):
 if closing or away or !is_node_ready() or (test and !simulate_input):return
 if e is InputEventMouse and Time.get_ticks_msec()<ignore_pointer_until:return
 if e is InputEventKey and !e.echo:
  blocked_keys.erase(e.physical_keycode)
  blocked_keys.erase(e.keycode)
 command(e)
func enter_atelier():
 if in_album:atelier.album.close()
 if is_seated:stand()
 intro=false
 help=false
 floor_y=0.
 plane=0
 hold_low=false
 body=Vector2(10.707,3.816)
 pos=Vector3(body.x,1.46,body.y)
 vel=Vector2.ZERO
 yaw=-.481
 pitch=-.117
 set_overview(false)
 update_name()
 find_items()
 say("画室")
func command(e):
 if away:return
 if e is InputEventKey and e.pressed and !e.echo and e.keycode==KEY_F12:
  if e.shift_pressed:display_policy.toggle()
  else:display_policy.cycle(self)
  return
 if e is InputEventKey and e.pressed and !e.echo and e.ctrl_pressed and e.keycode==KEY_S:
  blocked_keys[KEY_S]=true
  checkpoint(true)
  return
 if e is InputEventKey and e.pressed and !e.echo and !in_roster and !gallery:
  var one=e.keycode in [KEY_1,KEY_KP_1] or e.physical_keycode in [KEY_1,KEY_KP_1]
  if one and !e.alt_pressed and !e.ctrl_pressed and !e.meta_pressed:
   if !e.shift_pressed:
    if in_album:atelier.album.close()
    if mixing:sound_panel.close()
    help=false
    if intro:intro=false
    capture(stopped)
    update_hud()
    return
   if !mixing and !in_album and !stopped and !help and family:
    if carrier and carrier.hint():return
    if house_mode:watch(0)
    else:family.call_to(0)
    return
 if !gallery and !mixing and !in_roster and e is InputEventKey and e.pressed and !e.echo and e.keycode==KEY_F10:
  enter_atelier()
  return
 if in_album:
  atelier.album.input(e)
  return
 if !in_roster and !mixing and !gallery and !help and (stopped or house_mode) and e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and hud.weather_area.has_point(e.position):
  step_weather()
  return
 if atelier and !gallery and !in_roster and !mixing:
  var show_album=e is InputEventKey and e.keycode==KEY_F9 and !e.echo and e.pressed
  var cover=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and (stopped or house_mode) and !help and hud.art_area.has_point(e.position)
  if show_album or cover:
   atelier.album.open(-1,true)
   return
 if in_roster:
  roster.input(e)
  return
 if roster and !gallery and !mixing:
  var shortcut=e is InputEventKey and e.keycode==KEY_F8 and !e.echo and e.pressed
  var button=e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and (stopped or house_mode) and !help and hud.roster_area.has_point(e.position)
  if shortcut or button:
   roster.open()
   return
 if e is InputEventKey and e.keycode==KEY_Z:
  zoom=e.pressed and !stopped and !house_mode and !mixing and !help and !gallery and !in_roster
  return
 if mixing:
  sound_panel.input(e)
  return
 if e is InputEventKey and e.pressed and !e.echo and e.keycode in [KEY_F7,KEY_O] and sound:
  sound_panel.open()
  return
 if e is InputEventKey and e.pressed and !e.echo and e.keycode==KEY_M and sound:
  sound.mute(0)
  say("声音已开启" if sound_on else "已静音")
  return
 if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed and sound_panel and (stopped or house_mode) and !help and !gallery and hud.sound_area.has_point(e.position):
  sound_panel.open()
  return
 if e is InputEventKey and e.pressed and !e.echo and family:
  if e.keycode==KEY_B:
   family.chat.toggle_main()
   return
  if e.keycode==KEY_F6:
   family.chat.toggle_online()
   return
 if e is InputEventKey and e.pressed and !e.echo and e.keycode==KEY_F5 and !stopped:
  set_soft(!soft)
  say("光照  ·  柔光" if soft else "光照  ·  P7 原光")
  return
 if e is InputEventKey and e.pressed and !e.echo and e.keycode==KEY_F4 and !stopped:
  set_detail(!surface_detail)
  say("近看材质  ·  织纹与木纹" if surface_detail else "近看材质  ·  原版")
  return
 if gallery and !stopped:
  if !(e is InputEventKey and e.keycode==KEY_F11):
   gallery.input(e)
   return
 if e is InputEventKey and e.pressed and !e.echo:
  if e.keycode in [KEY_F3,KEY_V,KEY_F,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5] and carrier and carrier.hint():return
  match e.keycode:
   KEY_ESCAPE:
    if help:
     help=false
     update_cursor()
    elif house_mode and !stopped:set_overview(false)
    elif is_seated:stand()
    elif !intro:capture(stopped)
   KEY_F11:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
   KEY_F1,KEY_TAB:
    help=!help
    if help:vel=Vector2.ZERO
    update_cursor()
   KEY_F2:clean=!clean
   KEY_F3:
    if family and !gallery:
     gallery=load("res://gallery.gd").new()
     add_child(gallery)
     gallery.start(self)
   KEY_G:
    if house_mode:show_names=!show_names
    else:reveal=!reveal
   KEY_ENTER,KEY_SPACE:
    if stopped or house_mode:
     intro=false
     help=false
     if gallery:capture(true)
     else:set_overview(false)
   KEY_V:
    if gallery:return
    intro=false
    help=false
    set_overview(!house_mode)
   KEY_2,KEY_3,KEY_4,KEY_5:
    if family and !stopped and !help:
     if house_mode:watch(e.keycode-KEY_1)
     else:family.call_to(e.keycode-KEY_1)
   KEY_F:
    if family and !stopped and !house_mode:family.call_to(focus_fish if focus_fish>=0 else 0)
   KEY_R:
    if !stopped:reset_home()
   KEY_Q:
    if stopped and !intro:close_home()
   KEY_C:
    if !stopped and !house_mode:hold_low=!hold_low
   KEY_E:
    if !stopped and !house_mode and !help:use()
   KEY_L:
    if !stopped:lights_on=!lights_on
   KEY_N:step_weather(-1 if e.shift_pressed else 1)
   KEY_M:
    sound_on=!sound_on
    say("环境声已开启" if sound_on else "环境声已关闭")
   KEY_BRACKETLEFT,KEY_BRACKETRIGHT:
    sensitivity=clampf(sensitivity+(.00025 if e.keycode==KEY_BRACKETRIGHT else -.00025),.00065,.0046)
    say("鼠标灵敏度  %d%%"%roundi(100*sensitivity/.00212))
 if e is InputEventMouseMotion and !help and !stopped:
  if house_mode:
   if cut_drag and (dragged or e.position.distance_to(drag_start)>5.):
    dragged=true
    following=-1
    var pixel=lens.size/get_viewport().get_visible_rect().size.y
    cut_center+=Vector2(-e.relative.x,e.relative.y/Plan.Y)*pixel
    frame_house()
    cut()
  else:
   var k=sensitivity*(.55 if zoom else 1.)
   yaw=wrapf(yaw-e.relative.x*k,-PI,PI)
   pitch=clampf(pitch-e.relative.y*k,-1.49,1.45)
 if e is InputEventMouseButton:
  if (stopped or help) and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
   help=false
   intro=false
   capture(true)
  elif !stopped and house_mode:
   if e.button_index==MOUSE_BUTTON_LEFT:
    if e.pressed:
     cut_drag=true
     drag_start=e.position
     dragged=false
    elif cut_drag:
     cut_drag=false
     if !dragged:house_pick(e.position)
   if e.pressed and e.button_index==MOUSE_BUTTON_RIGHT:set_overview(false)
   if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    var area=get_viewport().get_visible_rect().size
    var relative=e.position-area*.5
    var initial=lens.size
    cut_scale=clampf(cut_scale*pow(1.19,1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1),1.,6.)
    cut()
    if following<0:
     cut_center+=Vector2(relative.x,-relative.y/Plan.Y)*(initial-lens.size)/area.y
     frame_house()
     cut()
  elif !stopped:
   if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed and !help and carrier:carrier.toggle()
   if e.button_index==MOUSE_BUTTON_LEFT and e.pressed:use()
func reset_home():
 if is_seated:stand()
 body=start_marker
 pos=Vector3(body.x,1.46,body.y)
 plane=0
 floor_y=0.
 hold_low=false
 pitch=-.331
 yaw=-.511
 vel=Vector2.ZERO
 set_overview(false)
 say("已回到客厅")
func stand():
 is_seated=false
 body=Vector2(saved_seat.x,saved_seat.z)
 pos=saved_seat
 set_first()
func use():
 if carrier and carrier.busy():
  carrier.pet()
  return
 if is_seated:
  stand()
  return
 if focus_fish>=0:
  family.pet(focus_fish)
  return
 if sound:
  if interact in ["tv","lamp","main"]:sound.ordinary("button",null,.479,2)
  if interact=="book":sound.ordinary("page",null,.68,2)
  if interact in ["toy","bed","seat"]:sound.ordinary("cloth",null,.559,2)
 match interact:
  "desk":atelier.album.open(-1,true)
  "easel":atelier.album.open()
  "art0","art1","art2":atelier.album.open(int(interact.right(1)))
  "seat":
   saved_seat=pos
   is_seated=true
   pos=Vector3(.36,1.164,-2.047)
   yaw=-PI
   pitch=-.122
   vel=Vector2.ZERO
   say("按 E 起身")
  "lamp":small_on=!small_on
  "rain":step_weather()
  "main":lights_on=!lights_on
  "leave":set_overview(true)
  "book":say("《雨天的鲸鱼》   ·   第  6  页")
  "fruit":say("果盘里还有十一颗青苹果")
  "toy":say("小鲸鱼正在打盹")
  "door":say("按 V 从屋外看这座小屋")
  "bed":say("小肥鱼的床铺")
  "tv":
   tv_on=!tv_on
   mat.set_shader_parameter("tv_on",tv_on)
   say("鲸鱼的星空" if tv_on else "电视已关闭")
func held_key(code):
 return !away and !blocked_keys.has(code) and Input.is_physical_key_pressed(code)
func keys(a,b):
 return float(held_key(a))-float(held_key(b))
func drive(dt):
 if family:family.update(dt)
 if house_mode and following>=0:center_on(following,dt)
 var speed=0.
 var low=hold_low or held_key(KEY_CTRL)
 if !away and !house_mode and !help and !in_album and !is_seated:
  var v=Vector2(keys(KEY_D,KEY_A),keys(KEY_S,KEY_W)).normalized().rotated(-yaw)
  var fast=held_key(KEY_SHIFT)
  vel=vel.move_toward(v*(1.17 if low else (3.765 if fast else 2.074)),dt*15.3)
  var past=body
  move_body(vel*dt)
  speed=body.distance_to(past)/dt
  var old_step=floor(walk_phase/PI)
  walk_phase+=speed*dt*(7.7 if low else 5.17)
  if sound and old_step<floor(walk_phase/PI):sound.step(speed,plane==2)
  var h=low_height() if low else 1.46
  pos.x=body.x
  pos.z=body.y
  pos.y=lerpf(pos.y,floor_y+h+.012*sin(walk_phase*2.)*minf(speed*.5,1.),1.-exp((-19. if low and h>.531 else -13.)*dt))
 if !house_mode:
  lens.position=pos
  lens.rotation=Vector3(pitch,yaw,0)
  lens.fov=lerpf(lens.fov,36. if zoom else fov_base,1.-exp(-12.*dt))
 var val=1.-exp(-6.*dt)
 light_level=lerpf(light_level,float(lights_on),val)
 mat.set_shader_parameter("pendants",light_level)
 mat.set_shader_parameter("lamps",lerpf(mat.get_shader_parameter("lamps") if mat.get_shader_parameter("lamps")!=null else 1.,float(small_on),val))
 if trim:
  trim.set_shader_parameter("pendants",.28+.72*light_level)
  trim.set_shader_parameter("lamps",mat.get_shader_parameter("lamps"))
 rain.set_shader_parameter("rain",float(rainy))
 rain.set_shader_parameter("light",light_level)
 sync_lights()
 if !house_mode:
  if carrier:carrier.update(dt)
  find_items()
  update_name()
func find_items():
 interact=""
 focus_fish=-1
 if carrier and carrier.busy():return
 if is_seated:
  interact="stand"
  return
 if family:
  focus_fish=family.aim()
  if focus_fish>=0:
   interact="pet"
   return
 # Inside the window-side desk area, a single click is enough. The
 # keyboard and mouse use the same action even when looking down at the top.
 if plane==0 and pos.x>=10.175 and pos.x<=14.546 and pos.z<-.753 and !house_mode:
  item_pt=Vector3(clampf(pos.x,10.31,14.33),.965,-1.962)
  if -lens.global_basis.z.dot(Vector3(0,0,-1))>-.12:
   interact="desk"
   return
 var best=.89
 for a in layout.actions:
  var pt=Vector3(a[1],a[2],a[3])
  var diff=pt-pos
  var dot=diff.normalized().dot(-lens.global_basis.z)
  if diff.length()<a[4] and dot>best and clear_to(pt):
   interact=a[0]
   item_pt=pt
   best=dot
func update_hud():
 if hud:hud.queue_redraw()
func low_height():
 var limit=.525
 if !family:return limit
 for f in family.people:
  if f.status=="held":continue
  var rel=f.actual.y-floor_y
  if rel<-.42 or rel>.535:continue
  var h=family.HEIGHT[f.id]
  var d=body.distance_to(Vector2(f.actual.x,f.actual.z))
  var near=1.-smoothstep(h*.266,h*.779,d)
  var safe=rel+h*(.991-.373*f.rest)+.094
  limit=maxf(limit,lerpf(.525,safe,near))
 return limit

func steer_kneeling(candidate):
 # Stay outside a toy if the camera is at its height. If the player
 # crouched on top of a plush, allow them to back away without a jump.
 if !family or plane==2 or !(hold_low or held_key(KEY_CTRL)):return candidate
 for f in family.people:
  if f.status=="held":continue
  if absf(f.actual.y-floor_y)>.381:continue
  var center=Vector2(f.actual.x,f.actual.z)
  var min_radius=.102+family.HEIGHT[f.id]*.392
  var a=candidate-center
  var d=a.length_squared()
  if d>=min_radius*min_radius:continue
  var old=body.distance_to(center)
  if d>=old*old:continue
  if d<.000001:return body
  candidate=center+a.normalized()*minf(old,min_radius)
 return candidate

func move_body(offset):
 var count=maxi(1,ceili(offset.length()/.054))
 for i in count:
  var q=steer_kneeling(body+offset/count)
  q.x=clampf(q.x,bounds.x+RADIUS,(9.396 if plane==1 else bounds.z)-RADIUS)
  q.y=clampf(q.y,bounds.y+RADIUS,bounds.w-RADIUS)
  for sweep in 3:
   var modified=false
   for a in boxes:
    if floor_y+.14>=a[4] or floor_y+1.57<=a[3]:continue
    var v:Vector2=q-a[0]
    if v.length_squared()>a[6]*a[6]:continue
    v=v.rotated(a[2])
    var half:Vector2=a[1]
    var d=v-v.clamp(-half,half)
    if d.length_squared()>=RADIUS*RADIUS-.0000001:continue
    if d.length_squared()<.00000001: q=body
    else:q+=(d.normalized()*RADIUS-d).rotated(-a[2])
    modified=true
   if !modified:break
  if full:q=stairs(q)
  body=q
func stairs(q):
 # The gallery borders both storeys, but each opens onto a different flight.
 if plane!=2:
  var west=plane==0
  var begin=-6.193 if west else -4.535
  var end=-5.303 if west else -3.675
  if q.y<2.39 and q.x>=begin and q.x<=end and body.y>=2.389:
   plane=2
  elif q.y<2.683 and q.x>-6.72 and q.x< -3.13:
   if body.y>2.39 or q.y>=2.39:
    if q.x<begin or q.x>end:q.y=maxf(2.688,q.y)
   elif q.x< -4.93:q.x=minf(q.x,-6.858)
   else:q.x=maxf(q.x,-2.995)
 if plane==2:
  q.x=clampf(q.x,-6.19,-3.674)
  q.y=maxf(q.y,-2.409)
  if q.y>-.775 and absf(q.x+4.925)<.39:
   if absf(body.x+4.925)<.39:q.y=-.776
   else:q.x=-4.925+.391*signf(body.x+4.925)
  var first=q.x< -4.925
  var f=clampf((2.39-q.y)/2.88,0.,1.)
  floor_y=1.6975*(f if first else (2.-f))
  if q.y>=2.39:
   plane=0 if first else 1
   floor_y=plane*3.395
 return q
func update_name():
 if !full:return
 if plane==2:
  floor_name="楼梯"
  return
 if plane==0 and body.x>=9.538:
  floor_name="画室"
  return
 if body.y>2.41 and (body.y>3.018 or absf(body.x)>3.07):
  floor_name="一楼通廊" if plane==0 else "二楼通廊"
  return
 var arr=[-13.76,-11.1,-6.65,-3.2,3.2,9.5] if plane==0 else [-10.83,-6.65,-3.2,1.67,9.5]
 var rooms=["休息角","洗手间","厨房","楼梯","客厅","游戏室"] if plane==0 else ["书房","更衣室","楼梯","繁育室","卧室"]
 for i in arr.size():
  if body.x<arr[i]:
   floor_name=rooms[i]
   return

func clear_to(pt):
 var origin=Vector2(pos.x,pos.z)
 var d=Vector2(pt.x,pt.z)-origin
 if absf(pt.y-pos.y)>2.12:return false
 for box in boxes:
  if box[4]<minf(pos.y,pt.y) or box[3]>maxf(pos.y,pt.y):continue
  if box[4]-box[3]<2.2:continue
  if origin.distance_to(box[0])>d.length()+box[6]:continue
  var p=(origin-box[0]).rotated(box[2])
  var b=d.rotated(box[2])
  var h=box[1]
  var inner=0.
  var outer=1.
  for axis in 2:
   if absf(b[axis])<.0001:
    if absf(p[axis])>h[axis]:outer=-1.
   else:
    var a=(-h[axis]-p[axis])/b[axis]
    var c=(h[axis]-p[axis])/b[axis]
    inner=maxf(inner,minf(a,c))
    outer=minf(outer,maxf(a,c))
  if inner<outer:return false
 return true


func frame_house():
 var size2=get_viewport().get_visible_rect().size
 var dx=maxf(.0,17.67-lens.size*size2.aspect()*.5)
 var dy=maxf(.0,7.984-lens.size*.5)/Plan.Y
 cut_center.x=clampf(cut_center.x,-.39-dx,-.39+dx)
 cut_center.y=clampf(cut_center.y,3.23-dy,3.23+dy)
func center_on(i,dt):
 var p=Plan.position_for(family.people[i].obj.position)
 var goal=Vector2(p.x,(p.y+.706)/Plan.Y)
 cut_center=cut_center.lerp(goal,1.-exp(-8.2*dt)) if dt>0. else goal
 frame_house()
 cut()
func watch(i):
 if i==following or i<0:
  following=-1
  cut_scale=1.
  cut_center=Vector2(-.39,3.23)
  cut()
  return
 following=i
 cut_scale=3.71
 cut()
 center_on(i,0.)
func house_pick(at):
 # Intersect the projected body before considering nearby empty screen.
 # The larger plush in front can hide another one on the return landing.
 var id=-1
 var best=INF
 var closest=-INF
 for f in family.people:
  var point=Plan.position_for(f.obj.position)
  var h=family.HEIGHT[f.id]
  var full_height=h*lerpf(2.953,2.064,f.rest)
  var height=full_height*(1.-.46*f.rest)
  var base=lens.unproject_position(point)
  var pixels=maxf(.01,base.y-lens.unproject_position(point+Vector3.UP*height).y)
  var center=base-Vector2(0,pixels*.481)
  var radii=Vector2(pixels*(.375+.49*f.rest),pixels*.502)
  var d=((at-center)/radii).length()
  if d<=1.015:
   if point.z>closest or (is_equal_approx(point.z,closest) and d<best):
    id=f.id
    best=d
    closest=point.z
  elif closest==-INF:
   var edge=maxf(0.,(d-1.)*minf(radii.x,radii.y))
   if show_names:edge=minf(edge,(at-(base+Vector2.DOWN*14)).length()*.62)
   if edge<minf(17.,best):
    id=f.id
    best=edge
 watch(id)


func show_save(text,seconds=2.4):
 save_note=text
 save_note_until=Time.get_ticks_msec()+int(seconds*1000.)
 update_hud()
func load_session():
 if save_root.is_empty() or !family:return
 restored=SESSION.resume(self)
 var db=family.needs
 SESSION.map_id()
 save_failed=db.invalid_files
 next_auto=15.
 retry_save_after=0
 last_close_attempt=0
 if db.invalid_files:show_save("存档损坏，已保留原件。本次不会覆盖，请从备份恢复。",12.)
 elif db.recovered:show_save("发现不完整的进度，已载入有效存档。",6.)
func checkpoint(manual=false,background=false):
 if !family:return true
 var book_ok=!atelier or atelier.book.save(background)
 if save_root.is_empty():return book_ok
 var state=SESSION.record(self)
 var ok=SESSION.valid(family,state) and family.needs.save(state,background)
 save_failed=!ok or !book_ok
 if save_failed:
  retry_save_after=Time.get_ticks_msec()+10000
  show_save("存档写入失败，上一次有效进度仍保留。",6.)
 else:
  if manual:show_save("已保存 · %d 条肥鱼"%family.people.size())
  retry_save_after=0
  last_close_attempt=0
 return !save_failed
func close_home():
 if closing:return
 var ok=checkpoint()
 if atelier:ok=atelier.flush_jobs() and ok
 if !ok and !test:
  var now=Time.get_ticks_msec()
  if last_close_attempt==0 or now-last_close_attempt>12000:
   last_close_attempt=now
   capture(false)
   show_save("保存失败。Ctrl+S 重试，仍需退出请在 12 秒内再关闭一次。",12.)
   return
 closing=true
 if family:
  family.chat.finish_pending()
 capture(false)
 if sound:
  var draining=sound.playback_refs()
  sound.shutdown()
  var deadline=Time.get_ticks_msec()+870
  while Time.get_ticks_msec()<deadline:
   await get_tree().process_frame
   var busy=false
   for playback in draining:
    if playback.get_ref()!=null:busy=true
   if !busy:break
 get_tree().quit()
