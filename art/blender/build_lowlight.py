"""What the dark has grown in Lowlight, and what people left there.
Branch0-3      black antlers that come up out of the stone and close a ring round you
Cage           the ribs of something big, closed round a raven, on a stump of old stone. Eight of them, and they can let go
Jar0-2         what stood along every wall when people lived here
Tooth0-2       money
Chest          a jaw with a lid. Foot and lid are two parts
Stone, Frame   where you rest and where you sew: a grindstone (its wheel turns) and a hide on poles
Shop           his stall: striped awning, counter, rug, a sign with room for a word, a tag for every one of his goods
Tailor         who sells you things: coat, head and two jointed arms
Heart, Patch, Lining, Map, Blade     what lies out to be bought or found
Snag           a dead tree over a drop that can be brought down
Weak           eleven stones of a wall that does not stand much longer
python build_lowlight.py   ->  assets/models/lowlight_things.glb"""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from darkkit import *
OUT = os.path.join(HERE, "../../assets/models"); BLACK, BLACKL, BLACKD = hexc("#1d1918"), hexc("#3a322e"), hexc("#121010"); STONE, DARK = hexc("#786e59"), hexc("#565148"); cs = lambda a: (math.cos(a), math.sin(a))
HORN = [BLACK, BLACKL, BLACK, BLACKD, BLACKD, BLACK]
def beam(I, P, w0, w1): n = len(P); I.tube(P, [w0+(w1-w0)*k/(n-1) for k in range(n)], BLACK, 6, .026, True, cols=HORN)
def tine(I, p, d, L, w, up=.35, cols=None): d = Vector(d).normalized(); p = Vector(p); I.tube([p, p+d*L*.5+Vector((0, 0, up*L*.12)), p+d*L+Vector((0, 0, up*L*.5))], [w, w*.72, .006], BLACK, 5, .018, True, cols=cols or [BLACK, BLACKL, BLACK, BLACKD, BLACK])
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

def lies(I, c, n, L, w, col, r):
    """A tooth: crown up, root down, a little crooked."""
    c = Vector(c); n = Vector(n).normalized(); u = n.orthogonal().normalized(); I.tube([c-n*L*.55+u*L*.10, c-n*L*.10, c+n*L*.22, c+n*L*.42], [w*.16, w*.62, w, w*.72], col, 6, .016, False, cols=[shade(col, 1.10), col, shade(col, .74), shade(col, .60), shade(col, .92), shade(col, 1.14)])
WOOD, WOODL, WOODD, RUST = hexc("#3a2c25"), hexc("#574236"), hexc("#231a17"), hexc("#5d534c")
def teeth():
    """What they have in them, and what everybody here takes for money."""
    for k, (L, w, back) in enumerate(((.34, .085, .5), (.26, .105, .2), (.30, .075, .9))):
        I = Ink(200+k); c = BONE if k != 1 else shade(BONE, .93)
        if k == 1:                                                     # a molar with two roots
            I.tube([(0, 0, -.02), (0, 0, .06), (0, 0, .13)], [(.075, .06), (.105, .08), (.09, .07)], c, 7, .022, False, cols=[c, shade(c, 1.1), c, shade(c, .72), shade(c, .62), shade(c, .8), c])
            for q in (-1, 1): I.tube([(q*.045, 0, 0), (q*.07, 0, -.09), (q*.045, 0, -.16)], [.045, .032, .008], shade(c, .8), 5, .018, False)
        else: I.tube([(back*.06, 0, -L*.55), (back*.02, 0, -L*.18), (0, 0, L*.12), (-back*.05, 0, L*.45)], [(w*.95, w*.8), (w*1.05, w*.85), (w*.7, w*.6), .006], c, 7, .022, False, cols=[c, shade(c, 1.12), shade(c, 1.05), shade(c, .74), shade(c, .60), shade(c, .72), c])
        I.build("Tooth%d" % k)
def chest():
    """A chest is a jaw. It bites down on what was put into it, until somebody hits it."""
    root = empty("Chest"); r = random.Random(12); I = Ink(210)
    I.chunk((0, 0, 0), (1.24, .82, .46), WOOD, 91, chops=3, chop=.10, tilt=.03, hatch=3)
    for x in (-.42, .42): I.chunk((x, 0, -.005), (.13, .88, .50), RUST, 92+int(x > 0), chops=1, chop=.05, tilt=.01, hatch=1)
    for i in range(9): x = -.52+.13*i; I.spike((x, -.39, .42), (x+r.uniform(-.02, .02), -.45, .42+r.uniform(.10, .19)), .052, BONE if i % 3 else shade(BONE, .8), n=5, hull=.018, cols=[BONE, shade(BONE, .8), shade(BONE, .62)])
    for s_ in (-1, 1):
        for i in range(3): I.spike((s_*.58, -.20+.22*i, .42), (s_*.64, -.20+.22*i, .55), .05, shade(BONE, .85), n=5, hull=.016)
        I.chunk((s_*.44, -.34, -.03), (.26, .24, .12), WOODD, 95+s_, chops=2, chop=.2, tilt=.03, hatch=0)
    I.ball((0, .02, .44), (.52, .32, .07), hexc("#5c1f1f"), 10, 6, 0); I.build("ChestFoot", root)
    lid = empty("ChestLid", root, (0, .38, .47)); I = Ink(211); prof = [(-.79, .02), (-.78, .17), (-.62, .33), (-.38, .41), (-.14, .33), (.01, .17), (.02, .02)]
    n = len(prof); V = [(x, y, z) for x in (-.62, .62) for y, z in prof]; F = [[k, k+1, n+k+1, n+k] for k in range(n-1)]+[list(reversed(range(n))), [n+k for k in range(n)], [n-1, 0, n, 2*n-1]]; cols = [WOOD, WOODL, shade(WOODL, 1.12), WOOD, WOODD, WOODD, WOOD, WOODD, hexc("#4a1a1b")]; I.mesh(V, F, cols, False, .032)
    for x in (-.42, .42):
        q = [(x+a, y+(y+.38)*.05, z*1.05+.005) for a in (-.065, .065) for y, z in prof]; I.mesh(q, [[k, k+1, n+k+1, n+k] for k in range(n-1)]+[list(reversed(range(n))), [n+k for k in range(n)]], [RUST, shade(RUST, 1.2), shade(RUST, 1.25), RUST, shade(RUST, .7), shade(RUST, .6), RUST, RUST], False, .018)
        for y, z in prof[1:5]: I.ball((x, y+(y+.38)*.07, z*1.07+.01), .026, shade(RUST, .6), 5, 4, .010)
    for i in range(8): x = -.455+.13*i; I.spike((x, -.75, .05), (x+r.uniform(-.02, .02), -.82, -.10-r.uniform(0, .07)), .052, BONE if (i+1) % 3 else shade(BONE, .8), n=5, hull=.018, cols=[BONE, shade(BONE, .8), shade(BONE, .62)])
    for k in range(4): x = -.27+.18*k; I.stroke([(x, -.80, .12), (x+.01, -.64, .335), (x, -.38, .425), (x+.02, -.14, .345)], .016, .006, .2, gap=.1)
    for q in (-1, 1): I.ball((q*.19, -.715, .265), (.075, .05, .055), INK, 8, 6, 0); I.stroke([(q*.29, -.70, .33), (q*.19, -.70, .345), (q*.10, -.735, .285)], .028, .004, .2)
    I.build("ChestLidMesh", lid)
