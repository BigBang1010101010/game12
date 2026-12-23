"""Lee fotos.txt. Una linea "8* nombre ..." se reparte entre 8 maquinas: cada una dibuja un tramo del mismo clip."""
import json, re
R = []
for l in open('.github/fotos.txt'):
    l = l.strip()
    if not l or l[0] == '#': continue
    m = re.match(r'(\d+)\* (\S+) (.*)', l)
    if m: R += [f'{m[2]}_p{i:02d} {m[3]} PARTE={i}/{m[1]}' for i in range(int(m[1]))]
    else: R.append(l)
print(json.dumps(R))
