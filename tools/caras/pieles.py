import sys,glob,os,numpy as np,cv2
from PIL import Image
s,a=sys.argv[1:3];R=glob.glob(f'/tmp/caras/Microsoft-Rocketbox/Assets/Avatars/*/{a}')[0];D='/tmp/caras/prj/'
f=lambda k:Image.open(glob.glob(f'{R}/Textures/*{k}.tga')[0])
c=np.asarray(f('head_color').convert('RGB')).astype('f')/255; n=np.asarray(f('head_normal').convert('RGB')).astype('f')/255; sp=np.asarray(f('head_specular').convert('L')).astype('f')/255
l=c@np.array([.3,.59,.11],'f'); G=lambda x,k:cv2.GaussianBlur(x,(0,0),k)
hp=(G(l,.7)-G(l,3.2))/(G(l,8)+.08); hp=np.clip(hp,-.25,.25)
gx=cv2.Sobel(hp,cv2.CV_32F,1,0,ksize=3); gy=cv2.Sobel(hp,cv2.CV_32F,0,1,ksize=3)
n2=n.copy(); n2[...,0]=np.clip(n[...,0]-gx*.26,0,1); n2[...,1]=np.clip(n[...,1]+gy*.26,0,1)
# mascara de pelo: poco saturado hacia rojo y oscuro frente a su piel
piel=np.median(c[900:1150,900:1150].reshape(-1,3),0) if 0 else np.median(c[620:760,700:1300].reshape(-1,3),0); pl=float(piel@[.3,.59,.11]); print('piel',piel.round(2))
h=np.clip((pl*.62-G(l,5))/(pl*.18),0,1); 
c2=np.clip(c+(c-G(c,1.6))*.5,0,1)
Image.fromarray((c2*255).astype(np.uint8)).save(D+s+'_c.png'); Image.fromarray((n2*255).astype(np.uint8)).save(D+s+'_n.png'); Image.fromarray(np.dstack([sp,h,np.clip(.5+hp*2,0,1)]).__mul__(255).astype(np.uint8)).save(D+s+'_s.png'); o=f('opacity_color')
oa=np.asarray(o.convert('RGBA')).copy(); al=oa[...,3]; m=(al>40).astype(np.uint8); rgb=oa[...,:3].astype('f'); w=G(m.astype('f'),12)[...,None]; fill=np.dstack([G(rgb[...,i]*m,12) for i in range(3)])/np.maximum(w,1e-3); rgb=np.where(m[...,None]>0,rgb,np.clip(fill,0,255)); Image.fromarray(np.dstack([rgb,al]).astype(np.uint8)).save(D+s+'_o.png')
