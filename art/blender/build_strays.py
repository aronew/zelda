"""The other small ones. Each lies about as something you have already stopped looking at: a thorn bush, a raven, a statue.
burr    a knot of thorns with a boar's skull in front and one light in the hollow of its back. Rolled up it is a wheel.
mock    a raven that is not one: a bone mask, torn wings twice as long as they should be, one light behind its ribs.
hermit  something with six thin legs that lives in a hollow statue, the way a crab lives in a shell. Three lights.
All face -Y here (= +Z in the game). python build_strays.py [burr|mock|hermit]"""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from darkkit import *
OUT = os.path.join(HERE, "../../assets/models"); BLACK, BLACKL, BLACKD = hexc("#191718"), hexc("#2b292e"), hexc("#0f0e0f")
COLD = (.70, 1.0, 1.12); cs = lambda a: (math.cos(a), math.sin(a))

def thorn(I, p, d, L, w): I.spike(p, Vector(p)+Vector(d).normalized()*L, w, BARK, Vector(d).orthogonal().normalized()*L*.10, 5, .014, 1.0, cols=[BARK, BARKD, BARK, BARKD, shade(BARK, 1.2)])
def cane(I, a, b, h, w, r, thorns=5):
    """A thorny cane that leaves the ground at a and comes down again at b."""
    a, b = Vector(a), Vector(b); P = [a.lerp(b, u)+Vector((r.uniform(-.03, .03), r.uniform(-.03, .03), h*math.sin(math.pi*u))) for u in [k/7 for k in range(8)]]; I.tube(P, [w*(1-.05*k) for k in range(8)], BARK, 5, .015, True, cols=[BARK, BARKD, BARKD])
    for k in range(thorns): i = r.randint(1, 6); n = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.1, 1.2))); thorn(I, P[i], n, r.uniform(.09, .16), .020)

