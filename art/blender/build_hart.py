"""The Hart: a stag that walks upright in a torn coat, with a dead tree for a crown. Every joint is a node; scripts/first/hart.gd moves them.
Faces -Y here (= +Z in the game). Eight tips of its crown carry lights: they are its strength and its shots."""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from inkkit import *
OUT = os.path.join(HERE, "../../assets/models"); reset(); r = random.Random(12)
COAT = [hexc(c) for c in ("#2a2422", "#1c1817", "#3a302b", "#141111")]; RUST = [hexc("#6b3327"), hexc("#84452c"), hexc("#4f2a24")]
BONE, BONED = hexc("#ddd0b2"), hexc("#94866a"); HIDE, HIDED = hexc("#4d3f38"), hexc("#312926"); BARK, BARKD = hexc("#5b4639"), hexc("#2f2520"); root = empty("Hart")
def rag(I, p, d, L, w, cols, flat=.26, bend=.10):
    """One long torn strip of the coat, hanging along d."""
    d = Vector(d).normalized(); I.spike(p, Vector(p)+d*L, w, cols[0], Vector((0, 0, bend*L)), 5, .026, flat, cols=[cols[0], cols[1 % len(cols)], cols[1 % len(cols)], cols[0], COAT[3]])
# --- hips and the trunk: narrow at the waist, huge at the shoulders, bent forward under the crown
hips = empty("Hips", root, (0, 0, 1.12)); I = Ink(1)
I.tube([(0, .05, -.14), (0, .02, .02), (0, 0, .16)], [(.21, .19), (.25, .21), (.20, .17)], HIDED, 9, .03, True, cols=[HIDE, HIDED, COAT[1], HIDED])
for i in range(13): a = i*2*math.pi/13; rag(I, (math.cos(a)*.20, math.sin(a)*.18+.02, .06), (math.cos(a)*.34, math.sin(a)*.34+.06, -1), r.uniform(.62, .95), .085, [COAT[i % 3], COAT[(i+1) % 3]])
I.build("HipsMesh", hips)
chest = empty("Chest", hips, (0, 0, .14)); I = Ink(2)
I.tube([(0, .02, -.02), (0, .03, .20), (0, .02, .48), (0, -.05, .74), (0, -.12, .92)], [(.18, .16), (.27, .23), (.40, .32), (.42, .31), (.20, .18)], HIDE, 11, .035, True, cols=[HIDE, HIDED, HIDED, COAT[1], COAT[1], COAT[1], HIDED, HIDE, HIDE, HIDE, HIDED])
for k in range(4): z = .18+k*.13; w = .20+.035*k; I.stroke([(-w, -.17-.03*k, z+.05), (0, -.24-.03*k, z), (w, -.17-.03*k, z+.05)], .016, .004, .35)
k = 0
for z, w, dpt, n, L in ((.80, .36, .27, 13, .95), (.66, .42, .32, 15, 1.15), (.90, .24, .20, 10, .62)):          # the mantle: three rows of torn strips over the shoulders and down the back
    for i in range(n):
        a = math.pi*(-.18+1.36*i/(n-1)); x, y = math.cos(a)*w, math.sin(a)*dpt; k += 1; red = r.random() < .20
        rag(I, (x, y, z), (math.cos(a)*.62, math.sin(a)*.58+.08, -1), L*r.uniform(.75, 1.2), .105, [RUST[k % 3], RUST[(k+1) % 3]] if red else [COAT[k % 3], COAT[(k+1) % 3]], .24, .13)
I.build("ChestMesh", chest)
# --- neck and head: a long pale skull
neck = empty("Neck", chest, (0, -.12, .84)); I = Ink(3); I.tube([(0, .04, -.06), (0, -.10, .16), (0, -.24, .34)], [(.17, .18), (.14, .15), (.115, .12)], HIDED, 8, .03, True, cols=[HIDE, COAT[1], COAT[1], HIDED])
for i in range(11): a = i*2*math.pi/11; rag(I, (math.cos(a)*.13, -.10+math.sin(a)*.13, .17), (math.cos(a)*.6, math.sin(a)*.5-.1, -1), r.uniform(.30, .48), .06, [COAT[i % 3], COAT[(i+1) % 3]])
I.build("NeckMesh", neck)
head = empty("Head", neck, (0, -.25, .38)); I = Ink(4)
I.tube([(0, .15, .05), (0, .02, .07), (0, -.16, .03), (0, -.36, -.06), (0, -.56, -.13), (0, -.66, -.17)], [(.09, .09), (.155, .145), (.135, .12), (.082, .085), (.070, .062), (.035, .03)], BONE, 9, .028, True, cols=[BONE, BONE, shade(BONE, 1.05), BONE, BONED, BONED, BONED, BONED, BONE])
for s in (-1, 1):
    I.ball((s*.115, -.10, .065), (.052, .078, .062), INK, 8, 6, 0); I.ball((s*.140, -.125, .07), (.026, .032, .030), (.80, 1.0, 1.0), 7, 5, 0, mat="glow")
    I.stroke([(s*.05, -.22, .125), (s*.045, -.42, .02), (s*.03, -.60, -.09)], .015, .003, .3); I.stroke([(s*.10, -.22, -.01), (s*.085, -.40, -.09), (s*.05, -.58, -.15)], .014, .003, .3); I.ball((s*.032, -.60, -.115), (.016, .035, .018), INK, 6, 4, 0)
    I.spike((s*.13, .06, .05), (s*.36, .13, .02), .055, HIDE, (0, 0, .04), 5, .02, .5, cols=[HIDE, HIDED])
