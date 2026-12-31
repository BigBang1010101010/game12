# arma.py: pone en la pagina las direcciones de las partes ya subidas (y revisa que cada una sea la misma que hay aqui)
import json,hashlib,os,shutil
SUB={'motor.zip':('0fc2c7644a4edcc28f4959b75d70c2fc','001d3d2d'),
'juego_0.zip':('c8a89aef3dc547ec274a9af8772b5e34','63832154'),'juego_1.zip':('4f3f5c39481183f124de5223c6f428a5','f1a6b17c'),
'juego_2.zip':('2140d5cd0bfad7092e59b6545ef28850','b8c7f43d'),'juego_3.zip':('3cc9e026f5b9ba8144bc1b18da32e5ed','7161f736'),
'juego_4.zip':('0400f63366f0649b16d97bfc1f2d803b','d46d5ebd'),'juego_5.zip':('4dd4cebd6ebec64a051464828c94ca44','f9ab3ce5'),
'juego_6.zip':('d11848f9f49dd59ff165aa5eb0c7d495','409c236c'),'juego_7.zip':('8572aec480fe0122b2af675ed21784c3','8cb2f917'),
'luego_0.zip':('8d8475b134e90b08afccfb3bccf32f81','8f1d9b8f'),'luego_1.zip':('667bea8a719a6bbbc019a1e591b0c43a','68dca6db'),
'luego_2.zip':('6faea9e4c7770f6f9fbc5946373d3526','c826f104'),'luego_3.zip':('6a8b40ffd8ef6b999909cccba15d2838','f36aab74')}
W='/tmp/web_ud';s=open(W+'/index.html').read()
i,j=s.index('const PARTES = '),s.index(';\nconst $ =')
p=json.loads(s[i+len('const PARTES = '):j]);u=lambda n:'/_blob/'+SUB[n][0];files=[]
for n in p['motor']+p['juego']+p['luego']:
    h=hashlib.sha256(open(f'{W}/{n}','rb').read()).hexdigest();assert h[:8]==SUB[n][1],n
    files.append({'id':SUB[n][0],'from':'/home/claude/pub_ud/partes/'+n,'sha256':h})
q=dict(p,motor=[u(n) for n in p['motor']],juego=[u(n) for n in p['juego']],luego=[u(n) for n in p['luego']],sellos={u(k):v for k,v in p['sellos'].items()})
F='/home/claude/pub_ud/final';shutil.rmtree(F,ignore_errors=True);os.makedirs(F)
open(F+'/index.html','w').write(s[:i]+'const PARTES = '+json.dumps(q)+s[j:])
for n in('index.js','index.audio.worklet.js','index.audio.position.worklet.js'):shutil.copy(f'{W}/{n}',F)
json.dump({'slug':'783dc82d-8b93-4781-ba52-2acc49cf7599','source':F,'files':files},open('/home/claude/pub_ud/subidas.json','w'))
print('ok',len(files))
