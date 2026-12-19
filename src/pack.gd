extends SceneTree
func _initialize():
 var args=OS.get_cmdline_user_args()
 if args.is_empty() or !RegEx.create_from_string("^RainHouse_[A-Za-z0-9_.-]+$").search(args[0]):
  push_error("Use: godot --headless --path src --script res://pack.gd -- RainHouse_Open")
  quit(2)
  return
 var base=ProjectSettings.globalize_path("res://../"+args[0]+"/")
 DirAccess.make_dir_recursive_absolute(base)
 var p=PCKPacker.new()
 var err=p.pck_start(base+"RainHouse.pck")
 if err!=OK:
  push_error(error_string(err))
  quit(2)
  return
 # An explicit list prevents local files or development tools leaking into a build.
 var list=FileAccess.get_file_as_string("res://../tools/runtime.files")
 var files={}
 var valid=RegEx.create_from_string("^[A-Za-z0-9_][A-Za-z0-9_.-]*$")
 for line in list.split("\n",false):
  var name=line.strip_edges()
  var path="res://"+name
  if !valid.search(name) or name.begins_with("track") or files.has(name) or !FileAccess.file_exists(path):
   push_error("Invalid or missing runtime file: "+name)
   quit(2)
   return
  files[name]=path
 if !files.has("project.godot") or !files.has("home.tscn"):
  push_error("Missing tools/runtime.files or incomplete file list")
  quit(2)
  return
 for name in files:
  err=p.add_file(files[name],files[name])
  if err!=OK:
   push_error(error_string(err)+" "+name)
   quit(2)
   return
  print("PCK ",name)
 var e=p.flush()
 if e!=OK:
  push_error(error_string(e))
  quit(2)
  return
 var textfile=FileAccess.open(base+"Godot-LICENSES.txt",FileAccess.WRITE)
 textfile.store_line(Engine.get_license_text())
 textfile.store_line(JSON.stringify(Engine.get_copyright_info(),"  "))
 textfile.store_line(JSON.stringify(Engine.get_license_info(),"  "))
 textfile.close()
 print("Packed ",files.size()," files. ",base)
 quit()
