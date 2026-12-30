"""What the dark has grown in Lowlight.
Gate    black antlers from both sides of the way, locked into each other, with three cold lights caught in them. One goes out for every great light brought home.
Wall    thorns, thicker than a sword can deal with, over the whole width of the way and beyond it.
Cage    black branches that have closed round a great light, on a stump of old stone. Eight ribs that can let go.
python build_lowlight.py   ->  assets/models/lowlight_things.glb"""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from darkkit import *
OUT = os.path.join(HERE, "../../assets/models"); BLACK, BLACKL, BLACKD = hexc("#1d1918"), hexc("#3a322e"), hexc("#121010"); STONE, DARK = hexc("#786e59"), hexc("#565148"); cs = lambda a: (math.cos(a), math.sin(a))
HORN = [BLACK, BLACKL, BLACK, BLACKD, BLACKD, BLACK]
def beam(I, P, w0, w1): n = len(P); I.tube(P, [w0+(w1-w0)*k/(n-1) for k in range(n)], BLACK, 6, .026, True, cols=HORN)
def tine(I, p, d, L, w, up=.35): d = Vector(d).normalized(); p = Vector(p); I.tube([p, p+d*L*.5+Vector((0, 0, up*L*.12)), p+d*L+Vector((0, 0, up*L*.5))], [w, w*.72, .006], BLACK, 5, .018, True, cols=[BLACK, BLACKL, BLACK, BLACKD, BLACK])
def antler(I, r, p, s, reach, h, w):
    """One antler that leaves the stone at p and leans across the way (s: -1 from the left, 1 from the right)."""
    p = Vector(p); P = [p+Vector((-s*reach*(u**1.25), r.uniform(-.06, .06), h*math.sin(u*math.pi*.60)/math.sin(math.pi*.60) if u < .84 else h*(1.02+.35*(u-.84)))) for u in [k/7 for k in range(8)]]; beam(I, P, w, w*.34)
    for k in range(2, 8):
        q = P[k]; f = 1-.09*k; tine(I, q, (-s*r.uniform(.1, .5), r.uniform(-.35, .35), 1), r.uniform(.55, .95)*f*1.15, w*.58*f)
        if k % 2: tine(I, q, (-s*r.uniform(.5, 1.0), r.uniform(-.7, -.2), r.uniform(-.55, .1)), r.uniform(.45, .75)*f, w*.45*f, .8)

def gate():
    root = empty("Gate"); r = random.Random(12)
    for s, name in ((-1, "HalfL"), (1, "HalfR")):
        g = empty(name, root, (s*2.6, 0, 0)); I = Ink(20+s)
        for y, reach, h, w, z in ((.16, 3.5, 1.35, .17, -.4), (-.12, 3.1, 2.15, .16, -.4), (.10, 2.4, 2.75, .14, -.3), (-.22, 3.3, .72, .13, -.4)): antler(I, r, (s*r.uniform(0, .5), y, z), s, reach, h-z, w)
        for k in range(9): a = r.uniform(0, 6.283); x, y = cs(a); q = Vector((s*.25+x*r.uniform(.1, .5), y*.34, -.25)); I.tube([q, q+Vector((x*.25, y*.2, .35)), q+Vector((x*.75-s*.2, y*.55, .16)), q+Vector((x*1.15-s*.3, y*.8, -.12))], [.10, .085, .06, .02], BLACK, 5, .02, True, cols=HORN[:5])
        for k in range(7): I.spike((s*(.1+.1*k), r.uniform(-.3, .3), 0), (s*(.2+.16*k)-s*.5, r.uniform(-.5, .5), r.uniform(.5, 1.25)), .055, BLACK, (0, 0, .05), 5, .016, 1.0, cols=[BLACK, BLACKL, BLACKD])
        for k in range(7):                       # and what has grown up between them, so that nobody thinks of slipping through
            x = -s*(.15+.38*k+r.uniform(-.10, .10)); h = r.uniform(1.15, 1.75)+.32*math.sin(k/6*math.pi); y = r.uniform(-.30, .22); lean = r.uniform(-.34, .34); P = [Vector((x, y, -.25)), Vector((x+lean*.35, y-.06, h*.38)), Vector((x+lean*.2, y+.04, h*.72)), Vector((x+lean, y-.08, h*1.12))]
            I.tube(P, [.085, .072, .052, .008], BLACK, 6, .022, True, cols=HORN)
            for q, L in ((1, .42), (2, .34)): tine(I, P[q], (r.choice((-1, 1))*r.uniform(.6, 1), r.uniform(-.6, .1), r.uniform(.3, .9)), L*r.uniform(.8, 1.2), .032)
        for k in range(8): rag(I, (-s*r.uniform(.2, 2.6), r.uniform(-.2, .1), r.uniform(1.1, 2.0)), (r.uniform(-.3, .3), -.12, -1), r.uniform(.35, .8), .09, COAT)
        I.build(name+"Mesh", g)
    for k, (x, z) in enumerate(((-.95, 1.28), (.92, 1.36), (.02, 1.98))):
        e = empty("Eye%d" % k, root, (x, -.62, z)); I = Ink(30+k); I.ball((0, 0, 0), (.15, .10, .15), INK, 10, 7, .035); I.build("EyeDark%d" % k, e)
        for q in range(5): a = q*2*math.pi/5+.3*k; u, v = cs(a); I2 = None
        I = Ink(40+k)
        for q in range(6): a = q*2*math.pi/6+.3*k; u, v = cs(a); I.tube([(u*.30, .10, v*.30), (u*.20, -.10, v*.20), (u*.07, -.16, v*.07)], [.040, .030, .006], BLACK, 5, .014, True, cols=HORN[:5])
        I.build("EyeHold%d" % k, e)

