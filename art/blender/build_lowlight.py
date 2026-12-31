"""What the dark has grown in Lowlight, and what people left there.
WallZ, WallX   thorns, thicker than a sword can deal with, over the whole width of a way and out over the drop: for ways that go up the picture, and for ways that go across
Branch0-3      black antlers that come up out of the stone and close a ring round you
Cage           black branches that have closed round a great fire (or, smaller, round a raven), on a stump of old stone. Eight ribs that can let go
Jar0-2         what stood along every wall when people lived here
Glove, Candle, Mirror, Cup    things worth finding
python build_lowlight.py   ->  assets/models/lowlight_things.glb"""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from darkkit import *
OUT = os.path.join(HERE, "../../assets/models"); BLACK, BLACKL, BLACKD = hexc("#1d1918"), hexc("#3a322e"), hexc("#121010"); STONE, DARK = hexc("#786e59"), hexc("#565148"); cs = lambda a: (math.cos(a), math.sin(a))
HORN = [BLACK, BLACKL, BLACK, BLACKD, BLACKD, BLACK]
def beam(I, P, w0, w1): n = len(P); I.tube(P, [w0+(w1-w0)*k/(n-1) for k in range(n)], BLACK, 6, .026, True, cols=HORN)
def tine(I, p, d, L, w, up=.35): d = Vector(d).normalized(); p = Vector(p); I.tube([p, p+d*L*.5+Vector((0, 0, up*L*.12)), p+d*L+Vector((0, 0, up*L*.5))], [w, w*.72, .006], BLACK, 5, .018, True, cols=[BLACK, BLACKL, BLACK, BLACKD, BLACK])
def wall(name, deep):
    """deep: the wall runs away from the camera. It is wider than the way: on both sides it has grown up out of the mist, so that nobody leaps round it."""
    from build_strays import cane, thorn
    root = empty(name); r = random.Random(5 if not deep else 8); W = 4.9; at = lambda u, v, z: (v, u, z) if deep else (u, v, z); foot = lambda u: -.25 if abs(u) < 2.0 else -.25-5.6*min(1, (abs(u)-2.0)/1.0)
    for part in range(3):
        I = Ink(50+part+10*deep); x0 = -W+part*2*W/3; x1 = x0+2*W/3
        for i in range(13 if part == 1 else 19):
            a = r.uniform(x0, x1); b = max(-W, min(W, a+r.uniform(-1.5, 1.5))); h = r.uniform(1.1, 2.25); za, zb = foot(a), foot(b); va, vb = r.uniform(-.45, .30), r.uniform(-.45, .30)
            if za < -.5 and i % 4: q = r.uniform(-.5, .5); I.tube([Vector(at(a+q, va, za)), Vector(at(a+.25, va*.6-.1, za*.62)), Vector(at(a-.2, va*.7-.1, za*.3)), Vector(at(a*.97, vb*.5-.05, .3)), Vector(at(a*.9, vb, h))], [.13, .12, .10, .07, .02], BLACK, 6, .024, True, cols=HORN)
            else: cane(I, at(a, va, max(za, -.9)), at(b, vb, max(zb, -.9)), h, r.uniform(.05, .085), r, 0)
        for i in range(34):
            x = r.uniform(x0, x1); z = r.uniform(.15 if abs(x) < 2.1 else -1.6, 1.75); d = Vector((r.uniform(-1, 1), r.uniform(-1.2, .1), r.uniform(-.2, 1.1))); thorn(I, at(x, r.uniform(-.35, .2), z), d, r.uniform(.26, .52), r.uniform(.035, .055))
        if part == 1: I.ball(at(0, .12 if not deep else 0, .55), at(W/3*1.35, .30, .85), COAT[3], 10, 7, 0)
        if part != 1:                                                  # beside the way it hangs in rags, not in one lump
            for i in range(9): k = i/8; u = math.copysign(2.3+2.5*k, x0+x1); I.ball(at(u+r.uniform(-.2, .2), .10+r.uniform(-.1, .1), r.uniform(-1.3, .7)-.5*k), at(r.uniform(.24, .42), .2, r.uniform(.30, .62)), COAT[(i*2+1) % 4], 8, 6, .02)
        for i in range(18 if not deep else 26): x = r.uniform(x0, x1); z = r.uniform(.1 if abs(x) < 2.1 else -1.2, 1.95); p = at(x, -.42+r.uniform(-.1, .15), z) if not deep else (r.uniform(-.42, .42), x, z*.6+.7); leaf(I, p, (r.uniform(-.5, .5), -1, r.uniform(.2, .9)), r.uniform(.15, .24), LEAF[(i*5) % 6], r.uniform(0, 6))
        I.build("%s_%d" % (name, part), root)

