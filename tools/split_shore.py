"""Partition original triangles into spatial cells. Attributes are copied byte
for byte, including precomputed lighting, with no decimation or resampling.
The fragment shaders and the boat/sky animation remain independent.
"""
from pathlib import Path
import numpy as np, json, struct
base=Path(__file__).resolve().parents[1]
src=base/'src'
def partition(center,ids,limit):
 if len(ids)<=limit:
  yield ids
  return
 axis=np.argmax(np.ptp(center[ids],axis=0)*[1.,.32,.88])
 # Split cells in object space, keep the limit deterministic even along
 # triangles that share an axis. Vertices on the boundary are identical.
 sorted_ids=ids[np.argsort(center[ids,axis],kind='stable')]
 mid=len(sorted_ids)//2
 yield from partition(center,sorted_ids[:mid],limit)
 yield from partition(center,sorted_ids[mid:],limit)
def run():
 meta=json.loads((src/'lakeshore.json').read_text('utf8'))
 faces=0
 with (src/'shoreline_tiles.dat').open('wb') as out:
  out.write(b'FFL1')
  for record in meta['groups']:
   key=record['key']
   with (src/('coast_'+key+'.dat')).open('rb') as f:
    n,ni=struct.unpack('<II',f.read(8))
    attrs=[np.fromfile(f,np.uint8,n*w).reshape(n,w) for w in (12,12,4,4)]
    raw=np.fromfile(f,'<i4',ni).reshape(-1,3)
    assert f.read()==b'' and n==record['points'] and ni==3*record['faces']
   centers=attrs[0].view('<f4')[raw].mean(axis=1)
   limit={'ground':20000,'meadow':18000,'forest':18500,'beacon':22000,'puffs':46000}.get(key,99999)
   pages=list(partition(centers,np.arange(len(raw),dtype='i4'),limit))
   assert np.array_equal(np.sort(np.concatenate(pages)),np.arange(len(raw)))
   out.write(struct.pack('<I',len(pages)))
   points=0
   for group in pages:
    kept=raw[np.sort(group)]
    vertices,remap=np.unique(kept.ravel(),return_inverse=True)
    assert np.array_equal(vertices[remap],kept.ravel())
    points+=len(vertices)
    faces+=len(kept)
    out.write(struct.pack('<II',len(vertices),remap.size))
    for field in attrs:field[vertices].tofile(out)
    remap.astype('<i4').tofile(out)
   print(key,'cells',len(pages),'faces',ni//3,'boundary vertices',points-n,flush=True)
 assert faces==sum(r['faces'] for r in meta['groups'])
 print('triangle conservation passed',faces)
if __name__=='__main__':run()
