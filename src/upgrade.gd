extends RefCounted
# Import only local saves and the player's own album files once. The working
# directory becomes visible as rain11 only when every copy has been verified.
const DB=preload("res://needs.gd")
static func copy_one(src,dst):
 if !FileAccess.file_exists(src):return true
 if DirAccess.make_dir_recursive_absolute(dst.get_base_dir())!=OK:return false
 if DirAccess.copy_absolute(src,dst)!=OK:return false
 var digest=FileAccess.get_sha256(src)
 return digest!="" and FileAccess.get_sha256(dst)==digest
static func prepare(old_root="user://rain10",new_root=DB.FOLDER):
 var target=ProjectSettings.globalize_path(new_root)
 if DirAccess.dir_exists_absolute(target):return true
 var old=ProjectSettings.globalize_path(old_root)
 var stage=target+".import_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())
 if DirAccess.make_dir_recursive_absolute(stage)!=OK:return false
 for data in ["slot.json","audio.json","weather.json"]:
  if !copy_one(old.path_join(data),stage.path_join(data)):return false
 for slot in ["five","twenty"]:
  var a=old.path_join(slot)
  var b=stage.path_join(slot)
  for leaf in ["life_a.json","life_b.json","paintings/book_a.json","paintings/book_b.json"]:
   if !copy_one(a.path_join(leaf),b.path_join(leaf)):return false
  var album=a.path_join("paintings")
  if !DirAccess.dir_exists_absolute(album):continue
  var filter=RegEx.create_from_string("^p_[0-9]{9,14}_[0-9]{1,10}\\.(png|state\\.json|job\\.json)$")
  for filename in DirAccess.get_files_at(album):
   if filter.search(filename)==null:continue
   if !copy_one(album.path_join(filename),b.path_join("paintings").path_join(filename)):return false
 return DirAccess.rename_absolute(stage,target)==OK