def grindstone():
    """Where you rest: a wheel on a stump. Hit it, and sparks fly and it turns. The wheel is a part of its own."""
    root = empty("Stone"); r = random.Random(14); I = Ink(220); I.tube([(0, 0, -.05), (0, 0, .22), (.01, 0, .62)], [(.44, .40), (.36, .33), (.38, .35)], BARK, 10, .032, False, cols=[BARK, shade(BARK, 1.18), BARK, BARKD, BARKD, shade(BARK, .72)]*2)
    for k in range(7): a = k*.93+.3; x, y = cs(a); I.tube([(x*.30, y*.28, .24), (x*.52, y*.48, .09), (x*r.uniform(.72, .95), y*r.uniform(.68, .85), -.05)], [.10, .075, .02], BARKD if k % 2 else BARK, 5, .022, True)
    I.mesh([(math.cos(a)*.35+.01, math.sin(a)*.32, .624) for a in [q*math.pi/7 for q in range(14)]], [list(range(14))], shade(BARK, 1.5), hull=0)
    for q in (.10, .20, .28): I.stroke([(math.cos(a)*q*1.05+.01, math.sin(a)*q*.95, .632) for a in [k*math.pi/6 for k in range(13)]], .012, .008, .1, gap=.15)
    for q in (-1, 1): I.chunk((q*.23, 0, .56), (.10, .17, .50), WOODL, 98+q, chops=1, chop=.08, tilt=.02, hatch=1)
    I.build("StoneFoot", root); w = empty("Wheel", root, (0, 0, 1.0)); I = Ink(221); g = hexc("#8d877c")
    I.tube([(-.085, 0, 0), (.085, 0, 0)], [.40, .40], g, 18, .032, False, cols=[g, shade(g, 1.08), g, shade(g, .92), g, shade(g, .84)]*3); I.tube([(-.34, 0, 0), (.34, 0, 0)], [.045, .045], RUST, 6, .018, False); I.tube([(-.105, 0, 0), (.105, 0, 0)], [.10, .10], WOODD, 8, .014, False)
    for q in (-1, 1):
        for a in (.4, 1.7, 2.9, 4.1, 5.3): I.stroke([(q*.092, math.cos(a)*.16, math.sin(a)*.16), (q*.092, math.cos(a+.1)*.33, math.sin(a+.1)*.33)], .013, .006, .5)
    for k in range(12): a = k*math.pi/6; I.stroke([(-.06, math.cos(a)*.403, math.sin(a)*.403), (.06, math.cos(a+.06)*.403, math.sin(a+.06)*.403)], .013, .003, .3)
    I.tube([(.34, 0, 0), (.36, 0, -.20)], [.03, .03], RUST, 5, .014, True); I.tube([(.36, 0, -.20), (.50, 0, -.20)], [.035, .035], WOODL, 6, .014, True); I.build("WheelMesh", w)
