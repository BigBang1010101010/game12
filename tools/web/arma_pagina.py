# arma.py: pone en la pagina las direcciones de las partes ya subidas (y revisa que cada una sea la misma que hay aqui)
import json,hashlib,os,shutil
SUB={'motor.zip':('0fc2c7644a4edcc28f4959b75d70c2fc','001d3d2d'),'juego_0.zip':('c69a0244238d0189ca5f3d7b2c443562','1c4aaca4'),'juego_1.zip':('59bfc11dfed5f8b113c651f21fad1d61','d538a6ca'),
'juego_2.zip':('2b2e2118bb94d3a6b078c5ed6446babd','176c3629'),'juego_3.zip':('42f635adf3f1caf94a1dceb0516d20ba','9a488050'),'juego_4.zip':('b6e389b1281b0e39e5efe2cb5218871e','3cf7a210'),
'juego_5.zip':('4daf05fc11a0977e59a30b88b7bd88a0','9bcd747c'),'juego_6.zip':('65161d1e8b172dd579ddc15c0ac0d73d','4f7909cb'),'juego_7.zip':('a3a2a9696e00a298d71429edf78c769e','61b7c820'),
'juego_8.zip':('e9f9b1f378f246deb6199f48802d5d18','55e8e47e'),'juego_9.zip':('fe1cb6bcdd50cff2fa37ce15a40f8530','336ef4ba'),'juego_10.zip':('e9ae47a6b8d7e950f551adb7084dfd6a','de964846'),'juego_11.zip':('2a754ba43bafcfe8a09dbf7c2c61e262','96f6143d')}
W='/tmp/web_ud';s=open(W+'/index.html').read()
i,j=s.index('const PARTES = '),s.index(';\nconst $ =')
p=json.loads(s[i+len('const PARTES = '):j]);u=lambda n:'/_blob/'+SUB[n][0];files=[]
for n in p['motor']+p['juego']:
    h=hashlib.sha256(open(f'{W}/{n}','rb').read()).hexdigest();assert h[:8]==SUB[n][1],n
    files.append({'id':SUB[n][0],'from':'/home/claude/pub_ud/partes/'+n,'sha256':h})
q=dict(p,motor=[u(n) for n in p['motor']],juego=[u(n) for n in p['juego']],sellos={u(k):v for k,v in p['sellos'].items()})
F='/home/claude/pub_ud/final';shutil.rmtree(F,ignore_errors=True);os.makedirs(F)
open(F+'/index.html','w').write(s[:i]+'const PARTES = '+json.dumps(q)+s[j:])
for n in('index.js','index.audio.worklet.js','index.audio.position.worklet.js'):shutil.copy(f'{W}/{n}',F)
json.dump({'slug':'783dc82d-8b93-4781-ba52-2acc49cf7599','source':F,'files':files},open('/home/claude/pub_ud/subidas.json','w'))
print('ok',len(files))
