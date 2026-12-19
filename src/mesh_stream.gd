extends RefCounted
# The large baked surfaces are stored in ordered, byte-exact chunks.
# Open one part at a time. Read the builder's original .dat when present.
var pieces=[]
var next=0
var file:FileAccess
var length=0
var cursor=0

static func open(path):
 if FileAccess.file_exists(path):return FileAccess.open(path,FileAccess.READ)
 var source=new()
 var stem=path.get_basename()
 var index=0
 while FileAccess.file_exists(stem+".%03d.dat"%index):
  var piece=stem+".%03d.dat"%index
  var f=FileAccess.open(piece,FileAccess.READ)
  if !f:break
  source.length+=f.get_length()
  source.pieces.append(piece)
  f.close()
  index+=1
 assert(index>0,"Missing mesh: "+path)
 return source

func get_buffer(n):
 var result=PackedByteArray()
 while n>0:
  if !file or file.get_position()>=file.get_length():
   if next>=pieces.size():
    push_error("Incomplete mesh data")
    return result
   file=FileAccess.open(pieces[next],FileAccess.READ)
   next+=1
  var block=file.get_buffer(mini(n,file.get_length()-file.get_position()))
  if block.is_empty():
   push_error("Could not read "+pieces[next-1])
   return result
  n-=block.size()
  cursor+=block.size()
  if result.is_empty():result=block
  else:result.append_array(block)
 return result

func get_32():
 return get_buffer(4).decode_u32(0)
func get_length():
 return length
func get_position():
 return cursor
func close():
 if file:file.close()
 file=null