def frame_():
    """Beside it a hide stretched on poles: here you lay your coat out and sew."""
    I = Ink(225); r = random.Random(15); H, HL, HD = hexc("#7a5a44"), hexc("#96735a"), hexc("#543c2e"); lean = lambda x, z: (x, .30*z/1.9, z)
    for x, dx in ((-.62, -.10), (.62, .10)): I.tube([lean(x+dx, -.05), lean(x, .9), lean(x-dx*.3, 1.92)], [.052, .046, .036], BARK, 6, .022, True, cols=[BARK, shade(BARK, 1.2), BARK, BARKD, BARKD, BARK])
    for z, e in ((.42, .80), (1.76, .78)): I.tube([lean(-e, z), lean(0, z+.03), lean(e, z-.02)], [.040, .044, .038], BARK, 6, .022, True, cols=[BARK, shade(BARK, 1.2), BARK, BARKD, BARKD, BARK])
    out = [(-.40, .60), (-.20, .55), (0, .62), (.22, .54), (.42, .62), (.45, .92), (.39, 1.15), (.46, 1.42), (.40, 1.62), (.16, 1.56), (0, 1.63), (-.18, 1.55), (-.42, 1.62), (-.46, 1.38), (-.40, 1.10), (-.46, .86)]; V = [Vector(lean(x, z))+Vector((0, -.03, 0)) for x, z in out]; m = len(V); c = Vector(lean(0, 1.08))+Vector((0, .02, 0))
    I.mesh([c]+V, [[0, 1+(k+1) % m, 1+k] for k in range(m)], [H if k % 3 else HL for k in range(m)], False, .024); I.mesh([c+Vector((0, .02, 0))]+[v+Vector((0, .02, 0)) for v in V], [[0, 1+k, 1+(k+1) % m] for k in range(m)], HD, False, 0)
    for (x, z), (u, v) in zip(out, [(-.62, .43), (-.24, .43), (0, .44), (.26, .43), (.63, .43), (.62, .95), (.62, 1.18), (.61, 1.5), (.60, 1.75), (.2, 1.77), (0, 1.79), (-.2, 1.77), (-.60, 1.75), (-.61, 1.45), (-.62, 1.12), (-.62, .84)]): I.stroke([Vector(lean(x*.95, z))+Vector((0, -.045, 0)), Vector(lean(u, v))+Vector((0, -.05, 0))], .018, .004, .05, color=hexc("#cdbb96"))
    for (a, b, cc) in ((-.18, .85, "#6b3332"), (.12, 1.12, "#4f5a4c"), (-.12, 1.32, "#8a6b3f")):                 # patches somebody sewed on before you
        q = [(a-.13, b-.10), (a+.14, b-.12), (a+.15, b+.11), (a-.12, b+.13)]; I.mesh([Vector(lean(x, z))+Vector((0, -.045, 0)) for x, z in q], [[3, 2, 1, 0]], hexc(cc), False, 0); I.mesh([Vector(lean(x, z))+Vector((0, -.045, 0)) for x, z in q], [[0, 1, 2, 3]], hexc(cc), False, 0)
        for (x0, z0), (x1, z1) in zip(q, q[1:]+q[:1]):
            for u in (.2, .5, .8): x, z = x0+(x1-x0)*u, z0+(z1-z0)*u; nx, nz = -(z1-z0), x1-x0; l = math.hypot(nx, nz); I.stroke([Vector(lean(x-nx/l*.028, z-nz/l*.028))+Vector((0, -.06, 0)), Vector(lean(x+nx/l*.028, z+nz/l*.028))+Vector((0, -.06, 0))], .012, .002, .1, color=hexc("#e4d6b4"))
    I.tube([lean(.80, 1.74), lean(.82, 1.50)], [.008, .008], INK, 4, 0, True); I.tube([(.82, .24, 1.50), (.83, .22, 1.30)], [.016, .004], hexc("#b9b4aa"), 5, .012, True); I.build("Frame")
def tailor():
    """He was here before the dark and has not noticed. A hump of coats, a hat with pins in it, arms that are too long, and a string of teeth. Faces -Y."""
    root = empty("Tailor"); r = random.Random(16); C = [hexc(c) for c in ("#3b3434", "#2a2526", "#4c4341", "#1f1b1c")]; I = Ink(230)
    I.tube([(0, .10, -.02), (0, .10, .30), (0, .13, .75), (0, .16, 1.10), (0, .06, 1.38), (0, -.10, 1.46)], [(.78, .66), (.66, .56), (.56, .48), (.50, .42), (.36, .30), (.16, .14)], C[0], 11, .036, False, cols=[C[0], C[2], C[0], C[1], C[3], C[3], C[1], C[0], C[2], C[1], C[0]])
    for k in range(15): a = k*.42+.1; x, y = cs(a); L = r.uniform(.24, .44); I.tube([(x*.62, .10+y*.52, .40), (x*.76, .10+y*.64, .16), (x*.86, .10+y*.73, .40-L)], [(.15, .03), (.12, .025), (.015, .01)], C[k % 4], 5, .024, False)
    for x, z, w, cc in ((-.32, .62, .15, "#6b3332"), (.30, .50, .17, "#5c5140"), (.10, .30, .15, "#4f5a4c"), (-.14, .30, .12, "#7a5a38"), (.34, .84, .11, "#6b3332")):          # his own patches
        y = -.47-.10*(1-z)+abs(x)*.42; q = [(x-w, y+.02, z-w*.8), (x+w, y+.02, z-w*.9), (x+w*.95, y+.055, z+w*.85), (x-w*.9, y+.055, z+w*.9)]; I.mesh(q, [[0, 1, 2, 3]], hexc(cc), False, .010)
        for p, q_ in zip(q, q[1:]+q[:1]):
            for u in (.25, .5, .75): m = Vector(p).lerp(Vector(q_), u); d = (Vector(q_)-Vector(p)).normalized(); s_ = Vector((-d.z, 0, d.x))*.035; I.stroke([m-s_+Vector((0, -.012, 0)), m+s_+Vector((0, -.012, 0))], .013, .002, .1, color=hexc("#dccfae"))
    for k in range(11): a = -1.25+.25*k; x = math.sin(a)*.36; z = 1.12-.24*math.cos(a); lies(I, (x, -.34-.12*math.cos(a), z), (r.uniform(-.3, .3), -.2, -1), .17, .036, BONE if k % 3 else BONED, r)       # the string of teeth
    I.stroke([(math.sin(a)*.36, -.33-.12*math.cos(a), 1.17-.24*math.cos(a)) for a in [-1.35+.27*k for k in range(11)]], .016, .003, .05, color=hexc("#8a7a5a")); I.build("TailorCoat", root)
    h = empty("TailorHead", root, (0, -.16, 1.42)); I = Ink(231); I.ball((0, -.03, .10), (.19, .20, .19), COAT[3], 10, 7, .028); I.tube([(0, -.14, .09), (0, -.34, .02), (0, -.50, -.13)], [(.085, .07), (.060, .05), (.008, .008)], BONED, 7, .022, True, cols=[BONE, BONED, shade(BONED, .7), shade(BONED, .7), BONED, BONE, BONE]); I.stroke([(-.05, -.24, .03), (-.03, -.40, -.05), (0, -.49, -.12)], .012, .002, .2)
    for q in (-1, 1): I.ball((q*.095, -.185, .125), (.034, .03, .040), hexc("#e8dfc4"), 7, 5, .016); I.ball((q*.10, -.214, .118), .013, INK, 5, 4, 0)
    HAT = hexc("#2b2422"); I.tube([(0, .02, .19), (.01, .02, .225), (.01, .02, .25)], [(.60, .54), (.58, .52), (.26, .25)], HAT, 13, .034, False, cols=[HAT, shade(HAT, 1.35), HAT, shade(HAT, .7), HAT, shade(HAT, 1.2)]*3); I.tube([(.01, .02, .24), (.02, .04, .44), (.06, .08, .60), (.13, .12, .64)], [(.27, .26), (.24, .23), (.17, .16), (.05, .05)], HAT, 10, .032, False, cols=[HAT, shade(HAT, 1.4), HAT, shade(HAT, .75), shade(HAT, .6)]*2)
    I.stroke([(math.sin(a)*.275, .02-math.cos(a)*.265, .285) for a in [-1.6+.32*k for k in range(11)]], .05, .003, .05, color=hexc("#7e2b30"))
    for k in range(7): a = -1.1+.36*k; p = Vector((math.sin(a)*.26, .02-math.cos(a)*.25, .30+.03*(k % 3))); d = Vector((math.sin(a)*.5+r.uniform(-.3, .3), -.5, r.uniform(.5, 1))).normalized(); I.tube([p, p+d*.19], [.007, .007], hexc("#b9b4aa"), 4, .010, True); I.ball(p+d*.20, .024, (hexc("#b5352f"), BONE, hexc("#c08a3a"))[k % 3], 6, 4, .012)
    I.build("TailorHat", h)
    for q, n_ in ((-1, "R"), (1, "L")):                                   # two bones each, so that he can sew
        a = empty("TailorArm"+n_, root, (q*.40, -.12, 1.16)); I = Ink(233+q); I.tube([(0, 0, .02), (q*.14, -.10, -.22), (q*.14, -.24, -.44)], [.125, .105, .075], C[0], 7, .028, True, cols=[C[2], C[0], C[1], C[3], C[3], C[0], C[2]]); I.build("TailorArmMesh"+n_, a)
        f = empty("TailorHand"+n_, a, (q*.14, -.24, -.44)); I = Ink(235+q); I.tube([(0, 0, .02), (-q*.10, -.22, .10), (-q*.17, -.40, .17)], [.060, .042, .034], BONED, 6, .022, True, cols=[BONE, BONED, shade(BONED, .7)])
        for k in range(4): b = -.6+.4*k; I.tube([(-q*.17, -.40, .17), (-q*.17+math.sin(b)*.07, -.50, .16+math.cos(b)*.05), (-q*.17+math.sin(b)*.10, -.57, .10+math.cos(b)*.03)], [.022, .018, .006], BONED, 5, .014, True)
        if q < 0: I.tube([(.17, -.55, .15), (.30, -.72, .40)], [.013, .003], hexc("#cfcabd"), 5, .014, True); I.stroke([(.30, -.71, .38), (.22, -.70, .16), (.08, -.62, .02), (-.02, -.50, -.10), (.06, -.42, -.24)], .013, .010, .1, color=hexc("#c9423a"))
        else: I.mesh([(-.36, -.52, .20), (-.04, -.50, .22), (-.02, -.56, -.12), (-.34, -.60, -.16)], [[3, 2, 1, 0]], hexc("#6b3332"), False, .016); I.mesh([(-.36, -.515, .20), (-.04, -.495, .22), (-.02, -.555, -.12), (-.34, -.595, -.16)], [[0, 1, 2, 3]], hexc("#4a2322"), False, 0)
        I.build("TailorHandMesh"+n_, f)
