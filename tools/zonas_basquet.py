import math
ARO=(0,3.05,-13.7);TABLA=-14.13;RB=.12;RA=.2286;G=9.81
S=[(0,-8.6),(2.9,-9.6),(-2.9,-9.6),(0,-7.4),(4.3,-11.2),(-4.3,-11.2),(2.6,-7.8),(0,-6.6)]
def v0(de,ang):
    L=math.hypot(ARO[0]-de[0],ARO[2]-de[2]);h=ARO[1]-de[1];t=math.tan(ang)
    return math.sqrt(max(G*L*L/(2*math.cos(ang)**2*max(L*t-h,.01)),1))
def sim(de,v):
    p=list(de);v=list(v);dt=1/120
    for i in range(420):
        v[1]-=G*dt;a=p[:]
        for k in range(3):p[k]+=v[k]*dt
        if p[2]-RB<TABLA and a[2]-RB>=TABLA and abs(p[0])<.9+RB and 2.9-RB<p[1]<3.95+RB:
            p[2]=TABLA+RB;v[2]=abs(v[2])*.62;v[0]*=.9
        qx=p[0]-ARO[0];qz=p[2]-ARO[2];l=math.hypot(qx,qz)
        if l>.001:
            c=(ARO[0]+qx/l*RA,ARO[1],ARO[2]+qz/l*RA);n=[p[k]-c[k] for k in range(3)];m=math.sqrt(sum(x*x for x in n))
            if m<RB+.012:
                nn=[x/m for x in n]
                for k in range(3):p[k]=c[k]+nn[k]*(RB+.013)
                vn=sum(v[k]*nn[k] for k in range(3))
                if vn<0:
                    for k in range(3):v[k]=(v[k]-nn[k]*vn*1.58)*.94
        if a[1]>ARO[1]>=p[1] and math.hypot(p[0]-ARO[0],p[2]-ARO[2])<RA-.03:return True
        if p[1]<2.2 and v[1]<0:return False
    return False
for A in (44,50,56,62):
    r=[]
    for s in S:
        h=(ARO[0]-s[0],ARO[2]-s[1]);l=math.hypot(*h);h=(h[0]/l,h[1]/l);de=(s[0]+h[0]*.32,2.12,s[1]+h[1]*.32);an=math.radians(A)
        z=[];a=-1
        for i in range(201):
            k=i/200;v=v0(de,an)*(.82+.36*k);ok=sim(de,(h[0]*math.cos(an)*v,math.sin(an)*v,h[1]*math.cos(an)*v))
            if ok and a<0:a=k
            elif not ok and a>=0:z.append((round(a,2),round(k,2)));a=-1
        r.append(z)
    print(A,r)
print('---- tabla')
T={}
for si,s in enumerate(S):
    h=(ARO[0]-s[0],ARO[2]-s[1]);l=math.hypot(*h);h=(h[0]/l,h[1]/l);de=(s[0]+h[0]*.32,2.12,s[1]+h[1]*.32)
    fila=[]
    for A in range(44,63,2):
        an=math.radians(A);z=[];a=-1
        for i in range(0,301):
            k=i/300;v=v0(de,an)*(.82+.36*k);ok=sim(de,(h[0]*math.cos(an)*v,math.sin(an)*v,h[1]*math.cos(an)*v))
            if ok and a<0:a=k
            elif not ok and a>=0:
                z.append([a,k-1/300]);a=-1
        # junta tramos con hueco chico y quita astillas
        r=[]
        for q in z:
            if q[1]-q[0]<.012:continue
            if r and q[0]-r[-1][1]<.03 and False:r[-1][1]=q[1]
            else:r.append(q)
        r.sort(key=lambda q:q[0]-q[1]);r=sorted(r[:2])
        fila.append([[round(x,3) for x in q] for q in r])
    T[si]=fila
for si in T: print(si,T[si])
import json;json.dump([T[i] for i in range(8)],open('/tmp/zonas.json','w'))
