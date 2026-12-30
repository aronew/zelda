"""The Wick: a lantern that went wrong and learned to walk. A cage of twigs with one stolen light in it, a bird's skull too big for it, three stilts, and a back full of dead leaves.
It lies under a heap of leaves until you are close. Faces -Y here (= +Z in the game). scripts/first/wick.gd places the feet and bends the legs.
Two little horns: a Wick that has taken enough lights grows a crown. That is what the Hart is."""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from inkkit import *
OUT = os.path.join(HERE, "../../assets/models"); reset(); r = random.Random(31)
COAT = [hexc(c) for c in ("#2a2422", "#1c1817", "#3a302b", "#141111")]; LEAF = [hexc(c) for c in ("#6b3332", "#80433d", "#5c2e2d", "#8c4340", "#7d3b3a", "#94503c")]
BONE, BONED = hexc("#ddd0b2"), hexc("#94866a"); BARK, BARKD = hexc("#5b4639"), hexc("#2f2520"); root = empty("Wick")
STAR = [(0, 1.0), (.22, .42), (.62, .62), (.66, .18), (1.0, -.05), (.52, -.30), (.42, -.62), (.0, -.42), (-.42, -.62), (-.52, -.30), (-1.0, -.05), (-.66, .18), (-.62, .62), (-.22, .42)]
def leaf(I, c, n, size, col, turn):
    """One dead leaf lying against n, dark underneath, with an ink edge."""
    n = Vector(n).normalized(); u = n.orthogonal().normalized(); w = n.cross(u); u, w = u*math.cos(turn)+w*math.sin(turn), w*math.cos(turn)-u*math.sin(turn); c = Vector(c)
    for k, off, cc in ((1.0, .012, col), (1.30, 0.0, INK)):
        V = [c+n*off+n*.10*size*(1 if k == 1 else .6)]+[c+n*off+(u*x+w*y)*size*k-n*.18*size*(x*x+y*y) for x, y in STAR]; m = len(STAR); F = [[0, 1+i, 1+(i+1) % m] for i in range(m)]
        I.mesh(V, F, [shade(cc, 1.0 if i % 2 else .80) for i in range(m)] if k == 1 else cc, False, 0); I.mesh(V, [list(reversed(f)) for f in F], INK if k > 1 else shade(col, .55), False, 0)
def rag(I, p, d, L, w, cols): d = Vector(d).normalized(); I.spike(p, Vector(p)+d*L, w, cols[0], Vector((0, 0, .10*L)), 5, .020, .26, cols=[cols[0], cols[1], cols[1], cols[0], COAT[3]])
# --- the body: a cage of bent twigs. The light hangs in the middle of it
body = empty("Body", root, (0, 0, .78)); I = Ink(1); n = 8
for i in range(n):
    a = (i+.5)*2*math.pi/n; x, y = math.cos(a), math.sin(a); j = r.uniform(-.02, .02)
    I.tube([(x*.06, y*.05, .21), (x*.19+j, y*.17, .10), (x*.215, y*.19+j, -.05), (x*.13, y*.12, -.20), (x*.03, y*.03, -.27)], [.022, .026, .024, .022, .012], BARK, 5, .018, True, cols=[BARK, BARKD, BARKD])
for z, rad in ((.085, .20), (-.085, .205)): I.tube([(math.cos(a*math.pi/6)*rad, math.sin(a*math.pi/6)*rad*.9, z+.012*math.sin(a*2.1)) for a in range(13)], [.013]*13, BARKD, 4, .012, True)
I.ball((0, .02, .22), (.13, .12, .06), BARKD, 8, 5, .022); I.spike((0, 0, -.24), (.03, .02, -.42), .03, BARKD)
I.build("BodyMesh", body); empty("Light", body, (0, 0, -.05))
# --- its back: torn strips and a season of dead leaves
mantle = empty("Mantle", body, (0, .06, .20)); I = Ink(2)
for i in range(15):
    a = math.pi*(-.12+1.24*i/14); x, y = math.cos(a), math.sin(a); rag(I, (x*.13, y*.11, .02), (x*.62, y*.60, -1), r.uniform(.34, .60), .062, [COAT[i % 3], COAT[(i+1) % 3]])
for i in range(34):
    a = math.pi*r.uniform(-.10, 1.10); e = r.random(); x, y = math.cos(a), math.sin(a); d = .07+.20*e; leaf(I, (x*d, y*d, .10-.36*e*e), (x*.75, y*.75, 1.0-.75*e), r.uniform(.070, .105), LEAF[i % 6], r.uniform(0, 6))
