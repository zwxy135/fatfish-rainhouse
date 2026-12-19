"""Continuous sewn whale cushion. Coordinates are local to the game-room rug."""
import numpy as np
from shapes import at,ball,tube,unit,surface,X,Y,Z,rgb,parts,pi,scaled
import shapes
BLUE='659edb'
PALE='fff1d7'
FLIP='628fc5'
INK='252338'
# Tangent-matched longitudinal sections; the x-axis runs from nose to tail.
# Values per knot: x, spine height, vertical radius, lateral radius.
curves=np.array([
 [[-.751,-.030,0,0],[-.751,-.015,.226,.269],[-.522,.021,.361,.475],[-.17,.022,.361,.455]],
 [[-.17,.022,.361,.455],[.182,.023,.361,.435],[.388,.004,.247,.318],[.526,.038,.151,.19]],
 [[.526,.038,.151,.19],[.664,.072,.055,.062],[.758,.138,.113,.131],[.764,.223,0.,0.]]
])
def path(u):
    u=np.clip(np.asarray(u),0,3)
    i=np.minimum(u.astype('i'),2)
    t=u-i
    w=np.stack([(1-t)**3,3*t*(1-t)**2,3*t*t*(1-t),t**3],-1)
    a=np.einsum('...i,...ij->...j',w,curves[i])
    return np.moveaxis(a,-1,0)
def join(u):
    return 1.759+.084*np.exp(-((u-1.41)/.535)**2)-.068*np.exp(-((u-.351)/.322)**2)
def xyz(u,a):
    x,cy,ry,rz=path(u)
    seam=np.minimum(np.abs(a-join(u)),np.minimum(np.abs(a+join(u)),np.abs(a-2*pi+join(u))))
    pinch=.0059*np.maximum(np.minimum(ry/.112,1.),0.)*np.exp(-(seam/.038)**2)
    ca=np.cos(a);sa=np.sin(a)
    z=(rz-pinch)*sa
    y=cy+(ry-pinch)*ca
    # Compress stuffing gently against the rug, including the scene's one degree roll.
    base=-.2786-.0172*x
    y=base+np.logaddexp((y-base)*96.,0.)/96.
    return np.stack(np.broadcast_arrays(x,y,z),-1)
def normal(u,a):
    t=np.clip(u,.0004,2.9996)
    return unit(np.cross(xyz(t,a+.00029)-xyz(t,a-.00029),xyz(t+.00029,a)-xyz(t-.00029,a)))
def patch(fn,nu,nv,c,mat=3,reverse=False):
    u,v=np.meshgrid(np.linspace(0.,1.,nu+1),np.linspace(0.,2*pi,nv+1))
    P=fn(u,v)
    u=u.clip(.0003,.9997)
    n=unit(np.cross(fn(u,v+.00032)-fn(u,v-.00032),fn(u+.00022,v)-fn(u-.00022,v)))
    if reverse:n=-n
    avg=np.sum(n*(P-P.mean(axis=0)[None,:,:]))
    surface(P,n if avg>0 else -n,c,mat)
def circle_patch(u,a,rx,ry,offset,basecol,shade):
    # A flat embroidered blush follows the actual cheeks. No sphere or AO hole.
    r,t=np.meshgrid(np.linspace(0.,1.,18),np.linspace(0.,2*pi,55))
    var=u+rx*r*np.cos(t)
    angle=a+ry*r*np.sin(t)
    N=normal(var,angle)
    point=xyz(var,angle)+N*offset
    blend=np.clip(1-r**2,.0,1.)**1.3
    color=(rgb(basecol)+(rgb(shade)-rgb(basecol))*blend[...,None]).reshape(-1,3)
    surface(point,N,color,3)
def fixed_ball(center,radii,axes,color,mat=0):
    u,a=np.meshgrid(np.linspace(0,2*pi,51),np.linspace(-pi/2,pi/2,24))
    q=np.stack([np.sin(u)*np.cos(a),np.sin(a),np.cos(u)*np.cos(a)],-1)
    surface(center+(q*radii)@axes.T,unit(q/radii)@axes.T,color,mat)
def eye(sign):
    u=.548
    a=1.355*sign
    N=normal(u,a)
    right=unit(np.cross(Y,N));up=unit(np.cross(N,right))
    R=np.stack([right,up,N],axis=1)
    p=xyz(u,a)+N*.0021
    fixed_ball(p,np.array([.0386,.0413,.0167]),R,'171d33',0)
    fixed_ball(p+N*.0159+up*.0128+right*.0115,np.array([.0084,.0088,.0026]),R,'fff8ee',0)
    fixed_ball(p+N*.0151-up*.0112-right*.0138,np.array([.0036,.0036,.0015]),R,'ebedff',0)
    circle_patch(u+.113,sign*1.558,.058,sign*.061,.00125,BLUE,'f69b99')
