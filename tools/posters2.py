"""Pósters que solo se ganan jugando (demo/texturas/posters). 512x724, con cairo."""
import cairocffi as c, math, random, cv2, numpy as np
W,H=512,724
OUT='demo/texturas/posters/'
def hx(s,a=1): return (int(s[0:2],16)/255,int(s[2:4],16)/255,int(s[4:6],16)/255,a)
def lienzo(bg):
    s=c.ImageSurface(c.FORMAT_RGB24,W,H);x=c.Context(s);x.set_source_rgba(*hx(bg));x.paint();x.select_font_face('Goudy Bookletter 1911');return s,x
def t(x,txt,y,tam,col,ax=W/2,al='c'):
    x.set_font_size(tam);x.set_source_rgba(*hx(col));e=x.text_extents(txt);x.move_to(ax-(e[2]/2+e[0] if al=='c' else 0),y);x.show_text(txt)
def guarda(s,n):
    a=np.frombuffer(s.get_data(),np.uint8).reshape(H,W,4)[:,:,:3].copy();cv2.imwrite(OUT+n+'.jpg',a,[1,93])
# 41
s,x=lienzo('efe6d2')
for i in range(41):
    a,b=i%6,i//6;x.rectangle(56+a*68,64+b*66,52,40);x.set_source_rgba(*hx('a51c30' if i==13 else '2a1d16'));x.set_line_width(3);x.stroke()
    x.move_to(56+a*68,64+b*66);x.line_to(82+a*68,88+b*66);x.line_to(108+a*68,64+b*66);x.stroke()
t(x,'Cuarenta y uno',610,58,'2a1d16');t(x,'no eras tú, era un cuadrito vacío',656,24,'a51c30');guarda(s,'cuarentayuno')
# planta
s,x=lienzo('f0c24b')
x.set_source_rgba(*hx('b5583a'));x.move_to(186,470);x.line_to(326,470);x.line_to(306,590);x.line_to(206,590);x.close_path();x.fill()
x.set_source_rgba(*hx('2f5a45'));random.seed(3)
for k in range(9):
    an=-1.3+k*.325;x.save();x.translate(256,470);x.rotate(an);x.scale(1,1);x.move_to(0,0);x.curve_to(-46,-110,-30,-220,0,-300+abs(an)*70);x.curve_to(30,-220,46,-110,0,0);x.fill();x.restore()
t(x,'La planta se movió',660,46,'2a1d16');guarda(s,'planta')
# trueno
s,x=lienzo('231a2e')
for k in range(7):
    for l in (0,1):
        x.set_source_rgba(*hx('8c1f2f' if k%2 else 'a52a3c'));w=26;x.rectangle((k*w) if l==0 else W-(k+1)*w,0,w,H*.8);x.fill()
x.set_source_rgba(*hx('ffd24a'));x.move_to(280,90);x.line_to(200,330);x.line_to(256,330);x.line_to(216,540);x.line_to(334,270);x.line_to(270,270);x.line_to(322,90);x.close_path();x.fill()
t(x,'Sin trueno nadie corre',664,42,'f2efe6');guarda(s,'trueno')
# 53
s,x=lienzo('b5643c')
for i in range(8):
    for j in range(11):
        if (i+j)%2: x.set_source_rgba(*hx('a85a35'));x.rectangle(i*64,j*66,64,66);x.fill()
x.set_source_rgba(*hx('e9e4d8'));x.rectangle(166,220,180,230);x.fill();x.set_source_rgba(*hx('1f1f24'))
for a in (0,1):
    for b in range(3): x.rectangle(130 if a==0 else 350,214+b*88,32,64);x.fill()
x.set_source_rgba(*hx('27406e'));x.rectangle(186,340,140,86);x.fill()
t(x,'¡Cincuenta y tres!',586,54,'fff2cf');t(x,'(también es un dato)',632,26,'fff2cf');guarda(s,'cincuentaytres')
# violines
s,x=lienzo('1f2f3a')
for k in range(14):
    a,b=k%7,k//7;ux=74+a*60;uy=170+b*220
    x.set_source_rgba(*hx('ffd98a' if k==13 else '6d8795'));x.save();x.translate(ux,uy);x.arc(0,-26,17,0,7);x.fill();x.arc(0,16,22,0,7);x.fill();x.rectangle(-3,-100,6,70);x.fill();x.restore()
t(x,'Catorce violines',600,52,'f2efe6');t(x,'hoy sí',646,28,'ffd98a');guarda(s,'violines')
# llueve
s,x=lienzo('141a26');random.seed(5)
for i in range(300):
    a,b=random.random()*W,random.random()*H;x.set_source_rgba(.6,.7,.85,.3);x.set_line_width(1.6);x.move_to(a,b);x.line_to(a-4,b+20);x.stroke()
x.set_source_rgba(*hx('0b0e14'));x.rectangle(0,560,W,H);x.fill();x.rectangle(300,250,150,320);x.set_source_rgba(*hx('1b2230'));x.fill()
x.set_source_rgba(*hx('ffcf70'));x.rectangle(350,310,34,42);x.fill()
x.set_source_rgba(*hx('c8cedb'));x.arc(170,474,12,0,7);x.fill();x.rectangle(165,486,10,46);x.fill();x.rectangle(162,530,5,32);x.fill();x.rectangle(173,530,5,32);x.fill()
t(x,'Le falta objetivo',640,48,'c8cedb');guarda(s,'llueve')
# tantito
s,x=lienzo('c9803f')
x.set_source_rgba(*hx('4a4a52'));x.arc(256,360,150,0,math.pi);x.fill();x.rectangle(90,344,332,20);x.fill()
for k in range(5):
    x.set_source_rgba(1,1,1,.55);x.set_line_width(9);y=320;x.move_to(156+k*50,y);x.curve_to(126+k*50,y-60,186+k*50,y-110,156+k*50,y-180);x.stroke()
t(x,'Un tantito',610,70,'2a1d16');t(x,'hasta que huela a la casa',656,28,'2a1d16');guarda(s,'tantito')
# siete a seis
s,x=lienzo('9fc4d0')
x.set_source_rgba(*hx('2f6d7a'));x.rectangle(0,430,W,H);x.fill()
x.set_source_rgba(*hx('efe6d2'));x.move_to(250,110);x.line_to(250,390);x.line_to(100,390);x.close_path();x.fill();x.move_to(266,150);x.line_to(266,390);x.line_to(390,390);x.close_path();x.fill()
x.set_source_rgba(*hx('7a5338'));x.move_to(90,404);x.line_to(420,404);x.line_to(370,470);x.line_to(140,470);x.close_path();x.fill()
t(x,'Siete a seis',610,64,'efe6d2');t(x,'flota',656,32,'efe6d2');guarda(s,'sieteaseis')
# todavia (secretos)
s,x=lienzo('17171a')
for k in range(25):
    a,b=k%5,k//5;x.set_source_rgba(*hx('d8b25a' if k!=24 else 'a51c30'));x.arc(108+a*74,110+b*82,15,0,7);x.fill()
t(x,'Todavía',610,72,'efe6d2');t(x,'25 de 25',656,26,'d8b25a');guarda(s,'todavia')
