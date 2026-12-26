"""Revisa los guiones: lineas largas y mas de 6 lineas seguidas sin que el jugador haga algo."""
import re,sys
mal=0
for a in sys.argv[1:] or ['demo/datos/capitulos.txt']:
    esc='';n=0;vistos={}
    for num,l in enumerate(open(a),1):
        s=l.strip()
        if s.startswith('=='): esc=s[2:].strip();n=0;vistos={};continue
        if not s or s[0] in '#!@>': continue
        c=''
        if s[0]=='[': c,s=s[1:].split(']',1); s=s.strip()
        if s.startswith('*'): n=0;vistos={};continue
        if ':' not in s: continue
        q,t=s.split(':',1)
        if len(t.strip())>140: print(f'{a}:{num} [{esc}] {len(t.strip())} letras'); mal+=1
        # las lineas con condicion que se excluyen cuentan una sola vez
        k=re.split(r'[=>&|]',c.replace('!',''))[0].strip()
        if c and k in vistos: continue
        if c: vistos[k]=1
        n+=1
        if n==7: print(f'{a}:{num} [{esc}] mas de 6 lineas seguidas'); mal+=1
print('avisos:',mal)
