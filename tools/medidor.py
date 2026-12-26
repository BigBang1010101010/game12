"""Medidor de diversión: la misma regla para la demo y para el juego anterior.
Uso: python tools/medidor.py nombre=bitacora.json [nombre=otra.json ...]
Lee lo que apuntó demo/codigo/hora/bitacora.gd (o vigia.gd en el juego anterior) y califica, de 0 a 100, si el diseño
cumple condiciones que en estudios se asocian con pasarla bien. NO mide diversión: eso solo lo dicen personas jugando.
Cada condición trae su estudio en DEMO.md. La curva de ánimo usa la forma del modelo de Rutledge (2014): lo que salió
mejor o peor de lo esperado, con memoria que se apaga (0.61 por evento)."""
import json, sys, math
def rampa(x, malo, bueno): return max(0.0, min(1.0, (x - malo) / (bueno - malo)))
def meseta(x, a, b, c, d): return rampa(x, a, b) if x < b else (1.0 if x <= c else rampa(x, d, c))
ESPERA = {0: .75, 1: .62, 2: .45}
def animo(evs):
    """eventos con resultado -> [(t, animo)]; 0 es el punto de partida"""
    m, c, g = 0.0, [], .61
    for e in evs:
        r = None
        if e['k'] == 'termina': ev = ESPERA.get(int(e.get('nivel', 1)), .6); r = (1.0 if e.get('gano') else 0.0) - ev + .3 * (e.get('p', .5) - .5)
        elif e['k'] == 'encierra': r = .35 if e.get('bien') else -.2
        elif e['k'] in ('pista', 'tacha', 'resuelve', 'carta', 'inicio'): r = .3
        elif e['k'] == 'monton': r = .06 * min(int(e.get('r', 1)), 4)
        elif e['k'] == 'choque': r = -.12
        elif e['k'] in ('lugar', 'saluda'): r = .15
        if r is None: continue
        m = g * m + r; c.append((e['t'], m))
    return c
def mide(b):
    ev = b['evs']; T = b['t']; mi = T / 60
    el = [e for e in ev if e['k'] == 'elige']; tq = [e for e in ev if e['k'] in ('elige', 'encierra', 'toca', 'tacha', 'saluda', 'monton', 'otra')]
    te = [e for e in ev if e['k'] == 'termina']; pi = sorted([0.0] + [e['t'] for e in ev if e['k'] in ('pista', 'adrian', 'resuelve', 'carta', 'inicio')] + [T])
    x = {}
    x['Mandas tú (% del tiempo)'] = (100 * b['control'] / T, rampa(100 * b['control'] / T, 25, 60))
    x['Segundos hasta poder jugar'] = (b['primer_control'], rampa(b['primer_control'], 90, 12))
    x['Rato más largo sin poder hacer nada (s)'] = (b['peor'][0], rampa(b['peor'][0], 90, 25))
    x['Decisiones y toques con respuesta, por minuto'] = (len(tq) / mi, rampa(len(tq) / mi, 1, 5))
    yo = [e for e in el if not e.get('puerta')]; py = 100 * sum(1 for e in yo if e.get('yo')) / max(1, len(yo)) if any('yo' in e for e in yo) else None
    x['Respuestas que hablan de ti (%)'] = (py if py is not None else 0, rampa(py or 0, 0, 50))
    hu = max(b_ - a for a, b_ in zip(pi, pi[1:])) / 60 if len(pi) > 2 else mi
    x['Minutos más largos sin una pista nueva'] = (hu, rampa(hu, 15, 5.5))
    dif = len({e['id'] for e in te}); x['Formas distintas de jugar, cada 10 min'] = (10 * dif / mi, meseta(10 * dif / mi, 0, 1.6, 4.2, 8))
    pri = {}
    for e in te: pri.setdefault(e['id'], e)
    pr = 100 * sum(bool(e.get('gano')) for e in pri.values()) / max(1, len(pri)); x['Ganas a la primera (%)'] = (pr, meseta(pr, 10, 50, 80, 105) if te else 0)
    ce = 100 * sum(bool(e.get('cerca')) for e in te) / max(1, len(te)); x['Partidas que se deciden por poquito (%)'] = (ce, rampa(ce, 0, 35))
    x['Palabras que lees por minuto'] = (b['palabras'] / mi, rampa(b['palabras'] / mi, 130, 65))
    cu = animo(ev); ba = 0; ult = 0
    for t, m in cu:
        if m > .05: ba = max(ba, t - ult); ult = t
    ba = max(ba, T - ult) / 60; x['Minutos más largos sin algo que salga mejor de lo esperado'] = (ba, rampa(ba, 10, 3))
    lu = len({e.get('id') for e in te} | {e['id'] for e in ev if e['k'] == 'lugar'}); x['Lugares distintos, cada 10 min'] = (10 * lu / mi, rampa(10 * lu / mi, 0, 4))
    P = [12, 7, 10, 10, 8, 10, 9, 8, 7, 8, 7, 4]
    return x, sum(p * v[1] for p, v in zip(P, x.values())) / sum(P) * 100, T
if __name__ == '__main__':
    r = {}
    for a in sys.argv[1:]:
        n, f = a.split('='); r[n] = mide(json.load(open(f)))
    k = list(next(iter(r.values()))[0]); w = max(len(q) for q in k) + 2
    print(' ' * w + ''.join(f'{n:>22}' for n in r))
    print(f"{'Minutos jugados':<{w}}" + ''.join(f'{r[n][2] / 60:>22.1f}' for n in r))
    for q in k: print(f'{q:<{w}}' + ''.join(f"{r[n][0][q][0]:>14.1f} ({100 * r[n][0][q][1]:>4.0f})" for n in r))
    print(f"{'ÍNDICE (0 a 100)':<{w}}" + ''.join(f'{r[n][1]:>22.0f}' for n in r))
