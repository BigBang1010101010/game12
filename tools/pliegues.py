# relieve de pliegues suaves de tela, sin costura: crestas alargadas y torcidas (propio, sin fotos)
import numpy as np, cv2
n=512; rg=np.random.default_rng(7); f=np.fft.fftfreq(n)*n; fy,fx=np.meshgrid(f,f,indexing='ij')
def ruido(c,an,ang):
    a=np.deg2rad(ang); u=fx*np.cos(a)+fy*np.sin(a); v=-fx*np.sin(a)+fy*np.cos(a); r=np.sqrt((u*an)**2+v**2)
    x=np.fft.ifft2(np.fft.fft2(rg.normal(size=(n,n)))*np.exp(-((r-c)/(c*.35))**2)).real; return x/x.std()
def tuerce(h,dx,dy):
    y,x=np.mgrid[0:n,0:n].astype(np.float32); return cv2.remap(np.tile(h,(3,3)).astype(np.float32),x+n+dx.astype(np.float32),y+n+dy.astype(np.float32),cv2.INTER_LINEAR)
w1,w2=ruido(2,1,0)*22,ruido(2,1,0)*22; H=np.zeros((n,n))
for c,an,ang,p in ((3,2.6,25,1.),(4,2.4,-35,.8),(7,2.2,10,.35)):
    r=tuerce(ruido(c,an,ang),w1,w2); H+=p*np.exp(-np.abs(r)*1.5)
H=np.fft.ifft2(np.fft.fft2(H)*np.exp(-(fx**2+fy**2)/(2*30**2))).real; H=(H-H.min())/(H.max()-H.min())
gx=(np.roll(H,-1,1)-np.roll(H,1,1))*14; gy=(np.roll(H,-1,0)-np.roll(H,1,0))*14; z=1/np.sqrt(gx**2+gy**2+1)
o=np.dstack([H,H*0+1,-gy*z*-1*.5+.5,-gx*z*.5+.5]); im=np.dstack([H, -(-gy)*z*.5+.5, -gx*z*.5+.5])  # BGR = alto, y, x
cv2.imwrite('/home/claude/game12/demo/personajes/tex/pliegues.png',(np.clip(im,0,1)*255).astype(np.uint8)); cv2.imwrite('/tmp/pl.jpg',np.hstack([(np.clip(im,0,1)*255).astype(np.uint8),np.dstack([H]*3)*255]))