MOLAR = [(-4.5, 8), (0, 9.5), (5, 7.6), (5.6, 2), (3.4, -4), (1.6, -10), (-.6, -12.5), (-1.8, -6), (-4.6, -1), (-5.6, 4)]       # the tooth as the screen draws it: on the sign, on the tags, beside your purse
def shop():
    """The Last Stall. It has to say what it is from the far end of the court, so it is the one thing here with clean stripes, a pale wall behind him and lights of its own.
    He stands at the origin behind the counter and faces -Y. The awning ends above his hat, not in front of it: the camera looks down at him from the front. Nothing of it is wider than 5.6 to either side."""
    root = empty("Shop"); r = random.Random(31); RED, REDD, CREAM, OCHRE, DUSK = hexc("#a8322b"), hexc("#6d211f"), hexc("#dccba4"), hexc("#bf9a63"), hexc("#33262c"); I = Ink(300); W = 5.3
    # ---- the rug before the counter, with a place to stand for each of the five
    y0, y1 = -2.15, -4.95; rows = [(0, REDD), (.10, CREAM), (.16, REDD), (.24, RED), (.76, REDD), (.84, CREAM), (.90, REDD), (1, REDD)]; n = 16; jag = [r.uniform(-.07, .07) for _ in range(40)]
    X = lambda i, k: -4.75+9.5*i/n+(jag[k] if i == 0 else jag[k+9] if i == n else 0); V = [(X(i, k), y0+(y1-y0)*u+jag[(i*3+k) % 40]*.5, .028) for k, (u, _) in enumerate(rows) for i in range(n+1)]; F = [[k*(n+1)+i, (k+1)*(n+1)+i, (k+1)*(n+1)+i+1, k*(n+1)+i+1] for k in range(len(rows)-1) for i in range(n)]
    I.mesh(V, F, [shade(rows[k][1], r.uniform(.93, 1.05)) for k in range(len(rows)-1) for i in range(n)], hull=0)
    for k in range(len(rows)): I.stroke([(X(i, k), y0+(y1-y0)*rows[k][0]+jag[(i*3+k) % 40]*.5, .034) for i in range(n+1)], .026 if k in (0, len(rows)-1) else .014, .010, .06, gap=.05)
    for x in (0, n):
        I.stroke([(X(x, k), y0+(y1-y0)*rows[k][0], .034) for k in range(len(rows))], .028, .006, .05)
        for k in range(17): y = y0+(y1-y0)*(k+.5)/17; e = -1 if x == 0 else 1; I.stroke([(X(x, 3)+e*.02, y, .03), (X(x, 3)+e*r.uniform(.22, .34), y+r.uniform(-.05, .05), .02)], .030, .010, .3, color=shade(CREAM, .8))
    for x in range(-4, 5, 2):
        c = (x, (y0+y1)/2, .036); q = [(c[0]-.62, c[1], .036), (c[0], c[1]-.50, .036), (c[0]+.62, c[1], .036), (c[0], c[1]+.50, .036)]; I.mesh(q, [[0, 1, 2, 3]], CREAM, hull=0); I.mesh([(c[0]+(a-c[0])*.52, c[1]+(b-c[1])*.52, .042) for a, b, _ in q], [[0, 1, 2, 3]], REDD, hull=0); I.stroke([(*p[:2], .046) for p in (*q, q[0])], .020, .008, .1)
    # ---- the counter: a long board, and striped cloth down its front
    I.chunk((0, -1.15, .82), (2*W+.5, 1.06, .14), WOODL, 311, chops=2, chop=.02, tilt=.004, hatch=2, cracks=2)
    for x in (-4.9, -2.45, 0, 2.45, 4.9): I.chunk((x, -1.0, 0), (.34, .62, .82), WOOD, 320+int(x), chops=1, chop=.06, tilt=.01, hatch=1)
    m = 18; w = 2*W/m; hem = [.17+(.09 if i % 2 else 0)+r.uniform(-.02, .02) for i in range(m+1)]; fold = [.03*math.sin(i*2.3) for i in range(m+1)]
    for i in range(m):
        a, b = -W+w*i, -W+w*(i+1); c = RED if i % 2 else CREAM; q = [(a, -1.70+fold[i], .86), (b, -1.70+fold[i+1], .86), (b, -1.74+fold[i+1], hem[i+1]), ((a+b)/2, -1.76, min(hem[i], hem[i+1])-.10), (a, -1.74+fold[i], hem[i])]; I.mesh(q, [[0, 4, 3, 2, 1]], shade(c, r.uniform(.94, 1.04)), hull=0); I.stroke([q[4], q[3], q[2]], .024, .003, .05); I.stroke([q[0], q[4]], .016, .004, .1)
    I.stroke([(-W, -1.72, .86), (0, -1.73, .87), (W, -1.72, .86)], .030, .006, .02)
    for x in range(-4, 5, 2): I.chunk((x, -1.18, .955), (1.10, .66, .085), DUSK, 340+x, chops=1, chop=.05, tilt=.01, hatch=0, cracks=0)          # a dark cushion under each
    I.tube([(5.05, -1.16, .955), (5.05, -1.16, 1.02), (5.05, -1.16, 1.17)], [(.24, .22), (.40, .36), (.47, .43)], WOOD, 12, .028, False, cols=[WOOD, WOODL, WOOD, WOODD]*3); I.mesh([(5.05+math.cos(a)*.40, -1.16+math.sin(a)*.36, 1.165) for a in [q*math.pi/6 for q in range(12)]], [list(range(12))], WOODD, hull=0)          # the bowl for the teeth
    # ---- posts, and a pale cloth behind him, so that he stands out against it
    for x in (-W, W):
        I.tube([(x, .10, -.05), (x+.03, .12, 1.6), (x, .10, 3.18)], [.085, .075, .070], WOOD, 6, .026, False, cols=[WOODL, WOOD, WOODD]*2); I.tube([(x, 2.15, -.05), (x, 2.15, 3.75)], [.085, .070], WOODD, 6, .026, False)
    m = 20; w = 2*W/m; P_ = [[(-W+w*i, 1.45+.09*math.sin(i*1.7), z+.05*math.sin(i*.9)*(z > 1)) for i in range(m+1)] for z in (3.45, 2.2, 1.1, 0)]; V = [p for l in P_ for p in l]; F = [[k*(m+1)+i, (k+1)*(m+1)+i, (k+1)*(m+1)+i+1, k*(m+1)+i+1] for k in range(3) for i in range(m)]; I.mesh(V, F, [shade(OCHRE, (1.10, .96, .78)[k]*(1.05 if i % 2 else .93)) for k in range(3) for i in range(m)], hull=0)
    for i in range(1, m, 2): I.stroke([(P_[k][i][0], P_[k][i][1]-.02, P_[k][i][2]) for k in range(3)], .013, .008, .3, gap=.15)
    I.tube([(-W, 1.0, 2.92), (0, 1.0, 2.86), (W, 1.0, 2.92)], [.035, .035, .035], WOODD, 5, .016, False)
    def hung(x, c, L, k):
        """A coat on its hook, arms hanging."""
        y = .92; d = shade(c, .62); q = [(-.13, 2.80), (.13, 2.80), (.40, 2.62), (.52, 2.62-L*.62), (.36, 2.60-L*.62), (.30, 2.36), (.36, 2.62-L), (.12, 2.56-L), (-.06, 2.64-L), (-.34, 2.58-L), (-.30, 2.36), (-.36, 2.60-L*.62), (-.52, 2.62-L*.60), (-.40, 2.62)]
        I.mesh([(x+a, y, b) for a, b in q], [[0, 13, 10, 5, 2, 1], [13, 12, 11, 10], [2, 5, 4, 3], [10, 9, 8, 7, 6, 5]], [c, d, shade(c, .8), shade(c, .92)], hull=.034); I.stroke([(x, y-.02, 2.70), (x+.02, y-.02, 2.2), (x-.02, y-.02, 2.66-L)], .018, .006, .2)
        for z in (2.5, 2.25, 2.0): I.ball((x+.07, y-.03, z), .024, BONE, 5, 4, .010)
    for k, (x, c, L) in enumerate(((-4.45, "#5a6a4f", 1.30), (-3.25, "#7e2b30", 1.45), (-2.10, "#4b5a70", 1.15), (2.15, "#8a5a34", 1.35), (3.30, "#4f5a4c", 1.20), (4.45, "#6b3340", 1.45))): hung(x, hexc(c), L, k)
    # ---- the awning
    n, m = 13, 5; back = (2.45, 3.95); front = (.22, 3.16); V = []; hole = {(3, 2), (8, 1)}
    for j in range(m):
        u = j/(m-1)
        for i in range(n): V.append((-W-.25+(2*W+.5)*i/(n-1), back[0]+(front[0]-back[0])*u, back[1]+(front[1]-back[1])*u-.13*math.sin(math.pi*((i*2) % (n-1))/(n-1))*math.sin(math.pi*u*.9)-.02*(i % 2)))
    F = [[j*n+i, (j+1)*n+i, (j+1)*n+i+1, j*n+i+1] for j in range(m-1) for i in range(n-1) if (i, j) not in hole]; I.mesh(V, F, [shade(RED if i % 2 else CREAM, (.90+.05*j)*r.uniform(.95, 1.04)) for j in range(m-1) for i in range(n-1) if (i, j) not in hole], hull=0); I.mesh([(a, b, c-.02) for a, b, c in V], [f_[::-1] for f_ in F], REDD, hull=0)
    for i in range(n): I.stroke([V[j*n+i] for j in range(m)], .034 if i in (0, n-1) else .016, .005, .05)
    I.stroke([V[i] for i in range(n)], .034, .004, .05); I.stroke([V[(m-1)*n+i] for i in range(n)], .030, .004, .05)
    for i, j in hole: k = j*n+i; I.stroke([V[k], V[k+1], V[k+n+1], V[k+n], V[k]], .024, .016, .05)
    for i in range(n-1):                                                # scallops along its front
        a, b = V[(m-1)*n+i], V[(m-1)*n+i+1]; q = [a, b]+[(b[0]+(a[0]-b[0])*u, a[1]-.02, a[2]-.10-.30*math.sin(math.pi*u)*r.uniform(.92, 1.08)) for u in (0, .2, .4, .6, .8, 1)]; I.mesh(q, [[0, *range(len(q)-1, 0, -1)]], shade(RED if i % 2 else CREAM, .96), hull=0); I.stroke([q[1], *q[2:], q[0]], .026, .003, .05)
    # ---- the sign: a board that leans back towards you, and a tooth on either side of it
    lean = lambda x, u, d=0: (x, .02+.62*u+d*.7, 3.34+.66*u-d*.7)         # up along the board by u, out of it by -d
    q = [(-2.15, .02), (-2.05, .98), (-.6, 1.04), (.8, .97), (2.10, 1.02), (2.2, .03), (.7, -.03), (-.9, .02)]; I.mesh([lean(x, u) for x, u in q]+[lean(x, u, .16) for x, u in q], [list(range(8))[::-1], [8+k for k in range(8)]]+[[k, (k+1) % 8, 8+(k+1) % 8, 8+k] for k in range(8)], [hexc("#4a352a"), WOODD]+[WOOD]*8, hull=.034)
    for u in (.30, .66): I.stroke([lean(-2.0, u, -.012), lean(-.4, u+.02, -.012), lean(1.1, u-.01, -.012), lean(2.05, u+.01, -.012)], .012, .010, .2, gap=.12)
    for x in (-1.95, 1.95): I.ball(lean(x, .5, -.02), .045, RUST, 6, 5, .014)
    for x in (-3.15, 3.15):
        k = .052*(1 if x < 0 else -1); q = [lean(x+a*k, .42+b*.052) for a, b in MOLAR]; h = [lean(x+a*k, .42+b*.052, .17) for a, b in MOLAR]; m = len(q); o = list(range(m)); cc = [BONE, BONED]+[shade(BONE, .72)]*m; f_ = [o[::-1] if k > 0 else o, [m+a for a in (o if k > 0 else o[::-1])]]+[[a, (a+1) % m, m+(a+1) % m, m+a] if k > 0 else [m+a, m+(a+1) % m, (a+1) % m, a] for a in o]; I.mesh(q+h, f_, cc, hull=.045)
        I.stroke([lean(x-2.6*k, .42+6*.052, -.02), lean(x-.2*k, .42+4.4*.052, -.02), lean(x+2.8*k, .42+6.2*.052, -.02)], .026, .004, .2); I.stroke([lean(x+3.6*k, .42+3*.052, -.02), lean(x+2.2*k, .42-3*.052, -.02), lean(x+.8*k, .42-8*.052, -.02)], .022, .006, .4, color=BONED)
    # ---- two lanterns under the edge, and what a tailor keeps
    for x in (-3.15, 3.15):
        I.tube([(x, .06, 3.02), (x, .06, 2.80)], [.014, .014], INK, 4, 0, True); I.tube([(x, .06, 2.80), (x, .06, 2.74), (x, .06, 2.70)], [.05, .17, .18], RUST, 6, .020, False); I.ball((x, .06, 2.52), (.135, .135, .17), hexc("#ffd58a"), 8, 6, 0, mat="glow"); I.tube([(x, .06, 2.34), (x, .06, 2.29)], [.17, .14], RUST, 6, .020, False)
        for k in range(6): a = k*math.pi/3+.2; I.stroke([(x+math.cos(a)*.165, .06+math.sin(a)*.165, 2.71), (x+math.cos(a)*.165, .06+math.sin(a)*.165, 2.33)], .020, .002, .02)
    for x, z, c, w in ((-4.55, .16, "#5a6a4f", .15), (-4.30, .42, "#8a5a34", .13), (-4.75, .44, "#6b3332", .13), (4.45, .16, "#6b3332", .15), (4.70, .43, "#4b5a70", .13)):
        y = .35; q = hexc(c); I.tube([(x-.62, y, z+.02), (x+.62, y+.02, z)], [w, w], q, 9, .024, False, cols=[q, shade(q, 1.12), q, shade(q, .7), shade(q, .6)]*2)
    I.build("ShopMesh", root)
    for k, x in enumerate(range(-4, 5, 2)):                               # a tag before each, big enough to be read, leaning back
        I = Ink(330+k); q = [(-.86, .02), (-.80, .66), (.72, .68), (.87, .56), (.84, .0), (0, -.03)]; at = lambda a, u, d=0: (a, .69*u+.72*d, .72*u-.69*d); T = empty("Tag%d" % k, root, (x, -2.17, .42)); m = len(q)
        I.mesh([at(a, u) for a, u in q]+[at(a, u, .05) for a, u in q], [list(range(m))[::-1], [m+a for a in range(m)]]+[[a, (a+1) % m, m+(a+1) % m, m+a] for a in range(m)], [shade(CREAM, 1.06), shade(CREAM, .5)]+[shade(CREAM, .7)]*m, hull=.030); I.build("TagMesh%d" % k, T)