def branches():
    """One stretch of the ring each: they come up crooked and lean inwards (towards -y), locked into each other."""
    for k in range(4):
        r = random.Random(20+k); I = Ink(120+k)
        for i in range(4):
            x = -.52+.35*i+r.uniform(-.08, .08); y = r.uniform(-.14, .14); h = r.uniform(1.25, 2.3)*(1.15 if i == k % 4 else .9); lean = r.uniform(-.28, .28); P = [Vector((x, y+.12, -.3)), Vector((x+lean*.2, y+.10, h*.34)), Vector((x+lean*.55, y-.02, h*.68)), Vector((x+lean*1.1, y-.34, h)), Vector((x+lean*1.2, y-.56, h*1.10))]
            I.tube(P, [.115, .098, .072, .036, .006], BLACK, 6, .026, True, cols=HORN)
            for q, L in ((1, .50), (2, .42), (3, .26)): tine(I, P[q], (r.choice((-1, 1))*r.uniform(.7, 1), r.uniform(-.7, .1), r.uniform(.2, .8)), L*r.uniform(.8, 1.25), .042)
        for i in range(5): a = r.uniform(0, 6.283); x, y = cs(a); q = Vector((r.uniform(-.5, .5), y*.16, -.2)); I.tube([q, q+Vector((x*.2, y*.2, .3)), q+Vector((x*.55, y*.5, .10)), q+Vector((x*.8, y*.75, -.12))], [.075, .062, .04, .01], BLACK, 5, .018, True, cols=HORN[:5])
        I.build("Branch%d" % k)

CLAY = [hexc(c) for c in ("#8a6048", "#6f4a3a", "#9a7a58")]
def jars():
    prof = [[(.0, .13), (.05, .19), (.18, .27), (.32, .27), (.44, .19), (.50, .13), (.56, .16)], [(.0, .11), (.06, .15), (.26, .21), (.50, .20), (.66, .12), (.74, .10), (.80, .135)], [(.0, .17), (.05, .21), (.20, .24), (.34, .22), (.40, .25), (.43, .20)]]
    for k, P in enumerate(prof):
        I = Ink(140+k); c = CLAY[k]; d = shade(c, .62); l = shade(c, 1.16)
        I.tube([(0, 0, h) for h, _ in P], [w for _, w in P], c, 10, .024, True, cols=[c, c, l, l, c, d, d, d, d, c]); top = P[-1]; I.mesh([(math.cos(a)*top[1]*.80, math.sin(a)*top[1]*.80, top[0]+.004) for a in [q*math.pi/5 for q in range(10)]], [list(range(10))], hexc("#1a1512"), hull=0)
        at = lambda a, h, w: (math.sin(a)*w*1.02, -math.cos(a)*w*1.02, h)
        for h, w in (P[2], P[4]): I.stroke([at(-1.5+.3*q, h, w) for q in range(11)], .016, .004, .15)
        for q in range(5): a = .35+.17*q; I.stroke([at(a, P[2][0]-.05, P[2][1]*.97), at(a+.10, P[3][0]+.02, P[3][1])], .012, .003, .5)
        I.stroke([at(-.7, P[3][0]+.05, P[3][1]*.98), at(-.55, P[3][0]-.05, P[3][1]), at(-.62, P[2][0], P[2][1]), at(-.45, P[1][0]+.03, P[1][1]*1.02)], .013, .008, .6)
        if k == 2: I.tube([(0, 0, .43), (0, 0, .50), (0, 0, .53)], [.20, .13, .04], l, 10, .02, True)
        I.build("Jar%d" % k)

