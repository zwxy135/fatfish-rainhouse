extends RefCounted
# Give the worker a detached snapshot of plain data. Never access the scene
# tree, the mutable needs arrays or the album texture cache on this thread.
var work:Thread
static func encode(record):
 var raw=JSON.stringify(record,"",false,true)
 return '{"sha256":"'+raw.sha256_text()+'",'+raw.substr(1)
static func commit(leaf,doc,sealed):
 var raw=encode(doc) if sealed else JSON.stringify(doc)
 var temp=leaf+".part"
 var file=FileAccess.open(temp,FileAccess.WRITE)
 if !file:return false
 file.store_string(raw)
 file.flush()
 var ok=file.get_error()==OK
 file.close()
 if !ok or FileAccess.get_file_as_string(temp)!=raw:return false
 return DirAccess.rename_absolute(temp,leaf)==OK
func pending():
 return work!=null and work.is_started()
func done():
 return pending() and !work.is_alive()
func join():
 if !pending():return true
 var success=work.wait_to_finish()
 work=null
 return success==true
func write(path,doc,sealed,background):
 var leaf=ProjectSettings.globalize_path(path)
 assert(!pending())
 if background:
  work=Thread.new()
  if work.start(commit.bind(leaf,doc.duplicate(true),sealed),Thread.PRIORITY_LOW)==OK:return true
  work=null
 return commit(leaf,doc,sealed)
