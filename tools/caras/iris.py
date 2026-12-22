"""Iris dibujado fibra por fibra + esclerotica con venas. Sale ojo_COLOR.png (frente del globo, 1024)"""
import numpy as np,cv2
T=1536;yy,xx=np.mgrid[0:T,0:T].astype('f');x=(xx/T-.5)*2;y=(yy/T-.5)*2;R=np.hypot(x,y);A=np.arctan2(y,x);rg=np.random.default_rng(4);RI=.46
def ruido_polar(na,nr,s):
    g=rg.random((nr,na)).astype('f');g=np.hstack([g,g[:,:4]]);u=((A/(2*np.pi)+.5)*na).astype('f');v=(np.clip(R/RI,0,1.2)/1.2*(nr-1)).astype('f');return cv2.remap(g,u,v,cv2.INTER_CUBIC,borderMode=cv2.BORDER_REFLECT)
C={'cafe':[(.30,.155,.065),(.13,.055,.022),(.50,.29,.12)],'miel':[(.42,.26,.10),(.20,.10,.035),(.62,.42,.18)],'azul':[(.34,.46,.58),(.13,.21,.32),(.58,.60,.55)],'verde':[(.34,.39,.26),(.14,.18,.10),(.52,.42,.20)],'gris':[(.42,.47,.50),(.18,.22,.26),(.58,.58,.52)],'negro':[(.13,.068,.034),(.05,.022,.010),(.24,.13,.06)]}
r=np.clip(R/RI,0,1);fib=.5*ruido_polar(420,7,1)+.3*ruido_polar(190,5,1)+.2*ruido_polar(900,4,1);fib=np.clip((fib-.28)/.44,0,1);gr=ruido_polar(60,9,1)
col0=.42+.05*ruido_polar(46,2,1)       # collarete
ven=np.zeros((T,T),'f')
for k in range(70):
    a=rg.uniform(0,6.28);p=np.array([np.cos(a),np.sin(a)])*rg.uniform(.92,1.05);d=-p/np.linalg.norm(p);w=rg.uniform(.4,1.3)
    for i in range(rg.integers(10,30)):
        q=p+d*.022;d=d+rg.normal(0,.33,2);d/=np.linalg.norm(d);cv2.line(ven,tuple(int(v) for v in ((p+1)/2*T*8)),tuple(int(v) for v in ((q+1)/2*T*8)),float(w*(1-i/32)),2 if w>.8 else 1,cv2.LINE_AA,3);p=q
        if np.linalg.norm(p)<.56: break
ven=cv2.GaussianBlur(ven,(0,0),1.1)
es=np.array([.80,.755,.725],'f')*np.ones((T,T,1),'f');es=es*(1-np.clip((R-.55)/.5,0,1)[...,None]*np.array([.10,.18,.19],'f'));es=es*(1-np.clip(ven,0,1)[...,None]*np.array([.05,.20,.19],'f'));es*=(.97+.06*cv2.GaussianBlur(rg.random((T,T)).astype('f'),(0,0),14)-.0)[...,None]
for n,(m,o,c) in C.items():
    m,o,c=[np.array(v,'f') for v in(m,o,c)];b=o+(m-o)*fib[...,None]*1.15;ce=np.exp(-((r-col0)/.13)**2)[...,None];b=b*(1-ce*.75)+(c*(.55+.6*fib[...,None]))*ce*.75;b*=(.72+.5*gr)[...,None];b*=(1-.80*np.clip((r-.78)/.22,0,1)**1.6)[...,None];pu=np.clip((r-.33)/.03,0,1)[...,None];b=b*pu*(.6+.4*np.clip((r-.33)/.1,0,1))[...,None]+.004*(1-pu)
    k=np.clip((R-RI*.985)/(RI*.085),0,1);k=(k*k*(3-2*k))[...,None];im=b*(1-k)+es*k;cv2.imwrite(f'/tmp/caras/prj/ojo_{n}.png',(np.clip(im,0,1)[...,::-1]*255).astype(np.uint8))
cv2.imwrite('/tmp/g.jpg',np.hstack([cv2.resize(cv2.imread(f'/tmp/caras/prj/ojo_{n}.png'),(480,480),interpolation=cv2.INTER_AREA) for n in('cafe','azul','verde','negro')]))
