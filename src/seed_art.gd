extends SceneTree
# Source-only seed audit. Uses fictional defaults, never the user's saves.
const DB=preload("res://needs.gd")
const THINK=preload("res://daydream.gd")
func _initialize():
 var mind=THINK.new()
 var db=DB.new()
 db.visitors=DB.json("res://guests.json").guests
 for i in 5:db.data.append(DB.base(i))
 db.add_guests()
 var fam={"needs":db,"NAMES":DB.NAMES.duplicate(),"KINDS":[0,1,2,3,2]}
 for who in db.visitors:
  fam.NAMES.append(who.name)
  fam.KINDS.append(int(who.kind))
 var originals=db.data.duplicate(true)
 var choices=["game","eat","read","care","window"]
 var notes=[]
 var counts={}
 var titles={}
 var seen={}
 var largest=0
 var least=600
 var most=0
 var bad=0
 for i in 20:
  var person={"id":i,"previous":choices[i%5]}
  var r=originals[i].duplicate(true)
  db.data[i]=r
  var work=mind.plan(person,fam,true,[],265116+i*1493)
  notes.append(work)
  seen[work.medium]=true
  var recent=[]
  for j in 35:
   r.merge({"mood":70.,"energy":68.,"fullness":75.,"stress":12.,"curiosity":67.,"loneliness":27.,"boredom":22.,"security":74.},true)
   match j%7:
    0:r.mood=89.
    1:r.stress=62.
    2:r.energy=37.
    3:r.loneliness=59.
    4:r.curiosity=95.
    5:r.security=87.
    6:r.mood=70.
   var draft=mind.plan(person,fam,j%5==0,recent,845264+200*i+j,j%5)
   counts[draft.feeling]=counts.get(draft.feeling,0)+1
   titles[draft.title]=true
   if draft.branches<4 or draft.duration<300 or draft.duration>600 or draft.author!=i or draft.name!=fam.NAMES[i] or draft.prompt.length()>1650 or draft.size!=512:bad+=1
   if !recent.is_empty() and recent[0].variant==draft.variant:bad+=1
   for pos in draft.prompt.length():
    if draft.prompt.unicode_at(pos)<32 or draft.prompt.unicode_at(pos)>126:
     print("NON-ASCII ",i,draft.prompt.substr(pos-10,21))
     bad+=1
     break
   largest=maxi(largest,draft.prompt.length())
   least=mini(least,draft.duration)
   most=maxi(most,draft.duration)
   recent.push_front(draft)
   if recent.size()>6:recent.pop_back()
 var report={"examples":notes,"moods":counts,"titles":titles.size(),"mediums":seen.size(),"max_length":largest,"range":[least,most],"errors":bad}
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../build"))
 var file=FileAccess.open("res://../build/idea_audit.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(report," "))
 file.close()
 report.erase("examples")
 print("ART THINK ",JSON.stringify(report))
 quit(0 if bad==0 and counts.size()==7 else 1)
