"""Paints your coat, spread open with the inside up: the board for the patches lies in the middle of it.
python art/paint/paint_coat.py   -> assets/ui/coat.png   (needs pillow)"""
import os, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui/coat.png")
W, H, SS = 1120, 780, 3
CX, CY = W/2, 382                                       # the middle of the board
INK = (13, 11, 10); HIDE = (62, 44, 36); DEEP = (42, 29, 25); LIT = (88, 64, 49); BONE = (190, 172, 134); FUR = (30, 26, 27); FURLIT = (78, 70, 70); CLOTH = (52, 40, 40)
r = random.Random(11)
im = Image.new("RGBA", (W*SS, H*SS), INK+(0,)); d = ImageDraw.Draw(im)
P = lambda p: [((CX+x)*SS, (CY+y)*SS) for x, y in p]
def mirror(h): return h+[(-x, y) for x, y in reversed(h) if x != 0]
def curve(p, n=7, shut=False):
    """A smooth line through the points."""
    q = []; m = len(p); at = (lambda i: p[i % m]) if shut else (lambda i: p[max(0, min(m-1, i))])
    for i in range(m if shut else m-1):
        a, b, c, e = at(i-1), at(i), at(i+1), at(i+2)
        for k in range(n):
            t = k/n; q.append(tuple(.5*((2*b[j])+(-a[j]+c[j])*t+(2*a[j]-5*b[j]+4*c[j]-e[j])*t*t+(-a[j]+3*b[j]-3*c[j]+e[j])*t**3) for j in (0, 1)))
    return q if shut else q+[p[-1]]
def fill(p, c, on=None): (on or d).polygon(P(p), fill=c+(255,))
def stroke(p, w0, w1=None, c=INK, on=None, wob=.16):
    """A pen line that swells and thins."""
    w1 = w0*.25 if w1 is None else w1; n = len(p); L, R = [], []
    for i, (x, y) in enumerate(p):
        a, b = p[max(0, i-1)], p[min(n-1, i+1)]; dx, dy = b[0]-a[0], b[1]-a[1]; l = math.hypot(dx, dy)+1e-6; w = (w0+(w1-w0)*i/max(1, n-1))/2*r.uniform(1-wob, 1+wob); L.append((x-dy/l*w, y+dx/l*w)); R.append((x+dy/l*w, y-dx/l*w))
    fill(L+R[::-1], c, on)
def along(p, step):
    """Points at even steps along a line, with its direction."""
    out = []; left = 0.
    for a, b in zip(p, p[1:]):
        l = math.hypot(b[0]-a[0], b[1]-a[1]); s = left
        while s < l: t = s/l; out.append(((a[0]+(b[0]-a[0])*t, a[1]+(b[1]-a[1])*t), math.atan2(b[1]-a[1], b[0]-a[0]))); s += step
        left = s-l
    return out
def stitches(p, step=17, long=9, w=3.0, c=BONE):
    for (x, y), a in along(p, step): e = a+r.uniform(-.14, .14); stroke([(x-math.cos(e)*long/2, y-math.sin(e)*long/2), (x+math.cos(e)*long/2, y+math.sin(e)*long/2)], w, w*.8, c)

# the shape: a heavy hide coat, sleeves out to the sides, the hem torn
body = [(0, -276), (70, -292), (176, -302), (262, -286), (352, -238), (438, -140), (500, -14), (528, 74), (512, 96), (424, 116), (408, 96), (372, 6), (338, -64), (342, 60), (358, 190), (384, 330)]
hem = [(362, 352), (340, 326), (322, 366), (286, 338), (262, 372), (236, 344), (196, 380), (170, 346), (128, 366), (96, 342), (70, 384), (40, 350), (0, 368)]
right = curve(body)+hem; left = [(-x, y) for x, y in curve([(x*r.uniform(.985, 1.015), y+r.uniform(-5, 5)) if 0 < i < 14 else (x, y) for i, (x, y) in enumerate(body)])+[(x*1.0+r.uniform(-9, 9) if x else 0, y+r.uniform(-10, 10)) for x, y in hem]]
whole = right+left[::-1]
grow = Image.new("L", im.size, 0); ImageDraw.Draw(grow).polygon(P(whole), fill=255)
small = grow.resize((W, H), Image.LANCZOS).filter(ImageFilter.MaxFilter(11)).resize(im.size, Image.BICUBIC).point(lambda v: 255 if v > 110 else 0); im.paste(INK+(255,), (0, 0), small)          # the outline
fill(whole, HIDE); inside = grow