def goods():
    """What lies out to be bought, and what stands on stones in out-of-the-way places. Each about .7 high, middle at the origin."""
    HIDE, HIDEL, RED, REDL, LINEN = hexc("#6e4a34"), hexc("#94684a"), hexc("#9c2a26"), hexc("#c8483a"), hexc("#b8a37e"); r = random.Random(18)
    I = Ink(240)                                                       # a heart, a real one, tied with string
    I.ball((-.10, 0, .06), (.17, .14, .19), RED, 10, 8, .030); I.ball((.10, 0, .08), (.15, .13, .16), shade(RED, .9), 10, 8, .030); I.tube([(-.02, 0, .06), (.02, 0, -.12), (.06, 0, -.28)], [(.23, .15), (.17, .12), (.03, .03)], RED, 10, .030, True, cols=[REDL, RED, RED, shade(RED, .7), shade(RED, .6)]*2)
    I.tube([(-.08, 0, .20), (-.12, 0, .32), (-.02, 0, .40), (.10, 0, .36)], [.060, .055, .050, .046], shade(RED, .75), 7, .022, True); I.tube([(.12, 0, .20), (.17, 0, .32)], [.050, .040], hexc("#3b4a5c"), 7, .020, True); I.ball((-.12, -.12, .12), (.05, .02, .06), hexc("#f0a08a"), 6, 4, 0)
    for z, w in ((.02, .235), (-.10, .18)): I.stroke([(math.sin(a)*w, -math.cos(a)*w*.72, z+.03*math.sin(a*2)) for a in [-1.5+.3*q for q in range(11)]], .020, .004, .05, color=LINEN)
    I.stroke([(.04, -.135, -.12), (.03, -.165, .02), (.0, -.15, .18)], .018, .004, .05, color=LINEN); I.build("Heart")
    I = Ink(241); q = [(-.27, -.24), (-.06, -.28), (.25, -.23), (.29, -.02), (.25, .25), (.02, .28), (-.25, .24), (-.29, .03)]; m = len(q)     # a patch of leather. What it does is drawn on it by the game
    I.mesh([(x, -.03, z) for x, z in q]+[(x, .03, z) for x, z in q], [list(range(m)), [2*m-1-k for k in range(m)]]+[[(k+1) % m, k, m+k, m+(k+1) % m] for k in range(m)], [HIDEL, HIDE]+[HIDE]*m, False, .030)
    for (x0, z0), (x1, z1) in zip(q, q[1:]+q[:1]):
        for u in (.2, .5, .8): x, z = (x0+(x1-x0)*u)*.84, (z0+(z1-z0)*u)*.84; I.stroke([(x*.93, -.042, z*.93), (x*1.10, -.042, z*1.10)], .020, .003, .1, color=hexc("#e4d6b4"))
    I.build("Patch")
    I = Ink(242)                                                       # lining: a folded cloth with a needle through it
    for k in range(3): I.chunk((r.uniform(-.02, .02), 0, -.20+.13*k), (.62-.03*k, .42, .135), shade(LINEN, .92+.07*k), 240+k, chops=2, chop=.12, tilt=.03, hatch=1, cracks=0, yaw=r.uniform(-.07, .07))
    I.tube([(-.16, -.24, .23), (.18, -.10, .22)], [.014, .004], hexc("#cfcabd"), 5, .014, True); I.stroke([(-.16, -.25, .235), (-.26, -.26, .16), (-.20, -.27, .02), (-.28, -.28, -.10), (-.20, -.27, -.18)], .016, .012, .1, color=hexc("#c9423a")); I.build("Lining")
    I = Ink(243)                                                       # a map somebody drew on skin, rolled up
    I.tube([(-.34, 0, -.06), (0, 0, .02), (.34, 0, .08)], [.115, .12, .115], hexc("#a68b62"), 9, .028, True, cols=[hexc("#b99d72"), hexc("#a68b62"), hexc("#7d6746")]*3); I.tube([(-.35, 0, -.062), (-.36, 0, -.064)], [.07, .05], hexc("#5a4932"), 8, 0, True)
    I.tube([(-.03, 0, .01), (.03, 0, .025)], [.135, .135], hexc("#8c2f2b"), 9, .018, True); I.mesh([(.0, -.13, -.02), (.20, -.17, -.05), (.18, -.16, -.24), (-.02, -.13, -.20)], [[3, 2, 1, 0]], hexc("#b99d72"), False, .018); I.stroke([(.03, -.15, -.07), (.10, -.165, -.12), (.07, -.155, -.17), (.15, -.168, -.19)], .016, .006, .2, color=hexc("#8c2f2b")); I.build("Map")
    I = Ink(244)                                                       # a sword that was broken off and is still wet
    W_ = hexc("#a9b0b3"); I.mesh([(-.075, -.012, -.34), (.075, -.012, -.34), (.070, -.012, .16), (.035, -.012, .30), (.0, -.012, .22), (-.05, -.012, .37), (-.070, -.012, .18), (0, -.045, -.34), (0, -.045, .20)], [[0, 7, 8, 6], [7, 1, 2, 8], [8, 2, 3], [8, 3, 4], [6, 8, 4, 5]], [W_, shade(W_, .62), shade(W_, .62), shade(W_, .7), W_], False, .028); I.mesh([(-.075, .012, -.34), (.075, .012, -.34), (.070, .012, .16), (.0, .012, .24), (-.05, .012, .37), (-.070, .012, .18)], [[5, 4, 3, 2, 1, 0]], shade(W_, .5), False, .020)
    I.tube([(-.24, 0, -.36), (0, -.01, -.34), (.24, 0, -.38)], [.045, .055, .040], RUST, 6, .024, True); I.tube([(0, 0, -.38), (0, 0, -.62)], [.048, .042], WOODD, 7, .024, True); I.ball((0, 0, -.65), .07, RUST, 7, 5, .022)
    for a in (-.05, .02): I.stroke([(a, -.05, .22), (a+.01, -.05, -.05-a*2), (a-.01, -.05, -.24)], .036, .008, .5, color=hexc("#b5241f"))
    I.build("Blade")
