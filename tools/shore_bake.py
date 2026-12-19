"""Bake the physical 3-D lake data. No frame capture or generated background."""
from light import base,folder
import ctypes as ct, numpy as np, os
def daylight(p,n,tri,q,lamps):
 with os.add_dll_directory(str(folder)):
  emb=ct.CDLL(str(folder/'embree4.dll'))
  dll=ct.CDLL(str(base/'build/lake_light.dll'))
  shade=np.zeros((len(p),4),'f')
  p=np.vstack([p,p[-1:]]).astype('f',order='C')
  n=np.asarray(n,dtype='f',order='C')
  tri=np.asarray(tri,dtype='i',order='C')
  ptr=lambda a:ct.c_void_p(a.ctypes.data)
  lights=np.asarray(lamps,"f")
  res=dll.bake(len(n),ptr(p),ptr(n),len(tri),ptr(tri),ptr(shade),q,len(lights),ptr(lights))
  assert res==0,res
  return shade
