extends RefCounted
# All quads sit inside baked, opaque geometry. In particular there is no
# occluder in the corridor, across the stair opening or across a window.
var vertices=PackedVector3Array()
var indices=PackedInt32Array()
func rect(origin,u,v):
 var i=vertices.size()
 vertices.append_array(PackedVector3Array([origin,origin+u,origin+u+v,origin+v]))
 indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
func install(game):
 for c in game.layout.coll:
  if c[0]!="wall" or c[6]<4.99:continue
  var y=3.395 if c[2]>3. else 0.
  rect(Vector3(c[1],y+.01,-2.725),Vector3.UP*3.015,Vector3.BACK*4.99)
 # Two side areas and the uninterrupted front edge of the upper floor.
 for a in [[-16.41,-6.66,-2.71,2.402],[-3.19,9.42,-2.71,2.402],[-16.41,9.42,2.402,4.51]]:
  rect(Vector3(a[0],3.166,a[2]),Vector3.RIGHT*(a[1]-a[0]),Vector3.BACK*(a[3]-a[2]))
 # Solid sections behind the large planes of the three visible rooms.
 for a in [[-16.41,-1.365,0.],[2.09,10.579,0.],[14.04,15.652,0.],[-16.41,3.86,3.395],[7.315,9.407,3.395]]:
  rect(Vector3(a[0],a[2]+.014,-2.769),Vector3.RIGHT*(a[1]-a[0]),Vector3.UP*3.01)
 for pane in game.layout.windows:
  var base=3.395 if pane[1]>3. else 0.
  for h in [[.012,.947],[2.63,.382]]:
   rect(Vector3(pane[0]-1.73,base+h[0],-2.769),Vector3.RIGHT*3.46,Vector3.UP*h[1])
 var mesh=ArrayOccluder3D.new()
 mesh.set_arrays(vertices,indices)
 var occ=OccluderInstance3D.new()
 occ.name="SolidPartitions"
 occ.occluder=mesh
 game.add_child(occ)
 return occ