def snag():
    """A dead tree that leans over a drop. Its roots are at the origin and it lies along -y: brought down, that is where it goes. Ten units long."""
    r = random.Random(20); root = empty("Snag"); I = Ink(250); col = [BLACKL, hexc("#4a3b32"), BLACKL, BLACK, BLACKD, BLACKD, BLACK, hexc("#2b2320")]
    P = [Vector((0, .5, -.80)), Vector((0, .1, -.70)), Vector((.05, -2.2, -.72)), Vector((-.10, -4.6, -.66)), Vector((.08, -7.0, -.64)), Vector((-.05, -9.2, -.60)), Vector((.1, -10.6, -.42))]; I.tube(P, [(.98, .86), (.92, .80), (.86, .76), (.84, .70), (.78, .66), (.70, .60), (.30, .26)], BLACK, 10, .040, True, cols=[*col, BLACK, BLACKL])
    for k in range(9):
        a = k*math.tau/9+.2; x, z = cs(a); L = r.uniform(.9, 1.7); I.tube([Vector((x*.6, .35, -.75+z*.5)), Vector((x*1.05, .85, -.75+z*.95)), Vector((x*1.45, .75+L*.4, -.75+z*1.35+r.uniform(-.2, .2))), Vector((x*1.9, .5+L*.7, -.75+z*1.7))], [.24, .17, .10, .02], BLACK, 6, .026, True, cols=HORN)
    for k in range(26): y = -r.uniform(.2, 9.6); x = r.uniform(-.55, .55); I.stroke([(x, y, .075-.25*x*x), (x+r.uniform(-.06, .06), y-r.uniform(.4, .9), .085-.25*x*x), (x+r.uniform(-.1, .1), y-r.uniform(1.0, 1.7), .085-.25*x*x)], .020, .02, .5, gap=.1, color=hexc("#0d0b0a") if k % 3 else hexc("#6d5a4c"))
    for (y, s_, L, up) in ((-3.4, 1, 1.7, .5), (-5.4, -1, 1.9, .7), (-7.4, 1, 2.0, .9), (-8.6, -1, 2.3, .7), (-9.8, 1, 1.9, .8), (-10.2, -1, 1.7, 1.0)):
        b = Vector((s_*.45, y, -.70)); d = Vector((s_, -.55, up*.35)).normalized(); p1 = b+d*L*.5+Vector((0, 0, -.05)); p2 = b+d*L+Vector((0, -.1, up*.25)); I.tube([b, p1, p2], [.24, .15, .03], BLACK, 6, .026, True, cols=HORN)
        for q in range(3): m = b.lerp(p2, r.uniform(.4, .95)); e = Vector((s_*r.uniform(.1, 1), r.uniform(-1, .2), r.uniform(-.1, .9))).normalized(); tine(I, m, e, r.uniform(.5, 1.0), .055)
    I.build("SnagMesh", root)
