"""Crea o completa arte/catalogo.json. No borra lo que ya se cambio a mano: solo agrega piezas que falten."""
import json, os, re
R = 'arte/catalogo.json'
viejo = json.load(open(R)) if os.path.exists(R) else {}
lee = lambda f: json.load(open(f))
F = 'res://arte/final/'
c = {"_nota": "Cada pieza tiene un nombre fijo. Para poner una version final, copia el archivo a la ruta de 'final' o cambia la ruta. Si no existe, el juego usa 'provisional'. Opciones de final: escala, giro (grados), mover [x, y, z]. Guia: ARTE.md"}
c["carpetas"] = {"texturas": "res://demo/texturas/", "texturas_hd": "res://demo/texturas/hd/", "cielos": "res://demo/texturas/cielos/",
  "posters": "res://demo/texturas/posters/", "gente": "res://demo/gente/", "gente_tex": "res://demo/gente/tex/", "pelo": "res://demo/pelo/"}
c["esqueletos"] = {"persona_" + g: {"provisional": {"modelo": f"res://demo/gente/cuerpo_{g}.glb"}} for g in "mf"}
c["escenarios"] = {"campus": {"provisional": {"modelo": "res://demo/modelos/campus.glb"}, "final": {"modelo": F + "escenarios/campus.glb"}},
  "calle": {"provisional": {"modelo": "res://demo/modelos/objetos.glb"}}}
c["naturaleza"] = {f"arbol{i}{s}": {"provisional": {"modelo": f"res://demo/modelos/arbol{i}{s}.res"}} for i in range(3) for s in ("", "_lejos")}
fin = lambda t, n: {"modelo": F + f"{t}/{n}.glb"}
c["calle"] = {n: {"provisional": {"parte": n}, "final": fin("calle", n)} for n in ["farol", "banca", "silla0", "silla1", "silla2", "silla3", "silla4", "carpa0", "carpa1"]}
c["edificios"] = {n: {"provisional": {"parte": p}, "medidas": m, "final": fin("edificios", n)} for n, p, m in [
  ("widener", "h_biblioteca", [80, 21, 105]), ("admisiones", "h_oficina", [27, 16, 48]), ("memorial_church", "h_capilla", [67, 67, 49]),
  ("dormitorio", "h_dormitorio", [23, 18, 36]), ("memorial_hall", "h_comedor", [97, 60, 64]), ("science_center", "h_ciencias", [141, 39, 95]),
  ("tribunal", "h_tribunal", [69, 21, 37]), ("ingenieria", "h_ingenieria", [55, 22, 79])]}
reparto = lee('demo/rostros/' + [f for f in os.listdir('demo/rostros') if f.endswith('.json') and '"gente"' in open('demo/rostros/' + f).read()][0])["gente"]
c["personajes"] = {n: {"provisional": {"armado": "cuerpo, cara, pelo y ropa por separado"}, "final": fin("personajes", n)} for n in reparto if not re.match(r"p_|j[mf]", n)}
for n in ["zara", "kai", "daniel", "julian", "adrian", "tu", "mama", "papa"]:
    c["personajes"][n] = {"provisional": {"armado": "cuerpo, cara, pelo y ropa por separado"}, "final": fin("personajes", n)}
c["prendas"] = {f[:-4]: {"provisional": {"modelo": "res://demo/gente/mallas/" + f}} for f in sorted(os.listdir('demo/gente/mallas')) if f.startswith('ropa_') and f.endswith('.res')}
c["muebles"] = {n: {"provisional": {"modelo": f"res://demo/muebles/{n}/{n}.gltf"}, "final": fin("muebles", n)} for n in sorted(os.listdir('demo/muebles')) if os.path.isdir('demo/muebles/' + n)}
for o in lee('demo/datos/cuarto.json')["objetos"]:
    c["muebles"]["cuarto_" + o["id"]] = {"nombre": o["nombre"], "medidas": o["t"], "provisional": {"armado": "MiCuarto"}, "final": fin("muebles", "cuarto_" + o["id"])}
c["objetos"] = {"john_harvard": {"provisional": {"modelo": "res://demo/modelos/estatua.glb"}, "final": fin("objetos", "john_harvard")}}
for n in ["escoba", "taza", "carpeta", "recuerdo_cohetes", "recuerdo_medicina", "recuerdo_derecho"]:
    c["objetos"][n] = {"provisional": {"armado": "Director"}, "final": fin("objetos", n)}
c["texturas"] = {"_nota": "Pon aqui solo las que cambien, con su nombre de archivo: {\"ladrillo.png\": {\"final\": \"res://arte/final/texturas/ladrillo.png\"}}"}
for k, v in viejo.items():
    if isinstance(v, dict) and k in c:
        for n, d in v.items():
            if isinstance(d, dict) and isinstance(c[k].get(n), dict):
                c[k][n].update(d)
            else:
                c[k][n] = d
json.dump(c, open(R, 'w'), ensure_ascii=False, indent=1)
print({k: len(v) for k, v in c.items() if isinstance(v, dict)})
