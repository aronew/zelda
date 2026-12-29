"""HUD art, painted at 6x and reduced for clean ink edges."""
import os, math
from PIL import Image, ImageDraw, ImageFilter
O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui"); S = 6
K = (13, 11, 10, 255)
class C:
    def __init__(s, w, h): s.i = Image.new("RGBA", (w*S, h*S)); s.d = ImageDraw.Draw(s.i); s.w, s.h = w, h
    def poly(s, p, f, o=0):
        q = [(x*S, y*S) for x, y in p]
        if o: s.d.line(q+q[:2], K, int(o*2*S), "curve"); [s.d.ellipse((x-o*S, y-o*S, x+o*S, y+o*S), K) for x, y in q]
        if f: s.d.polygon(q, f)
    def ell(s, x, y, r, f, o=0, ry=None):
        ry = ry or r
        if o: s.d.ellipse(((x-r-o)*S, (y-ry-o)*S, (x+r+o)*S, (y+ry+o)*S), K)
        s.d.ellipse(((x-r)*S, (y-ry)*S, (x+r)*S, (y+ry)*S), f)
    def line(s, p, w, f=K): s.d.line([(x*S, y*S) for x, y in p], f, int(w*S), "curve")
    def glow(s, x, y, r, c):
        g = Image.new("RGBA", s.i.size, c+(0,)); ImageDraw.Draw(g).ellipse(((x-r)*S, (y-r)*S, (x+r)*S, (y+r)*S), c+(170,)); g = g.filter(ImageFilter.GaussianBlur(r*S*.35)); s.i = Image.alpha_composite(s.i, g); s.d = ImageDraw.Draw(s.i)
    def save(s, n): s.i.resize((s.w, s.h), Image.LANCZOS).save(f"{O}/{n}.png")
def heart(cx, cy, k): return [(cx+k*16*math.sin(t)**3/17, cy-k*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/17) for t in [i*math.pi/40 for i in range(80)]]
for n, f, hi in (("heart_full", (214, 66, 53, 255), 1), ("heart_empty", (52, 38, 36, 235), 0)):
    c = C(64, 64); c.poly(heart(32, 30, 23), f, 4)
    if hi:
        c.poly([(32, 53), (20, 42), (36, 44), (50, 26), (53, 28), (47, 40)], (168, 44, 40, 255)); c.poly([(16, 22), (21, 16), (27, 17), (20, 24), (17, 30)], (240, 122, 100, 255))
    c.save(n)
c = C(64, 64); c.poly(heart(32, 30, 23), (52, 38, 36, 235), 4)
h = C(64, 64); h.poly(heart(32, 30, 23), (214, 66, 53, 255)); h.d.rectangle((32*S, 0, 64*S, 64*S), (0, 0, 0, 0)); c.i = Image.alpha_composite(c.i, h.i); c.save("heart_half")
def slot(n, rim, thick):
    c = C(160, 160); f = lambda i, k: [(i+k, i), (160-i-k, i), (160-i, i+k), (160-i, 160-i-k), (160-i-k, 160-i), (i+k, 160-i), (i, 160-i-k), (i, i+k)]
    c.poly(f(10, 14), rim, 5); c.poly(f(10+thick, 14), K); c.poly(f(10+thick+2.5, 13), (27, 24, 22, 240)); c.save(n)