I.build("HeadMesh", head)
jaw = empty("Jaw", head, (0, -.02, -.05)); I = Ink(5); I.tube([(0, .02, 0), (0, -.20, -.06), (0, -.44, -.10), (0, -.56, -.11)], [(.10, .035), (.065, .032), (.045, .026), (.015, .012)], BONED, 7, .02, True); I.build("JawMesh", jaw)
# --- the crown: two dead boughs, four lit tips on each side
crown = empty("Crown", head, (0, .06, .14)); I = Ink(6); n = 0
def bough(p, rad): I.tube(p, rad, BARK, 6, .026, True, cols=[BARK, BARKD, BARKD, BARK, shade(BARK, .8), BARKD])
for s in (-1, 1):
    main = [(s*.07, 0, 0), (s*.26, .05, .22), (s*.50, .10, .50), (s*.62, .04, .84), (s*.55, -.06, 1.20)]; bough(main, [.062, .056, .048, .036, .010])
    twigs = [((s*.26, .05, .22), (s*.36, -.20, .34), (s*.40, -.38, .56), .036), ((s*.50, .10, .50), (s*.78, .06, .60), (s*1.02, -.04, .82), .036), ((s*.62, .04, .84), (s*.80, .08, 1.02), (s*.88, .02, 1.28), .028)]
    for a, b, c, w in twigs: bough([a, b, c], [w, w*.78, .008])
    for a, b in (((s*.44, .08, .42), (s*.40, .30, .62)), ((s*.90, .02, .70), (s*1.10, .10, .72)), ((s*.60, .0, 1.0), (s*.38, .02, 1.12)), ((s*.38, -.28, .44), (s*.26, -.40, .52))): I.spike(a, b, .020, BARKD, (0, 0, .03), 5, .016, 1.0)
    for a, ln in (((s*.52, .10, .50), .34), ((s*.84, .05, .62), .26), ((s*.60, .03, .92), .30)): rag(I, a, (s*.12, .05, -1), ln*r.uniform(.8, 1.3), .045, [RUST[n % 3], RUST[(n+1) % 3]], .3, .04); n += 1
    for i, q in enumerate([twigs[0][2], twigs[1][2], twigs[2][2], main[-1]]): empty(f"Tip{i*2+(s > 0)}", crown, q)
I.build("CrownMesh", crown)
# --- arms: too long, ending in claws of bark
for s, m in ((-1, "R"), (1, "L")):
    up = empty("Arm"+m, chest, (s*.38, -.02, .70)); lo = empty("Fore"+m, up, (0, 0, -.58)); I = Ink(10+s)
    I.tube([(0, 0, .06), (0, 0, -.26), (0, 0, -.60)], [.105, .082, .058], HIDE, 7, .026, True, cols=[HIDE, HIDED, HIDED, COAT[1]])
    for i in range(6): a = i*1.05; rag(I, (math.cos(a)*.07, math.sin(a)*.07, -.02-.06*i), (math.cos(a)*.25, math.sin(a)*.25, -1), r.uniform(.30, .48), .05, [COAT[i % 3], COAT[(i+1) % 3]])
    I.build("ArmMesh"+m, up); I = Ink(12+s); I.tube([(0, 0, .03), (0, 0, -.28), (0, 0, -.56)], [.062, .046, .052], HIDED, 7, .024, True, cols=[HIDE, HIDED, HIDED, HIDED])
    for i, (x, y, L) in enumerate(((-.06, -.02, .30), (-.02, -.06, .36), (.03, -.05, .34), (.07, .0, .26))): I.spike((x*.7, y*.6, -.54), (x*1.9, y*2.2-.04, -.54-L), .024, BARKD, (x*.8, y*1.2, 0), 5, .016, 1.0)
    I.build("ForeMesh"+m, lo)
    th = empty("Thigh"+m, hips, (s*.15, .02, -.06)); sh = empty("Shin"+m, th, (0, 0, -.52)); I = Ink(14+s); I.tube([(0, 0, .06), (0, 0, -.22), (0, 0, -.54)], [.125, .105, .058], HIDE, 8, .026, True, cols=[HIDE, HIDED, HIDED, HIDED]); I.build("ThighMesh"+m, th)
    I = Ink(16+s); I.tube([(0, 0, .02), (0, .02, -.24), (0, 0, -.46)], [.058, .038, .046], HIDED, 7, .022, True); I.tube([(0, .01, -.44), (0, -.05, -.545)], [(.062, .068), (.078, .098)], COAT[3], 7, .02, False); I.stroke([(0, -.15, -.545), (0, -.09, -.45)], .014, .002, .3); I.build("ShinMesh"+m, sh)
export(os.path.join(OUT, "hart.glb")); print("OK hart")
