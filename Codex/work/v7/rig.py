"""Build indexed, untextured 2D triangle rigs. Run from repository root."""
from pathlib import Path
from PIL import Image
from scipy.spatial import Delaunay
from scipy.ndimage import maximum_filter,minimum_filter
import numpy as np, re,struct
out=Path('Codex/outputs/Aurora/art/rigs')
out.mkdir(exist_ok=True)
folders=[]
for root in ['角色设计资产','怪物设计资产']:
 folders+=sorted(Path(root).glob('2.*'),key=lambda f:int(re.search(r'2\.\d+\.(\d+)',f.name)[1]))[:9 if not folders else 13]
names=['hero']+['guest'+str(i) for i in range(8)]+['slime','wolf','shroom','bud','mage','guard','drake','bat','spider','snake','crab','mole','stag']
front=[1,0,0,1,1,0,1,0,1,1,0,0,0,0,1,1,1,0,1,1,0,0]
def build(i,k,side,file):
 rgba=np.asarray(Image.open(file).convert('RGBA'))
 mask=rgba[:,:,3]>120
 yy,xx=np.where(mask)
 y0,x0=yy.min(),xx.min()
 h,w=np.ptp(yy)+1,np.ptp(xx)+1
 unit=h/100
 rgb=rgba[:,:,:3]
 # More vertices around silhouettes and sharp costume seams, fewer on broad fabrics.
 scale=2 if k=='stag' else 1
 step=max(1,round(h/(100*scale)))
 edge=mask & ~minimum_filter(mask,3,mode='constant')
 lum=rgb.astype(float).mean(axis=2)
 seam=maximum_filter(lum,3)-minimum_filter(lum,3)>34
 grid=np.zeros_like(mask)
 grid[::step,::step]=1
 fine=max(1,step//2)
 grid[::fine,::fine]|=seam[::fine,::fine]
 y,x=np.where(mask & (grid|edge))
 points=np.stack((x,y),axis=1)
 faces=Delaunay(points).simplices
 a=points[faces]
 center=np.rint(a.mean(axis=1)).astype(int)
 keep=mask[center[:,1],center[:,0]] & (np.max(np.ptp(a,axis=1),axis=1)<step*2.8)
 faces=faces[keep]
 loc=(points-[x0,y0])/[w,h]
 X,Y=loc[faces].mean(axis=1).T
 parts={}
 def bone(key,test,px,py,under=0):
  parts[key]=(test,px,py,under)
 if i<9 or k in ('wolf','mole','stag','spider','bud','guard','mage','drake'):
  base=.855 if i<9 else .866
  for s,left in [('l',True),('r',False)]:
   lr=X<.5 if left else X>=.5
   bone(('foot_' if i<9 else 'paw_')+s,lr&(Y>base),.34 if left else .66,base,.045)
   if i<9 and not side:
    bone('arm_'+s,(X<.225 if left else X>.775)&(Y>.505)&(Y<.698),.23 if left else .77,.505,.02)
 if k=='hero':bone('plume',(Y<.124)&(X>.59),.62,.12,.018)
 if k in ('slime','shroom'):bone('leaf',Y<.157,.46,.16,.017)
 if k=='stag':
  for s,left in [('l',True),('r',False)]:bone('crown_'+s,(X<.5 if left else X>=.5)&(Y<.336),.35 if left else .65,.34,.016)
 if k=='bat' and not side:
  for s,left in [('l',True),('r',False)]:bone('wing_'+s,(X<.286 if left else X>.714)&(Y>.47),.29 if left else .71,.60,.027)
 body=np.ones(len(faces),bool)
 for key,(test,px,py,pad) in parts.items():
  if key.startswith(('arm','wing')):body &= ~(test & (abs(X-.5)>abs(px-.5)+pad))
  elif py<.4:body &= ~(test & (Y<py-pad))
  else:body &= ~(test & (Y>py+pad))
 parts['body']=(body,.5,.66,0)
 path=out/(k+str(side)+'.rig')
 with path.open('wb') as f:
  for key in sorted(parts,key=lambda z: 2 if z.startswith('arm') else 1 if z=='body' else 0):
   test,px,py,_=parts[key]
   if not test.any():continue
   ids,ix=np.unique(faces[test].flatten(),return_inverse=True)
   verts=(loc[ids]-[px,py])*[w/unit,100]
   f.write(struct.pack('<16sffII',key.encode(),(px-.5)*w/unit,py*100-100,len(ids),ix.size))
   f.write(verts.astype('<f4').tobytes())
   f.write(rgba[y[ids],x[ids]].tobytes())
   f.write(ix.astype('<i4').tobytes())
for i,k in enumerate(names):

 for side in range(2):build(i,k,side,sorted(folders[i].glob('*.png'))[front[i]^side])
