extends RefCounted
# Small bilingual associative memory. Every trail branches into all neighbours
# for two or three hops. Only a fictional motif, style and mood reach H3.
const DB=preload("res://needs.gd")
const THOUGHTS={"window":"window","read":"page","write":"ink","game":"game","eat":"bun","cook":"spoon","food":"kettle","owner":"ribbon","mirror":"lens","tend":"nest","care":"blanket","cuddle":"nest","sleep":"moon","antics":"mask","cry":"drop","paintings":"tile","watch_art":"ink"}
const SWATCHES={
 "雀跃":["ea8747","eccb51","488fbd"],
 "安心":["f6e9c9","e1a841","88bee1"],
 "想找个依靠":["7c98b4","bacddb","f0b687"],
 "有点想念":["a4b0bd","8987c1","efb7ca"],
 "好奇":["79bfa8","416ab5","ee8460"],
 "困倦":["283f68","475b89","edca87"],
 "平静":["649aaa","8fa883","efdfc2"]
}
static func colors(p):
 return SWATCHES.get(p.feeling,SWATCHES["平静"])
const PALETTES={
 "excited":["雀跃","蜜橙、明黄和湖蓝","bright tangerine, sunny yellow and lake blue, lively asymmetrical shapes","star game swing kite breeze"],
 "cozy":["安心","奶油白、蜂蜜金和浅蓝","cream, honey gold and soft blue in a gentle pool of light","nest blanket lamp kettle bun"],
 "uneasy":["想找个依靠","雾蓝和一点暖杏色","sheltering soft blue shapes, one spot of apricot light, a safe little refuge","blanket lamp shell leaf nest"],
 "wistful":["有点想念","雨灰、青紫和浅粉","quiet periwinkle, pale rose and silvery gray, two companion shapes close together","ribbon moon drop window wave"],
 "play":["好奇","薄荷绿、群青和珊瑚橙","mint green, ultramarine and coral, with a surprising playful detail","key tile box ink lens"],
 "sleepy":["困倦","深蓝和淡金","dusky midnight blue with a few pale gold flecks, very calm wide shapes","moon nest lamp cloud blanket"],
 "peace":["平静","青瓷蓝、鼠尾草绿和米白","celadon, sage green and soft cream, generous breathing room","leaf window page wave sprout"]}
const SHOTS=[
 ["近看","A close view of the main subject, filling the lower two-thirds of the paper, with generous space around it."],
 ["远望","A wide miniature landscape with a strong foreground silhouette and a few much smaller shapes in the distance."],
 ["从高处看","A playful bird's-eye view with a circular composition, painted as a flat picture."],
 ["从低处看","A child's low viewpoint, big silhouettes below a broad open sky."],
 ["侧面","A side view with a gently curving path across the picture and a clear silhouette."]]
var table=DB.json("res://imagination.json")
var graph=table.motifs
var rng=RandomNumberGenerator.new()
var best=-INF
var chosen=[]
var branches=0
func emotional_state(r):
 if r.stress>=56 or r.security<40:return "uneasy"
 if r.energy<39:return "sleepy"
 if r.loneliness>=47 or r.mood<54:return "wistful"
 if r.mood>=82:return "excited"
 if r.boredom>42 or r.curiosity>=81:return "play"
 if r.security>=80:return "cozy"
 return "peace"
func pick(arr):
 return arr[rng.randi_range(0,arr.size()-1)]
func imagine(path,remaining,likes,preferred,recent,explore):
 var end=path.back()
 if remaining>0:
  for neighbour in graph[end].edges:
   if neighbour in path:continue
   var next=path.duplicate()
   next.append(neighbour)
   imagine(next,remaining-1,likes,preferred,recent,explore)
  return
 branches+=1
 var rank=rng.randf_range(0.,1.02+explore*.625)
 if end in preferred:rank+=.548
 if end in likes:rank+=.434
 if end in recent:rank-=1.42
 for j in range(1,path.size()-1):
  if path[j] in likes:rank+=.295
  if path[j] in preferred:rank+=.197
  if path[j] in recent:rank-=.208
 if rank>best:
  best=rank
  chosen=path.duplicate()
func plan(f,fam,rain,recent,serial,sky=-1):
 var id=f.id
 var r=fam.needs.data[id]
 var style=table.cast[id]
 var feeling=emotional_state(r)
 var palette=PALETTES[feeling]
 rng.seed=serial
 var start=THOUGHTS.get(f.previous,"")
 if start.is_empty():start="drop" if rain else "window"
 var old=[]
 var hero_index=rng.randi_range(0,1)
 var seen_self=false
 for item in recent:
  if item.has("end"):old.append(item.end)
  if int(item.get("author",-1))==id and !seen_self:
   hero_index=1-clampi(int(item.get("variant",0)),0,1)
   seen_self=true
 var hero=style.heroes[hero_index]
 var signature=pick(style.likes)
 var explore=clampf((.55*r.curiosity+.31*r.boredom+.21*r.mischief-.12*r.stress)*.01,.05,.99)
 var depth=3 if rng.randf()<explore else 2
 best=-INF
 chosen=[]
 branches=0
 var interests=palette[3].split(" ")
 for seed_word in [start,signature]:
  if seed_word==signature and seed_word==start and branches>0:continue
  imagine([seed_word],depth,style.likes,interests,old,explore)
 var ribbon=[]
 for key in chosen:ribbon.append(graph[key].cn)
 var setting=graph[chosen.back()].place
 var detail=graph[chosen[1]]
 var view=pick(SHOTS)
 var style_en=style.style[1]
 # A small sensory cue from the actual window. The subject and medium
 # still come from the artist's associations, not from a weather template.
 var weather="tiny reflections after rain" if rain else "still evening air"
 if sky in [0,1,2,3,4]:
  weather=["tiny reflections after rain","warm patches of sunlight and dappled leaf shadows","soft moonlit edges and a few glints of distant lanterns","gentle first snow with little soft white speckles","pearly mist with layers of soft fading shapes"][sky]
 var extra="Simple round dabs, imperfect edges, very few details." if r.young else ("Tiny hidden details reward a second look." if explore>.663 else "Two or three large shapes, gentle quiet details.")
 var prompt="One complete square "+style_en+". The main subject is "+hero[1]+", "+style.action[1]+". Setting: "+setting[1]+", "+weather+". Echo the shape of "+detail.en+" in one small motif. "+view[1]+" Colors and mood: "+palette[2]+". "+extra+" Soft imperfect paper grain. Whimsical handmade illustration filling the entire image edge to edge. No people, text, letters, logos, borders, easel or frame. A single still painting. Silence."
 var duration=roundi(clampf(334.+1.148*r.curiosity+.767*r.energy-.536*r.mischief+(.0 if !r.young else -43.)+rng.randf_range(-42.,103.),300.,600.))
 return {"author":id,"variant":hero_index,"kind":fam.KINDS[id],"name":fam.NAMES[id],"title":hero[0]+" · "+setting[0],
  "trail":" → ".join(ribbon),"start":chosen[0],"end":chosen.back(),"theme":style.action[0],"palette":palette[1],"feeling":palette[0],"branches":branches,
  "view":view[0],"medium":style.style[0],"duration":duration,"elapsed":0.,"seed":serial,"prompt":prompt,"size":512,"finished":false}
