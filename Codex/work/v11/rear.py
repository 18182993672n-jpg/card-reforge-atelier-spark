"""Rear costume and creature geometry in actor units. Input and output are indexed mesh buffers."""
from pathlib import Path
import struct,math,numpy as np
from math import sin,cos,exp
root=Path(__file__).resolve().parents[2]/"outputs/Stride/art/rigs"
actors="hero guest0 guest1 guest2 guest3 guest4 guest5 guest6 guest7 slime wolf shroom bud mage guard drake bat spider snake crab mole stag".split()
hair="54342a e1bcaa 733b28 51322a d9bfac 472535 472025 d6bda0 c68148".split()
coats="304775 433369 972e26 93382d 424779 472562 a3192c 542932 9e3526".split()
def rgb(h):return np.array(list(bytes.fromhex(h)),float)
def pigment(i,x,y,old):
 a=abs(x)
 dust=sin(x*37+y*83)*.025+cos(x*.72-y*.23+sin(x*.7))*.024
 def shade(h,v):return rgb(h)*max(.31,v+dust)
 if i<9:
  start=[23,23,6,21,19,23,19,24,20][i]
  width=[17,21,17,20,18,20,18,15,20][i]
  end=[46,75,33,43,42,63,78,41,42][i]
  u=x+2*sin(y*.18)+x*.006*(y-40)
  lock=cos(u*.95+sin(u*.42)*1.7+y*.06)
  if y>start+1.2*cos(x*.13) and y<end+3*lock-a*.17 and a<width+1.7*lock:
   if i==7:return shade(hair[i],1.12-.27*(a/width)**2-.02*(y-start))
   return shade(hair[i],.98-.34*(a/width)**2+.11*lock+.05*sin(3*u)-.28*cos((y-start)*.23)-.16*max(0,y-40)/28)
  if y>start+3 and y<46 and a<width*.78:return shade('47242b',.85)
  if 42<y<84 and a<10+(y-42)*.21:return shade(coats[i],.7+.17*cos(x*.6))
  return old
 if i==9:
  if (x/32)**2+((y-72)/21)**2<1:
   for cx,cy,r in [(-21,75,3),(-15,78,2),(17,70,4),(23,74,1.6),(7,82,2.5)]:
    if (x-cx)**2+(y-cy)**2<r*r:return shade("e4ee92",1)
   return shade("b1c957",1.05-.2*((y-65)/30)**2-.09*(x/32)**2+.04*sin(.13*x+y*.19))
  return old
 width,cy,h,tone=[(29,42,23,"967767"),(25,66,16,"f1c994"),(22,54,18,"647333"),(19,47,16,"60712e"),(22,42,21,"455023"),(27,55,21,"614237"),(23,57,15,"49374c"),(25,60,22,"5c3e36"),(24,39,19,"624437"),(26,70,16,"604134"),(30,54,26,"533a32"),(18,60,19,"654b32")][i-10]
 q=(x/width)**2+((y-cy)/h)**2
 if q<1.14 or (a<width*.71 and cy<y<89 and i not in (11,12,13,14,19)):
  v=.99+.1*cos(x*.13)-.24*q if y<cy+h else .71
  v+=.19*exp(-((y-cy+9-.021*x*x)/4)**2)
  v+=.08*sin(.65*x+sin(x*.29)+y*.17)*cos(.45*y+sin(x*.3))
  if i==10:v*=1-.18*min(1,max(0,(y-52)/9))
  if i==18:v*=1-.16*min(1,max(0,(y-50)/8))
  return shade(tone,v+.036*sin(y*.51-a*.75+sin(a)))
 return old
def append(name,px,py,shapes):
 verts=[]; colors=[]; idx=[]
 for tone,pts in shapes:
  base=len(verts)
  for j,(x,y) in enumerate(pts):
   verts.append([x-px,y-py]);colors.append([*bytes.fromhex(tone),255])
   if j>=2:idx.extend([base,base+j-1,base+j])
 if not verts:return
 out.write(struct.pack("<16sffII",name.encode(),px,py-100,len(verts),len(idx)))
 out.write(np.array(verts,"<f4").tobytes()+np.array(colors,"u1").tobytes()+np.array(idx,"<i4").tobytes())
