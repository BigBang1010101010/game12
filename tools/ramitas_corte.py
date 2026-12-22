import bpy,sys,math,numpy as np,mathutils
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath='/tmp/arb/t2/t.gltf')
ob=[o for o in bpy.data.objects if o.type=='MESH'][0]; me=ob.data
bpy.context.view_layer.objects.active=ob; ob.select_set(True); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
S=bpy.context.scene; S.render.engine='CYCLES'; S.cycles.device='CPU'; S.cycles.samples=40; S.cycles.use_denoising=False; S.cycles.max_bounces=3; S.cycles.transparent_max_bounces=24
S.render.film_transparent=True; S.render.resolution_x=S.render.resolution_y=1024; S.view_settings.view_transform='Standard'; S.render.image_settings.color_mode='RGBA'
W=bpy.data.worlds.new('w'); S.world=W; W.use_nodes=True; W.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); W.node_tree.nodes['Background'].inputs[1].default_value=.75
sun=bpy.data.lights.new('s','SUN'); sun.energy=1.6; so=bpy.data.objects.new('s',sun); S.collection.objects.link(so)
cam=bpy.data.cameras.new('c'); cam.type='ORTHO'; co=bpy.data.objects.new('c',cam); S.collection.objects.link(co); S.camera=co
n=len(me.polygons); cen=np.empty(n*3,'f'); me.polygons.foreach_get('center',cen); cen=cen.reshape(-1,3); mi=np.empty(n,'i'); me.polygons.foreach_get('material_index',mi)
names=[m.name for m in me.materials]; il=[i for i,x in enumerate(names) if 'leaves' in x][0]; it=[i for i,x in enumerate(names) if 'trunk' in x][0]
lv=cen[mi==il]; print('hojas polys',len(lv),lv.min(0),lv.max(0)); C=lv.mean(0)
PAL=[((.62,.40,.05),(.80,.56,.12),(.42,.36,.07)),((.55,.17,.03),(.74,.32,.06),(.62,.42,.09)),((.20,.27,.05),(.36,.38,.08),(.55,.40,.08)),((.36,.045,.03),(.55,.12,.05),(.50,.23,.07))]
def lin(c): return tuple(x**1.0 for x in c)+(1,)
def mat(p):
    m=me.materials[il]; t=m.node_tree; N,L=t.nodes,t.links
    im=[x for x in N if x.type=='TEX_IMAGE' and x.image and 'alpha' in x.image.name][0]
    for x in list(N):
        if x.name.startswith('Z_'): N.remove(x)
    def nn(k,name): x=N.new(k); x.name='Z_'+name; return x
    g=nn('ShaderNodeNewGeometry','g'); r=nn('ShaderNodeValToRGB','r'); e=r.color_ramp.elements; e[0].color=lin(p[0]); e[1].color=lin(p[1]); e2=e.new(.8); e2.color=lin(p[2]); e[1].position=.45; L.new(g.outputs['Random Per Island'],r.inputs[0])
    bw=nn('ShaderNodeRGBToBW','b'); L.new(im.outputs[0],bw.inputs[0]); mm=nn('ShaderNodeMath','m'); mm.operation='MULTIPLY'; L.new(bw.outputs[0],mm.inputs[0]); mm.inputs[1].default_value=6.0
    vm=nn('ShaderNodeVectorMath','v'); vm.operation='SCALE'; L.new(r.outputs[0],vm.inputs[0]); L.new(mm.outputs[0],vm.inputs['Scale'])
    d=nn('ShaderNodeBsdfDiffuse','d'); L.new(vm.outputs[0],d.inputs[0]); tl=nn('ShaderNodeBsdfTranslucent','t'); L.new(vm.outputs[0],tl.inputs[0]); mx=nn('ShaderNodeMixShader','x'); mx.inputs[0].default_value=.35; L.new(d.outputs[0],mx.inputs[1]); L.new(tl.outputs[0],mx.inputs[2])
    tr=nn('ShaderNodeBsdfTransparent','tr'); ma=nn('ShaderNodeMixShader','ma'); L.new(im.outputs['Alpha'],ma.inputs[0]); L.new(tr.outputs[0],ma.inputs[1]); L.new(mx.outputs[0],ma.inputs[2])
    o=[x for x in N if x.type=='OUTPUT_MATERIAL'][0]; L.new(ma.outputs[0],o.inputs[0])