def masked(draw_):                                       # drawn only where the hide is
    lay = Image.new("RGBA", im.size, (0, 0, 0, 0)); draw_(ImageDraw.Draw(lay)); lay.putalpha(ImageChops.multiply(lay.getchannel("A"), inside)); im.alpha_composite(lay)
def shade(on):
    # light comes from the upper left: the right and the lower parts lie in the dark
    fill(curve([(338, -64), (300, -20), (296, 90), (312, 220), (300, 400), (420, 400), (420, 0)], shut=True), DEEP, on); fill(curve([(372, 6), (420, -20), (470, 60), (500, 130), (400, 140)], shut=True), DEEP, on)
    fill(curve([(-300, 400), (-250, 300), (-120, 334), (20, 300), (160, 330), (300, 290), (330, 420), (-300, 430)], shut=True), DEEP, on)
    fill(curve([(-338, -64), (-318, 10), (-330, 120), (-356, 60)], shut=True), DEEP, on); fill(curve([(-404, 110), (-372, 10), (-396, 6), (-446, 62), (-470, 124)], shut=True), DEEP, on)
    for p, w in (([(-250, -276), (-344, -230), (-428, -134), (-488, -12), (-512, 60)], 20), ([(180, -290), (258, -272), (338, -226), (398, -160)], 13), ([(-334, -20), (-330, 100), (-346, 210), (-362, 300)], 12)): stroke(curve(p), w, w*.3, LIT, on)
    for _ in range(9): x, y = r.uniform(-330, 330), r.uniform(-250, 340); q = r.uniform(6, 34); fill(curve([(x+math.cos(a)*q*r.uniform(.6, 1.2), y+math.sin(a)*q*.6*r.uniform(.6, 1.2)) for a in (0, 1.2, 2.4, 3.6, 4.8)], shut=True), tuple(int(v*r.uniform(.84, .95)) for v in HIDE), on)
masked(shade)
# a stretch of other cloth at the lower left, sewn on long ago; nobody remembers whose
def scrap(on): fill([(-322, 214), (-214, 200), (-206, 300), (-250, 312), (-318, 296)], CLOTH, on)
masked(scrap); stitches([(-322, 214), (-214, 200), (-206, 300), (-250, 312), (-318, 296), (-322, 214)], 15, 11, 3.2)
def pen(on):
    for s in (-1, 1):                                    # the sleeves are sewn on, and folds run out from under the arms
        stroke(curve([(s*262, -284), (s*286, -220), (s*314, -140), (s*338, -64)]), 7, 4, on=on)
        for k in range(5): stroke(curve([(s*(338+k*3), -60+k*9), (s*(300-k*16), -30+k*30), (s*(286-k*9), 24+k*46)]), 4.5-k*.4, 1, on=on)
        for k in range(6): stroke(curve([(s*(364+k*21), -150+k*26), (s*(384+k*20), -108+k*28), (s*(396+k*19), -62+k*30)]), 4, 1, on=on)
        stroke(curve([(s*416, 74), (s*462, 66), (s*518, 48)]), 6, 5, on=on)
        for k in range(7): stroke(curve([(s*(352-k*4-22*(k % 2)), 330-(k % 3)*9), (s*(338-k*6-18*(k % 2)), 262-(k % 2)*26)]), 4.5, .8, on=on)
    for k in range(17): x = -330+41*k+r.uniform(-9, 9); stroke(curve([(x, 380), (x+r.uniform(-8, 8), 330), (x+r.uniform(4, 22), 268+r.uniform(-20, 26))]), 5.5, .9, on=on)
    for y0, x0, x1 in ((150, 300, 352), (182, 292, 356), (214, 304, 360), (118, 306, 346), (86, 300, 342), (246, 300, 362)):          # hatching in the dark
        for k in range(4): stroke([(x0+k*13, y0+k*2), (x0+k*13+20, y0-22+k*2)], 3, .8, on=on)
    stroke(curve([(0, -274), (3, -252), (-2, -238)]), 6, 2, on=on)