def face():
    # Invert the nose section so that a curved smile is stitched directly
    # into the rounded front, with chamfered endpoints rather than a cord.
    w=np.linspace(-1.,1.,81)
    y=-.0011+.0265*w*w
    z=.103*w
    lo=np.full_like(w,.0003);hi=np.full_like(w,.734)
    for j in range(28):
        mid=(lo+hi)*.5
        x,cy,ry,rz=path(mid)
        inside=((y-cy)/ry)**2+(z/rz)**2<1
        hi=np.where(inside,mid,hi);lo=np.where(inside,lo,mid)
    x,cy,ry,rz=path(hi)
    a=np.arctan2(z/rz,(y-cy)/ry)
    curve=xyz(hi,a)+.0021*normal(hi,a)
    tube(curve,.00555*(1.-.72*np.abs(w)**7),INK,2,9,X)
def running_stitch(points,guide,interval=.028,r=.00147,col='d2a685'):
    # Uniform arc-length sampling so each short stitch shares the surface curvature.
    lengths=np.r_[0.,np.cumsum(np.linalg.norm(np.diff(points,axis=0),axis=1))]
    count=max(2,round(lengths[-1]/interval))
    for i in range(count):
        t=(i+np.linspace(.184,.806,5))*lengths[-1]/count
        p=np.stack([np.interp(t,lengths,c) for c in points.T],axis=-1)
        tube(p,r*np.array([.38,.98,1.,.98,.38]),col,2,6,guide)
def fin(s):
    def wing(u,a):
        arch=np.maximum(np.sin(u*pi),0.)**.51
        x=.007+.242*u
        y=-.039-.18*u-.039*u*u
        z=s*(.362+.17*u+.052*np.sin(u*pi))
        T=unit(np.stack([x*0.+.242,-.18-.078*u,s*(.17+.052*pi*np.cos(u*pi))],axis=-1))
        across=unit(np.cross(Z,T))
        thick=unit(np.cross(T,across))
        return np.stack([x,y,z],-1)+arch[...,None]*(.088*np.cos(a)[...,None]*across+.054*np.sin(a)[...,None]*thick)
    patch(wing,44,38,FLIP)
    with at(cast=False):
        # A barely visible binding at the flipper's convex edge.
        u=np.linspace(.216,.983,81)
        a=np.zeros_like(u)+(pi if s>0 else 0.)
        running_stitch(wing(u,a),Y,.023,.0013,'87b1dd')
def flukes():
    # A single padded bow with a central valley joins the bent tail stalk.
    forward=unit(np.array([.819,.652,0.]))
    spread=unit(np.array([.652*.53,-.819*.53,.958]))
    soft=unit(np.cross(forward,spread))
    def points(u,a):
        v=np.sin((u-.5)*pi)
        q=np.sqrt(v*v+.012)-.10954
        arch=np.clip(1.-v*v,0.,1.)**.49
        r=arch*(.113+.075*np.sin(q*pi*.951))
        t=arch*(.070+.015*np.sin(q*pi*.96))
        mid=np.array([.771,.173,.0])+v[...,None]*spread*.327
        reach=.212*q**1.33+.05*q
        mid+=reach[...,None]*forward
        mid+=((.023+.016*v)*q)[...,None]*soft
        return mid+(r*np.cos(a))[...,None]*forward+(t*np.sin(a))[...,None]*soft
    patch(points,88,54,'6797cd')
    with at(cast=False):
        u=np.linspace(.042,.958,251)
        running_stitch(points(u,np.zeros_like(u)),Y,.029,.00158,'92b5d9')
def blue_whale():
    u=np.linspace(0.,3.,160)[None,:]
    edge=join(u)
    for blue,num,color in [(True,84,BLUE),(False,68,PALE)]:
        t=np.linspace(0.,1.,num+1)[:,None]
        a=edge*(2*t-1) if blue else edge+2*t*(pi-edge)
        surface(xyz(u,a),normal(u,a),color,3)
    with at(cast=False):
        for s in [-1,1]:
            eye(s)
        # A single thread runs around the nose. Invert the radius at
        # the tip so the stitch offset remains constant where the two
        # separate sides of the fabric converge on the longitudinal axis.
        us=np.linspace(.089,2.41,654)
        a=join(us)+.0134/path(us)[2]
        edge=xyz(us,a)+normal(us,a)*.00105
        z=np.linspace(-edge[0,2],edge[0,2],67)[1:-1]
        y=edge[0,1]+.0043*(1.-(z/edge[0,2])**2)
        lo=np.zeros_like(z);hi=np.full_like(z,.31)
        for _ in range(31):
            mid=(lo+hi)*.5
            x,cy,ry,rz=path(mid)
            inside=((y-cy)/ry)**2+(z/rz)**2<1.
            hi=np.where(inside,mid,hi);lo=np.where(inside,lo,mid)
        x,cy,ry,rz=path(hi)
        a=np.arctan2(z/rz,(y-cy)/ry)
        front=xyz(hi,a)+normal(hi,a)*.00106
        loop=np.vstack([edge[::-1]*[1,1,-1],front,edge])
        running_stitch(loop,Y,.0276,.00168,'d8ac88')
        face()
    for s in [-1,1]:fin(s)
    flukes()
