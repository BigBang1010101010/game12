"""Pliegues de la tela lisa: caidas largas y diagonales cortas, sin costura al repetirse. uso: python tools/pliegues.py"""
import numpy as np, cv2, sys
N=512; rg=np.random.default_rng(9); fy=np.fft.fftfreq(N)*N; fx=np.fft.fftfreq(N)*N; FX,FY=np.meshgrid(fx,fy)
def campo(cx,cy,sx,sy,s):
    w=np.fft.fft2(rg.standard_normal((N,N))); g=np.exp(-((FX-cx)**2/(2*sx**2)+(FY-cy)**2/(2*sy**2)))+np.exp(-((FX+cx)**2/(2*sx**2)+(FY+cy)**2/(2*sy**2))); r=np.fft.ifft2(w*g).real; r/=r.std(); return r*s
# caidas largas, casi verticales, y unas diagonales mas cortas; nada de remolinos
a=campo(3.2,.6,1.3,.8,1.0); b=campo(5.5,2.6,1.6,1.4,.55); c=campo(1.5,3.0,1.0,1.3,.35); f=campo(11,3,4,3,.16)
h=np.tanh(a*.9)+np.tanh(b)*.55+c*.5+f; h=(h-h.min())/(h.max()-h.min())
gx=(np.roll(h,-1,1)-np.roll(h,1,1))*N/9; gy=(np.roll(h,-1,0)-np.roll(h,1,0))*N/9; n=np.dstack([-gx,-gy,np.ones_like(h)]); n/=np.linalg.norm(n,axis=2,keepdims=True)
o=np.dstack([h,n[...,1]*.5+.5,n[...,0]*.5+.5]); cv2.imwrite("demo/personajes/tex/pliegues.png",(np.clip(o,0,1)*255).round().astype(np.uint8)); print(h.mean(),h.std())