def burr():
    reset(); r = random.Random(7); root = empty("Burr")
    # --- the bush: canes in loops, a few red leaves that would not fall, and two eyes that are open now and then
    bush = empty("Bush", root); I = Ink(1); I.ball((0, .02, .10), (.36, .32, .24), COAT[3], 10, 6, 0)
    for i in range(15): a = i*2*math.pi/15+r.uniform(-.2, .2); b = a+math.pi+r.uniform(-1.0, 1.0); x, y = cs(a); u, v = cs(b); q = r.uniform(.42, .66); w = r.uniform(.30, .60); cane(I, (x*q, y*q*.9, -.03), (u*w, v*w*.9, -.03), r.uniform(.42, .70), r.uniform(.022, .032), r)
    for i in range(11): a = r.uniform(0, 6.283); x, y = cs(a); e = r.uniform(.12, .55); z = .60*math.sqrt(max(0, 1-(e/.66)**2))+.05; leaf(I, (x*e, y*e*.9, z), (x*e, y*e, .8), r.uniform(.11, .16), LEAF[(i*5) % 6], r.uniform(0, 6))
    I.build("BushMesh", bush); tell = empty("Tell", root, (0, -.40, .30)); I = Ink(2)
    for s in (-1, 1): I.ball((s*.075, 0, 0), (.040, .030, .024), INK, 7, 5, .012); I.ball((s*.075, -.020, .002), (.022, .018, .014), COLD, 7, 5, 0, mat="glow")
    I.build("TellMesh", tell)
    # --- the beast: a thorn hedge on four short legs
    body = empty("Body", root, (0, 0, .46)); I = Ink(3); I.ball((0, .06, .02), (.37, .44, .27), COAT[1], 12, 8, .03); I.ball((0, .06, -.12), (.30, .36, .18), COAT[0], 10, 6, .02)
    for i in range(74):
        a = r.uniform(-.15, math.pi+.15) if i % 4 else r.uniform(0, 6.283); e = r.uniform(.15, 1.0)*math.pi/2; x, y = math.cos(a)*math.sin(e), math.sin(a)*math.sin(e); z = math.cos(e)
        if (x*x+(y-.02)**2 < .05): continue                                       # the hollow, where the light is
        if y < -.72 and abs(x) < .6: continue
        thorn(I, (x*.33, .06+y*.40, .02+z*.24), (x*.9, y*.8+.62, z+.10), r.uniform(.26, .42), .036)
    for i in range(9): a = r.uniform(0, 6.283); x, y = cs(a); leaf(I, (x*.30, .10+y*.34, .26), (x*.6, y*.6+.3, 1), r.uniform(.10, .14), LEAF[i % 6], r.uniform(0, 6))
    I.ball((0, .06, .24), (.15, .15, .05), INK, 9, 4, 0); I.build("BodyMesh", body); empty("Light", body, (0, .06, .22))
    skull = empty("Skull", body, (0, -.34, .02)); I = Ink(4); B2 = shade(BONE, 1.05)
    I.tube([(0, .16, .06), (0, .04, .09), (0, -.08, .06), (0, -.22, -.01), (0, -.36, -.05), (0, -.40, -.05)], [(.10, .09), (.19, .15), (.18, .13), (.12, .09), (.10, .075), (.06, .05)], BONE, 10, .026, True, cols=[BONE, B2, B2, BONE, BONED, BONED, BONED, BONED, BONE, BONE])
    for s in (-1, 1):
        I.ball((s*.130, -.065, .095), (.055, .062, .050), INK, 9, 6, 0); I.ball((s*.152, -.090, .100), (.022, .024, .022), COLD, 7, 5, 0, mat="glow"); I.ball((s*.045, -.392, -.035), (.026, .016, .022), INK, 6, 4, 0)
        I.tube([(s*.085, -.26, -.075), (s*.19, -.36, -.06), (s*.21, -.42, .07), (s*.17, -.43, .19)], [.036, .034, .024, .005], BONE, 6, .017, True); I.stroke([(s*.05, -.10, .185), (s*.045, -.22, .075), (s*.04, -.33, .025)], .011, .003, .4)
        I.spike((s*.13, .06, .16), (s*.30, .12, .24), .045, COAT[0], (0, 0, .03), 5, .016, .4)
    I.build("SkullMesh", skull); jaw = empty("Jaw", skull, (0, .02, -.05)); I = Ink(5); I.tube([(0, .02, .0), (0, -.16, -.05), (0, -.33, -.06)], [(.13, .035), (.09, .030), (.055, .020)], BONED, 7, .018, True); I.build("JawMesh", jaw)
    for n, x, y in (("LegFR", -.22, -.16), ("LegFL", .22, -.16), ("LegBR", -.22, .28), ("LegBL", .22, .28)):
        leg = empty(n, body, (x, y, -.12)); I = Ink(len(n)+int(x*9)); I.tube([(0, 0, .06), (x*.14, -.02, -.12), (x*.10, -.03, -.32)], [.085, .060, .046], COAT[0], 7, .020, True, cols=[COAT[2], COAT[0], COAT[1]])
        for k in (-1, 0, 1): I.spike((x*.10+k*.03, -.05, -.31), (x*.10+k*.05, -.15, -.345), .020, BONE, (0, 0, .015), 5, .010, 1.0)
        I.build(n+"Mesh", leg)
    # --- the wheel: the same thing with its face tucked in. The pale patch is there so that you see it turn
    rnd = empty("Round", root, (0, 0, .50)); I = Ink(6); I.ball((0, 0, 0), (.36, .40, .40), COAT[1], 12, 9, .03); gold = math.pi*(3-math.sqrt(5)); N = 70
    for i in range(N):
        z = 1-2*(i+.5)/N; q = math.sqrt(1-z*z); x, y = math.cos(i*gold)*q, math.sin(i*gold)*q; v = Vector((x, y, z)); sweep = Vector((1, 0, 0)).cross(v)*.45          # the thorns lie back against the turn
        if v.dot(Vector((0, -.8, .6))) > .84: continue
        thorn(I, (x*.32, y*.36, z*.36), v+sweep, r.uniform(.24, .34), .036)
    I.tube([(0, -.20, .16), (0, -.34, .26), (0, -.40, .22), (0, -.42, .10)], [(.14, .08), (.17, .11), (.13, .09), (.07, .05)], BONE, 9, .022, True)
    for s in (-1, 1): I.ball((s*.10, -.385, .31), (.045, .04, .04), INK, 7, 5, 0); I.tube([(s*.08, -.40, .16), (s*.20, -.43, .14), (s*.21, -.44, .26)], [.030, .026, .005], BONE, 5, .014, True)
    I.build("RoundMesh", rnd); export(os.path.join(OUT, "burr.glb")); print("OK burr")