def keepsakes():
    HIDE, HIDEL, IRON, WAX, GLASS = hexc("#6e4a34"), hexc("#94684a"), hexc("#6a645e"), hexc("#c9b98f"), hexc("#a9c3c4")
    I = Ink(160)                                                       # a smith's glove, fingers up
    I.tube([(0, 0, -.30), (0, 0, -.12), (0, 0, .02)], [(.17, .13), (.12, .10), (.14, .10)], HIDE, 9, .026, True, cols=[HIDE, HIDEL, HIDE, shade(HIDE, .7)]*2+[HIDE]); I.ball((0, 0, .10), (.17, .11, .15), HIDEL, 9, 7, .026)
    for k in range(4): x = -.12+.08*k; h = (.32, .38, .37, .30)[k]; I.tube([(x, 0, .14), (x*1.12, -.02, h-.06), (x*1.15, -.05, h)], [.046, .042, .026], HIDEL if k % 2 else HIDE, 7, .020, True)
    I.tube([(.13, 0, .02), (.24, -.02, .12), (.27, -.05, .22)], [.052, .046, .026], HIDE, 7, .020, True)
    for z in (-.24, -.16): I.stroke([(math.sin(a)*.17, -math.cos(a)*.135, z) for a in [-1.3+.26*q for q in range(11)]], .016, .003, .1)
    I.build("Glove")
    I = Ink(161)                                                       # a fat candle on an iron saucer
    I.tube([(0, 0, -.30), (0, 0, -.26), (0, 0, -.24)], [.27, .30, .26], IRON, 12, .022, True); I.tube([(0, 0, -.25), (.01, 0, -.02), (0, 0, .13), (0, 0, .16)], [.17, .165, .17, .12], WAX, 11, .026, True, cols=[WAX, shade(WAX, 1.1), WAX, shade(WAX, .72), shade(WAX, .6)]*2+[WAX])
    for a, l in ((-.5, .16), (.2, .24), (.9, .12)): I.tube([(math.sin(a)*.165, -math.cos(a)*.165, .13), (math.sin(a)*.18, -math.cos(a)*.18, .13-l)], [.026, .036], shade(WAX, 1.12), 6, .012, True)
    I.tube([(0, 0, .15), (.01, 0, .23)], [.018, .010], hexc("#1a1512"), 5, .008, True); I.build("Candle")
    I = Ink(162)                                                       # a hand mirror, cracked
    I.tube([(0, 0, -.42), (0, 0, -.22), (0, 0, -.10)], [.036, .044, .034], hexc("#7d6a4c"), 7, .022, True)
    ring_ = [(math.cos(a)*.24, 0, .15+math.sin(a)*.27) for a in [q*math.pi/9 for q in range(19)]]; I.tube(ring_, [.042]*19, hexc("#94805a"), 6, .022, True); I.mesh([(math.cos(a)*.215, -.012, .15+math.sin(a)*.245) for a in [q*math.pi/9 for q in range(18)]], [list(range(18))], GLASS, hull=0); I.mesh([(math.cos(a)*.215, .012, .15+math.sin(a)*.245) for a in [q*math.pi/9 for q in range(18)]], [list(range(17, -1, -1))], hexc("#5f5138"), hull=0)
    for P in ([(-.06, .34), (.01, .20), (-.05, .08), (.05, -.05)], [(.01, .20), (.12, .16), (.19, .20)], [(-.05, .08), (-.17, .04)]): I.stroke([(x, -.024, z) for x, z in P], .012, .004, .3)
    I.stroke([(-.13, -.026, .26), (-.04, -.026, .34)], .03, .004, .4, color=hexc("#e8f2ef")); I.build("Mirror")
    I = Ink(163)                                                       # a dented tin cup
    I.tube([(0, 0, -.24), (0, 0, -.22), (.01, 0, .02), (0, 0, .20), (0, 0, .22)], [.15, .17, .185, .20, .205], IRON, 11, .026, True, cols=[IRON, shade(IRON, 1.3), IRON, shade(IRON, .62), shade(IRON, .7)]*2+[IRON]); I.mesh([(math.cos(a)*.175, math.sin(a)*.175, .222) for a in [q*math.pi/6 for q in range(12)]], [list(range(12))], hexc("#241d18"), hull=0)
    I.tube([(.19, 0, .14), (.33, 0, .12), (.33, 0, -.06), (.18, 0, -.10)], [.026]*4, shade(IRON, .85), 6, .018, True)
    for z in (-.12, .08): I.stroke([(math.sin(a)*.19, -math.cos(a)*.19, z) for a in [-1.3+.26*q for q in range(11)]], .014, .003, .1)
    I.build("Cup")

def cage():
    root = empty("Cage"); r = random.Random(9); I = Ink(60); I.chunk((0, 0, 0), (1.7, 1.55, .34), DARK, 61, chops=4, chop=.2, tilt=.03); I.chunk((.03, 0, .32), (1.15, 1.08, .42), STONE, 62, chops=4, chop=.16, tilt=.03)
    for k in range(9): a = k*2*math.pi/9; x, y = cs(a); q = r.uniform(.9, 1.2); I.tube([(x*.42, y*.40, .74), (x*.66, y*.62, .60), (x*.84, y*.78, .20), (x*q, y*q, -.06)], [.055, .075, .07, .02], BLACK, 5, .02, True, cols=HORN[:5])
    I.build("CageFoot", root)
    for k in range(8):
        a = k*2*math.pi/8+.2; x, y = cs(a); g = empty("Rib%d" % k, root, (x*.40, y*.38, .70)); I = Ink(70+k); o = lambda R, h: Vector((x*(R-.40), y*(R-.38), h)); sway = Vector((-y, x, 0))*r.uniform(-.12, .12)
        I.tube([o(.40, 0), o(.74, .30)+sway*.5, o(.80, .72)+sway, o(.60, 1.16)+sway*1.4, o(.22, 1.44)+sway*1.2, o(-.04, 1.50+.06*(k % 3))], [.075, .070, .060, .048, .032, .008], BLACK, 6, .024, True, cols=HORN)
        for h, R_, L in ((.34, .75, .42), (.80, .80, .50), (1.18, .60, .34)): d = Vector((x*r.uniform(.5, 1), y*r.uniform(.5, 1), r.uniform(.3, 1.0)))+Vector((-y, x, 0))*r.uniform(-.8, .8); tine(I, o(R_, h)+sway*h, d, L*r.uniform(.8, 1.2), .034)
        I.build("RibMesh%d" % k, g)
if __name__ == "__main__": reset(); wall("WallZ", False); wall("WallX", True); branches(); cage(); jars(); keepsakes(); export(os.path.join(OUT, "lowlight_things.glb")); print("OK lowlight things")