masked(pen)
for s in (-1, 1):
    stitches([(s*x, y) for x, y in curve([(250, -262), (274, -210), (300, -136), (322, -74)])], 16, 9, 2.8); stitches([(s*x, y) for x, y in curve([(410, 58), (458, 50), (508, 34)])], 15, 9, 2.8)
    stitches([(s*x, y) for x, y in curve([(322, -30), (324, 60), (338, 180), (358, 300)])], 18, 10, 3.0)
# bone toggles down one edge, loops down the other
for k in range(5):
    y = -4+k*66; x = 350+k*k*1.6+abs(y)*.03
    stroke(curve([(-x-16, y-12), (-x-1, y-2), (-x+15, y+13)]), 16, 15, INK, wob=.03); stroke(curve([(-x-14, y-11), (-x-1, y-2), (-x+13, y+12)]), 9.5, 7.5, BONE, wob=.03); stroke([(-x+3, y+2), (-x+25, y+4)], 4, 3, INK)
    stroke(curve([(x-14, y-9), (x+12, y-12), (x+25, y), (x+12, y+11), (x-14, y+8)]), 6.5, 6, INK); stroke(curve([(x-12, y-8), (x+11, y-11), (x+22, y), (x+11, y+9), (x-12, y+7)]), 2.6, 2.4, (122, 92, 66))
# the collar: a ruff of black fur, two rows deep
for row, (lift, size) in enumerate(((0, 46), (11, 38), (22, 32))):
    base = curve([(-236, -288+lift), (-150, -300+lift), (-60, -284+lift), (0, -278+lift), (60, -284+lift), (150, -300+lift), (236, -288+lift)], 10)
    for (x, y), a in along(base, 12):
        g = a-math.pi/2+(x/236)*.62+r.uniform(-.28, .28) if row == 0 else a+math.pi/2-(x/236)*.35+r.uniform(-.5, .5); l = size*r.uniform(.7, 1.15); t = (x+math.cos(g)*l, y+math.sin(g)*l); m = (x+math.cos(g-.35)*l*.55, y+math.sin(g-.35)*l*.55)
        stroke([(x, y), m, t], 25-row*4, 1.5, INK); stroke([(x, y), m, t], 15-row*3, .5, FUR if r.random() < .72 else (44, 38, 39))
        if r.random() < .30: stroke([(x-3, y-2), (m[0]-3, m[1]-2)], 3.4, .6, FURLIT)
# loose threads at the hem
for _ in range(16): x = r.uniform(-340, 340); y = 344+r.uniform(-6, 16); stroke(curve([(x, y), (x+r.uniform(-7, 7), y+r.uniform(10, 18)), (x+r.uniform(-10, 10), y+r.uniform(20, 36))]), 2.6, .8, INK)
im = im.resize((W, H), Image.LANCZOS); im.save(OUT, optimize=True); print("coat", im.size, os.path.getsize(OUT)//1024, "KB, middle of the board at", (CX, CY))
bg = Image.new("RGBA", im.size, (24, 21, 20, 255)); bg.alpha_composite(im); q = ImageDraw.Draw(bg)
import sys
if len(sys.argv) > 1:
    for y in range(6): q.line([(CX-276, CY-230+92*y), (CX+276, CY-230+92*y)], fill=(200, 180, 120, 255))
    for x in range(7): q.line([(CX-276+92*x, CY-230), (CX-276+92*x, CY+230)], fill=(200, 180, 120, 255))
    bg.convert("RGB").save(sys.argv[1])
