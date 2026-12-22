"""Comprueba con python-chess que cada tablero tenga mate en una y guarda todas las jugadas que lo dan."""
import chess, json, random, sys
P={'n':'Caballo','b':'Alfil','r':'Torre','q':'Dama','k':'Rey','p':'Peón'}
# partidas al azar guiadas: se buscan posiciones naturales donde las blancas dan mate y hay una sola forma
random.seed(7); out=[]
def valor(b):
    v={1:1,2:3,3:3,4:5,5:9,6:0}; return sum(v[p.piece_type]*(1 if p.color else -1) for p in b.piece_map().values())
vistos=set()
while len(out)<24:
    b=chess.Board()
    for k in range(90):
        if b.is_game_over(): break
        L=list(b.legal_moves)
        if b.turn:
            m=[x for x in L if (b.push(x),b.is_checkmate(),b.pop())[1]]
            if len(m)==1 and k>14:
                pc=b.piece_at(m[0].from_square); f=b.board_fen(); n=len(b.piece_map())
                tipo=chess.piece_symbol(pc.piece_type)
                if n<=22 and sum(1 for o in out if o[3]==tipo)<7 and f not in vistos and not m[0].promotion:
                    vistos.add(f); out.append([f,[m[0].uci()],P[tipo]+' a '+chess.square_name(m[0].to_square),tipo,n])
                break
            # captura lo que valga mas, si no al azar
            c=[x for x in L if b.is_capture(x)]; b.push(random.choice(c if c and random.random()<.75 else L))
        else: b.push(random.choice(L))
out.sort(key=lambda o:o[4]); json.dump({"_nota":"Mate en una, blancas. [tablero, jugadas que dan mate, como se dice]. Generado y comprobado por tools/ajedrez.py","mates":[o[:3] for o in out]},open(sys.argv[1],'w'),ensure_ascii=False,indent=0)
print([(o[2],o[4]) for o in out])