im=[x for x in me.materials[il].node_tree.nodes if x.type=='TEX_IMAGE' and 'alpha' in x.image.name][0].image; px=np.array(im.pixels[:],'f').reshape(-1,4); a=px[:,3]>.5; print('media hoja',px[a,:3].mean(0),'alfa',a.mean())
def toma(dirv,centro,ancho,fondo,out):
    dirv=Vector(dirv).normalized(); co.location=Vector(centro)+dirv*3; co.rotation_euler=dirv.to_track_quat('Z','Y').to_euler(); cam.ortho_scale=ancho; cam.clip_start=3-fondo/2; cam.clip_end=3+fondo/2
    so.rotation_euler=(co.rotation_euler.to_matrix()@mathutils.Euler((-.7,.5,0)).to_matrix()).to_euler(); S.render.filepath=out; bpy.ops.render.render(write_still=True)
S.view_settings.exposure=0
nv=len(me.vertices); vc=np.empty(nv*3,'f'); me.vertices.foreach_get('co',vc); vc=vc.reshape(-1,3)
ne=len(me.edges); ed=np.empty(ne*2,'i'); me.edges.foreach_get('vertices',ed); ed=ed.reshape(-1,2)
np.savez('/tmp/arb/m.npz',ed=ed,vc=vc)
import subprocess
subprocess.run(['/tmp/pv/bin/python','-c','''
import numpy as np,scipy.sparse as sp
from scipy.sparse.csgraph import connected_components as cc
d=np.load("/tmp/arb/m.npz");e=d["ed"];n=len(d["vc"]);k,l=cc(sp.coo_matrix((np.ones(len(e),"b"),(e[:,0],e[:,1])),shape=(n,n)),directed=False)
c=np.stack([np.bincount(l,d["vc"][:,i],k) for i in range(3)],1)/np.bincount(l,minlength=k)[:,None];np.savez("/tmp/arb/l.npz",l=l,c=c.astype("f"));print("islas",k)'''],check=True)
d=np.load('/tmp/arb/l.npz'); lab=d['l']; ic=d['c']
ls=np.empty(n,'i'); me.polygons.foreach_get('loop_start',ls); lv0=np.empty(len(me.loops),'i'); me.loops.foreach_get('vertex_index',lv0); pl=lab[lv0[ls]]
R=.40; hojas=np.unique(pl[mi==il]); hc=ic[hojas]; r=np.random.default_rng(5)
# centros de ramillete: donde hay muchas hojas en la orilla de la copa
cand=hc[r.choice(len(hc),260,False)]; dens=np.array([(np.linalg.norm(hc-c,axis=1)<R).sum() for c in cand]); o=np.argsort(dens)
eleg=[]
for q in o[int(.62*len(o)):int(.97*len(o))][::-1]:
    if all(np.linalg.norm(cand[q]-e)>.75 for e in eleg): eleg.append(cand[q])
    if len(eleg)==4: break
print('hojas por ramillete',[(np.linalg.norm(hc-c,axis=1)<R).sum() for c in eleg])
base=ob
import bmesh
for k,c in enumerate(eleg):
    dd=np.linalg.norm((ic-c)*[1,1,1.15],axis=1); fuera=dd+0.07*np.sin(ic[:,0]*23+ic[:,2]*17+k)
    keep=np.zeros(n,bool); keep[(mi==il)&(fuera[pl]<R)]=True; keep|=(mi!=il)&(mi!=it)&(np.linalg.norm(cen-c,axis=1)<R*.95)
    me.polygons.foreach_set('hide',~keep); 
    nm=me.copy(); no=bpy.data.objects.new('r',nm); S.collection.objects.link(no); base.hide_render=True
    bm=bmesh.new(); bm.from_mesh(nm); bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.hide],context='FACES'); bm.to_mesh(nm); bm.free(); nm.update()
    mat(PAL[k])
    for x in me.materials[il].node_tree.nodes:
        if x.name=='Z_m': x.inputs[1].default_value=4.4
    dirs=Vector((c[0]-C[0],c[1]-C[1],.25)); lat=Vector((-dirs.y,dirs.x,.15))
    so.data.energy=1.1; W.node_tree.nodes['Background'].inputs[1].default_value=.62
    S.cycles.samples=64; toma(lat,c,2.08*R,4,f'/tmp/arb/r{k}.png'); S.collection.objects.unlink(no)
