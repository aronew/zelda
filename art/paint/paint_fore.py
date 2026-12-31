"""Paints the foreground: black shapes between the camera and the world, and the leaves that hide secrets.
python art/paint/paint_fore.py   -> assets/fore/*.png   (needs pillow, numpy)"""
import os, math, random
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/fore"); SS = 2
HALF = [(.03, -.50), (.05, -.30), (.20, -.42), (.43, -.36), (.36, -.14), (.55, .10), (.28, .16), (.20, .34), (0, .62)]      # the leaf the whole game uses
LEAF = HALF+[(-x, y) for x, y in reversed(HALF[:-1])]
STAND = [0.262, 0.330, 0.236, 0.372, 0.186, 0.402, 0.128, 0.396, 0.088, 0.360, 0.066, 0.316, 0.000, 0.286, -0.070, 0.246, -0.150, 0.186, -0.236, 0.116, -0.330, 0.070, -0.284, 0.064, -0.352, 0.022, -0.276, 0.034, -0.300, -0.006, -0.206, 0.040, -0.130, 0.060, -0.104, 0.030, -0.066, 0.056, -0.020, 0.036, 0.020, 0.066, 0.074, 0.080, 0.120, 0.124, 0.112, 0.162, 0.150, 0.176, 0.132, 0.208, 0.176, 0.222, 0.164, 0.252, 0.204, 0.262, 0.210, 0.296]
BLACK = (13, 11, 11)
class Sheet:
    def __init__(s, w, h, seed): s.w, s.h = w*SS, h*SS; s.im = Image.new("RGBA", (s.w, s.h), BLACK+(0,)); s.d = ImageDraw.Draw(s.im); s.r = random.Random(seed)
    def poly(s, p, c): s.d.polygon([(x*SS, y*SS) for x, y in p], fill=tuple(c)+(255,))
    def leaf(s, x, y, size, a, c, rim=.10, pts=LEAF):
        q = s.r.uniform(.72, 1.05); co, si = math.cos(a), math.sin(a)
        for grow, col in ((rim, BLACK), (0, c)):
            p = [(u*q+(u/(math.hypot(u, v)+1e-6))*grow, v+(v/(math.hypot(u, v)+1e-6))*grow) for u, v in pts]; s.poly([(x+(u*co-v*si)*size, y+(u*si+v*co)*size) for u, v in p], col)
        if c != BLACK and size > 24: s.line([(x+si*.36*size, y-co*.36*size), (x-si*.42*size, y+co*.42*size)], size*.035, BLACK)
    def line(s, p, w, c=BLACK): s.d.line([(x*SS, y*SS) for x, y in p], fill=tuple(c)+(255,), width=max(1, int(w*SS)), joint="curve")
    def limb(s, p, w0, w1, c=BLACK):
        n = len(p); L, Q = [], []
        for i, (x, y) in enumerate(p): a, b = p[max(0, i-1)], p[min(n-1, i+1)]; dx, dy = b[0]-a[0], b[1]-a[1]; l = math.hypot(dx, dy)+1e-6; w = (w0+(w1-w0)*i/(n-1))/2*s.r.uniform(.86, 1.14); L.append((x-dy/l*w, y+dx/l*w)); Q.append((x+dy/l*w, y-dx/l*w))
        s.poly(L+Q[::-1], c)
    def walk(s, x, y, a, length, bend, n=9):
        p = [(x, y)]; W, H = s.w/SS, s.h/SS                           # never touches the edge of the sheet, except where it comes in
        for _ in range(n):
            a += s.r.uniform(-bend, bend)
            for _ in range(12):
                if 70 < y+math.sin(a)*length/n*1.5 < H-70 and x+math.cos(a)*length/n*1.5 < W-80: break
                a += .3*(1 if y < H/2 else -1) if x < W-200 else .5
            x += math.cos(a)*length/n; y += math.sin(a)*length/n; p.append((x, y))
        return p, a
    def save(s, name, blur):
        im = s.im.resize((s.w//SS, s.h//SS), Image.LANCZOS)
        if blur:
            solid = Image.new("RGBA", im.size, BLACK+(255,)); solid.alpha_composite(im); a = im.getchannel("A").filter(ImageFilter.GaussianBlur(blur)); im = solid.filter(ImageFilter.GaussianBlur(blur*.7)); im.putalpha(a)
        im.save(os.path.join(OUT, name+".png"), optimize=True); print(name, im.size, os.path.getsize(os.path.join(OUT, name+".png"))//1024, "KB")
def tone(r, tones): return r.choices([t for t, _ in tones], [w for _, w in tones])[0]
RUST = [((22, 16, 14), 5), ((34, 23, 17), 4), ((50, 31, 19), 2), ((78, 46, 24), .8)]; WINE = [((24, 15, 16), 5), ((37, 20, 21), 4), ((56, 27, 27), 2), ((84, 38, 36), .7)]
def canopy(name, tones, seed):
    s = Sheet(1024, 1024, seed); r = s.r; ph = [r.uniform(0, 6.28) for _ in range(4)]
    rim = lambda a: 395+34*math.sin(3*a+ph[0])+26*math.sin(5*a+ph[1])+16*math.sin(9*a+ph[2])
    s.poly([(512+math.cos(a)*(rim(a)-24), 512+math.sin(a)*(rim(a)-24)) for a in [k*math.pi/60 for k in range(120)]], BLACK); all_ = []
    for _ in range(1500): a = r.uniform(0, 6.28); u = r.random()**.5; k = rim(a)*u; all_.append((512+math.cos(a)*k, 512+math.sin(a)*k, a, u))
    all_.sort(key=lambda q: -q[3]+r.uniform(-.22, .22))                    # tips hang outwards, the middle lies on top
    for x, y, a, u in all_: t = tone(r, tones); t = t if u < .93 else tones[0][0]; s.leaf(x, y, r.uniform(44, 74), a-math.pi/2+r.uniform(-.7, .7), tuple(int(v*(1.12-.35*u)) for v in t))
    s.save(name, 0)
def bough(name, tones, seed, drop):
    """A branch in from the left, heavy with leaves."""
    s = Sheet(1280, 860, seed); r = s.r; main, _ = s.walk(-60, 300, .10, 1080, .13, 12); tips = []
    for i, (x, y) in enumerate(main[2:], 2):
        for side in (-1, 1):
            if r.random() < .85: p, a = s.walk(x, y, side*r.uniform(.5, 1.1)+.2+(.35 if side > 0 else 0), r.uniform(120, 300)*(1.25-i/13), .25, 6); s.limb(p, 15*(1.1-i/13)+4, 2.5); tips += p[1:]
    s.limb(main, 46, 6); tips += main[3:]
    for x, y in tips:
        for _ in range(r.randint(4, 8)): s.leaf(min(1200, x+r.gauss(0, 34)), min(790, max(60, y+r.gauss(8, 30))), r.uniform(34, 62), r.uniform(-.8, .8), tone(r, tones))
    for _ in range(drop):                                                # strings of leaves that hang down
        x, y = r.choice(tips); L = r.uniform(80, 260); p, _ = s.walk(x, y, math.pi/2, L, .16, 8); s.limb(p, 4, 2)
        for u, v in p[1:]:
            for q in (-1, 1): s.leaf(min(1200, u+q*14), min(780, v)+r.uniform(-8, 8), r.uniform(24, 40), q*-.7+r.uniform(-.3, .3), tone(r, tones))
    s.save(name, 2.2)
def claw():
    """Bare fingers of a dead tree, and one that watches."""
    s = Sheet(1280, 800, 6); r = s.r
    def grow(x, y, a, L, w, lvl):
        p, e = s.walk(x, y, a, L, .20, 8); s.limb(p, w, w*.45 if lvl < 3 else 1)
        if lvl < 3:
            for k in range(3 if lvl < 2 else 2): q = p[r.randint(3, 8)] if k else p[-1]; grow(*q, e+r.uniform(-.95, .95), L*r.uniform(.45, .72), w*.45, lvl+1)
        return p
    m = grow(-40, 380, .02, 640, 58, 0); grow(-40, 580, -.35, 460, 34, 1); x, y = m[4]; k = 400; y -= 14
    for grow_ in (1,): s.poly([(x+STAND[i]*k, y-STAND[i+1]*k) for i in range(0, len(STAND), 2)], (9, 8, 9)); s.poly([(x+u*k, y-v*k) for u, v in ((.240, .352), (.300, .350), (.372, .306), (.352, .290), (.236, .300))], (9, 8, 9))
    s.poly([(x+.196*k+u*5, y-.336*k+v*5) for u, v in ((-1, 0), (0, 1), (1, 0), (0, -1))], (190, 160, 104)); s.save("claw", 2.0)
def wheat():
    s = Sheet(1280, 640, 9); r = s.r
    for i in range(120):
        x = r.gauss(640, 270); h = r.uniform(230, 560)*math.exp(-((x-640)/560)**2); lean = r.uniform(-.2, .55); p = [(x+lean*h*(u/8)**2*.8, 660-h*u/8) for u in range(9)]; c = tone(r, RUST[:3]); s.limb(p, 9, 4, c)
        if r.random() < .62:
            (ax, ay), (bx, by) = p[-2], p[-1]; a = math.atan2(by-ay, bx-ax)
            for k in range(7):
                for q in (-1, 1): u, v = bx+math.cos(a)*k*13, by+math.sin(a)*k*13; e = a+q*.55; s.poly([(u, v), (u+math.cos(e-.3)*16, v+math.sin(e-.3)*16), (u+math.cos(e)*34, v+math.sin(e)*34), (u+math.cos(e+.3)*16, v+math.sin(e+.3)*16)], c)
                s.line([(u, v), (u+math.cos(a+r.uniform(-.4, .4))*52, v+math.sin(a+r.uniform(-.4, .4))*52)], 1.6, c)
        else: q = [(x+u*1.7-x*.0, y) for u, y in ((0, 660),)]; s.limb([(px+(px-x)*.8, py+h*.16*(i_/8)**3) for i_, (px, py) in enumerate(p)], 20, 1.5, c)
    s.save("wheat", 3.0)
def bramble():
    s = Sheet(1280, 640, 12); r = s.r
    for i in range(11):
        x0 = r.uniform(140, 1140); w = r.uniform(180, 420)*(1 if x0 < 640 else -1); h = r.uniform(200, 520); p = [(x0+w*u/14, 670-h*math.sin(math.pi*min(1, u/14*.86))**.8) for u in range(15)]; c = tone(r, WINE[:2]); s.limb(p, 24, 5, c)
        for k in range(1, 14): (ax, ay), (bx, by) = p[k], p[k+1] if k < 14 else p[k]; a = math.atan2(by-ay, bx-ax)+r.choice((-1, 1))*r.uniform(1.0, 1.5); L = r.uniform(26, 52)*(1.2-k/16); s.poly([(ax-8, ay-4), (ax+8, ay+4), (ax+math.cos(a)*L, ay+math.sin(a)*L)], c)
        for k in range(4, 14, 3): s.leaf(p[k][0]+r.uniform(-20, 20), p[k][1]+r.uniform(-14, 20), r.uniform(30, 50), r.uniform(-1, 1), tone(r, WINE))
    s.save("bramble", 2.6)
def cage():
    """A cage on a chain, and what is left of somebody in it. Hung out by the graves; it hangs in from above."""
    s = Sheet(640, 1280, 31); r = s.r; W = lambda u, v: (320+u, v); y = -20
    while y < 470:                                                       # links, one seen flat, the next on edge
        flat = (y//34) % 2; s.limb([W(-9 if flat else 0, y), W(-13 if flat else -2, y+20), W(-9 if flat else 0, y+40)], 8, 8); s.limb([W(9 if flat else 0, y), W(13 if flat else 2, y+20), W(9 if flat else 0, y+40)], 8, 8); y += 34
    prof = [(470, 14), (505, 70), (565, 128), (660, 156), (800, 160), (930, 146), (1030, 112), (1075, 70)]
    for a in (-1.0, -.72, -.36, .04, .42, .76, 1.0): s.limb([W(w*a+r.uniform(-3, 3), v) for v, w in prof], 13, 10)
    for v, w, d in ((512, 78, 20), (664, 157, 34), (806, 161, 34), (948, 142, 30)): s.limb([W(math.cos(k*math.pi/9)*w, v+math.sin(k*math.pi/9)*d) for k in range(10)], 15, 15); s.limb([W(math.cos(k*math.pi/9)*w, v-math.sin(k*math.pi/9)*d*.6) for k in range(10)], 9, 9)
    s.poly([W(u, v) for u, v in ((-112, 1030), (-60, 1072), (0, 1092), (66, 1074), (114, 1030), (104, 1066), (40, 1112), (-46, 1110), (-100, 1066))], BLACK)
    # he sits with his knees drawn up, the head has fallen forward, one arm hangs out through the bars
    s.poly([W(u, v) for u, v in ((-96, 1050), (-112, 930), (-92, 812), (-52, 748), (-8, 728), (36, 744), (74, 800), (104, 900), (108, 1050))], BLACK); s.poly([W(-2+math.cos(k*math.pi/9)*46, 742+math.sin(k*math.pi/9)*54) for k in range(18)], BLACK); s.poly([W(u, v) for u, v in ((-40, 760), (-14, 822), (10, 820), (34, 768))], BLACK)
    s.limb([W(84, 830), W(150, 872), W(188, 940), W(204, 1040)], 26, 13)
    for k in range(4): s.limb([W(202, 1032), W(190+k*11, 1070), W(184+k*13, 1104-abs(k-1.5)*8)], 8, 4)
    for k in range(9): u = -100+k*24+r.uniform(-8, 8); L = r.uniform(40, 128); s.poly([W(u-12, 1040), W(u+14, 1040), W(u+6+r.uniform(-6, 6), 1040+L), W(u-2, 1040+L*.72)], BLACK)      # rags
    for u, v in ((-20, 748), (12, 750)): s.poly([W(u+math.cos(k)*7, v+math.sin(k)*8) for k in range(6)], (58, 52, 46))
    k_ = 250; x, y = W(-86, 520); s.poly([(x-STAND[i]*k_, y-STAND[i+1]*k_) for i in range(0, len(STAND), 2)], (9, 8, 9)); s.poly([(x-u*k_, y-v*k_) for u, v in ((.240, .352), (.300, .350), (.372, .306), (.352, .290), (.236, .300))], (9, 8, 9)); s.poly([(x-.196*k_+u*4, y-.336*k_+v*4) for u, v in ((-1, 0), (0, 1), (1, 0), (0, -1))], (190, 160, 104))
    s.save("cage", 2.0)
import sys
if len(sys.argv) > 1: [globals()[n]() for n in sys.argv[1:]]; sys.exit()       # one of them alone: paint_fore.py cage
canopy("canopy", RUST, 3); canopy("canopy_red", WINE, 4); bough("bough", RUST, 5, 9); bough("ivy", WINE, 7, 22); claw(); wheat(); bramble(); cage()
