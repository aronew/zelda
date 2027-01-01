"""Who waits up here. Wound in a sheet, tied at the feet, a number on a string: nobody has let them in yet.
Dead0-3: broad, long, short, bent; what each of them has with it hangs there under its own name (Book, Flowers, Crown, Veil, Stole) and is shown or not. Head and Arm move.
Lost: somebody without a head, feeling about. Loaf: the head.
python build_dead.py  ->  assets/models/dead.glb"""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from darkkit import *
OUT = os.path.join(HERE, "../../assets/models"); L_, LD, LL = hexc("#a49c90"), hexc("#6d6669"), hexc("#cdc5b2"); ROPE = hexc("#6e5a42"); FLESH, FLESHD, FLESHL = hexc("#8c9486"), hexc("#5c6460"), hexc("#b0b8a2"); BLACK_, BLACKL_ = hexc("#1b161c"), hexc("#3a323c"); PAPER = hexc("#d8ccac")
def cloth(n, a=L_, d=LD, l=LL): return [(l if v > .72 else a if v > -.25 else d) for v in (math.cos(2*math.pi*(k+.5)/n-2.3) for k in range(n))]
def bands(I, prof, r, k0=.06, many=7):
    """The sheet goes round and round: a line and a shade wherever it crosses itself."""
    for q in range(many):
        u = k0+(1-k0*1.6)*q/(many-1); t = r.uniform(-.10, .10)+(.09 if q % 2 else -.09); P = []
        for a in [-1.45+.29*k for k in range(11)]:
            z = u+t*math.sin(a)*.8; z = min(.985, max(.02, z)); x = z*(len(prof)-1); i = min(len(prof)-2, int(x)); w = x-i; (p0, r0), (p1, r1) = prof[i], prof[i+1]; c = Vector(p0).lerp(Vector(p1), w); P.append(c+Vector((math.sin(a)*(r0[0]*(1-w)+r1[0]*w+.012), -math.cos(a)*(r0[1]*(1-w)+r1[1]*w+.012), 0)))
        I.stroke(P, .022, .008, .25)
def head(I, s, r, flesh=False):
    a, d, l = (FLESH, FLESHD, FLESHL) if flesh else (L_, LD, LL); I.ball((0, 0, .24*s), (.215*s, .215*s, .27*s), a, 12, 9, .034); I.tube([(0, -.03, .10*s), (0, -.08*s, .02*s)], [(.17*s, .15*s), (.12*s, .10*s)], a, 9, .024, True, cols=cloth(9, a, d, l))
    for e in (-1, 1): I.mesh([(e*.082*s+math.cos(q)*.054*s, -.205*s, .275*s+math.sin(q)*.066*s) for q in [k*math.tau/9 for k in range(9)]], [list(range(9))], hexc("#0c090c"), hull=.012); I.mesh([(e*.075*s+math.cos(q)*.016, -.222*s, .270*s+math.sin(q)*.018) for q in [k*math.tau/6 for k in range(6)]], [list(range(6))], hexc("#bff2ff"), hull=0, mat="glow")