def weak_wall():
    """A wall that is only just standing. Nine stones, each by itself: they fly. Four and a half wide, along x, middle at the origin."""
    root = empty("Weak"); r = random.Random(22); k = 0
    for row, (n, z, h) in enumerate(((4, 0, .62), (3, .60, .58), (4, 1.15, .52))):
        w = 4.7/n if row != 1 else 4.4/n
        for i in range(n):
            x = -2.35+w*(i+.5) if row != 1 else -2.2+w*(i+.5); I = Ink(260+k); hh = h*(1 if row < 2 else (.6, 1.0, .82, .35)[i]); I.chunk((0, 0, 0), (w*.985, .62+r.uniform(-.06, .06), hh), shade(STONE, (.86, .98, .92, 1.02)[k % 4]), 270+k, chops=4, chop=.20, tilt=.05, hatch=2, cracks=3, yaw=r.uniform(-.03, .03))
            y = -.335
            if row < 2: I.stroke([(-.32*w, y, hh*.95), (-.10*w, y-.01, hh*.55), (.06*w, y, hh*.62), (.22*w, y-.01, hh*.06)], .034, .02, .15); I.stroke([(-.02*w, y-.01, hh*.58), (-.12*w, y, hh*.10)], .024, .015, .3)
            I.build("Weak%d" % k, root, (x, 0, z)); k += 1