def costume(i):
 shapes=[]
 def poly(h,*pts):shapes.append((h,pts))
 def gem(x,y,r,h,g):
  poly("291c27",(x-r-1,y),(x,y-1.6*r-1),(x+r+1,y),(x,y+1.6*r+1))
  poly(h,(x-r,y),(x,y-1.6*r),(x+r,y),(x,y+1.6*r))
  poly(g,(x-r,y),(x,y-1.6*r),(x+1,y),(x,y+r))
 if i<9:
  top=[45,57,33,42,41,53,59,40,41][i]
  bottom=[78,85,86,78,80,85,88,70,74][i]
  width=[14,16,19,16,17,17,17,12,17][i]
  for j in range(-18,18):
   def point(j,b):
    t=j/18
    return ((width if b else 10)*t, (bottom-4*t*t+1.7*cos(11*t)) if b else top-2*t*t)
   tone=rgb(coats[i])*(.89+.25*sin(j*.59)+.08*sin(j*1.3))
   poly(bytes(np.clip(tone,0,255).astype("u1")).hex(),point(j,0),point(j+1,0),point(j+1,1),point(j,1))
   a,b=point(j,1),point(j+1,1)
   poly("bd8445",a,b,(b[0],b[1]-1.2),(a[0],a[1]-1.2))
  cy=(top+bottom)*.5
  for s in (-1,1) if i in (0,1,4,5) else ():
   poly("deaa5b",(0,cy),(s*9,cy-5),(s*5,cy),(0,cy+2))
   poly("ad6a39",(s*2,cy+3),(s*7,cy+1),(s*3,cy+5))
  if i in (2,3,6,7,8):
   for s in (-1,1):
    poly("e6924b",(0,cy+6),(s*6,cy-3),(s*2,cy-5),(s*3,cy-1))
  gem(0,cy,3,"b36526","ffe59d")
  if i==0:
   poly("2c1921",(-11,46),(-8,45),(15,69),(12,72))
   poly("9f5c36",(-10,46),(-9,45),(14,69),(13,70))
   poly("311d20",(2,65),(16,62),(17,75),(4,77))
   poly("955332",(3,66),(15,63),(16,74),(5,76))
   poly("d38c48",(3,66),(15,63),(11,70))
   gem(10,69,1.8,"e69132","ffe991")
  append("mantle",0,top,shapes)
 elif i in (9,11,12,13,14,21):
  y={9:56,11:72,12:48,13:46,14:39,21:56}[i]
  for j in range(3):
   for s in (-1,1):
    x=s*(4+j*4);b=y+(2-j)*4+2*s
    poly("35401b",(0,b-6),(x*1.35,b-9),(x*1.6,b+4),(x,b+5))
    poly("758326",(0,b-6),(x*1.2,b-8),(x*1.55,b+3))
    poly("b6bd42",(0,b-6),(x,b-8),(x*1.4,b))
  append("ruff",0,y,shapes)
 elif i==10:
  poly("432b26",(-6,79),(0,72),(15,69),(26,60),(24,76),(15,84),(2,88))
  poly("926f5c",(-5,79),(0,73),(18,64),(22,72),(14,82),(1,86))
  poly("efd5b5",(10,69),(27,60),(22,72),(18,76),(17,70),(13,74))
  poly("bb987b",(0,74),(13,68),(9,75),(18,72),(7,81),(-4,80))
  append("tail",0,81,shapes)
 elif i in (15,17,18,19,20):
  for j in range(3 if i in (15,18) else 2):
   gem(0,([48,51,35,62,43][[15,17,18,19,20].index(i)])+j*10,5-j,"cc4813","ffad30" if i!=18 else "ffdc43")
  append("spine",0,60,shapes)
for i,k in enumerate(actors):
 with (root/(k+"0.rig")).open("rb") as f,(root/(k+"2.rig")).open("wb") as out:
  while head:=f.read(32):
   name,px,py,n,m=struct.unpack("<16sffII",head)
   xy=f.read(n*8); pts=np.frombuffer(xy,"<f4").reshape(-1,2)
   colors=np.frombuffer(f.read(n*4),"u1").copy().reshape(-1,4)
   for j,(x,y) in enumerate(pts):
    colors[j,:3]=np.clip(pigment(i,float(x+px),float(y+py+100),colors[j,:3]),0,255)
   ix=np.frombuffer(f.read(m*4),"<i4").reshape(-1,3)
   if i==10:
    c=pts[ix].mean(axis=1)+[px,py+100]
    ix=ix[~((c[:,0]>23)&(c[:,1]>54))]
   out.write(head[:28]+struct.pack("<I",ix.size)+xy+colors.tobytes()+ix.tobytes())
  costume(i)