def dead(n, high, broad, bent, seed):
    root = empty("Dead%d" % n); r = random.Random(seed); I = Ink(920+n*5); H = high; W = broad; p = lambda y, z: (0, y*bent, z*H)
    prof = [(p(0, .0), (.17*W, .15*W)), (p(.02, .10), (.20*W, .17*W)), (p(.04, .34), (.25*W, .21*W)), (p(.02, .58), (.27*W, .22*W)), (p(-.06, .78), (.33*W, .22*W)), (p(-.16, .90), (.24*W, .18*W)), (p(-.20, .95), (.11*W, .10*W))]
    I.tube([q[0] for q in prof], [q[1] for q in prof], L_, 13, .036, True, cols=cloth(13)); bands(I, prof, r)
    for z, w in ((.085, .20), (.60, .278)): I.tube([Vector(p(.02, z))+Vector((math.sin(a)*w*W*1.03, -math.cos(a)*w*W*.86, .012*math.sin(a*3))) for a in [k*math.tau/12 for k in range(13)]], [.026]*13, ROPE, 5, .016, True)
    I.stroke([Vector(p(.02, .085))+Vector((.03, -.18*W, 0)), Vector(p(.02, .06))+Vector((.10, -.22*W, -.06)), Vector(p(.02, .05))+Vector((.14, -.24*W, -.02))], .018, .004, .1, color=ROPE)
    for k in range(4): a = -1.2+.8*k; rag(I, (math.sin(a)*.17*W, .02-math.cos(a)*.14*W, .10), (math.sin(a)*.7, -math.cos(a)*.7, -.55), .22, .07, [L_, LD])
    q = Vector(p(.02, .60))+Vector((.10*W, -.235*W, -.02)); V = [q+Vector(v) for v in ((-.12, -.03, -.02), (-.12, -.05, -.24), (.12, -.05, -.24), (.12, -.03, -.02))]; I.mesh(V, [[0, 1, 2, 3]], PAPER, hull=.018); I.stroke([V[0]*.5+V[3]*.5, q], .016, 0, .1, color=ROPE); I.build("Sheet%d" % n, root); empty("Card", root, q+Vector((0, -.052, -.13)))
    h = empty("Head", root, Vector(p(-.20, .93))+Vector((0, -.02, 0))); I = Ink(921+n*5); s = 1.0+.06*(W-1); head(I, s, r)
    I.tube([(-.05, .02, .46*s), (0, .04, .55*s), (.05, .06, .60*s)], [.06, .035, .055], L_, 6, .022, True); I.mesh([(math.cos(a)*.052*s, -.206*s-.0*s, .135*s+math.sin(a)*.034*s) for a in [k*math.tau/8 for k in range(8)]], [list(range(8))], hexc("#0c090c"), hull=.010)
    for z, t in ((.37, .05), (.19, -.05), (.44, -.03)): I.stroke([(math.sin(a)*.222*s, -math.cos(a)*.222*s, (z+t*math.sin(a))*s) for a in [-1.4+.28*k for k in range(11)]], .018, .006, .3)
    I.build("HeadMesh%d" % n, h)
    c = empty("Crown", h, (0, 0, .43*s)); I = Ink(930+n); G = hexc("#c79a48"); m = 10; V = [(math.cos(k*math.tau/m)*.17, math.sin(k*math.tau/m)*.17, 0) for k in range(m)]+[(math.cos(k*math.tau/m)*.20, math.sin(k*math.tau/m)*.20, .17 if k % 2 else .07) for k in range(m)]; I.mesh(V, [[k, (k+1) % m, m+(k+1) % m, m+k] for k in range(m)]+[[(k+1) % m, k, m+k, m+(k+1) % m] for k in range(m)], [shade(G, 1.2 if k in (5, 6) else .9 if k in (7, 8) else .7) for k in range(m)]*2, hull=.020); I.build("CrownMesh%d" % n, c)
    v = empty("Veil", h, (0, 0, .24*s)); I = Ink(940+n); I.ball((0, .02, .05), (.255*s, .25*s, .27*s), BLACK_, 12, 8, .030)
    for k in range(11): a = -2.6+.52*k; rag(I, (math.sin(a)*.24, -math.cos(a)*.22, .0), (math.sin(a)*.35, -math.cos(a)*.25+.05, -1), .50+.16*(k % 2), .13, [BLACK_ if k % 3 else BLACKL_, BLACK_])
    for e in (-1, 1): I.mesh([(e*.085*s+math.cos(q)*.022, -.262*s, .035*s+math.sin(q)*.024) for q in [k*math.tau/6 for k in range(6)]], [list(range(6))], hexc("#bff2ff"), hull=0, mat="glow")
    I.build("VeilMesh%d" % n, v)
    a = empty("Arm", root, Vector(p(-.06, .80))+Vector((.24*W, -.12*W, 0))); I = Ink(950+n); I.tube([(0, .03, 0), (.10, -.10, -.22), (.02, -.30, -.26)], [.075, .055, .042], FLESH, 7, .024, True, cols=cloth(7, FLESH, FLESHD, FLESHL)); I.ball((0, -.36, -.26), (.055, .065, .045), FLESH, 7, 5, .018); [I.tube([(-.035+.03*k, -.40, -.26), (-.05+.035*k, -.48, -.25), (-.05+.035*k, -.53, -.29)], [.018, .016, .008], FLESH, 5, .012, True) for k in range(4)]
    I.build("ArmMesh%d" % n, a); g = empty("Flowers", a, (0, -.42, -.26)); I = Ink(960+n)
    for k in range(5): t = Vector((-.12+.06*k, -.06+.02*(k % 2), .30+.04*(k % 3))); I.tube([(0, 0, -.12), t*.6, t], [.012, .012, .010], hexc("#3b4030"), 4, .010, True); I.ball(t, (.055, .05, .05), hexc("#5b2b34") if k % 2 else hexc("#6d5a4a"), 7, 5, .016)
    I.build("FlowersMesh%d" % n, g); k_ = empty("Book", a, (-.08, -.42, -.20)); I = Ink(965+n); I.mesh([(x, y, z) for z, y in ((0, -.0), (.20, .10)) for x in (-.20, 0, .20)]+[(x, y+.05, z-.05) for z, y in ((0, -.0), (.20, .10)) for x in (-.20, 0, .20)], [[0, 1, 4, 3], [1, 2, 5, 4], [7, 6, 9, 10], [8, 7, 10, 11], [0, 6, 7, 1], [1, 7, 8, 2]], [PAPER, shade(PAPER, .85), BLACKL_, BLACKL_, BLACK_, BLACK_], hull=.020); I.build("BookMesh%d" % n, k_)
    o = empty("Stole", root, (0, 0, 0)); I = Ink(970+n)
    for e in (-1, 1): z0, z1 = .80*H, .40*H; I.mesh([(e*.06, -.24*W-.16*.0, z0), (e*.18, -.22*W, z0), (e*.19, -.275*W, z1), (e*.05, -.29*W, z1)], [[0, 3, 2, 1] if e > 0 else [0, 1, 2, 3]], hexc("#4a1c26"), hull=.018); I.stroke([(e*.12, -.30*W, z1+.10), (e*.12, -.295*W, z1+.24)], .022, 0, .1, color=hexc("#c79a48")); I.stroke([(e*.08, -.302*W, z1+.19), (e*.16, -.298*W, z1+.19)], .022, 0, .1, color=hexc("#c79a48"))
    I.build("StoleMesh%d" % n, o)
