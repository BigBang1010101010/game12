"""Doce posters originales para el dormitorio (dibujados con formulas). python tools/posters.py demo/texturas/posters"""
import sys, os, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
O=sys.argv[1]; os.makedirs(O,exist_ok=True); W,H=1024,1448; R=np.random.default_rng(3); F='demo/fuentes/GoudyBookletter1911.otf'
f=lambda t: ImageFont.truetype(F,t)
def lienzo(c): i=Image.new('RGB',(W,H),c); return i,ImageDraw.Draw(i)
def centro(d,y,t,tam,c,esp=0):
    ft=f(tam); w=sum(d.textlength(k,ft)+esp for k in t)-esp; x=(W-w)/2
    for k in t: d.text((x,y),k,c,ft); x+=d.textlength(k,ft)+esp
def fin(n,i):
    a=np.asarray(i).astype('f'); g=R.normal(0,5,(H,W,1)); y=np.linspace(0,1,H)[:,None,None]
    a=np.clip(a+g-6*y,0,255).astype('u1'); Image.fromarray(a).resize((512,724),Image.LANCZOS).save(f'{O}/{n}.jpg',quality=90)
# cohete
i,d=lienzo('#13233a')
for _ in range(260): x,y=R.uniform(0,W),R.uniform(0,H); r=R.uniform(.8,3); d.ellipse((x-r,y-r,x+r,y+r),'#dfe6ea')
for k in range(9): d.ellipse((512-90-k*46,1130-k*8,512+90+k*46,1330+k*46),(230-k*9,120+k*9,60+k*16))
d.polygon([(512,220),(590,420),(590,980),(434,980),(434,420)],'#ece4d2'); d.polygon([(512,220),(590,420),(434,420)],'#c8452f'); d.rectangle((434,620,590,660),'#c8452f')
d.polygon([(434,820),(330,1060),(434,980)],'#c8452f'); d.polygon([(590,820),(694,1060),(590,980)],'#c8452f'); d.ellipse((472,470,552,550),'#13233a'); d.ellipse((482,480,542,540),'#7fb7c9')
d.polygon([(460,980),(564,980),(540,1180),(512,1260),(484,1180)],'#f3b53f'); centro(d,70,'OTRA VEZ',110,'#ece4d2',14); fin('cohete',i)
# remo
i,d=lienzo('#e9dcc2')
for k in range(16): d.rectangle((0,900+k*36,W,900+k*36+36),tuple(int(a+(b-a)*k/15) for a,b in zip((74,132,140),(22,52,66))))
d.ellipse((312,330,712,730),'#d9603b')
for k in range(9): d.rectangle((300+k*8,905+k*30,724-k*8,914+k*30),'#e79a5c')
d.polygon([(90,890),(934,890),(860,930),(170,930)],'#5b1f26')
for k in range(8): x=200+k*82; d.ellipse((x-17,800,x+17,834),'#2b211d'); d.polygon([(x-22,836),(x+22,836),(x+30,892),(x-26,892)],'#8c1f2f'); d.line((x+10,860,x-70,980),'#2b211d',7); d.ellipse((x-92,965,x-56,995),'#e9dcc2')
centro(d,90,'5:00 A. M.',120,'#5b1f26',10); centro(d,232,'EL RÍO TODAVÍA DUERME',46,'#5b1f26',7); fin('remo',i)
# fases de la luna
i,d=lienzo('#1d1a26')
for a in range(4):
    for b in range(3):
        k=a*3+b; cx,cy=212+b*300,330+a*260; r=96; m=Image.new('L',(W,H),0); q=ImageDraw.Draw(m); q.ellipse((cx-r,cy-r,cx+r,cy+r),255); d.ellipse((cx-r,cy-r,cx+r,cy+r),'#2c2838'); s=(k/11)*4*r-2*r; n=Image.new('L',(W,H),0); ImageDraw.Draw(n).ellipse((cx-r+s,cy-r,cx+r+s,cy+r),255); z=Image.fromarray(np.minimum(np.asarray(m),255-np.asarray(n) if k<6 else np.asarray(n)*0+np.asarray(m)*(np.asarray(n)==0)).astype('u1')); i.paste('#efe3c4',mask=z)
centro(d,86,'LUNACIÓN',104,'#efe3c4',18); fin('luna',i)
# topografico
y,x=np.mgrid[0:H,0:W]/300.; z=sum(R.uniform(.4,1)*np.sin(x*R.uniform(.6,2.4)+R.uniform(0,6))*np.cos(y*R.uniform(.6,2.4)+R.uniform(0,6)) for _ in range(9)); c=np.abs(((z*3.2)%1)-.5)<.045; g=np.abs(((z*.64)%1)-.5)<.012
a=np.full((H,W,3),(236,226,203),'u1'); a[z>1.2]=(222,205,168); a[z<-1.1]=(170,196,190); a[c]=(150,98,62); a[g]=(96,54,34); i=Image.fromarray(a); d=ImageDraw.Draw(i); d.rectangle((90,1240,934,1370),'#ece2cb'); centro(d,1262,'LEJOS DE CASA',72,'#60361f',8); fin('mapa',i)
# volumen: una perilla enorme
i,d=lienzo('#e4b04a'); 
for r,cc in ((400,'#d59d35'),(330,'#23201e'),(300,'#3a3532')): d.ellipse((512-r,760-r,512+r,760+r),cc)
for k in range(11): a_=math.radians(135+k*27); c1,s1=math.cos(a_),math.sin(a_); d.line((512+c1*352,760+s1*352,512+c1*388,760+s1*388),'#23201e' if k<3 else '#a6742a',16)
a_=math.radians(135+2*27); d.line((512+math.cos(a_)*110,760+math.sin(a_)*110,512+math.cos(a_)*276,760+math.sin(a_)*276),'#e4b04a',26)
centro(d,96,'BAJA EL VOLUMEN',86,'#23201e',8); centro(d,1290,'theo duerme',52,'#7d561c',4); fin('sonido',i)
# constelacion
i,d=lienzo('#0f2a3f'); P=[(R.uniform(150,870),R.uniform(300,1180)) for _ in range(17)]
for k in range(16): j=min(range(k+1,17),key=lambda q:math.dist(P[k],P[q])); d.line((*P[k],*P[j]),'#6fa3b5',3)
for px,py in P:
    for r,cc in ((26,'#1c4058'),(15,'#4c8296'),(8,'#fff3cf')): d.ellipse((px-r,py-r,px+r,py+r),cc)
