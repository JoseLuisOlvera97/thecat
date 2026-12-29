# Genera los PNG de assets/ (pixel art). Ejecutar: python3 gen_assets.py
from PIL import Image, ImageDraw
import math, random, os
O = 'assets'; os.makedirs(O, exist_ok=True)
W, H = 400, 180
def C(h, a=255):
    if not isinstance(h, str): return tuple(h[:3]) + (a,)
    h = h.lstrip('#'); return tuple(int(h[i:i+2], 16) for i in (0, 2, 4)) + (a,)
def osc(h, f=0.76):
    c = C(h); return (int(c[0]*f), int(c[1]*f), int(c[2]*f), 255)
NE = C('#2a1a24')
def nuevo(w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); return im, ImageDraw.Draw(im)
def guarda(im, n, k=3, flip=False):
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    im.resize((im.width*k, im.height*k), Image.NEAREST).save(f'{O}/{n}.png')
def fase(n, i): return n*math.pi/2 + (math.pi if i % 2 else 0)

def mezcla(c, f): return tuple(min(255, int(v*f)) for v in c[:3]) + (c[3],)
def sombrea(im):  # luz arriba-izquierda: realce arriba, sombra abajo y degradado vertical
    s = im.load(); o = im.copy(); p = o.load(); w, h = im.size
    def v(x, y): return not (0 <= x < w and 0 <= y < h) or s[x, y][3] < 200
    for x in range(w):
        for y in range(h):
            c = s[x, y]
            if c[3] < 200: continue
            f = 1 - .16*y/h
            if v(x, y-1) or v(x-1, y-1): f = 1.28
            elif v(x, y+1) or v(x+1, y): f = min(f, .8)
            p[x, y] = mezcla(c, f)
    return o
def borde(im, col=None):  # contorno del color del sprite, oscurecido
    im = sombrea(im); s = im.load(); o = im.copy(); p = o.load()
    for x in range(im.width):
        for y in range(im.height):
            if s[x, y][3] == 0:
                for a, b in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx, ny = x+a, y+b
                    if 0 <= nx < im.width and 0 <= ny < im.height and s[nx, ny][3] > 150:
                        p[x, y] = C(col) if col else mezcla(s[nx, ny], .32); break
    return o
def pata(d, x, y0, dx, dy, col, g, y1=32):
    d.line([(x, y0), (x+dx, y1+dy)], col, g); d.ellipse([x+dx-g/2-1, y1+dy-1, x+dx+g/2+1, y1+dy+2], C('#fff2dc'))

def gato(n, pose):
    im, d = nuevo(46, 38); na, os_, bl = C('#f6a23c'), C('#b85a14'), C('#fff2dc'); ro, rs, ro2 = C('#e03a4a'), C('#982030'), C('#f08aa0')
    run = pose == 'run'; sw = (0, 1, 0, -1)[n]
    pts = [(10,24),(6,21),(4,16),(5+sw,10),(8+sw,6)]
    for i in range(4): d.line([pts[i], pts[i+1]], os_ if i % 2 else na, 4)
    d.point([(8+sw,5),(9+sw,6)], bl)
    for i, x in enumerate((13, 17, 29, 33)):
        dx = dy = 0
        if run: dx = round(3*math.sin(fase(n, i))); dy = -2 if math.cos(fase(n, i)) > .5 else 0
        if pose == 'jump': dx = 3 if i > 1 else -3; dy = -2
        if pose == 'throw' and i == 3: dx, dy = 9, -8
        pata(d, x, 26, dx, dy, os_ if i % 2 == 0 else na, 3)
    up, u = nuevo(46, 38); w = (0, 2, 0, -2)[n] if run else (-3 if pose in ('jump', 'fall') else 1)
    u.polygon([(32,17),(23,15+w),(15,14+2*w),(17,19+2*w),(24,19+w),(32,21)], ro); u.line([(17,19+2*w),(24,19+w),(32,21)], rs)
    u.ellipse([9,15,37,31], na); u.ellipse([16,25,33,31], bl); u.ellipse([30,20,38,29], bl)
    for x in (14, 19, 24, 29): u.line([(x,15),(x+1,20)], os_, 2)
    u.ellipse([29,7,45,24], na)
    for x, y in ((36,7),(33,8),(39,8)): u.line([(x,y),(x,y+3)], os_)
    u.polygon([(30,10),(30,1),(36,8)], na); u.polygon([(31,8),(31,4),(34,8)], ro2); u.polygon([(38,8),(44,1),(45,12)], na); u.polygon([(40,8),(43,4),(44,10)], ro2)
    u.ellipse([37,16,44,22], bl); u.point([(43,17),(44,17)], C('#e0607a')); u.point([(42,20),(43,20)], os_)
    for x in (34, 40):
        if pose == 'hurt': u.line([(x,12),(x+2,16)], NE); u.line([(x+2,12),(x,16)], NE)
        else: u.rectangle([x,12,x+2,16], NE); u.point((x,12), C('#ffffff')); u.point((x+1,14), C('#7be08a'))
    u.line([(42,18),(46,16)], bl); u.line([(42,19),(46,20)], bl)
    u.line([(31,17),(36,18)], ro, 3); u.line([(31,20),(35,20)], rs)
    im.paste(up, (0, -1 if run and n % 2 else 0), up)
    return borde(im)
