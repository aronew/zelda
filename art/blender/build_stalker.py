"""The thing in the dark, and the door it is good for. Every joint is a node; scripts/dark/stalker.gd moves them.
Faces -Y here (= +Z in the game). It is taller than a house, so its parts are built coarse and black, with one pale piece: the skull."""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from inkkit import *
OUT = os.path.join(HERE, "../../assets/models"); reset(); r = random.Random(3)
COAT = [hexc(c) for c in ("#211d1b", "#181514", "#2b2623", "#121010")]; BONE, BONED, SHANK, SHANKD = hexc("#d3c8aa"), hexc("#8f8468"), hexc("#4a4340"), hexc("#2f2a29"); root = empty("Stalker")
def feather(I, p, d, L, w, seed):
    """One long torn feather lying along d."""
    d = Vector(d).normalized(); I.spike(p, Vector(p)+d*L, w, COAT[seed % 4], Vector((0, 0, .10*L)), 5, .028, .28, cols=[COAT[seed % 4], COAT[(seed+1) % 4], COAT[(seed+1) % 4], COAT[seed % 4], COAT[3]])
# --- body: a hunched back, a bony keel, and feathers that hang like a torn coat
b = empty("Body", root); I = Ink(1)
I.tube([(0, 1.35, .10), (0, .95, .30), (0, .35, .42), (0, -.30, .40), (0, -.85, .18), (0, -1.15, .02)], [(.14, .10), (.44, .36), (.70, .58), (.74, .60), (.50, .44), (.24, .22)], COAT[0], 12, .05, True, cols=[COAT[0], COAT[2], COAT[2], COAT[0], COAT[1], COAT[3], COAT[3], COAT[3], COAT[1], COAT[0], COAT[2], COAT[1]])
k = 0
for ring, (y, w, h, n, L) in enumerate([(-.75, .50, .30, 9, .75), (-.30, .72, .34, 11, .95), (.20, .74, .36, 11, 1.10), (.70, .58, .26, 9, 1.15), (1.10, .30, .16, 7, 1.25)]):
    for i in range(n):
        a = math.pi*(.02+.96*i/(n-1))+r.uniform(-.06, .06); x, z = math.cos(a)*w, h+math.sin(a)*w*.72-.05; side = math.cos(a); k += 1
        feather(I, (x, y+r.uniform(-.08, .08), z), (side*.55, .95, -.10-.95*abs(side)**1.5+r.uniform(-.12, .12)), L*r.uniform(.8, 1.2), .15, k)
for i in range(9): a = (i-4)*.17; k += 1; feather(I, (math.sin(a)*.2, 1.15, .12), (math.sin(a)*1.1, 1, r.uniform(-.28, .05)), r.uniform(1.0, 1.6), .13, k)           # tail
for i in range(7): y = -.85+i*.29; I.spike((0, y, .42+.50*math.sin((i+1.2)/8.2*math.pi)), (0, y+.20, .74+.52*math.sin((i+1.2)/8.2*math.pi)), .06, BONED, hull=.02, cols=[BONED, shade(BONED, .7), BONED])
for i in range(6): a = -1.0+i*.4; k += 1; feather(I, (math.sin(a)*.35, -1.0, .10+.25*math.cos(a)), (math.sin(a)*.9, -.55, -.75), r.uniform(.5, .8), .11, k)       # ruff
I.build("BodyMesh", b)
# --- neck piece: one of eight, strung along a curve; z runs from the shoulder to the head
n = empty("Neck", root); I = Ink(2); I.tube([(0, 0, -.05), (0, 0, .25), (0, 0, .52)], [(.24, .24), (.22, .22), (.20, .20)], COAT[1], 8, .04, True, cols=[COAT[0], COAT[1], COAT[3], COAT[2]])
for i in range(7): a = i*2*math.pi/7+.2; k += 1; feather(I, (math.cos(a)*.19, math.sin(a)*.19, .42), (math.cos(a)*.42, math.sin(a)*.42, -1), r.uniform(.45, .66), .09, k)
I.build("NeckMesh", n)
# --- head: a heron's skull. The beak is as long as you are tall
h = empty("Head", root); I = Ink(3); I.ball((0, .02, .04), (.27, .36, .25), BONE, 11, 8, .035)
I.tube([(0, -.22, .06), (0, -.55, .02), (0, -1.05, -.03), (0, -1.55, -.10), (0, -1.78, -.15)], [(.20, .15), (.135, .10), (.085, .068), (.045, .040), (.010, .010)], BONE, 8, .03, True, cols=[BONE, shade(BONE, 1.06), BONE, BONED, BONED, BONED, BONED, BONE])
for s in (-1, 1):
    I.ball((s*.185, -.13, .09), (.085, .115, .10), INK, 8, 6, 0); I.ball((s*.225, -.165, .095), (.042, .055, .05), (1, 1, 1), 8, 6, 0, mat="glow")
    I.stroke([(s*.10, -.30, .16), (s*.09, -.70, .09), (s*.05, -1.2, .02)], .018, .004, .3); I.stroke([(s*.26, .05, .16), (s*.18, .25, .18), (s*.05, .34, .16)], .022, .01, .4); I.stroke([(s*.20, -.28, .0), (s*.28, -.12, -.06), (s*.25, .10, -.05)], .024, .006, .4)