def wall():
    from build_strays import cane, thorn
    root = empty("Wall"); r = random.Random(5); W = 3.15
    for part in range(3):
        I = Ink(50+part); x0 = -W+part*2*W/3; x1 = x0+2*W/3
        for i in range(11): a = r.uniform(x0, x1); b = max(-W, min(W, a+r.uniform(-1.5, 1.5))); cane(I, (a, r.uniform(-.45, .30), -.25), (b, r.uniform(-.45, .30), -.25), r.uniform(1.1, 2.25), r.uniform(.05, .085), r, 0)
        for i in range(30):
            x = r.uniform(x0, x1); z = r.uniform(.15, 1.75); d = Vector((r.uniform(-1, 1), r.uniform(-1.2, .1), r.uniform(-.2, 1.1))); thorn(I, (x, r.uniform(-.35, .2), z), d, r.uniform(.26, .52), r.uniform(.035, .055))
        I.ball(((x0+x1)/2, .12, .55), (W/3*1.15, .30, .85), COAT[3], 10, 7, 0)
        for i in range(16): x, z = r.uniform(x0, x1), r.uniform(.1, 1.95); leaf(I, (x, -.42+r.uniform(-.1, .15), z), (r.uniform(-.5, .5), -1, r.uniform(.2, .9)), r.uniform(.15, .24), LEAF[(i*5) % 6], r.uniform(0, 6))
        I.build("Wall%d" % part, root)

def cage():
    root = empty("Cage"); r = random.Random(9); I = Ink(60); I.chunk((0, 0, 0), (1.7, 1.55, .34), DARK, 61, chops=4, chop=.2, tilt=.03); I.chunk((.03, 0, .32), (1.15, 1.08, .42), STONE, 62, chops=4, chop=.16, tilt=.03)
    for k in range(9): a = k*2*math.pi/9; x, y = cs(a); q = r.uniform(.9, 1.2); I.tube([(x*.42, y*.40, .74), (x*.66, y*.62, .60), (x*.84, y*.78, .20), (x*q, y*q, -.06)], [.055, .075, .07, .02], BLACK, 5, .02, True, cols=HORN[:5])
    I.build("CageFoot", root)
    for k in range(8):
        a = k*2*math.pi/8+.2; x, y = cs(a); g = empty("Rib%d" % k, root, (x*.40, y*.38, .70)); I = Ink(70+k); o = lambda R, h: Vector((x*(R-.40), y*(R-.38), h)); sway = Vector((-y, x, 0))*r.uniform(-.12, .12)
        I.tube([o(.40, 0), o(.74, .30)+sway*.5, o(.80, .72)+sway, o(.60, 1.16)+sway*1.4, o(.22, 1.44)+sway*1.2, o(-.04, 1.50+.06*(k % 3))], [.075, .070, .060, .048, .032, .008], BLACK, 6, .024, True, cols=HORN)
        for h, R_, L in ((.34, .75, .42), (.80, .80, .50), (1.18, .60, .34)): d = Vector((x*r.uniform(.5, 1), y*r.uniform(.5, 1), r.uniform(.3, 1.0)))+Vector((-y, x, 0))*r.uniform(-.8, .8); tine(I, o(R_, h)+sway*h, d, L*r.uniform(.8, 1.2), .034)
        I.build("RibMesh%d" % k, g)
if __name__ == "__main__": reset(); gate(); wall(); cage(); export(os.path.join(OUT, "lowlight_things.glb")); print("OK lowlight things")