slot("slot", (112, 104, 94, 255), 5); slot("slot_active", (243, 188, 82, 255), 7)
# sword
c = C(160, 160)
def rot(p, a, o=(80, 80)): return [(o[0]+(x-o[0])*math.cos(a)-(y-o[1])*math.sin(a), o[1]+(x-o[0])*math.sin(a)+(y-o[1])*math.cos(a)) for x, y in p]
A = math.radians(45); R = lambda p: rot(p, A)
c.poly(R([(80, 14), (89, 28), (88, 104), (72, 104), (71, 28)]), (226, 226, 220, 255), 4); c.poly(R([(80, 16), (88, 28), (87, 104), (80, 104)]), (165, 168, 168, 255)); c.line(R([(80, 30), (80, 100)]), 1.4, (110, 112, 114, 255))
c.poly(R([(76, 112), (84, 112), (83, 136), (77, 136)]), (112, 70, 44, 255), 4); c.poly(R([(58, 102), (102, 102), (106, 110), (80, 113), (54, 110)]), (206, 160, 84, 255), 4); c.poly(R([(75, 135), (85, 135), (87, 143), (80, 148), (73, 143)]), (206, 160, 84, 255), 4); c.save("icon_sword")
# shield
c = C(160, 160); c.ell(80, 80, 50, (92, 62, 38, 255), 5); c.ell(80, 80, 43, (150, 96, 54, 255), 2); c.poly([(80+42*math.cos(t), 80+42*math.sin(t)) for t in [-.5+i*.1 for i in range(26)]], (120, 74, 43, 255))
for a in range(6): t = a*math.pi/3+.3; c.line([(80+18*math.cos(t), 80+18*math.sin(t)), (80+41*math.cos(t), 80+41*math.sin(t))], 2)
for a in range(8): t = a*math.pi/4; c.ell(80+46.5*math.cos(t), 80+46.5*math.sin(t), 2.2, (206, 160, 84, 255), .8)
c.ell(80, 80, 18, (176, 118, 66, 255), 3); c.ell(80, 80, 8, (214, 164, 92, 255), 2); c.line([(58, 48), (66, 60), (62, 70)], 2.2); c.save("icon_shield")
# lantern
c = C(160, 160); c.glow(80, 90, 40, (255, 140, 30))
c.ell(80, 32, 9, (150, 136, 118, 255), 3.5); c.ell(80, 32, 4.5, (0, 0, 0, 0)); c.poly([(56, 62), (72, 42), (88, 42), (104, 62)], (142, 128, 110, 255), 4)
c.poly([(60, 64), (100, 64), (97, 116), (63, 116)], (255, 160, 44, 255), 4); c.poly([(80, 76), (90, 96), (86, 112), (74, 112), (70, 96)], (255, 236, 150, 255)); c.line([(72, 64), (73, 116)], 3); c.line([(89, 64), (88, 116)], 3); c.poly([(55, 116), (105, 116), (99, 128), (61, 128)], (120, 106, 92, 255), 4); c.save("icon_lantern")
# minimap: stepped outline, dark blocks, pale floor
c = C(400, 400)
o = [(215,18),(285,18),(300,34),(300,62),(330,62),(338,76),(338,150),(362,150),(372,162),(372,188),(388,196),(388,290),(366,300),(366,336),(330,352),(296,384),(276,392),(146,392),(132,372),(108,366),(92,340),(92,310),(60,300),(44,286),(28,280),(12,262),(12,214),(26,196),(40,176),(62,160),(108,160),(108,118),(124,98),(176,92),(212,92),(204,60),(204,30)]
c.poly(o, (27, 24, 22, 245), 9); c.line(o+o[:2], 5, (216, 186, 138, 255))
fl = (122, 109, 88, 255)
c.poly([(258,100),(290,100),(290,150),(276,160),(276,182),(300,196),(300,226),(322,232),(322,262),(270,268),(246,282),(224,286),(224,310),(206,318),(200,388),(182,388),(182,320),(188,276),(150,262),(132,262),(126,206),(148,184),(196,176),(214,160),(240,160),(258,146)], fl)
c.poly([(266,64),(274,38),(294,38),(302,64),(302,96),(266,96)], (240, 188, 72, 255), 4); c.poly([(277,62),(291,62),(291,86),(277,86)], K); c.poly([(282,68),(287,68),(286,80),(283,80)], (240,188,72,255)); c.save("minimap")
c = C(64, 64); c.poly([(32, 10), (52, 50), (12, 50)], (236, 228, 210, 255), 4.5); c.save("map_player")
c = C(64, 64); c.poly([(32, 6), (58, 32), (32, 58), (6, 32)], (196, 48, 46, 255), 3); c.poly([(32, 16), (48, 32), (32, 48), (16, 32)], (40, 22, 22, 255)); c.poly([(32, 24), (40, 32), (32, 40), (24, 32)], (232, 196, 180, 255)); c.save("map_beast")
