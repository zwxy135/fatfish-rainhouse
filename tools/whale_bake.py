"""Re-bake only the local toy under the same room luminaires and contact geometry."""
import json,sys,struct
from pathlib import Path
import numpy as np
import house, shapes,light
root=Path(__file__).resolve().parents[1]
def render(samples):
    house.games()
    geo=shapes.parts['whale']
    lights=json.loads((root/'build'/'probes.json').read_text('utf-8'))
    light.sources[:]=lights['sources']
    with shapes.at(tag='background'):
        for p,d in [((6.3,-.04,0.),(6.6,.08,8.)),((9.51,1.6,0),( .21,3.3,6.)),((6.32,1.6,-2.8),(6.658,3.31,.22))]:
            shapes.box(p,d,'eed8bf',1,.031,step=1.7,seg=1)
    pts=[];norm=[];colors=[];vis=[];fs=[];start=0
    for tag in ['whale','background','play','media','castle','padset']:
        for v,n,col,f,cast in shapes.parts[tag]:
            if tag!='whale' and not cast:continue
            if np.max(v[:,0])<5.1:continue
            pts.append(v);norm.append(n);colors.append(col)
            if cast:vis.append(f+start)
            if tag=='whale':fs.append(f+start)
            start+=len(v)
        if tag=='whale':M=start
    p=np.vstack(pts);norm=np.vstack(norm);colors=np.vstack(colors)
    tris=np.vstack(vis)
    print('whale',M,'vertices. Local segment count',len(p),len(tris),'Q',samples,flush=True)
    transfer=light.bake(p,norm,tris,samples)[:M].copy()
    # Shared seams use the same light; decorative embroidery follows its fabric.
    keys=np.ascontiguousarray(np.round(np.c_[p[:M]*1500,norm[:M]*1400]).astype('i2')).view('V12').ravel()
    _,j=np.unique(keys,return_inverse=True)
    for ch in range(4):transfer[:,ch]=(np.bincount(j,weights=transfer[:,ch])/np.bincount(j))[j]
    idx=np.vstack(fs).astype('i')
    assert np.isfinite(transfer).all() and np.isfinite(p).all()
    print('bounds',p[:M].min(0),p[:M].max(0),len(idx),'triangles',flush=True)
    with (root/'src'/'whale.dat').open('wb') as f:
        f.write(struct.pack('<II',M,idx.size))
        for buf in [p[:M],norm[:M],colors[:M],transfer,idx]:f.write(buf.tobytes())
if __name__=='__main__':render(int(sys.argv[1])if len(sys.argv)>1 else 512)
