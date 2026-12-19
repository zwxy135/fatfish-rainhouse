import ctypes as ct,numpy as np,os
from pathlib import Path
base=Path(__file__).resolve().parents[1]
folder=Path(os.environ.get('FY_BLENDER_LIB',base/'build'/'embree'))
sources=[]
def bake(p,n,f,q):
 with os.add_dll_directory(str(folder)):
  emb=ct.CDLL(str(folder/'embree4.dll'))
  dll=ct.CDLL(str(base/'build/light.dll'))
  illumination=np.zeros((len(p),4),'f')
  p=np.vstack([p,p[-1:]]).astype('f',order='C')
  n=np.asarray(n,dtype='f',order='C')
  f=np.asarray(f,dtype='i',order='C')
  ptr=lambda a:ct.c_void_p(a.ctypes.data)
  lights=np.asarray(sources,"f")
  res=dll.bake(len(n),ptr(p),ptr(n),len(f),ptr(f),ptr(illumination),q,len(lights),ptr(lights))
  assert res==0,res
  return illumination
if __name__=='__main__':
 p=np.array([[0,0,0],[0,-.01,0],[-5,0,-5],[5,0,-5],[0,0,5]])
 n=np.tile([0,1,0],(len(p),1))
 print(bake(p,n,[[2,3,4]],256))
