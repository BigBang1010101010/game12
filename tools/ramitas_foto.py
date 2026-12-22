"""Atlas de ramilletes sacados de un arbol escaneado (Poly Haven, tree_small_02, CC0) y pintados de otono.
Uso: python tools/ramitas_foto.py CARPETA_CON_r0..r3.png demo/texturas/hd/ramitas.png  (los r*.png salen de tools/ramitas_corte.py en Blender)"""
import cv2,numpy as np,sys
from scipy import ndimage as nd
A=[]
for k in range(4):
    a=cv2.imread(f'{sys.argv[1]}/r{k}.png',-1).astype(np.float32)/255; al=a[...,3]; c=a[...,:3]/np.maximum(al,1e-3)[...,None]*(al>0)[...,None]; c=np.clip(c,0,1)
    mx=c.max(2); mn=c.min(2); rama=((mx<.20)&(mx-mn<.10))|((mx-mn)/np.maximum(mx,.01)<.12)
    c[rama]=np.array([.20,.25,.30])*(.6+2.2*mx[rama][:,None])
    # sin tocones: la parte baja de las ramas se desvanece
    yy=np.linspace(0,1,1024)[:,None]; al=al*np.where(rama&(yy>.80),0,1)
    al=cv2.GaussianBlur(al.astype(np.float32),(0,0),.6); al[:5]=al[-5:]=0; al[:,:5]=al[:,-5:]=0
    # color de fondo = vecino mas cercano, para que las orillas no salgan negras al reducir
    i=nd.distance_transform_edt(al<.5,return_distances=False,return_indices=True); c=c[i[0],i[1]]
    lejos=cv2.GaussianBlur(c,(0,0),12); d=nd.distance_transform_edt(al<.5)[...,None]; c=np.where(d>10,lejos,c)
    A.append(np.dstack([c,al]))
cv2.imwrite(sys.argv[2],(np.hstack(A)*255).astype(np.uint8)); print([round(float((x[...,3]>.4).mean()),2) for x in A])