def perro(n):
    im, d = nuevo(52, 36); ca, cl, os_ = C('#b97a45'), C('#e0b27c'), C('#6b4224'); sw = (0, 2, 0, -2)[n]
    d.line([(11,18),(6,12),(4+sw,6)], ca, 3)
    for i, x in enumerate((14, 18, 32, 36)):
        pata(d, x, 25, round(3*math.sin(fase(n, i))), -2 if math.cos(fase(n, i)) > .5 else 0, os_ if i % 2 == 0 else ca, 4, 33)
    up, u = nuevo(52, 36)
    u.ellipse([9,14,40,29], ca); u.ellipse([16,24,34,29], cl); u.ellipse([18,15,27,22], os_)
    u.ellipse([33,6,48,22], ca); u.ellipse([41,12,50,20], cl); u.ellipse([48,12,50,15], NE); u.line([(44,18),(49,18)], os_)
    u.point([(47,19),(47,20)], C('#e86a7a')); u.rectangle([38,10,40,12], NE); u.point((38,10), C('#ffffff')); u.line([(36,8),(41,10)], os_, 2)
    u.ellipse([31,6+n % 2,37,18+n % 2], os_); u.rectangle([33,20,38,23], C('#d03030')); u.point([(36,24),(36,25)], C('#ffd23f'))
    im.paste(up, (0, -1 if n % 2 else 0), up)
    return borde(im)
def lechuza(n):
    im, d = nuevo(44, 42); pl, al, cr, wy = C('#8b6f52'), C('#5e4835'), C('#e6d3b3'), (-7, -2, 4, -2)[n]
    for s in (1, -1):
        X = lambda x: x if s == 1 else 44-x
        d.polygon([(X(13),16),(X(1),14+wy),(X(0),24+wy),(X(3),30+wy),(X(13),30)], al)
        for k in range(3): d.line([(X(12),18+k*4),(X(3+k*2),19+wy+k*4)], C('#8b6f52'))
    d.ellipse([12,10,32,38], pl); d.ellipse([15,20,29,37], cr); d.ellipse([13,10,31,24], C('#b89a74'))
    for y in (24, 28, 32): d.line([(17,y),(19,y+1),(22,y),(25,y+1),(27,y)], C('#c4a880'))
    d.polygon([(13,12),(11,3),(18,9)], pl); d.polygon([(31,12),(33,3),(26,9)], pl)
    for x in (17, 27): d.ellipse([x-4,12,x+4,20], C('#fff3d0')); d.ellipse([x-3,13,x+3,19], C('#ffb000')); d.ellipse([x-1,14,x+1,18], NE); d.point((x-2,14), C('#ffffff'))
    d.line([(13,11),(20,14)], os_ := C('#4a3828'), 2); d.line([(31,11),(24,14)], os_, 2)
    d.polygon([(20,19),(24,19),(22,25)], C('#e08a1e')); d.line([(18,38),(18,40)], C('#e0a020'), 2); d.line([(26,38),(26,40)], C('#e0a020'), 2)
    return borde(im)
def rata(n):
    im, d = nuevo(40, 24); cu, os_, ro = C('#6e7c58'), C('#4a553a'), C('#e8a0a8'); ve = C('#86ff3a')
    d.line([(8,16),(3,19),(1,15),(3,11),(6,12)], ro, 2)
    for i, x in enumerate((11, 15, 23, 27)):
        d.line([(x,18),(x+round(2*math.sin(fase(n, i))),22)], os_, 2); d.point((x+round(2*math.sin(fase(n, i)))+1,22), C('#f0f0d0'))
    d.ellipse([6,7,29,20], cu); d.ellipse([12,14,26,20], C('#8a9870')); d.ellipse([26,8,38,19], cu); d.ellipse([27,3,33,10], ro); d.ellipse([29,5,32,9], C('#c07080'))
    for x, y in ((11,6),(16,4),(21,5)): d.polygon([(x,y+3),(x+2,y-2),(x+4,y+3)], ve)
    d.point([(14,11),(19,13),(23,10),(10,13)], ve); d.point([(36,13),(37,13)], C('#ff7a9a'))
    d.rectangle([31,10,33,12], C('#ff2a2a')); d.point((31,10), C('#ffffff')); d.point([(34,17),(36,17)], C('#ffffff'))
    return borde(im, '#3fe03a')