def lost():
    root = empty("Lost"); r = random.Random(5); b = empty("Trunk", root, (0, 0, .04)); I = Ink(980); prof = [((0, 0, 0), (.24, .20)), ((0, 0, .30), (.27, .22)), ((0, .0, .70), (.28, .22)), ((0, .02, 1.04), (.36, .23)), ((0, .02, 1.20), (.24, .18)), ((0, .02, 1.28), (.12, .11))]
    I.tube([q[0] for q in prof], [q[1] for q in prof], L_, 13, .036, True, cols=cloth(13)); bands(I, prof, r); I.tube([(0, .02, 1.26), (0, .02, 1.36)], [.095, .085], FLESH, 9, .022, True); I.mesh([(math.cos(a)*.082, .02+math.sin(a)*.078, 1.365) for a in [k*math.tau/9 for k in range(9)]], [list(range(9))], hexc("#7a2328"), hull=0); I.ball((0, .03, 1.37), (.030, .030, .035), LL, 6, 5, .010)
    for k in range(6): a = -1.5+.6*k; rag(I, (math.sin(a)*.25, -math.cos(a)*.21, .06), (math.sin(a)*.5, -math.cos(a)*.5, -.5), .24, .09, [L_, LD])
    I.build("TrunkMesh", b)
    for e, nm in ((-1, "R"), (1, "L")): a = empty("Feel"+nm, b, (e*.32, 0, 1.06)); I = Ink(981+e); I.tube([(0, 0, 0), (e*.12, -.24, -.06), (e*.06, -.56, .0)], [.095, .075, .055], L_, 8, .028, True, cols=cloth(8)); I.ball((e*.05, -.64, .0), (.07, .08, .05), FLESH, 8, 6, .020); [I.tube([(e*.05+(k-1.5)*.038, -.70, .0), (e*.05+(k-1.5)*.060, -.80, .02), (e*.05+(k-1.5)*.066, -.87, -.01)], [.022, .019, .009], FLESH, 5, .014, True) for k in range(4)]; I.build("FeelMesh"+nm, a)
    h = empty("Loaf"); I = Ink(990); head(I, 1.12, r, True)
    HAIR = hexc("#3a2c2a"); I.ball((0, .06, .34), (.255, .22, .22), HAIR, 11, 8, .030)
    for k in range(9): a = -2.0+.5*k; I.spike((math.sin(a)*.18, .06-math.cos(a)*.10*(1 if abs(a) > 1 else .4), .48), (math.sin(a)*.30, .10, .60+.05*(k % 2)), .060, HAIR, (0, .03, 0), 5, .018, .6)
    for e in (-1, 1): I.spike((e*.02, -.255, .165), (e*.26, -.25, .235), .040, HAIR, (0, 0, -.05), 5, .016, .7); I.tube([(e*.03, -.235, .385), (e*.10, -.245, .415), (e*.17, -.215, .385)], [.014, .022, .012], HAIR, 5, .010, True); I.ball((e*.245, .0, .25), (.045, .06, .075), FLESHD if e > 0 else FLESHL, 7, 6, .020)
    I.tube([(0, -.23, .30), (0, -.31, .24), (0, -.25, .21)], [.034, .046, .030], FLESHL, 7, .020, True); I.build("LoafMesh", h); j = empty("Chin", h, (0, -.10, .115)); I = Ink(991); I.ball((0, -.09, -.03), (.12, .10, .065), FLESH, 9, 6, .024); I.mesh([(math.cos(a)*.085, -.10+math.sin(a)*.05, .034) for a in [k*math.tau/8 for k in range(8)]], [list(range(8))], hexc("#1c0a0d"), hull=0); I.build("ChinMesh", j)
reset(); dead(0, 1.46, 1.08, 1.0, 3); dead(1, 1.80, .92, 1.3, 4); dead(2, 1.12, 1.22, .8, 5); dead(3, 1.36, 1.0, 1.9, 6); lost(); export(os.path.join(OUT, "dead.glb")); print("OK dead", sum(len(p.vertices)-2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons), "tris")