for i in range(9): a = -1.25+i*.31; k += 1; feather(I, (math.sin(a)*.20, .22, .10+.10*math.cos(a)), (math.sin(a)*.8, 1, .35*math.cos(a)), r.uniform(.5, .95), .075, k)       # crest
I.build("HeadMesh", h); j = empty("Jaw", h, (0, -.12, -.10)); I = Ink(4); I.tube([(0, .05, 0), (0, -.45, -.03), (0, -1.0, -.04), (0, -1.42, -.03)], [(.15, .055), (.095, .045), (.055, .03), (.008, .008)], BONED, 7, .024, True); I.build("JawMesh", j)
# --- a leg: thigh, shank, foot. Each hangs down -z from its joint
t = empty("Thigh", root); I = Ink(5); I.tube([(0, 0, .10), (0, 0, -.55), (0, 0, -1.4), (0, 0, -2.30)], [.24, .20, .105, .085], COAT[1], 8, .035, True, cols=[COAT[0], COAT[1], COAT[3], COAT[1]])
for i in range(12): a = i*2.4; k += 1; feather(I, (math.cos(a)*.17, math.sin(a)*.17, .05-.07*i), (math.cos(a)*.30, math.sin(a)*.30, -1), r.uniform(.5, .85), .085, k)
I.ball((0, 0, -2.30), .125, SHANK, 7, 6, .03); I.build("ThighMesh", t)
s = empty("Shank", root); I = Ink(6); I.tube([(0, 0, 0), (0, 0, -1.2), (0, 0, -2.52)], [.085, .066, .075], SHANK, 7, .03, True, cols=[SHANK, SHANKD, SHANKD, SHANK])
for i in range(13): z = -.2-i*.18; I.stroke([(-.075, -.05, z), (0, -.09, z-.03), (.075, -.05, z)], .014, .003, .3)
I.build("ShankMesh", s)
f = empty("Foot", root); I = Ink(7); I.ball((0, 0, .06), .10, SHANK, 7, 5, .028)
for a, L in ((-.62, .74), (0, .92), (.62, .74), (math.pi, .52)):
    d = Vector((math.sin(a), -math.cos(a), 0)); I.tube([(0, 0, .07), d*L*.5+Vector((0, 0, .15)), d*L*.86+Vector((0, 0, .04))], [.065, .055, .042], SHANK, 6, .026, True, cols=[SHANK, SHANKD, SHANK]); I.spike(d*L*.82+Vector((0, 0, .06)), d*(L*1.18)+Vector((0, 0, .0)), .045, BONED, (0, 0, .04), 5, .016)
I.build("FootMesh", f)
# --- the door: seven planks and three iron bands, each its own node so that they can fly
WOOD, IRON, HAND = hexc("#5d4a38"), hexc("#4a4440"), hexc("#8a3036"); d = empty("Door", root)
for i in range(7):
    p = empty(f"Plank{i}", d, ((i-3)*.50, 0, 0)); I = Ink(20+i); I.chunk((0, 0, 0), (.49, .20, 2.85+r.uniform(-.08, .08)), shade(WOOD, r.uniform(.82, 1.06)), 60+i, chops=2, chop=.06, tilt=.012, hatch=0, cracks=1, ink=.022)
    for q in range(4): u = r.uniform(-.17, .17); z = r.uniform(.5, 1.7); I.stroke([(u, -.112, z+r.uniform(.3, .8)), (u+r.uniform(-.02, .02), -.112, z)], .013, .002, .3)
    if i in (1, 4, 5):
        z = r.uniform(.85, 1.25)
        for q in range(4): I.stroke([(-.09+.055*q, -.115, z), (-.10+.062*q, -.115, z+.17-.02*abs(q-1.5))], .034, .002, .2, color=HAND)
        I.stroke([(-.10, -.115, z-.05), (.09, -.115, z-.05)], .10, .003, .2, color=HAND)
    I.build(f"PlankMesh{i}", p)
for i, z in enumerate((.45, 1.40, 2.35)):
    p = empty(f"Band{i}", d, (0, 0, z)); I = Ink(40+i); I.chunk((0, -.14, 0), (3.5, .08, .20), IRON, 80+i, chops=1, chop=.08, tilt=.008, hatch=0, cracks=0)
    for q in range(8): I.ball((-1.55+.44*q, -.20, .10), .042, shade(IRON, 1.4), 6, 4, .012)
    I.build(f"BandMesh{i}", p)
export(os.path.join(OUT, "stalker.glb")); print("OK stalker")