def llama(n):
    im, d = nuevo(24, 32); t = (0, 2, 0, -2)[n]; h = (0, 3, -1, 2)[n]
    d.polygon([(1,31),(1,22),(4,17),(3,11),(7,13),(10+t,3+h),(13,11),(17,9),(19,16),(22,21),(23,31)], C('#e8431f'))
    d.polygon([(5,31),(5,24),(8,18),(11+t//2,9+h),(15,18),(18,24),(19,31)], C('#ff8a1f'))
    d.polygon([(9,31),(9,25),(12+t//2,16+h),(14,25),(15,31)], C('#fff08a'))
    d.point([(4+t,6-h),(18,4+h),(21-t,12),(2,8)] if n % 2 else [(6,5),(20,7-h),(1,14),(17-t,2)], C('#ffd23f'))
    return borde(im, '#a8220f')
def moneda(n):
    im, d = nuevo(12, 12); w = (10, 7, 3, 7)[n]
    d.ellipse([6-w/2,1,6+w/2-1,10], C('#ffd23f'))
    if w > 3: d.ellipse([6-w/2+2,3,6+w/2-3,8], C('#c8901a')); d.line([(6,4),(6,7)], C('#ffe98a'))
    if n == 0: d.point([(3,3),(2,4)], C('#ffffff'))
    return borde(im, '#7a4a0a')
def corazon(lleno):
    im, d = nuevo(9, 8)
    for y, r in enumerate(['.XX.XX.', 'XXXXXXX', 'XXXXXXX', '.XXXXX.', '..XXX..', '...X...']):
        for x, ch in enumerate(r):
            if ch == 'X': im.putpixel((x+1, y+1), C('#e03a3a') if lleno else C('#3a3a4c'))
    if lleno: im.putpixel((2, 2), C('#ff9a9a')); im.putpixel((3, 2), C('#ff9a9a'))
    return borde(im)
def brillo(w, h, col, amax=70):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for i in range(10, 0, -1):
        l, d = nuevo(w, h); f = i/10
        d.ellipse([w/2-w/2*f, h/2-h/2*f, w/2+w/2*f-1, h/2+h/2*f-1], col[:3] + (amax//10,)); im = Image.alpha_composite(im, l)
    return im
def objetos():
    im, d = nuevo(20, 20); d.rounded_rectangle([1,4,18,18], 4, C('#8a8a96')); d.line([(4,6),(11,6)], C('#b4b4c0'), 2); d.line([(8,10),(12,14),(12,17)], C('#5a5a66'))
    d.rounded_rectangle([2,3,17,7], 2, C('#4f8f3a')); d.point([(5,8),(9,8),(14,8)], C('#4f8f3a')); guarda(borde(im), 'roca', 3)
    im, d = nuevo(24, 24)
    for i in range(8): a = i*math.pi/4; d.polygon([(12+6*math.cos(a-.35),12+6*math.sin(a-.35)),(12+11*math.cos(a),12+11*math.sin(a)),(12+6*math.cos(a+.35),12+6*math.sin(a+.35))], C('#9a9aaa'))
    d.ellipse([5,5,18,18], C('#c0392b')); d.ellipse([7,7,11,11], C('#ff8a7a')); d.point((15,14), C('#7a1a10')); guarda(borde(im), 'bola', 3)
    im, d = nuevo(9, 9); d.ellipse([1,2,7,7], C('#8a8a96')); d.point([(3,3),(4,3)], C('#c4c4d0')); guarda(borde(im), 'piedra', 4)
    im, d = nuevo(20, 7); d.line([(2,3),(15,3)], C('#8b5a2b')); d.polygon([(19,3),(14,0),(14,6)], C('#9a9aa6')); d.polygon([(0,0),(4,3),(0,6)], C('#d94a4a')); d.point((5,3), C('#e8c070')); guarda(borde(im), 'flecha', 4)
    im, d = nuevo(16, 7); d.rectangle([0,0,15,6], C('#b57a3e')); d.line([(0,0),(15,0)], C('#d9a05c')); d.line([(0,6),(15,6)], C('#7a4a22'))
    for x in (3, 9): d.line([(x,2),(x+4,2)], C('#9a6430'))
    d.point([(1,3),(14,3),(7,4)], C('#e8d8b0')); guarda(borde(im, '#3a2212'), 'tabla', 3)
def decoracion():
    # Arbustos redondeados con hojas iluminadas y pequeños frutos.
    im, d = nuevo(30, 20)
    for x, y, rx, ry in ((7,13,7,6),(15,9,9,8),(24,13,7,6),(15,15,10,5)):
        d.ellipse([x-rx,y-ry,x+rx,y+ry], C('#245d34'))
    for x,y in ((7,10),(12,6),(18,7),(23,10),(13,14),(21,14)):
        d.ellipse([x-3,y-3,x+2,y+1], C('#55ad45'))
    d.point([(8,7),(15,5),(22,9),(12,12),(25,13)], C('#a4df58'))
    d.point([(9,15),(20,12),(25,15)], C('#e64e69'))
    guarda(borde(im), 'arbusto', 3)

    im, d = nuevo(24, 22)
    for x, col in ((4,'#ff83aa'),(10,'#ffd34d'),(17,'#b99aff'),(22,'#ffffff')):
        d.line([(x,21),(x+1,10)], C('#286d3c'), 2)
        d.ellipse([x-3,5,x+3,11], C(col)); d.point((x,7), C('#fff7d7'))
        d.point((x-2,9), C('#fff0ae'))
    d.line([(6,18),(2,14)], C('#48a84c'), 2); d.line([(16,19),(20,14)], C('#48a84c'), 2)
    guarda(borde(im), 'flores', 3)

    im, d = nuevo(30, 20)
    for x in (2,14,26):
        d.rectangle([x,2,x+3,19], C('#65402a')); d.line([(x,3),(x+2,3)], C('#d6a05a'))
    for y in (6,13):
        d.rectangle([0,y,29,y+3], C('#9a6338')); d.line([(0,y),(29,y)], C('#e4ad62'))
        d.line([(1,y+3),(28,y+3)], C('#59371f'))
    guarda(borde(im), 'valla', 3)

    # Farol más alto: poste largo, brazo y lámpara grande con cristal luminoso.
    im, d = nuevo(16, 44)
    d.rectangle([6,10,8,42], C('#55351f'))
    d.line([(7,10),(7,3),(13,3)], C('#754826'), 3)
    d.line([(6,16),(9,16)], C('#b47b43'), 2)
    d.rectangle([9,5,14,14], C('#3d2b24'))
    d.rectangle([10,6,13,13], C('#ffb938'))
    d.rectangle([11,7,12,11], C('#fff4a1'))
    d.point((10,6), C('#fffbd5'))
    d.rectangle([5,41,10,43], C('#65402a'))
    d.line([(5,42),(10,42)], C('#c08a4b'))
    guarda(borde(im), 'farol', 3)

    im, d = nuevo(18, 18)
    d.rectangle([1,1,16,16], C('#9a6338')); d.rectangle([1,1,16,4], C('#d39a58'))
    d.line([(2,4),(15,15)], C('#613d25'), 2); d.line([(15,4),(2,15)], C('#613d25'), 2)
    d.rectangle([1,1,16,16], None, C('#452d21'))
    guarda(borde(im), 'caja', 3)

    # Barril de madera, estable y decorativo.
    im, d = nuevo(20, 24)
    d.rounded_rectangle([3,2,17,22], 4, C('#744325'))
    d.rectangle([4,5,16,19], C('#ad713b'))
    d.rectangle([3,4,17,7], C('#51434a')); d.rectangle([3,17,17,20], C('#51434a'))
    d.line([(7,6),(7,18)], C('#e0a45b'), 2); d.line([(13,6),(13,18)], C('#81502d'), 2)
    d.line([(5,10),(15,10)], C('#c88948')); d.line([(5,14),(15,14)], C('#8a542f'))
    d.point([(6,3),(14,3)], C('#f4c274'))
    guarda(borde(im), 'barril', 3)

    # Telaraña para colocar colgando entre ramas, muros o postes.
    im, d = nuevo(24, 22)
    col = C('#d5e3df')
    d.line([(1,1),(22,20)], col, 1); d.line([(22,1),(1,20)], col, 1)
    d.line([(12,0),(12,21)], col, 1); d.line([(0,11),(23,11)], col, 1)
    for r in (5,9,14):
        d.arc([12-r,11-r,12+r,11+r], 0, 360, fill=C('#9fbab2'))
    d.point((12,11), C('#ffffff'))
    guarda(im, 'telarana', 3)

    # Tronco cortado con anillos visibles.
    im, d = nuevo(28, 16)
    d.rectangle([3,4,25,13], C('#704326')); d.rectangle([4,5,24,12], C('#a96b35'))
    d.ellipse([0,3,8,14], C('#d49a56')); d.ellipse([2,5,6,12], C('#82502d'))
    d.ellipse([4,6,5,10], C('#e5b475'))
    d.line([(10,6),(20,6)], C('#d58b46'), 2); d.line([(12,10),(23,10)], C('#754625'))
    guarda(borde(im), 'tronco', 3)

    # Pequeño racimo de piedras cubiertas de musgo.
    im, d = nuevo(24, 15)
    d.ellipse([1,6,11,14], C('#626b70')); d.ellipse([7,2,18,14], C('#879398')); d.ellipse([14,7,23,14], C('#586269'))
    d.line([(8,4),(13,3),(16,5)], C('#b8c5bd'), 2)
    d.point([(5,7),(10,5),(17,8),(20,10)], C('#66a44d'))
    guarda(borde(im), 'piedras', 3)

    im, d = nuevo(14, 12)
    d.rectangle([6,6,8,11], C('#f0e0c0')); d.ellipse([1,0,12,8], C('#d83a3a'))
    d.point([(4,3),(8,2),(10,5),(6,5)], C('#ffffff')); guarda(borde(im), 'hongo', 3)

    # Señal de camino con huella de pata para orientar al jugador.
    im, d = nuevo(26, 32)
    d.rectangle([11,10,14,31], C('#57371f')); d.line([(12,12),(13,30)], C('#c58a4b'), 1)
    d.polygon([(4,4),(22,4),(25,9),(21,15),(4,15),(1,10)], C('#9a6338'))
    d.line([(3,5),(21,5),(23,9)], C('#e6b56e'), 2)
    d.ellipse([10,7,15,12], C('#f4dbb3'))
    d.ellipse([7,5,9,8], C('#f4dbb3')); d.ellipse([11,3,13,7], C('#f4dbb3')); d.ellipse([15,5,17,8], C('#f4dbb3'))
    guarda(borde(im), 'cartel', 3)

    # Liana flexible con tres hojas, para colgar en plataformas y árboles.
    im, d = nuevo(12, 28)
    d.line([(6,0),(5,9),(7,17),(5,27)], C('#286e3c'), 2)
    for x,y,flip in ((5,7,-1),(7,14,1),(5,21,-1)):
        if flip<0: d.polygon([(5,y),(0,y-4),(1,y+2)], C('#51a94a'))
        else: d.polygon([(7,y),(11,y-4),(10,y+2)], C('#6fc14e'))
        d.line([(5,y),(1 if flip<0 else 10,y-1)], C('#9ad85c'), 1)
    guarda(im, 'liana', 3)

    for v in range(3):
        im, d = nuevo(48, 40)
        for a in range(-75+v*8, 76, 18):
            r = math.radians(a-90); L = 30+(a*a+v*7) % 9
            tip = (24+L*math.cos(r), 39+L*math.sin(r))
            mid = (24+L*.5*math.cos(r), 39+L*.5*math.sin(r))
            nx, ny = -math.sin(r)*5, math.cos(r)*5
            d.polygon([(24,39),(mid[0]+nx,mid[1]+ny),tip,(mid[0]-nx,mid[1]-ny)], C('#10392a'))
            d.line([(24,39),tip], C('#2b8050'))
            d.line([(24,39),(mid[0],mid[1])], C('#4ca45a'), 1)
        guarda(im, f'hoja_{v}', 4)

    # Capas transparentes que se dibujan encima del sprite del gato.
    im, d = nuevo(46, 38)
    d.polygon([(12,16),(17,14),(29,15),(36,18),(35,29),(29,31),(15,29),(11,24)], C('#2e78a9'))
    d.polygon([(12,17),(17,15),(29,16),(35,19),(33,22),(17,21)], C('#56b5d4'))
    d.polygon([(12,18),(9,20),(8,26),(13,28),(16,23)], C('#2c6897'))
    d.polygon([(32,18),(37,19),(39,24),(34,27),(31,23)], C('#2c6897'))
    d.line([(16,24),(31,25)], C('#d6f0df'), 1)
    d.point([(19,18),(24,19),(29,18)], C('#e9f8f0'))
    guarda(im, 'ropa_sueter', 3)

    im, d = nuevo(46, 38)
    # Paño envuelto alrededor del hocico, con una vuelta visible detrás de la cabeza.
    d.polygon([(29,14),(44,14),(45,18),(43,23),(34,23),(29,20)], C('#b98245'))
    d.polygon([(30,15),(44,15),(44,19),(34,20),(30,18)], C('#e6be7a'))
    d.line([(31,16),(43,16)], C('#fff0b7'), 1)
    d.line([(34,20),(43,21)], C('#d29b5a'), 1)
    d.polygon([(31,18),(27,20),(28,25),(33,22)], C('#a66d38'))
    d.polygon([(31,19),(28,21),(30,23),(33,21)], C('#f1d49b'))
    d.point([(40,17),(42,17)], C('#fff8df'))
    guarda(im, 'trapo_arena', 3)

    im, d = nuevo(46, 38)
    # Correa sobre el lomo y una antorcha pequeña sujeta en diagonal.
    d.line([(11,14),(15,23),(13,27)], C('#7b512e'), 2)
    d.line([(15,11),(12,19),(17,24)], C('#b47b43'), 3)
    d.line([(11,20),(17,26)], C('#513923'), 2)
    d.rectangle([11,9,16,12], C('#d18a3c'))
    d.polygon([(12,8),(13,3),(16,6),(17,2),(18,9)], C('#ed6a27'))
    d.polygon([(14,8),(15,5),(17,8)], C('#ffe36a'))
    d.point((15,4), C('#fff7be'))
    guarda(im, 'antorcha_espalda', 3)
def astros():
    im = brillo(56, 56, C('#fff2a0'), 90); d = ImageDraw.Draw(im); d.ellipse([18,18,37,37], C('#fff6c0')); d.ellipse([21,21,34,34], C('#fffbe0')); guarda(im, 'sol', 4)
    im = brillo(40, 40, C('#cfd8ff'), 60); d = ImageDraw.Draw(im); d.ellipse([12,12,27,27], C('#e8ecff')); d.ellipse([16,10,29,25], (0,0,0,0)); d.ellipse([12,12,27,27], C('#e8ecff')); d.point([(16,16),(22,20),(18,23)], C('#b8c0e0')); guarda(im, 'luna', 4)
    for v, cs in enumerate([[(8,10,6),(16,7,7),(25,9,7),(32,11,5)], [(7,10,5),(14,8,6),(22,6,7),(30,10,6)], [(10,10,7),(20,7,7),(29,10,6)]]):
        im, d = nuevo(40, 16)
        for x, y, r in cs: d.ellipse([x-r,y-r,x+r,y+r], C('#ffffff'))
        d.rectangle([0,13,39,15], (0,0,0,0)); s = im.load()
        for x in range(40):
            for y in range(16):
                if s[x, y][3]: s[x, y] = C('#d6e2f4') if y >= 9 else (C('#ffffff') if y > 4 else C('#f2f7ff'))
        guarda(im, f'nube_{v}', 4)

# ---- Paisajes y suelos por clima ----
PAL = {
 'sol': dict(m=('#7f95cf','#6a7fb8'), nv=1, h=('#4f9a6c','#3f8458'), p='#2f7a4a', c='#2c6e3e', nf=None, ar=0, ns=0, g=('#5aa83a','#3d8a2e'), t=('#8a6248','#b08a68')),
 'nub': dict(m=('#8e98b4','#7d87a3'), nv=1, h=('#6c8c80','#5d7c70'), p='#4a6b5f', c='#3f5e50', nf='#b8c2cc', ar=0, ns=0, g=('#5f8f4e','#487a3e'), t=('#7d6a5a','#9a8a7a')),
 'llu': dict(m=('#6a7898','#5a6888'), nv=0, h=('#3f6e68','#335c58'), p='#2a5550', c='#244840', nf='#7f98a8', ar=0, ns=0, g=('#3f7a45','#2f6538'), t=('#5a4a42','#7a6c68'), ch=1),
 'are': dict(m=('#c79a66','#a97d4c'), nv=0, h=('#d1a66a','#b88c52'), p='#6f8f45', c='#6f8f45', nf='#e0c080', ar=1, ns=0, g=('#d6b068','#bd9552'), t=('#a8794a','#cfa070')),
 'nie': dict(m=('#c6d6ea','#aebfd8'), nv=1, h=('#dfeaf5','#c4d4e6'), p='#3f6a5a', c='#2f5a4a', nf=None, ar=0, ns=1, g=('#f2f7fb','#c9dcec'), t=('#6e5c58','#9a8f95')),
}
def alturas(base, amp, ks, seed):
    r = random.Random(seed); ph = [r.random()*6.283 for _ in ks]; tot = sum(1/(i+1) for i in range(len(ks)))
    return [base - amp*sum((1-abs(math.sin(2*math.pi*k*x/W+ph[i])))/(i+1) for i, k in enumerate(ks))/tot for x in range(W)]
def cresta(hs, cols, nieve=0, umbral=0):
    im, d = nuevo(W, H)
    for x in range(W):
        top = int(hs[x]); col = cols[0] if hs[(x+1) % W]-hs[x-1] > 0 else cols[1]
        d.line([(x,top),(x,H)], C(col))
        if nieve and top < umbral: d.line([(x,top),(x,top+int((umbral-top)*.45))], C('#f4f8ff'))
    return im
def pino(d, cx, base, h, col, nieve=0):
    n = 4; tr = max(h//6, 2); alto = (h-tr)//n; sh = osc(col)
    d.rectangle([cx-1,base-tr,cx+1,base], C('#5a3a22'))
    for i in range(n):
        y0 = base-h+i*alto; y1 = y0+alto*2; w = 3+i*2+h//10
        d.polygon([(cx,y0),(cx-w,y1),(cx+w,y1)], C(col)); d.polygon([(cx,y0),(cx,y1),(cx+w,y1)], sh)
        if nieve: d.polygon([(cx,y0),(cx-w*.55,y0+(y1-y0)*.55),(cx+w*.55,y0+(y1-y0)*.55)], C('#f4f8ff'))
def cacto(d, cx, base, h, col):
    d.rectangle([cx-2,base-h,cx+2,base], C(col)); d.rectangle([cx+1,base-h,cx+2,base], osc(col))
    for s in (-1, 1):
        d.rectangle([cx+s*6-1,base-h*.5,cx+s*6+1,base-h*.28], C(col)); d.rectangle([cx+min(0,s*6),base-h*.3,cx+max(0,s*6),base-h*.26], C(col))
def niebla(im, col, amax):
    s = im.load(); c = C(col)
    for y in range(H):
        f = amax*max(0, (y-50)/130)
        for x in range(W):
            r, g, b, a = s[x, y]
            if a: s[x, y] = (int(r+(c[0]-r)*f), int(g+(c[1]-g)*f), int(b+(c[2]-b)*f), a)
def arbol_frondoso(d, cx, base, escala, tronco, hojas, semilla=0):
    r = random.Random(semilla)
    alto = int(escala * 0.72)
    tw = max(2, escala//14)
    d.rectangle([cx-tw//2, base-alto, cx+tw//2, base], C(tronco))
    d.line([(cx,base-alto+8),(cx-escala//3,base-alto//2)], C('#8a633d'), max(1, escala//18))
    # Copa de volúmenes redondeados, con sombras y motas de luz.
    for ox, oy, rr in ((-0.34,-0.72,.28),(0,-.91,.34),(.33,-.72,.29),(-.1,-.58,.30),(.27,-.55,.25)):
        x = cx + int(ox*escala); y = base + int(oy*escala); rad = max(3,int(rr*escala))
        d.ellipse([x-rad,y-rad,x+rad,y+rad], C(hojas))
        d.arc([x-rad,y-rad,x+rad,y+rad], 190, 315, fill=mezcla(C(hojas),1.35), width=max(1,escala//22))
        for _ in range(max(2,escala//10)):
            px=x+r.randint(-rad//2,rad//2); py=y+r.randint(-rad//2,rad//2)
            d.point((px,py), C('#a9e45b' if r.random()>.35 else '#5fbd55'))

def arbol_gigante(semilla=0, variante=0):
    """Árbol pixel-art de copa profunda con raíces que llegan al borde inferior."""
    r = random.Random(semilla)
    im, d = nuevo(128, 160)
    # Tronco y raíces: la silueta termina exactamente en y=160.
    tronco_sombra = C('#38291f')
    tronco = C('#70472b')
    tronco_luz = C('#a87543')
    tronco_medio = C('#8a5a35')
    d.polygon([(55,160),(49,153),(43,150),(48,145),(53,147),(56,136),
               (54,121),(57,106),(62,91),(69,82),(76,94),(78,112),
               (76,132),(81,146),(88,153),(82,160)], tronco_sombra)
    d.polygon([(57,160),(54,151),(59,145),(58,132),(59,114),(64,97),
               (69,88),(73,100),(72,121),(75,139),(78,151),(76,160)], tronco)
    d.polygon([(58,160),(59,148),(62,139),(62,118),(66,99),(69,91),
               (70,128),(68,151),(68,160)], tronco_luz)
    d.polygon([(70,160),(74,146),(71,131),(75,112),(77,101),(80,125),
               (79,145),(86,154),(82,160)], tronco_sombra)
    # Raíces laterales visibles, conectadas al terreno en el borde inferior.
    d.polygon([(58,143),(49,148),(39,157),(32,160),(47,160),(61,151)], tronco_medio)
    d.polygon([(73,144),(82,149),(94,157),(101,160),(84,160),(70,152)], tronco)
    d.line([(58,151),(52,157),(45,159)], tronco_luz, 2)
    d.line([(77,151),(84,156),(91,159)], tronco_sombra, 2)
    # Ramas principales que sostienen visualmente la copa.
    d.line([(66,111),(55,91),(42,77),(31,69)], tronco_sombra, 8)
    d.line([(69,105),(81,86),(95,73),(107,66)], tronco_sombra, 8)
    d.line([(66,111),(55,91),(42,77),(31,69)], tronco_medio, 4)
    d.line([(69,105),(81,86),(95,73),(107,66)], tronco_medio, 4)
    d.line([(65,101),(63,79),(58,62)], tronco_sombra, 6)
    # Masa trasera de follaje, con formas asimétricas para evitar una copa circular.
    centros = [
        (28,66,20),(47,48,24),(69,36,27),(90,50,23),(101,72,18),
        (26,90,17),(49,81,23),(77,80,24),(101,92,17),(66,60,25)
    ]
    if variante == 1:
        centros = [(x + (4 if x < 64 else -3), y + (3 if y < 60 else -2), rr) for x,y,rr in centros]
    elif variante == 2:
        centros = [(x + (-4 if x < 64 else 4), y + (-2 if y < 60 else 3), int(rr*0.94)) for x,y,rr in centros]
    for x,y,rr in centros:
        d.ellipse([x-rr,y-rr,x+rr,y+rr], C('#153f2d'))
    # Volúmenes medios y sombras entre las hojas.
    tonos = ['#205b36','#276b3d','#2f7943','#398848']
    for idx,(x,y,rr) in enumerate(centros):
        inset = r.randint(3,7)
        col = C(tonos[(idx + variante) % len(tonos)])
        d.ellipse([x-rr+inset,y-rr+inset,x+rr-inset,y+rr-inset], col)
        # Borde de luz en la parte superior izquierda de cada masa.
        d.arc([x-rr+inset,y-rr+inset,x+rr-inset,y+rr-inset], 198, 292,
              fill=C('#62a94a'), width=2)
    # Pequeños racimos de hojas con luces cálidas y sombras frías.
    for _ in range(190):
        x = r.randint(7,120); y = r.randint(17,108)
        if im.getpixel((x,y))[3] == 0:
            continue
        if r.random() < 0.18:
            col = '#a9db58'
        elif r.random() < 0.58:
            col = '#4b9a45'
        else:
            col = '#1a4b31'
        if r.random() < 0.55:
            d.rectangle([x,y,x+r.randint(1,2),y+r.randint(0,1)], C(col))
        else:
            d.point((x,y), C(col))
    # Corteza: trazos cortos, nudos y zonas de luz que mantienen lectura pixelada.
    for x,y in ((59,118),(63,132),(72,119),(68,145),(55,151),(78,151)):
        d.line([(x,y),(x+r.choice([-2,-1,1,2]),y+ r.randint(4,8))], tronco_luz if x < 70 else tronco_sombra, 1)
    d.ellipse([61,126,65,131], C('#4c3021'))
    d.point((62,127), C('#b57c48'))
    # Hojitas sueltas bajo la copa, pero nunca debajo de la línea de apoyo.
    for _ in range(18):
        x = r.choice([r.randint(8,30), r.randint(98,121)])
        y = r.randint(96,128)
        if im.getpixel((x,y))[3] > 0:
            d.point((x,y), C(r.choice(['#3d8743','#66b34c','#9bd653'])))
    return im


def arboles_recursos():
    for variante in range(3):
        guarda(borde(arbol_gigante(713 + variante * 31, variante)), f'arbol_gigante_{variante}', 4)


def montana(d, pts, base, col_izq, col_der, nieve=False, semilla=0):
    d.polygon(pts+[(pts[-1][0],base),(pts[0][0],base)], C(col_izq))
    peak=min(pts,key=lambda q:q[1])
    # Faceta de sombra en la ladera derecha.
    pi=pts.index(peak)
    if pi < len(pts)-1:
        d.polygon([peak]+pts[pi+1:]+[(pts[-1][0],base),(peak[0],base)], C(col_der))
    if nieve:
        x,y=peak
        d.polygon([(x-13,y+20),(x,y),(x+12,y+18),(x+6,y+14),(x,y+21),(x-6,y+15)], C('#eff8ff'))
        d.polygon([(x,y),(x+12,y+18),(x+5,y+13)], C('#cfe3f5'))

def paisaje(k, p):
    # Lejanía: una gran cordillera azul con picos nevados, valle, cascada y ruinas.
    lejos, d = nuevo(W,H)
    c0,c1 = p['m']
    col_fondo = mezcla(C(c0),.78)
    d.polygon([(0,110),(35,78),(62,104),(105,38),(151,99),(195,50),(245,104),(295,62),(345,105),(378,75),(400,112),(400,H),(0,H)], C(col_fondo))
    peaks = [
      ([(0,118),(35,78),(62,106),(88,88),(112,34),(145,86),(169,112)], 180, p['m'][0], p['m'][1], True),
      ([(92,126),(142,69),(178,106),(214,28),(254,94),(284,120)], 180, p['m'][1], p['m'][0], True),
      ([(238,126),(285,73),(319,108),(354,54),(400,116)], 180, p['m'][0], p['m'][1], True),
    ]
    for j,(pts,base,a,b,snow) in enumerate(peaks):
        montana(d,pts,base,a,b,bool(p['nv']),j)
    # Franjas de niebla azulada y reflejos de un río en el fondo del valle.
    for y in (119,130,143):
        d.line([(0,y),(400,y-3)], mezcla(C(p['m'][0]),1.18), 2)
    # Cascada estrecha que cruza la profundidad del valle.
    wx=190
    d.polygon([(wx-11,124),(wx+8,124),(wx+18,180),(wx-18,180)], C('#5fadd5'))
    d.line([(wx-4,128),(wx-8,180)], C('#c8f3ff'), 3)
    d.line([(wx+5,130),(wx+10,180)], C('#8ed8f2'), 2)
    d.line([(wx,145),(wx+1,180)], C('#ffffff'), 1)
    # Ruinas del castillo sobre el risco.
    ruin_col=osc(p['m'][1],.78)
    d.polygon([(260,120),(268,88),(278,88),(278,75),(288,75),(288,91),(298,91),(298,82),(307,82),(307,119)], ruin_col)
    d.rectangle([266,97,270,104], C('#ffd77a')); d.rectangle([285,101,289,108], C('#ffd77a'))
    d.line([(260,119),(307,119)], mezcla(C(ruin_col),1.3), 2)
    if p['nf']:
        niebla(lejos, p['nf'], .38)

    # Plano medio: colinas y muchas copas de bosque con variación de altura.
    medio,d=nuevo(W,H); r=random.Random(29)
    # El bosque ocupa más altura visible: copas más altas y troncos que
    # llegan por detrás de las plataformas, sin quedar cortados a media copa.
    hm=alturas(151,22,(2,5,9),7)
    for x in range(W):
        top=int(hm[x]); shade= p['h'][0] if (x//18)%2==0 else p['h'][1]
        d.line([(x,top),(x,H)], C(shade))
    # Árboles con tonos distintos para evitar una línea repetitiva de triángulos.
    if not p['ar']:
        for x in range(52,W-50,13):
            xx=x+r.randint(-4,4); base=int(hm[xx%W])+8; hh=r.randint(42,66)
            if r.random()<.72:
                pino(d,xx,base,hh,p['p'],p['ns'])
            else:
                # Árboles de hoja ancha más pequeños y separados entre coníferas.
                arbol_frondoso(d,xx,base,r.randint(30,42), '#65452f', r.choice(['#245c3b','#2f7545','#3e8b4a']),x)
        # Claros y siluetas oscuras añaden profundidad entre los árboles.
        for x in range(5,W,31):
            y=int(hm[x])+r.randint(12,25)
            d.ellipse([x-8,y-8,x+9,y+8], C('#1c543b'))
    else:
        for x in range(15,W,38): cacto(d,x,H-3,r.randint(25,50),p['c'])
    if p['nf']: niebla(medio,p['nf'],.3)

    # Primer plano: vegetación baja que enmarca el valle sin tapar la vista.
    # Los árboles grandes se generan aparte y se anclan a plataformas del juego.
    cerca,d=nuevo(W,H); r=random.Random(51)
    if p['ar']:
        cacto(d,12,H-2,58,p['c']); cacto(d,385,H-2,48,p['c'])
    else:
        # Los árboles grandes ya no forman parte de esta textura repetible.
        # Se dibujan como objetos del mundo, anclados a plataformas reales;
        # aquí solo quedan hojas y arbustos bajos para enmarcar la pantalla.
        pass
    # Arbustos bajos, hojas y helechos dispersos en la franja inferior.
    for x in range(28,390,38):
        yy=H-r.randint(3,10); rr=r.randint(7,13)
        d.ellipse([x-rr,yy-rr,x+rr,yy+rr],C(r.choice(['#174b32','#1f633b','#2b7542'])))
        d.arc([x-rr,yy-rr,x+rr,yy+rr],190,305,fill=C('#65b54c'),width=2)
        if x%3==0: d.line([(x,yy+2),(x-5,179)],C('#4a8a42'),2)
    # Unas pocas hojas de luz en los bordes superiores.
    for _ in range(22):
        xx=r.choice([r.randint(0,52),r.randint(348,399)]); yy=r.randint(90,155)
        d.ellipse([xx-2,yy-2,xx+2,yy+2],C(r.choice(['#79c94c','#a1dd5a','#3a994d'])))

    for n,im in (('lejos',lejos),('medio',medio),('cerca',cerca)):
        guarda(im,f'{n}_{k}',4)

    # Borde de césped con volumen, raíces finas y brotes de distintas alturas.
    im,d=nuevo(24,16); d.rectangle([0,0,23,5],C(p['g'][0]))
    d.line([(0,1),(23,1)], mezcla(C(p['g'][0]),1.28), 1)
    for x in range(24):
        h=r.randint(2,7); dx=r.choice([-1,0,0,1])
        d.line([(x,4),(x+dx,4+h)], C(p['g'][0] if r.random()<.72 else p['g'][1]), 1)
        if r.random()<.27: d.point((x,r.randint(0,4)),C(p['g'][1]))
        if not p['ar'] and not p['ns'] and r.random()<.055:
            d.point((x,r.randint(0,2)),C(r.choice(['#fff4d2','#ffd34f','#ff9dc2'])))
    d.rectangle([0,9,23,15],C(p['t'][0]))
    for x in (3,9,17,21):
        if r.random()<.8: d.line([(x,8),(x+r.choice([-1,0,1]),12)],C('#5a8e3e' if not p['ar'] else '#b28a4c'),1)
    guarda(im,f'pasto_{k}',4)

    # Roca natural: placas irregulares, juntas oscuras y pequeñas vetas de musgo.
    # Las piedras se solapan ligeramente y no forman filas rectas tipo ladrillo.
    im,d=nuevo(32,32); r2=random.Random(13)
    d.rectangle([0,0,31,31],osc(p['t'][0],.42))
    rocks=[
      [(-2,2),(5,-1),(12,1),(16,6),(13,12),(7,15),(1,11),(-2,7)],
      [(14,1),(22,-2),(30,2),(34,8),(29,14),(22,13),(16,9)],
      [(-2,14),(5,12),(12,16),(14,22),(9,29),(2,31),(-2,25)],
      [(12,15),(19,12),(27,15),(33,21),(29,29),(22,33),(14,27),(10,21)],
      [(4,29),(10,25),(16,29),(20,34),(5,34)]
    ]
    for idx,poly in enumerate(rocks):
        base=C(p['t'][1]); col=mezcla(base,r2.uniform(.76,1.12))
        d.polygon(poly,osc(p['t'][0],.48))
        interior=[(x,y-1 if y>0 else y) for x,y in poly]
        d.polygon(interior,col)
        d.line(poly+[poly[0]],mezcla(col,.55),1)
        # Luz tenue en el canto superior, sin convertirlo en un patrón de bloques.
        d.line(poly[:3],mezcla(col,1.22),1)
        for j in range(r2.randint(3,6)):
            px=r2.randint(max(0,min(q[0] for q in poly)), min(31,max(q[0] for q in poly)))
            py=r2.randint(max(0,min(q[1] for q in poly)), min(31,max(q[1] for q in poly)))
            if r2.random()<.7: d.point((px,py),C(p['g'][1] if r2.random()<.56 else '#5e6b61'))
    # Grietas oblicuas, vetas minerales y musgo que cruza las juntas.
    d.line([(13,5),(11,9),(13,12)],C('#473d35'),1)
    d.line([(4,15),(6,17),(5,21)],C('#4d8b3d'),1)
    d.line([(26,12),(24,16),(26,19)],C('#4d8b3d'),1)
    d.line([(17,23),(19,25),(18,28)],C('#7b8a69'),1)
    for px,py in ((2,4),(9,15),(20,3),(28,23),(12,27),(18,30),(6,25),(24,8)):
        d.point((px,py),C('#78b94d' if not p['ar'] else '#c5a66b'))
    guarda(im,f'tierra_{k}',4)

for n in range(4):
    guarda(gato(n, 'run'), f'gato_run_{n}'); guarda(perro(n), f'perro_{n}', 3, True); guarda(lechuza(n), f'lechuza_{n}')
    guarda(rata(n), f'rata_{n}', 3, True); guarda(llama(n), f'llama_{n}'); guarda(moneda(n), f'moneda_{n}')
for pz in ('idle', 'jump', 'throw', 'hurt'): guarda(gato(0, pz), f'gato_{pz}')
guarda(gato(0, 'fall'), 'gato_fall'); guarda(corazon(1), 'corazon_1', 5); guarda(corazon(0), 'corazon_0', 5)
guarda(brillo(50, 30, C('#7cff3a'), 110), 'rata_aura', 3)
objetos(); astros(); decoracion(); arboles_recursos()
for k, p in PAL.items(): paisaje(k, p)

# Gradiente radial en alta resolución para halos de luz suaves (faroles, llamas y luna).
def generar_luz_radial():
    size = 256
    im = Image.new('RGBA', (size, size), (255, 255, 255, 0))
    px = im.load()
    centro = (size - 1) / 2
    radio = centro
    for y in range(size):
        for x in range(size):
            r = math.sqrt((x - centro) ** 2 + (y - centro) ** 2) / radio
            t = max(0.0, 1.0 - r)
            alpha = int(238 * (t ** 2.15)) if r < 1.0 else 0
            px[x, y] = (255, 255, 255, alpha)
    im.save(f'{O}/luz_radial.png')

generar_luz_radial()