def feather(I, a, b, w, col, r, torn=.3):
    """One long flat feather from a to b: a quill, two uneven vanes, a torn tip."""
    a, b = Vector(a), Vector(b); d = b-a; L = d.length; d.normalize(); s = d.cross(Vector((0, 0, 1))); s = s.normalized() if s.length > .01 else Vector((1, 0, 0)); up = s.cross(d); n = 6; V = []; c = [col, shade(col, .80), shade(col, 1.15)]
    for k in range(n+1): u = k/n; q = w*(.35+.65*math.sin(math.pi*min(1, u*.72+.12)))*(1-.55*max(0, u-.75)*4*.6); V += [a+d*L*u-s*q*r.uniform(.85, 1.15)-up*.02, a+d*L*u+up*.018, a+d*L*u+s*q*.8*r.uniform(.8, 1.15)-up*.02]
    if r.random() < torn: V[(n-1)*3] += s*w*.9; V[(n-1)*3+2] -= d*L*.10
    V[n*3] -= d*L*r.uniform(.04, .14); V[n*3+2] -= d*L*r.uniform(.06, .20); F = []
    for k in range(n): i = k*3; F += [[i, i+1, i+4, i+3], [i+1, i+2, i+5, i+4]]
    I.mesh(V, F, [c[(k//2) % 2 if k % 2 else 2*(k % 4 == 0)] for k in range(len(F))], False, 0); I.mesh([v-up*.012 for v in V], [f[::-1] for f in F], shade(col, .55), False, 0)
    H = [a+(v-a)*1.0+(s*(1 if (i % 3) == 2 else -1 if (i % 3) == 0 else 0))*.022-up*.016+d*(.03 if i >= n*3 else 0) for i, v in enumerate(V)]; I.mesh(H, F, INK, False, 0); I.mesh([Vector(v) for v in H], [f[::-1] for f in F], INK, False, 0)

def mock():
    reset(); r = random.Random(12); root = empty("Mock"); body = empty("Body", root, (0, 0, .52)); I = Ink(1)
    I.tube([(0, .44, -.03), (0, .24, .03), (0, .02, .06), (0, -.18, .05), (0, -.30, .10)], [(.05, .04), (.14, .13), (.175, .17), (.14, .14), (.07, .08)], BLACK, 9, .028, True, cols=[BLACK, BLACKL, BLACK, BLACKD])
    for i in range(6): a = math.pi*(1.12+.76*i/5); x, z = cs(a); I.tube([(x*.10, -.14, .05+z*.05), (x*.20, -.17, .02+z*.13), (x*.08, -.22, -.13)], [.020, .017, .010], BONE, 5, .012, True)       # ribs, standing open
    for i in range(16): a = r.uniform(0, 6.283); x, z = cs(a); y = r.uniform(-.20, .25); rag(I, (x*.13, y, .05+z*.12), (x*.5, 1.0, z*.5-.35), r.uniform(.20, .34), .050, [BLACK, BLACKL if i % 3 == 0 else BLACKD])
    I.build("BodyMesh", body); empty("Light", body, (0, -.20, -.04))
    tail = empty("Tail", body, (0, .36, .0)); I = Ink(2)
    for k in range(5): u = (k-2)/2; feather(I, (u*.05, 0, 0), (u*.34+r.uniform(-.03, .03), .62-.10*abs(u)+r.uniform(-.06, .06), -.05), .085, BLACK if k % 2 else BLACKL, r, .6)
    I.build("TailMesh", tail)
    neck = empty("Neck", body, (0, -.24, .11)); I = Ink(3); I.tube([(0, .06, -.02), (0, -.06, .08), (0, -.14, .13)], [.085, .070, .060], BLACK, 7, .022, True)
    for i in range(9): a = i*2*math.pi/9; x, y = cs(a); rag(I, (x*.06, -.07+y*.05, .08), (x*.8, y*.6+.3, -.9), r.uniform(.15, .24), .040, [BLACK, BLACKD])
    I.build("NeckMesh", neck); skull = empty("Skull", neck, (0, -.12, .13)); I = Ink(4); B2 = shade(BONE, 1.06)
    I.tube([(0, .12, .01), (0, .04, .05), (0, -.07, .045), (0, -.16, .015), (0, -.34, -.03), (0, -.54, -.09), (0, -.66, -.17)], [(.05, .05), (.115, .105), (.12, .105), (.075, .070), (.052, .058), (.034, .040), (.006, .006)], BONE, 10, .024, True, cols=[BONE, B2, B2, BONE, BONED, BONED, BONED, BONED, BONE, BONE])
    for s in (-1, 1):
        I.ball((s*.088, -.075, .050), (.044, .054, .050), INK, 9, 6, 0); I.ball((s*.112, -.092, .055), (.018, .022, .020), COLD, 7, 5, 0, mat="glow"); I.stroke([(s*.035, -.19, .062), (s*.028, -.36, .015), (s*.014, -.54, -.055)], .010, .002, .3)
        for k in range(3): I.spike((s*.06, .06, .09-.02*k), (s*(.12+.05*k), .28+.03*k, .22-.09*k), .026, BLACK, (0, 0, .03), 5, .014, .5)
    I.stroke([(-.01, .02, .152), (.02, -.05, .150), (0, -.11, .118)], .009, .003, .4); I.build("SkullMesh", skull); empty("Mouth", skull, (0, -.60, -.13))
    jaw = empty("Jaw", skull, (0, -.05, -.035)); I = Ink(5); I.tube([(0, .03, 0), (0, -.16, -.025), (0, -.36, -.06), (0, -.52, -.11)], [(.06, .018), (.038, .018), (.024, .014), (.005, .005)], BONED, 6, .014, True); I.build("JawMesh", jaw)
    # --- wings: an arm of bone and a hand, with feathers that hang from both. Straight out to the side at rest; the game folds them and beats them
    for n, s in (("R", -1), ("L", 1)):
        w = empty("Wing"+n, body, (s*.11, -.10, .12)); I = Ink(6+s); I.tube([(0, 0, 0), (s*.24, -.06, .03), (s*.50, -.01, 0)], [.050, .040, .034], BLACKL, 6, .020, True); I.spike((s*.50, -.02, .02), (s*.55, -.15, .06), .020, BONE, (0, 0, .01), 5, .010, 1.0)
        for k in range(6): u = k/5; feather(I, (s*(.05+.43*u), .01, -.01-.004*k), (s*(.10+.56*u), .40+.12*u+r.uniform(-.06, .05), -.03), .085, (BLACK, BLACKL, BLACK)[k % 3], r, .5)
        I.build("WingMesh"+n, w); h = empty("Tip"+n, w, (s*.50, -.01, 0)); I = Ink(8+s); I.tube([(0, 0, 0), (s*.20, .02, .02), (s*.38, .08, 0)], [.034, .026, .012], BLACKL, 6, .016, True)
        for k in range(6): a = math.radians(74-19*k+r.uniform(-4, 4)); L = (.52, .62, .74, .82, .80, .66)[k]*r.uniform(.9, 1.05); q = .06*k; feather(I, (s*q, .02*k*.5, -.004*k), (s*(q+math.cos(a)*L), math.sin(a)*L+.02, -.02), .075, (BLACKL, BLACK, BLACK)[k % 3], r, .55)
        I.build("TipMesh"+n, h)
        leg = empty("Leg"+n, body, (s*.08, .06, -.08)); I = Ink(10+s); I.tube([(0, 0, .03), (s*.01, .04, -.18), (s*.01, -.01, -.41)], [.050, .024, .018], BLACK, 6, .015, True, cols=[BLACK, BLACKL])
        for a in (-.5, 0, .5): I.spike((s*.01, -.01, -.41), (s*.01+math.sin(a)*.15, -.15*math.cos(a), -.435), .016, BONED, (0, 0, .025), 5, .010, 1.0)
        I.spike((s*.01, 0, -.41), (s*.01, .11, -.435), .014, BONED, (0, 0, .02), 5, .010, 1.0); I.build("LegMesh"+n, leg)
    export(os.path.join(OUT, "mock.glb")); print("OK mock")

STONE, DARK, MOSS = hexc("#9a9384"), hexc("#6f6a60"), hexc("#5f6048")
def hermit():
    reset(); r = random.Random(5); root = empty("Hermit"); shell = empty("Shell", root); c = shade(STONE, 1.05); d = shade(STONE, .80); k_ = shade(STONE, .92); fold = [c, d, k_, MOSS, d, c, k_, d, c, d, k_]
    # --- the robe: hollow stone, open below, a piece gone from the shoulder
    I = Ink(1); I.tube([(0, 0, .0), (.01, -.02, .18), (.02, -.02, .62), (0, 0, 1.12), (0, .02, 1.46), (0, .04, 1.66)], [(.60, .54), (.55, .48), (.44, .37), (.37, .30), (.40, .28), (.17, .17)], c, 11, .040, False, cols=fold)
    I.ball((0, 0, .02), (.52, .46, .03), INK, 11, 4, 0)
    for s in (-1, 1):                # sleeves that meet in front; the hands are gone
        I.tube([(s*.33, .02, 1.42), (s*.46, -.08, 1.14), (s*.30, -.30, .96), (s*.07, -.39, .98)], [.135, .135, .125, .120], c, 8, .034, False, cols=[c, d, k_, d]); I.tube([(s*.30, -.32, .93), (s*.34, -.34, .62), (s*.30, -.33, .42)], [(.10, .08), (.08, .06), (.02, .02)], d, 6, .026, False, cols=[d, c])
    I.ball((0, -.44, .98), (.11, .05, .10), INK, 8, 5, 0)
    for u in (-.28, -.08, .14, .30): I.stroke([(u, -.38, .86), (u*1.25, -.44, .48), (u*1.55, -.53, .04)], .024, .010, .5, gap=.12)
    I.stroke([(.10, -.325, 1.34), (.16, -.34, 1.18), (.09, -.36, 1.05), (.19, -.38, .86)], .022, .008, .7); I.stroke([(-.24, -.29, 1.40), (-.17, -.33, 1.26), (-.25, -.33, 1.14)], .018, .006, .7)
    for i in range(12): a = r.uniform(2.4, 5.0); x, y = cs(a); z = r.uniform(.05, .55); q = .60-.22*z; leaf(I, (x*q, y*q*.9, z), (x, y, .35), r.uniform(.10, .15), LEAF[i % 6], r.uniform(0, 6))
    for i in range(7): a = r.uniform(0, 6.283); x, y = cs(a); leaf(I, (x*.26-.10, y*.16+.04, 1.56), (x*.4, y*.4, 1), r.uniform(.10, .14), LEAF[(i*5) % 6], r.uniform(0, 6))
    I.build("ShellMesh", shell)
    # --- the hood, and nothing in it until there is
    hood = empty("Hood", shell, (0, .02, 1.60)); I = Ink(2); I.tube([(0, .10, -.10), (0, .12, .10), (0, .09, .34), (0, -.01, .48), (0, -.10, .50)], [(.27, .22), (.31, .27), (.27, .25), (.15, .15), (.04, .04)], c, 11, .038, False, cols=fold)
    I.ball((0, -.115, .15), (.205, .085, .225), INK, 11, 7, 0); lip = [(math.cos(a)*.235, -.135-.02*math.sin(a), .15+math.sin(a)*.262) for a in [k*2*math.pi/14 for k in range(15)]]; I.tube(lip, [.044]*15, k_, 5, .022, False, cols=[c, d, k_])
    I.stroke([(.12, .02, .50), (.17, -.10, .40), (.13, -.13, .33), (.20, -.17, .24)], .020, .006, .7); I.build("HoodMesh", hood)
    skull = empty("Skull", hood, (0, -.06, .16)); I = Ink(3); B2 = shade(BONE, 1.05)         # long, narrow, a goat's or worse
    I.tube([(0, .10, .06), (0, -.02, .09), (0, -.12, .05), (0, -.24, -.08), (0, -.33, -.22), (0, -.35, -.27)], [(.06, .06), (.120, .105), (.115, .100), (.070, .070), (.052, .050), (.030, .028)], BONE, 9, .022, True, cols=[BONE, B2, B2, BONE, BONED, BONED, BONED, BONE, BONE])
    for s in (-1, 1): I.ball((s*.082, -.105, .065), (.042, .050, .046), INK, 8, 6, 0); I.ball((s*.096, -.135, .066), (.020, .020, .020), COLD, 7, 5, 0, mat="glow"); I.ball((s*.024, -.350, -.215), (.012, .014, .024), INK, 5, 4, 0)
    I.build("SkullMesh", skull)
    # --- what lives in it: two long arms that come out at the shoulders, six legs that come out below
    for n, s in (("R", -1), ("L", 1)):
        arm = empty("Arm"+n, shell, (s*.34, .02, 1.40)); I = Ink(4+s); I.tube([(0, 0, 0), (s*.30, -.02, .03), (s*.58, 0, 0)], [.050, .036, .040], BARK, 6, .020, True, cols=[BARK, BARKD, BARKD]); I.spike((s*.56, 0, .01), (s*.66, .06, .13), .020, BARKD, (0, 0, .01), 5, .012, 1.0); I.build("ArmMesh"+n, arm)
        fore = empty("Fore"+n, arm, (s*.58, 0, 0)); I = Ink(7+s); I.tube([(0, 0, 0), (s*.26, -.02, .02), (s*.50, 0, 0)], [.038, .028, .026], BARKD, 6, .018, True, cols=[BARKD, BARK, BARKD])
        for a in (-.7, -.25, .2, .65): I.spike((s*.49, 0, 0), (s*(.49+math.cos(a)*.26), -.04, math.sin(a)*.26), .017, BARKD, (0, -.03, .02), 5, .011, 1.0)
        I.build("ForeMesh"+n, fore); empty("Hand"+n, fore, (s*.66, -.02, 0))
    for k in range(6):
        leg = empty(f"Leg{k}", root, (0, 0, .42)); shin = empty(f"Shin{k}", leg, (0, -.50, 0)); I = Ink(20+k); I.tube([(0, -.10, 0), (0, -.28, .02), (0, -.51, 0)], [.050, .040, .040], BARK, 6, .020, True, cols=[BARK, BARKD, BARKD]); I.spike((0, -.48, .01), (.03, -.58, .11), .020, BARKD, (0, 0, .01), 5, .012, 1.0); I.build(f"LegMesh{k}", leg)
        I = Ink(30+k); I.tube([(0, 0, .03), (.012, -.012, -.26), (-.010, .008, -.50), (0, 0, -.72)], [.036, .028, .024, .020], BARKD, 6, .018, True, cols=[BARK, BARKD, BARKD]); I.spike((0, 0, -.68), (0, 0, -.84), .024, BONE, (0, 0, 0), 5, .014, 1.0); I.build(f"ShinMesh{k}", shin)
    # --- what is left when it is done: seven pieces of a statue
    for k, (x, y, z, sx, sy, sz) in enumerate(((-.30, -.10, .10, .52, .44, .46), (.28, -.08, .05, .56, .46, .42), (.02, .22, .10, .60, .36, .50), (-.20, .0, .70, .46, .42, .40), (.20, .04, .72, .44, .40, .44), (0, .04, 1.16, .60, .42, .36), (.05, .02, 1.62, .42, .40, .42))):
        b = empty(f"Bit{k}", root, (x, y, z+sz*.5)); I = Ink(40+k); I.chunk((0, 0, -sz*.5), (sx, sy, sz), c if k % 2 else k_, 90+k, 6, .10, .34, r.uniform(-.5, .5), .034, .022, 1, .8); I.build(f"BitMesh{k}", b)
    export(os.path.join(OUT, "hermit.glb")); print("OK hermit")

if __name__ == "__main__":
    for n in (sys.argv[1:] or ["burr", "mock", "hermit"]): {"burr": burr, "mock": mock, "hermit": hermit}[n]()