for i in range(5): a = math.pi*(.1+.8*i/4); I.spike((math.cos(a)*.10, math.sin(a)*.09, .06), (math.cos(a)*.26, math.sin(a)*.22, .24+.10*(i % 2)), .016, BARKD, (0, 0, .03), 5, .012, 1.0)
I.build("MantleMesh", mantle)
# --- the skull: a big bird's, pale and cracked
neck = empty("Neck", body, (0, -.10, .20)); I = Ink(3); I.tube([(0, .02, -.03), (0, -.05, .09), (0, -.09, .18)], [.050, .042, .038], BARKD, 6, .018, True)
for i in range(7): a = i*2*math.pi/7; rag(I, (math.cos(a)*.04, -.05+math.sin(a)*.04, .08), (math.cos(a)*.8, math.sin(a)*.7, -1), r.uniform(.14, .22), .035, [COAT[i % 3], COAT[(i+1) % 3]])
I.build("NeckMesh", neck)
skull = empty("Skull", neck, (0, -.09, .19)); I = Ink(4); B2 = shade(BONE, 1.05)
I.tube([(0, .15, .02), (0, .07, .05), (0, -.04, .055), (0, -.13, .02), (0, -.24, -.025), (0, -.38, -.075), (0, -.50, -.150)], [(.05, .05), (.135, .125), (.145, .130), (.092, .088), (.056, .054), (.036, .034), (.008, .008)], BONE, 10, .024, True, cols=[BONE, B2, B2, BONE, BONED, BONED, BONED, BONED, BONE, BONE])
for s in (-1, 1):
    I.ball((s*.105, -.055, .050), (.052, .066, .060), INK, 9, 6, 0); I.ball((s*.134, -.075, .056), (.020, .026, .024), (.80, 1.0, 1.0), 7, 5, 0, mat="glow")
    I.stroke([(s*.04, -.16, .085), (s*.030, -.28, .025), (s*.016, -.42, -.05)], .011, .002, .3); I.ball((s*.038, -.215, .020), (.012, .030, .012), INK, 6, 4, 0)
    I.spike((s*.07, .05, .14), (s*.17, .09, .33), .024, BARK, (s*.03, 0, .01), 5, .015, 1.0, cols=[BARK, BARKD]); I.spike((s*.125, .07, .24), (s*.24, .02, .30), .014, BARKD, (0, 0, .015), 5, .012, 1.0)
I.stroke([(-.02, .02, .185), (.02, -.03, .180), (.005, -.09, .150), (.04, -.13, .105)], .010, .004, .4)
I.build("SkullMesh", skull); empty("Mouth", skull, (0, -.44, -.13))
beak = empty("Beak", skull, (0, -.06, -.055)); I = Ink(5); I.tube([(0, .04, .0), (0, -.12, -.035), (0, -.28, -.075), (0, -.38, -.115)], [(.075, .022), (.044, .022), (.028, .018), (.007, .006)], BONED, 6, .016, True); I.build("BeakMesh", beak)
# --- three stilts. At rest the upper part points straight out (-Y) and the lower part straight down; the game bends them so that the feet stay where they stand
for k in range(3):
    leg = empty(f"Leg{k}", body, (0, 0, .10)); shin = empty(f"Shin{k}", leg, (0, -.42, 0)); I = Ink(10+k)
    I.tube([(0, 0, 0), (0, -.20, .015), (0, -.43, 0)], [.040, .030, .034], BARK, 6, .020, True, cols=[BARK, BARKD, BARKD]); I.spike((0, -.40, .01), (.03, -.50, .10), .018, BARKD, (0, 0, .01), 5, .012, 1.0); I.build(f"LegMesh{k}", leg)
    I = Ink(20+k); I.tube([(0, 0, .03), (.012, -.012, -.30), (-.010, .008, -.62), (0, 0, -.90)], [.030, .024, .021, .018], BARKD, 6, .018, True, cols=[BARK, BARKD, BARKD]); I.spike((0, 0, -.86), (0, 0, -1.04), .022, BONE, (0, 0, 0), 5, .014, 1.0)
    I.spike((.01, -.01, -.34), (.07, .05, -.24), .013, BARKD, (0, 0, .01), 4, .010, 1.0); I.build(f"ShinMesh{k}", shin)
# --- the heap it sleeps under. Heaps without it lie about too; only the tip of a beak gives it away
heap = empty("Heap", root); I = Ink(30); I.ball((0, 0, .0), (.50, .45, .22), LEAF[2], 12, 7, 0)
for i in range(64):
    a = r.uniform(0, 6.283); e = math.sqrt(r.random()); x, y = math.cos(a), math.sin(a); d = .86*e; z = .03+.30*max(0, 1-(d/.80)**1.6)+r.uniform(0, .05); leaf(I, (x*d, y*d*.92, z), (x*e*.7+r.uniform(-.35, .35), y*e*.7+r.uniform(-.35, .35), 1.0), r.uniform(.150, .215), LEAF[(i*5+i//6) % 6], r.uniform(0, 6))
for a, l in ((.6, .34), (2.4, .30), (4.0, .38)): I.spike((math.cos(a)*.34, math.sin(a)*.30, .24), (math.cos(a)*(.34+l*.7), math.sin(a)*(.30+l*.6), .24+l*.7), .018, BARKD, (0, 0, .03), 5, .013, 1.0)
I.build("HeapMesh", heap); tell = empty("Tell", root, (0, -.42, .20)); I = Ink(31); I.tube([(0, .12, .06), (0, -.02, .03), (0, -.20, -.05)], [(.05, .045), (.036, .034), (.008, .008)], BONE, 7, .018, True, cols=[BONE, BONE, BONED]); I.build("TellMesh", tell)
export(os.path.join(OUT, "wick.glb")); print("OK wick")