for r in (470,480): d.ellipse((512-r,740-r,512+r,740+r),outline='#c9a24a',width=4)
centro(d,80,'NO ESTÁS PERDIDO',72,'#e9d9a8',8); centro(d,1310,'solo no conoces este cielo',48,'#6fa3b5',2); fin('cielo',i)
# sol retro
i,d=lienzo('#2b1b3a')
for k in range(24): t=k/23; yy=300+k*34; r=410; w=math.sqrt(max(0,r*r-(yy-710)**2)); d.rectangle((512-w,yy,512+w,yy+34-max(0,k-9)*1.7),(255,int(200-130*t),int(80+40*t)))
for k in range(12): yy=1130+k*k*2.4; d.line((0,yy,W,yy),'#e0588a',3)
for k in range(-14,15): d.line((512+k*36,1130,512+k*190,H),'#e0588a',3)
d.rectangle((0,1122,W,1132),'#ffd9a0'); centro(d,96,'VERANO',150,'#ffd9a0',22); fin('verano',i)
# hojas
i,d=lienzo('#efe6d2')
for k in range(30):
    cx,cy,a,L=R.uniform(120,900),R.uniform(300,1330),R.uniform(0,6.28),R.uniform(80,190); cc=['#2f5d46','#6d8f4a','#b98a2f','#8a3b2c','#33543f'][k%5]; p=[]
    for t in np.linspace(0,1,24): p.append((t*L,math.sin(t*math.pi)*L*.24))
    p+= [(q[0],-q[1]) for q in p[::-1]]; p=[(cx+q[0]*math.cos(a)-q[1]*math.sin(a),cy+q[0]*math.sin(a)+q[1]*math.cos(a)) for q in p]; d.polygon(p,cc); d.line((cx,cy,cx+L*math.cos(a),cy+L*math.sin(a)),'#efe6d2',4)
d.rectangle((0,0,W,250),'#efe6d2'); centro(d,86,'OCTUBRE',128,'#33543f',16); fin('octubre',i)
# formas
i,d=lienzo('#e8ddc7'); CC=['#c8452f','#1f3f56','#d9a441','#2f5d46','#1c1a1a']
for a in range(6):
    for b in range(4):
        x0,y0=88+b*212,110+a*206; cc=CC[R.integers(5)]; c2=CC[R.integers(5)]; k=R.integers(5); d.rectangle((x0,y0,x0+200,y0+194),cc if k==4 else '#ddcfb4')
        if k==0: d.pieslice((x0-200,y0-194,x0+200,y0+194),0,90,cc)
        if k==1: d.ellipse((x0+10,y0+8,x0+190,y0+186),cc); d.ellipse((x0+60,y0+56,x0+140,y0+138),c2)
        if k==2: d.polygon([(x0,y0+194),(x0+200,y0),(x0+200,y0+194)],cc)
        if k==3: [d.rectangle((x0,y0+j*48,x0+200,y0+j*48+24),cc) for j in range(4)]
fin('formas',i)
# ciudad
i,d=lienzo('#f0c987')
for l in range(4):
    cc=['#dc9a63','#b0624a','#6d3a3f','#2c1f2c'][l]; x0=-20
    while x0<W: w=R.integers(60,150); h=R.integers(150,420)+(3-l)*150; d.rectangle((x0,H-h-130+l*20,x0+w,H),cc); [d.rectangle((x0+12+a*24,H-h-104+b*34,x0+22+a*24,H-h-88+b*34),'#f6dc9a') for a in range(int((w-18)//24)) for b in range(int(h//44)) if l>1 and R.random()<.4]; x0+=w+R.integers(4,22)
d.ellipse((650,190,850,390),'#f7efe0'); centro(d,84,'CAMBRIDGE',118,'#6d3a3f',12); fin('ciudad',i)
# ajedrez
i,d=lienzo('#23201e')
for a in range(8):
    for b in range(8): d.rectangle((112+b*100,300+a*100,212+b*100,400+a*100),'#e7dcc5' if (a+b)%2==0 else '#7a4a34')
d.ellipse((472,610,552,690),'#23201e'); d.polygon([(484,680),(540,680),(562,790),(462,790)],'#23201e'); d.rectangle((446,786,578,806),'#23201e')
centro(d,96,'TU TURNO',128,'#e7dcc5',16); centro(d,1190,'el tablero no se va a mover solo',50,'#b98a5a',2); fin('turno',i)
# frase
i,d=lienzo('#8c1f2f'); d.rectangle((70,70,954,1378),outline='#f3e6cf',width=8)
for k,t in enumerate(['NADIE','AVISA QUE','SE QUITA','SOLO']): centro(d,330+k*190,t,[190,130,150,210][k],'#f3e6cf',6)
fin('frase',i)