def cage():
    root = empty("Cage"); r = random.Random(9); I = Ink(60); I.chunk((0, 0, 0), (1.7, 1.55, .34), DARK, 61, chops=4, chop=.2, tilt=.03); I.chunk((.03, 0, .32), (1.15, 1.08, .42), STONE, 62, chops=4, chop=.16, tilt=.03)
    for k in range(9): a = k*2*math.pi/9; x, y = cs(a); q = r.uniform(.9, 1.2); I.tube([(x*.42, y*.40, .74), (x*.66, y*.62, .60), (x*.84, y*.78, .20), (x*q, y*q, -.06)], [.055, .075, .07, .02], BLACK, 5, .02, True, cols=HORN[:5])
    I.build("CageFoot", root)
    for k in range(8):
        a = k*2*math.pi/8+.2; x, y = cs(a); g = empty("Rib%d" % k, root, (x*.40, y*.38, .70)); I = Ink(70+k); o = lambda R, h: Vector((x*(R-.40), y*(R-.38), h)); sway = Vector((-y, x, 0))*r.uniform(-.12, .12)
        I.tube([o(.40, 0), o(.74, .30)+sway*.5, o(.80, .72)+sway, o(.60, 1.16)+sway*1.4, o(.22, 1.44)+sway*1.2, o(-.04, 1.50+.06*(k % 3))], [.075, .070, .060, .048, .032, .008], BONE, 6, .024, True, cols=[BONE, BONE, shade(BONE, .90), BONED, shade(BONED, .82), shade(BONE, .94)])
        for h, R_, L in ((.80, .80, .30),): d = Vector((x, y, r.uniform(.3, .8)))+Vector((-y, x, 0))*r.uniform(-.5, .5); tine(I, o(R_, h)+sway*h, d, L*r.uniform(.8, 1.2), .040, cols=[BONE, BONE, BONED, BONED, BONE])
        I.build("RibMesh%d" % k, g)
if __name__ == "__main__": reset(); branches(); cage(); jars(); teeth(); chest(); grindstone(); frame_(); tailor(); shop(); goods(); snag(); weak_wall(); export(os.path.join(OUT, "lowlight_things.glb")); print("OK lowlight things")
