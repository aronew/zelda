"""Things that act: the thorn gate, the spitting bloom, shrine, brazier, heart, and the Bell Warden.
python art/blender/build_props.py   -> assets/models/props.glb, warden.glb, harvest_props.glb"""
import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from inkkit import *
OUT = os.path.join(HERE, "../../assets/models"); S = lambda h, k=1: shade(hexc(h), k)
STONE, DARK, BONE = hexc("#786e59"), hexc("#565148"), hexc("#a89d86"); GOLD = (1.0, .69, .24); CYAN = (.45, .93, .95); RED = (1, .22, .10)
def props():
    reset(); r = random.Random(3)
    g = empty("Gate"); I = Ink(1)                       # iron-dark thorns, 4 wide along x, risen
    for k in range(9): x = -2+k*.5; h = r.uniform(1.2, 1.9); I.spike((x, 0, -.3), (x+r.uniform(-.25, .25), r.uniform(-.2, .1), h), .17, S("#3f3539"), (r.uniform(-.12, .12), .05, 0), 6, .03, .8, cols=[S("#5a4c50"), S("#3f3539"), S("#2f282c"), S("#3f3539")])
    for k in range(8): x = -1.75+k*.5; h = r.uniform(.5, .9); I.spike((x, -.22, -.2), (x+r.uniform(-.3, .3), -.5, h), .11, S("#3f3539"), (0, -.05, .05), 5, .024, .8, cols=[S("#6b5a5e"), S("#3f3539"), S("#2f282c")])
    I.build("GateMesh", g)
    b = empty("Bloom"); st = empty("Stalk", b); hd = empty("BloomHead", st, (0, 0, .62)); I = Ink(4)
    I.tube([(0, 0, 0), (.06, .02, .25), (-.03, .03, .5), (0, 0, .66)], [.13, .09, .075, .10], S("#574439"), 7, .024, cols=[S("#806454"), S("#574439"), S("#30261f"), S("#574439")])
    for k in range(6): a = k*1.05+.3; I.spike((math.cos(a)*.08, math.sin(a)*.08, .05), (math.cos(a)*.55, math.sin(a)*.55, r.uniform(.1, .28)), .09, S("#5c2e2d"), (0, 0, .12), 5, .022, .4, cols=[S("#80433d"), S("#5c2e2d")])
    I.build("StalkMesh", st); I = Ink(5); I.ball((0, 0, .08), (.20, .20, .17), S("#3d3338"), 9, 6, .026); I.ball((0, -.10, .13), (.11, .11, .11), (1, .42, .16), 8, 5, .014, mat="glow"); I.build("BloomCore", hd)
    for k in range(7):                                  # petals: nodes, so they can open
        a = 2*math.pi*k/7; p = empty(f"Petal{k}", hd); p.rotation_euler = (0, 0, a); I = Ink(20+k)
        I.tube([(0, -.10, .02), (0, -.26, .10), (0, -.42, .30), (0, -.40, .56)], [(.07, .035), (.15, .04), (.13, .035), (.015, .01)], S("#8a3036"), 7, .022, cols=[S("#a53c3f"), S("#8a3036"), S("#5e2229"), S("#5e2229"), S("#5e2229"), S("#8a3036"), S("#a53c3f")]); I.build(f"PetalMesh{k}", p)
    s = empty("Shrine"); I = Ink(6)
    for z, w, h in ((0, 2.3, .16), (.16, 1.7, .16), (.32, .95, .62)): I.chunk((0, 0, z), (w, w*.92, h), shade(STONE, 1), int(z*100)+5, chops=3, chop=.1, tilt=.015, taper=.03 if z > .3 else 0)
    I.chunk((0, 0, .94), (1.15, 1.05, .2), shade(STONE, 1.06), 77, chops=4, chop=.13, tilt=.02); I.build("ShrineMesh", s)
    I = Ink(7)                                         # the wind's sign: a curl on the front step and on the foot
    for sc, y, z, n in ((.24, -.445, .62, (0, -1, 0)),):
        pts = [(math.cos(t)*sc*(1-t/9)-.02, y, z+math.sin(t)*sc*(1-t/9)) for t in [k*.35 for k in range(22)]]; I.quadstrip(pts, .035, CYAN, n)
    I.build("ShrineSign", s)
    b = empty("Brazier"); I = Ink(8); I.chunk((0, 0, 0), (.72, .7, .24), STONE, 81, chops=2, chop=.1); I.chunk((0, 0, .24), (.42, .42, .5), STONE, 82, chops=2, chop=.08, tilt=.02); I.chunk((0, 0, .74), (.82, .8, .26), shade(STONE, 1.05), 83, chops=4, chop=.13, tilt=.015)
    I.mesh([(math.cos(k*math.pi/4)*.27, math.sin(k*math.pi/4)*.27, 1.008) for k in range(8)], [list(range(8))], S("#1b1411"), hull=0); I.build("BrazierMesh", b)
    h = empty("Heart"); I = Ink(9)
    P = [(0, -.32), (.30, .02), (.31, .19), (.18, .29), (.05, .24), (0, .15), (-.05, .24), (-.18, .29), (-.31, .19), (-.30, .02)]; n = len(P)
    V = [(x, y, z) for y in (-.09, .09) for x, z in P]+[(0, -.15, .02), (0, .15, .02)]
    I.mesh(V, [[k, (k+1) % n, 2*n] for k in range(n)]+[[n+(k+1) % n, n+k, 2*n+1] for k in range(n)]+[[k, n+k, n+(k+1) % n, (k+1) % n] for k in range(n)], [S("#d64235", 1 if k in (0, 1, 2, 8, 9) else 1.15) for k in range(n)]+[S("#8c2523")]*(2*n), hull=.035); I.stroke([(.12, -.13, .2), (.2, -.12, .16), (.22, -.12, .08)], .03, 0, .5, color=(1, .85, .8)); I.build("HeartMesh", h)
    w = empty("Waylamp"); I = Ink(30); I.chunk((0, 0, 0), (.46, .44, .22), DARK, 91, chops=4, chop=.2); IR, IRL = S("#3a3431"), S("#5a504a")          # a crooked iron post with a lantern hung from it
    I.tube([(0, 0, .15), (.02, 0, .8), (-.03, 0, 1.45), (.02, 0, 1.92), (.17, -.02, 2.10), (.36, -.03, 2.08), (.42, -.03, 1.98)], [.062, .05, .046, .042, .036, .03, .022], IR, 7, .026, False, cols=[IRL, IR, IR, IRL, IR, IR, IR])
    I.tube([(.0, 0, 1.55), (.16, -.02, 1.82), (.20, -.02, 2.06)], [.022, .02, .016], IR, 5, .016, True); I.tube([(-.10, 0, .62), (.10, 0, .64)], [.055]*2, IRL, 6, .018, False); I.build("WaylampMesh", w)
    b = empty("LampBox", w, (.42, -.03, 1.99)); I = Ink(31); I.tube([(0, 0, .02), (0, 0, -.10)], [.012]*2, IR, 4, .010); I.tube([(0, 0, -.08), (0, 0, -.13), (0, 0, -.21)], [.025, .11, .165], IR, 6, .022, False, cols=[IRL, IR, IR]); I.tube([(0, 0, -.50), (0, 0, -.56)], [.15, .12], IR, 6, .022, False)
    for k in range(6): a = (k+.5)*math.pi/3; I.tube([(math.cos(a)*.135, math.sin(a)*.135, -.20), (math.cos(a)*.13, math.sin(a)*.13, -.51)], [.014]*2, IR, 4, .010, False)
    I.build("LampMesh", b); I = Ink(32); I.tube([(0, 0, -.22), (0, 0, -.36), (0, 0, -.50)], [.10, .115, .10], (1, .70, .28), 6, 0, False, mat="glow"); I.build("LampGlow", b); I = Ink(33); I.tube([(0, 0, -.22), (0, 0, -.36), (0, 0, -.50)], [.10, .115, .10], S("#262120"), 6, 0, False); I.build("LampDark", b)
    export(os.path.join(OUT, "props.glb"))
def warden():
    """The Bell Warden: a stooped stone keeper with a cracked bell for a head. Faces -Y; about 2.9 high."""
    reset(); root = empty("Warden"); body = empty("Body", root, (0, 0, 1.12)); I = Ink(1); PLATE, MOSS, CLOTH, CLOTHD, IRON, IROND = S("#6f6757"), S("#565148"), S("#4a3a40"), S("#33282d"), S("#7d6a4c"), S("#54462f")
    I.tube([(0, .02, -.42), (0, 0, -.1), (0, -.02, .35), (0, .02, .78), (0, .10, 1.02)], [(.40, .32), (.46, .36), (.68, .46), (.74, .48), (.34, .30)], MOSS, 10, .045, False, cols=[MOSS, PLATE, shade(PLATE, 1.1), PLATE, MOSS, shade(MOSS, .75), shade(MOSS, .7), shade(MOSS, .7), shade(MOSS, .7), shade(MOSS, .8)])
    for k, (x, z) in enumerate([(-.30, .52), (.28, .55), (0, .28), (-.2, .08), (.24, .04)]): I.chunk((x, -.40+abs(x)*.12, z-.13), (.42, .22, .30), shade(PLATE, 1.05), 30+k, chops=4, chop=.2, tilt=.06, hatch=1, cracks=.7, hull=.03)
    I.ball((0, -.47, .30), (.13, .08, .13), (1, .62, .2), 8, 5, .02, mat="glow")
    for s in (-1, 1):
        I.chunk((s*.72, .02, .62), (.62, .72, .46), PLATE, 41+s, chops=6, chop=.3, tilt=.1, yaw=s*.15, hull=.045)
        for k in range(3): I.spike((s*(.62+.14*k), .12-.12*k, 1.0), (s*(.86+.2*k), .28-.2*k, 1.42-.1*k), .08, BONE, (0, 0, .04), 5, .026, .7, cols=[BONE, shade(BONE, .72), BONE])
    for k in range(9):                                  # torn skirt
        a = -math.pi/2+(k-4)*.62; x, y = math.cos(a), math.sin(a); I.tube([(x*.40, y*.32, -.30), (x*.54, y*.44, -.62), (x*.60, y*.50, -.98-(k % 3)*.06)], [(.20, .05), (.20, .05), (.10, .03)], CLOTH if k % 2 else CLOTHD, 6, .026, False)
    I.build("BodyMesh", body)
    hd = empty("Head", body, (0, -.16, 1.02)); I = Ink(2)       # the bell
    I.tube([(0, 0, -.12), (0, 0, -.02), (0, 0, .22), (0, 0, .46), (0, 0, .58)], [.46, .40, .33, .27, .12], IRON, 14, .04, False, cols=[IRON, IRON, shade(IRON, 1.14), IRON, IROND, IROND, IROND])
    for z, q in ((-.03, .415), (.30, .325)): I.stroke([(math.cos(a)*q, math.sin(a)*q, z) for a in [k*math.pi/12-math.pi for k in range(13)]], .03, .002, .05)
    I.stroke([(.10, -.42, -.10), (.05, -.38, .08), (.13, -.33, .22), (.09, -.29, .36)], .034, .006, .6); I.tube([(0, -.10, .60), (0, 0, .74), (0, .10, .60)], [.045]*3, IROND, 6, .024)
    I.mesh([(-.34, -.30, -.125), (.34, -.30, -.125), (.30, -.10, -.22), (-.30, -.10, -.22)], [[0, 1, 2, 3]], INK, hull=0)
    for s in (-1, 1): I.mesh([(s*.06, -.400, .02), (s*.22, -.355, .10), (s*.24, -.345, .01), (s*.10, -.395, -.045)], [[0, 1, 2, 3] if s > 0 else [3, 2, 1, 0]], RED, hull=0, mat="glow"); I.stroke([(s*.03, -.405, .045), (s*.27, -.34, .14)], .035, .002, .3)
    I.build("HeadMesh", hd)
    for s, n in ((-1, "R"), (1, "L")):
        up = empty("Arm"+n, body, (s*.80, 0, .74)); lo = empty("Fore"+n, up, (0, 0, -.62)); hand = empty("Hand"+n, lo, (0, 0, -.60)); I = Ink(10+s)
        I.tube([(0, 0, .1), (0, 0, -.25), (0, 0, -.64)], [.22, .19, .16], MOSS, 8, .038, False, cols=[MOSS, PLATE, MOSS, shade(MOSS, .8)]); I.build("ArmMesh"+n, up); I = Ink(13+s)
        I.tube([(0, 0, .06), (0, 0, -.2), (0, 0, -.50)], [.19, .25, .20], PLATE, 7, .04, False, cols=[PLATE, shade(PLATE, .8), shade(PLATE, 1.1)]); I.chunk((0, -.02, -.84), (.38, .40, .36), shade(PLATE, .95), 60+s, chops=5, chop=.25, tilt=.08, hatch=1, hull=.035); I.build("ForeMesh"+n, lo)
        th = empty("Leg"+n, root, (s*.27, 0, .72)); I = Ink(16+s); I.tube([(0, 0, .12), (0, 0, -.3), (0, 0, -.6)], [.23, .20, .24], MOSS, 8, .038, False, cols=[MOSS, shade(MOSS, .8)]); I.chunk((0, -.08, -.74), (.48, .62, .24), PLATE, 70+s, chops=5, chop=.25, tilt=.05, hatch=1, hull=.035); I.build("LegMesh"+n, th)
    m = empty("Maul", bpy.data.objects["HandR"]); I = Ink(30)  # held along -Y of the hand
    I.tube([(0, .75, 0), (0, -.2, 0), (0, -1.45, 0)], [.06, .065, .07], S("#504234"), 7, .028); I.chunk((0, -1.62, -.52), (.62, .56, 1.04), shade(STONE, .95), 91, chops=7, chop=.24, tilt=.05, hull=.045)
    for z in (-.30, .24): I.quadstrip([(-.33, -1.915, z), (.33, -1.915, z)], .07, GOLD, (0, -1, 0))
    I.build("MaulMesh", m); empty("MaulTip", m, (0, -1.6, 0)); export(os.path.join(OUT, "warden.glb"))

# ---------------------------------------------------------------- the Hollow Harvest
def pumpkin(I, r, col, seed, stem=True, c=(0, 0, 0)):
    """Eight lobes, flat at the poles, inked along the grooves. c is the middle of its foot."""
    q = random.Random(seed); n, m = 24, 8; rz = r*.80; V, F, C = [], [], []
    def at(i, k, out=1.0):
        t = -math.pi/2+math.pi*i/m; a = 2*math.pi*k/n; g = .87 if k % 3 == 0 else 1.0; w = math.cos(t)**.8*r*g*out if 0 < i < m else 0; dip = r*.17*math.exp(-(w/(r*.36))**2)*(1 if i > m/2 else -.6)
        return Vector((c[0]+math.cos(a)*w, c[1]+math.sin(a)*w, c[2]+rz*.94+math.sin(t)*rz-dip))
    for i in range(m+1):
        for k in range(n): V.append(at(i, k))
    for i in range(m):
        for k in range(n):
            a, b, u, v = i*n+k, i*n+(k+1) % n, (i+1)*n+(k+1) % n, (i+1)*n+k; F.append([b, u, v] if i == 0 else [a, b, v] if i == m-1 else [a, b, u, v]); C.append(shade(col, (.62+.42*min(1, i/m*1.5))*(1.0 if k % 3 == 1 else .86)*q.uniform(.95, 1.05)))
    I.mesh(V, F, C, True, .032)
    for k in range(0, n, 3): I.stroke([at(u, k, 1.02) for u in (1.2, 2, 3, 4, 5, 6, 7, 7.6)], .024, .004, .3, .3)
    for _ in range(7): k = q.randrange(8)*3+1.5; u = q.uniform(3, 6.4); I.stroke([at(u, k+q.uniform(-.5, .5), 1.03), at(u+q.uniform(.4, 1.1), k, 1.03)], .012, .003, .5)
    if stem: z = c[2]+rz*1.76; G = S("#5d5a35"); I.tube([(c[0], c[1], z-.04), (c[0]+.01, c[1], z+r*.20), (c[0]+r*.20, c[1]-r*.06, z+r*.42), (c[0]+r*.36, c[1]-r*.10, z+r*.44)], [r*.17, r*.10, r*.075, r*.05], G, 6, .02, False, cols=[shade(G, 1.25), G, shade(G, .7)])
PUMP = [S("#b0602a"), S("#a9822f"), S("#9b8f74")]
def harvest():
    reset(); r = random.Random(8)
    for i, c in enumerate(PUMP): p = empty(f"Pump{i}"); I = Ink(40+i); pumpkin(I, 1.0, c, 50+i); I.build(f"PumpMesh{i}", p)
    # the cinder gourd: a pumpkin that gets up. Body, a carved face that burns, a stem for a fuse, four vines for legs
    g = empty("Gourd"); b = empty("GourdBody", g, (0, 0, 0)); I = Ink(60); pumpkin(I, .44, PUMP[0], 61, False); I.build("GourdMesh", b); fc = empty("Face", b); I = Ink(61); R_ = .455; zc = .44*.80*.94
    def skin(a, z, k=1.0): w = math.cos(math.asin(max(-1, min(1, (z-zc)/(.44*.8)))))**.8*R_*k; return (math.sin(a)*w, -math.cos(a)*w, z)
    for s in (-1, 1):
        q = [skin(s*.20, .40), skin(s*.62, .52), skin(s*.60, .37), skin(s*.34, .34)]; I.mesh(q, [[0, 1, 2, 3] if s < 0 else [3, 2, 1, 0]], (1, .52, .14), hull=0, mat="glow"); I.stroke(q+[q[0]], .024, 0, .02)
    up = [(-.72, .27), (-.5, .235), (-.36, .275), (-.18, .22), (0, .265), (.18, .22), (.36, .275), (.5, .235), (.72, .27)]; lo = [(.5, .15), (.3, .165), (.16, .105), (0, .15), (-.16, .105), (-.3, .165), (-.5, .15)]
    q = [skin(a, z) for a, z in up+lo]; n = len(up); m = [skin(a, z, 1.0) for a, z in [(-.6, .21), (0, .19), (.6, .21)]]; F = []
    I.mesh(q, [[0, 1, 15], [1, 14, 15], [1, 2, 14], [2, 13, 14], [2, 3, 13], [3, 12, 13], [3, 4, 12], [4, 5, 12], [5, 11, 12], [5, 6, 11], [6, 10, 11], [6, 7, 10], [7, 9, 10], [7, 8, 9]], (1, .46, .12), hull=0, mat="glow"); I.stroke(q+[q[0]], .022, 0, .02); I.build("FaceMesh", fc)
    I = Ink(62); G = S("#4e4a2e"); I.tube([(0, 0, .60), (.01, 0, .74), (.08, -.03, .86), (.17, -.05, .88)], [.07, .045, .034, .026], G, 6, .02, False, cols=[shade(G, 1.3), G, shade(G, .7)]); I.build("StemMesh", b); fu = empty("Fuse", b, (.18, -.05, .88)); I = Ink(63); I.ball((0, 0, 0), .06, (1, .72, .26), 7, 5, .012, mat="glow"); I.build("FuseMesh", fu)
    for k, (n_, a) in enumerate((("FR", -2.3), ("FL", -.84), ("BR", 2.3), ("BL", .84))):
        l = empty("Vine"+n_, g, (math.cos(a)*.24, math.sin(a)*.24, .22)); l.rotation_euler = (0, 0, a); I = Ink(64+k); I.tube([(0, 0, 0), (.20, 0, .16), (.36, 0, .06), (.42, 0, -.13), (.50, 0, -.215)], [.055, .05, .042, .034, .012], G, 6, .018, True, cols=[shade(G, 1.3), G, shade(G, .7), G]); I.spike((.24, 0, .15), (.30, .05, .27), .025, G, n=4, hull=.01); I.spike((.40, 0, -.02), (.50, -.04, .05), .022, G, n=4, hull=.01); I.build("VineMesh"+n_, l)
    # the hollow archer: a scarecrow on its post. Arms are modelled straight out, as it hangs when it sleeps. Faces -Y
    COAT, COATD, HAY, HAT, BN = S("#5f5136"), S("#443a28"), S("#a98a45"), S("#3a2e27"), S("#b3a78c"); s = empty("Straw"); I = Ink(70); I.tube([(0, 0, -.1), (.02, 0, .5), (0, 0, 1.05)], [.075, .065, .06], S("#6f5a45"), 6, .026, False, cols=[S("#8b7353"), S("#6f5a45"), S("#4a3b2e")]); I.build("PostMesh", s)
    b = empty("StrawBody", s, (0, 0, .92)); I = Ink(71); I.tube([(0, 0, -.12), (0, 0, .05), (0, 0, .34), (0, 0, .56), (0, 0, .64)], [(.17, .14), (.22, .17), (.25, .18), (.19, .15), (.10, .10)], COAT, 9, .03, False, cols=[COAT, COATD, COAT, COATD, COATD])
    for k in range(9): a = k*.70; x, y = math.cos(a), math.sin(a); I.tube([(x*.17, y*.14, -.02), (x*.25, y*.21, -.24), (x*.27+r.uniform(-.05, .05), y*.23, -.48-r.uniform(0, .16))], [(.10, .022), (.085, .02), (.012, .008)], COAT if k % 2 else COATD, 5, .02, False)
    for k in range(16): a = r.uniform(0, 6.28); z = r.choice((-.1, .58)); x, y = math.cos(a)*.15, math.sin(a)*.13; I.spike((x, y, z), (x*2.0, y*2.0, z+r.uniform(-.22, .05)), .022, HAY, n=3, hull=.010, cols=[HAY, shade(HAY, .7)])
    I.stroke([(-.2, -.15, .14), (0, -.20, .10), (.2, -.15, .15)], .05, .003, .1, color=hexc("#8f7a55")); I.stroke([(.02, -.195, .52), (.05, -.20, .3), (.03, -.20, .12)], .02, .004, .4); I.build("StrawMesh", b)
    h = empty("StrawHead", b, (0, -.02, .66)); I = Ink(72); I.ball((0, 0, .13), (.15, .16, .15), BN, 9, 6, .024)            # a raven's skull under a torn hat
    I.tube([(0, -.10, .13), (0, -.27, .10), (0, -.44, .02), (0, -.52, -.06)], [(.095, .075), (.07, .055), (.036, .032), (.008, .008)], BN, 7, .022, False, cols=[shade(BN, .7), BN, shade(BN, 1.12), shade(BN, 1.12), BN, shade(BN, .65)]); I.stroke([(-.07, -.2, .075), (-.05, -.34, .04), (0, -.49, -.045)], .014, .002, .3); I.stroke([(.07, -.2, .075), (.05, -.34, .04), (0, -.49, -.045)], .014, .002, .3)
    for q in (-1, 1): I.ball((q*.10, -.105, .155), (.046, .035, .046), INK, 7, 5, 0); I.ball((q*.112, -.135, .155), .022, (1, .55, .16), 6, 4, 0, mat="glow")
    I.tube([(0, 0, .20), (0, .01, .235), (0, .01, .25)], [(.40, .37), (.39, .36), (.20, .19)], HAT, 11, .026, False, cols=[HAT, shade(HAT, .8), HAT, shade(HAT, 1.2), HAT, HAT, shade(HAT, .7)]); I.tube([(0, .01, .24), (.01, .03, .42), (.07, .10, .56), (.16, .17, .58)], [.20, .13, .07, .015], HAT, 8, .026, False, cols=[HAT, shade(HAT, 1.2), HAT, shade(HAT, .75)])
    I.stroke([(-.19, -.05, .275), (0, -.19, .27), (.19, -.05, .275)], .035, .002, .1, color=hexc("#7e2b30")); I.build("HeadMesh", h)
    for q, n_ in ((-1, "R"), (1, "L")):
        a = empty("SArm"+n_, b, (q*.19, 0, .50)); f = empty("SFore"+n_, a, (q*.32, 0, 0)); I = Ink(74+q); I.tube([(-q*.04, 0, 0), (q*.16, 0, .01), (q*.33, 0, 0)], [(.085, .10), (.085, .095), (.075, .085)], COAT, 7, .024, False, cols=[COAT, COAT, COATD, COATD])
        for k in range(3): x = q*(.08+.1*k); I.tube([(x, .02, -.06), (x+q*.01, .02, -.2-r.uniform(0, .12))], [(.05, .012), (.01, .006)], COATD, 4, .014, False)
        I.build("SArmMesh"+n_, a); I = Ink(76+q); I.tube([(-q*.02, 0, 0), (q*.17, 0, 0), (q*.27, 0, 0)], [(.075, .085), (.08, .09), (.10, .10)], COAT, 7, .024, False, cols=[COATD, COAT, COATD])
        for k in range(7): I.spike((q*.25, 0, 0), (q*r.uniform(.40, .50), r.uniform(-.11, .11), r.uniform(-.13, .09)), .022, HAY, n=3, hull=.010, cols=[HAY, shade(HAY, .7)])
        I.build("SForeMesh"+n_, f)
    w = empty("Bow", bpy.data.objects["SForeL"], (.36, 0, 0)); I = Ink(80)       # held upright at the end of the left arm, belly towards +x
    I.tube([(-.20, 0, .62), (-.03, 0, .44), (.06, 0, .16), (.05, 0, 0), (.06, 0, -.16), (-.03, 0, -.44), (-.20, 0, -.62)], [.012, .026, .034, .038, .034, .026, .012], S("#6f5a45"), 6, .018, True, cols=[S("#8b7353"), S("#6f5a45"), S("#4a3b2e")]); I.build("BowMesh", w)
    # the sails: hub at the middle, facing -Y
    s = empty("Sails"); I = Ink(90); W, WL, CV = S("#6f5a45"), S("#8b7353"), S("#8d7d60"); I.tube([(0, .12, 0), (0, -.24, 0)], [.26, .22], W, 8, .03, False)
    for k in range(4):
        X = Matrix.Rotation(k*math.pi/2+.2, 4, 'Y'); P_ = lambda x, z, y=-.10: X @ Vector((x, y, z)); L = 3.45
        I.tube([P_(0, .1), P_(0, 1.8), P_(0, L)], [.075, .06, .045], W, 6, .026, False, cols=[WL, W, S("#4a3b2e")])
        I.tube([P_(.86, .9), P_(.88, 2.2), P_(.84, L-.05)], [.032]*3, W, 5, .018, False); m = 9
        for j in range(m+1):
            if r.random() < .12: continue
            z = .9+(L-.95)*j/m; e = 1 if r.random() < .8 else r.uniform(.4, .8); I.tube([P_(-.05, z), P_(.9*e, z+r.uniform(-.04, .04))], [.024, .02], WL, 4, .014, False)
        for j in range(4):                              # canvas, torn
            if r.random() < .22: continue
            z0 = .95+j*.62; z1 = z0+.60; e0, e1 = r.uniform(.55, .86), r.uniform(.55, .86); q = [P_(.03, z0, -.13), P_(e0*.5, z0+r.uniform(-.02, .10), -.15), P_(e0, z0+r.uniform(0, .2), -.13), P_((e0+e1)/2-r.uniform(.05, .2), (z0+z1)/2, -.15), P_(e1, z1, -.13), P_(.03, z1, -.13)]; c = shade(CV, r.uniform(.8, 1.05)); I.mesh(q, [[0, 1, 2, 3, 4, 5]], c, hull=0); I.mesh([v+Vector((0, .012, 0)) for v in q], [[5, 4, 3, 2, 1, 0]], shade(c, .6), hull=0); I.stroke(q+[q[0]], .024, .004, .05)
    I.build("SailsMesh", s); export(os.path.join(OUT, "harvest_props.glb"))
def people():
    """Those who stood by the lamps, as the light remembers them. Simple shapes: the echo shader does the rest. All face -Y, a grown man is about 1.6 high."""
    reset(); L, M_, D, B = (.95,)*3, (.66,)*3, (.40,)*3, (1.6, 1.5, 1.2)
    def person(n, h=1.55, w=1.0, lean=0.0, head="hood", R=((-.28, -.06, .98), (-.24, -.16, .72)), Lf=((.28, -.06, .98), (.24, -.16, .72)), kneel=False, seed=1, back=0.0):
        e = empty(n); I = Ink(seed); k = h/1.55; y = lambda z: -lean*(z/h)**1.6*.55-back; col = [M_, L, M_, D, M_, D, D, D, M_]; V = lambda p: (p[0]*k, p[1]*k+y(p[2]*k), p[2]*k)
        if kneel: I.tube([(0, .10, .02), (0, .06, .20), (0, y(.42*k), .42*k), (0, y(.86*k), .86*k), (0, y(1.0*k), 1.0*k)], [(.36, .42), (.32, .36), (.21*w, .19), (.25*w, .16), (.10, .09)], M_, 9, .03, False, cols=col)
        else: I.tube([(0, 0, .02), (0, y(.4*k), .4*k), (0, y(.8*k), .8*k), (0, y(1.14*k), 1.14*k), (0, y(1.28*k), 1.28*k)], [(.34*w, .30), (.27*w, .23), (.21*w, .17), (.26*w, .16), (.10, .09)], M_, 9, .03, False, cols=col)
        z = (1.12 if kneel else 1.40)*k; yy = y(z)-.02*k; I.ball((0, yy, z), (.125*k, .135*k, .145*k), L, 9, 7, .026)
        if head == "hood": I.tube([(0, yy+.05, z-.16*k), (0, yy+.05, z), (0, yy+.03, z+.13*k), (0, yy-.05, z+.19*k)], [(.18*k, .15*k), (.175*k, .165*k), (.12*k, .12*k), (.02, .02)], M_, 9, .026, False, cols=[M_, D, M_, D, D, D, M_, D, M_])
        if head == "hat": I.tube([(0, yy, z+.07*k), (0, yy, z+.10*k)], [.27*k, .25*k], D, 12, .024, False); I.tube([(0, yy, z+.09*k), (0, yy+.01, z+.24*k)], [.14*k, .10*k], M_, 9, .024, False, cols=[M_, D, M_])
        if head == "helm": I.tube([(0, yy, z+.02*k), (0, yy, z+.05*k)], [.21*k, .19*k], D, 12, .024, False); I.tube([(0, yy, z+.04*k), (0, yy, z+.17*k), (0, yy, z+.23*k)], [.155*k, .12*k, .03*k], M_, 9, .024, False, cols=[M_, L, D])
        if head == "beard": I.tube([(0, yy-.09*k, z-.03*k), (0, yy-.15*k, z-.16*k), (0, yy-.13*k, z-.32*k)], [(.10*k, .06*k), (.09*k, .05*k), .015], L, 7, .022, False); I.tube([(0, yy+.02, z+.07*k), (0, yy+.03, z+.16*k)], [.14*k, .07*k], D, 8, .02, False)
        if head == "hair":
            for q in range(13): a = q*2.4; b = .3+.6*(q/13); d = Vector((math.cos(a)*math.cos(b), math.sin(a)*math.cos(b)+.15, math.sin(b)+.1)); I.spike(Vector((0, yy, z+.02))+d*.08, Vector((0, yy, z+.02))+d*.29*k, .07*k, L, n=4, hull=.02, cols=[L, M_])
        sh = .92 if kneel else 1.16
        for s, A in ((-1, R), (1, Lf)):
            if A: p = [(s*.20*w, 0, sh-.02), *A]; q = [V(v) for v in p]; I.tube(q, [.085*k, .075*k, .055*k], M_, 7, .024, False, cols=[M_, L, D, D]); I.ball(q[-1], .055*k, L, 6, 5, .018)
        return e, I, V
    def lamp_(I, c, s=1.0): x, y, z = c; I.tube([(x, y, z), (x, y, z+.05*s)], [.02*s, .10*s], D, 6, .016, False); I.tube([(x, y, z-.20*s), (x, y, z)], [.085*s, .095*s], B, 6, .012, False); I.tube([(x, y, z-.25*s), (x, y, z-.20*s)], [.07*s, .10*s], D, 6, .016, False)
    def done(n, I): I.build(n+"Mesh", bpy.data.objects[n])
    e, I, V = person("Child", .95, .9, .25, "hair", ((-.26, -.30, .62), (-.05, -.44, .55)), ((.26, -.30, .62), (.05, -.44, .55)), True, 3); I.tube([(-.10, -.10, .16), (-.10, -.40, .34), (-.09, -.46, .02)], [.09, .08, .06], M_, 6, .022, False); I.tube([(.10, -.10, .16), (.10, -.40, .34), (.09, -.46, .02)], [.09, .08, .06], M_, 6, .022, False); done("Child", I)
    e, I, V = person("Toll", 1.6, 1.15, 0, "hat", ((-.34, -.30, 1.12), (-.24, -.62, 1.30)), ((.32, 0, .92), (.22, -.12, .74)), seed=5); I.ball(V((-.24, -.66, 1.34)), (.05, .03, .09), L, 6, 5, .016); I.tube([V((.22, -.14, .60)), V((.22, -.12, .86))], [.05, .05], L, 6, .02); done("Toll", I)
    e, I, V = person("Sentry", 1.62, 1.1, 0, "helm", ((-.36, -.10, 1.0), (-.36, -.26, 1.12)), ((.30, .02, .92), (.26, -.04, .68)), seed=7); I.tube([(-.38, -.28, .02), (-.38, -.28, 2.1)], [.024, .022], M_, 6, .018); I.spike((-.38, -.28, 2.08), (-.38, -.28, 2.42), .06, L, n=4, hull=.02); done("Sentry", I)
    e, I, V = person("Mourner", 1.55, 1, .75, "hood", ((-.24, -.18, .60), (-.06, -.30, .44)), ((.24, -.18, .60), (.06, -.30, .44)), True, 9); p = V((0, -.36, .40)); lamp_(I, p, .9); done("Mourner", I)
    e, I, V = person("Peddler", 1.5, 1.2, .15, "hat", ((-.34, -.12, .90), (-.30, -.36, .84)), ((.36, -.30, 1.14), (.34, -.52, 1.42)), seed=11); I.chunk((-.06, -.40, .78), (.74, .34, .07), M_, 4, chops=0, tilt=0, ink=0.001, hatch=0, cracks=0)
    for k in range(6): I.tube([(-.34+.11*k, -.42+.08*(k % 2), .85), (-.34+.11*k, -.42+.08*(k % 2), 1.0)], [.026, .022], B if k % 3 == 0 else L, 5, .012)
    p = V((.34, -.54, 1.46)); I.tube([p, (p[0], p[1], p[2]+.16)], [.028, .022], B, 5, .014); done("Peddler", I)
    e, I, V = person("Wright", 1.42, 1.05, .55, "beard", ((-.32, -.26, 1.02), (-.12, -.50, 1.18)), ((.32, -.26, 1.02), (.12, -.50, 1.18)), seed=13); p = V((0, -.54, 1.16)); lamp_(I, p, 1.25); done("Wright", I)
    e, I, V = person("Lighter", 1.62, 1.0, .12, "hood", ((-.42, -.10, 1.10), (-.52, -.10, 1.34)), ((.42, -.10, 1.10), (.52, -.10, 1.34)), seed=15); I.tube([(-1.0, .02, 1.30), (-.5, 0, 1.38), (0, .06, 1.40), (.5, 0, 1.38), (1.0, .02, 1.30)], [.03, .036, .04, .036, .03], M_, 6, .02)
    for s in (-1, 1):
        for q in (.62, .94): I.tube([(s*q, .01, 1.33), (s*q, 0, 1.02 if q > .8 else .86)], [.008]*2, D, 4, .010); lamp_(I, (s*q, 0, .98 if q > .8 else .82), 1.05)
    done("Lighter", I)
    e, I, V = person("Scribe", 1.5, .95, .35, "hood", ((-.26, -.32, 1.0), (-.12, -.58, 1.22)), ((.28, -.14, .70), (.20, -.44, .72)), True, 17); p = V((-.12, -.58, 1.22)); I.spike(p, (p[0]+.03, p[1]-.10, p[2]+.12), .022, L, n=4, hull=.012); done("Scribe", I)
    e, I, V = person("Lookout", 1.58, 1, .35, "hood", ((-.36, -.20, 1.28), (-.12, -.22, 1.50)), ((.30, -.24, .90), (.28, -.44, .84)), seed=19); done("Lookout", I)
    e, I, V = person("Knocker", 1.56, 1, .45, "hood", ((-.34, -.30, 1.40), (-.24, -.50, 1.62)), ((.32, -.30, 1.10), (.20, -.52, 1.22)), seed=21); done("Knocker", I)
    e, I, V = person("Wife", 1.5, 1.05, .1, "hood", ((-.30, -.16, .96), (-.10, -.34, .98)), ((.30, -.16, .96), (.10, -.34, .98)), seed=23); I.ball(V((0, -.38, .96)), (.15, .13, .08), M_, 8, 5, .02); done("Wife", I)
    e, I, V = person("You", 1.5, .95, 0, "hair", ((-.30, .02, .92), (-.32, -.06, .66)), ((.30, -.08, .96), (.36, -.24, .84)), seed=25); p = V((.36, -.26, .80)); lamp_(I, p, 1.1); I.tube([(-.05, .10, 1.24), (.20, .34, 1.10), (.42, .62, 1.06), (.70, .84, .92)], [(.16, .05), (.15, .04), (.13, .035), (.02, .01)], D, 6, .024, False); done("You", I)
    e, I, V = person("Keeper", 1.75, 1.35, .3, "beard", ((-.40, -.08, .98), (-.34, -.24, .74)), ((.38, -.12, 1.0), (.18, -.34, 1.06)), seed=27); I.tube([(-.36, -.28, .06), (-.36, -.28, .92)], [.03, .028], M_, 6, .02); I.chunk((-.36, -.28, .0), (.40, .20, .22), D, 9, chops=2, chop=.1, tilt=.02, ink=.001, hatch=0, cracks=0); done("Keeper", I)
    e, I, V = person("Reaper", 1.6, 1.05, .2, "hat", ((-.32, -.22, .98), (-.10, -.44, .92)), ((.32, -.22, 1.06), (.26, -.46, 1.24)), seed=29); I.tube([(-.62, -.50, .25), (-.10, -.48, .92), (.42, -.44, 1.62)], [.022]*3, M_, 6, .016); I.tube([(.42, -.44, 1.62), (.12, -.62, 1.86), (-.34, -.70, 1.84)], [(.05, .016), (.045, .014), (.006, .004)], L, 5, .016, False); done("Reaper", I)
    e, I, V = person("Stuffer", 1.5, 1.1, .25, "beard", ((-.32, -.30, 1.1), (-.18, -.52, 1.26)), ((.32, -.30, 1.1), (.18, -.52, 1.26)), seed=31); p = V((0, -.56, 1.26)); I.tube([(0, p[1], p[2]), (0, p[1], p[2]+.03)], [.26, .24], D, 11, .022, False); I.tube([(0, p[1], p[2]+.02), (.05, p[1], p[2]+.24)], [.13, .05], M_, 8, .022, False); done("Stuffer", I)
    e, I, V = person("Girl", 1.15, .95, 0, "hair", ((-.30, -.36, 1.16), (-.26, -.68, 1.24)), ((.28, 0, .92), (.24, -.08, .70)), seed=33); done("Girl", I)
    export(os.path.join(OUT, "people.glb"))

def guard():
    """The Hollow Guard: a dead watchman behind a tall shield. Faces -Y, about 1.75 high; the shield is on its left arm, the spear in its right."""
    reset(); IRN, IRD, IRL, TAB, TABD, WD, WDD, EM = S("#5b5650"), S("#38342f"), S("#7d766a"), S("#5c2e2d"), S("#3b2020"), S("#5f4c3b"), S("#40332a"), S("#a89d86"); r = random.Random(6)
    g = empty("Guard"); b = empty("GBody", g, (0, 0, .74)); I = Ink(1); I.tube([(0, 0, -.14), (0, 0, .08), (0, -.01, .34), (0, 0, .54), (0, .01, .64)], [(.21, .17), (.22, .18), (.28, .21), (.26, .18), (.12, .11)], IRN, 10, .034, False, cols=[IRN, IRL, IRN, IRD, IRN, IRD, IRD, IRD, IRD, IRN])
    for k in range(9): a = -math.pi/2+(k-4)*.64; x, y = math.cos(a), math.sin(a); I.tube([(x*.20, y*.17, -.04), (x*.28, y*.23, -.26), (x*.31, y*.26, -.46-(k % 3)*.05)], [(.10, .03), (.10, .028), (.04, .014)], TAB if k % 2 else TABD, 5, .022, False)
    I.tube([(0, -.205, .44), (.01, -.225, .16), (0, -.25, -.20), (.02, -.27, -.44)], [(.12, .018), (.12, .018), (.13, .02), (.03, .01)], TAB, 6, .022, False, cols=[TAB, TABD, TAB]); I.stroke([(-.05, -.25, .30), (.05, -.25, .24)], .03, .004, .4, color=EM)
    for s in (-1, 1): I.chunk((s*.30, 0, .40), (.24, .30, .20), IRN, 20+s, chops=4, chop=.25, tilt=.08, yaw=s*.2, hatch=1, cracks=.4, hull=.03)
    I.build("GBodyMesh", b); h = empty("GHead", b, (0, -.03, .66)); I = Ink(2); I.ball((0, .0, .13), (.13, .14, .15), hexc("#1b1715"), 9, 6, .02)
    I.tube([(0, 0, .16), (0, 0, .20)], [.255, .235], IRD, 13, .026, False, cols=[IRN, IRD, IRL, IRN]); I.tube([(0, 0, .19), (0, 0, .31), (0, 0, .40), (0, 0, .44)], [.185, .165, .09, .02], IRN, 10, .026, False, cols=[IRN, IRL, IRN, IRD, IRN]); I.stroke([(-.05, -.18, .22), (-.02, -.165, .30), (-.06, -.13, .37)], .022, .006, .5)
    I.tube([(0, .06, .15), (0, .05, -.02), (0, .02, -.10)], [(.17, .13), (.19, .16), (.22, .18)], IRD, 9, .024, False, cols=[IRD, IRN, IRD])
    for s in (-1, 1): I.mesh([(s*.025, -.142, .115), (s*.092, -.118, .140), (s*.096, -.112, .105), (s*.040, -.140, .090)], [[0, 1, 2, 3] if s > 0 else [3, 2, 1, 0]], RED, hull=0, mat="glow")
    I.build("GHeadMesh", h)
    for s, n in ((-1, "R"), (1, "L")):
        a = empty("GArm"+n, b, (s*.30, 0, .46)); f = empty("GFore"+n, a, (0, 0, -.27)); I = Ink(5+s); I.tube([(0, 0, .04), (0, 0, -.14), (0, 0, -.28)], [.085, .08, .07], IRD, 7, .024, False, cols=[IRD, IRN, IRD]); I.build("GArmMesh"+n, a); I = Ink(7+s); I.tube([(0, 0, .02), (0, 0, -.12), (0, 0, -.25)], [.075, .088, .065], IRN, 7, .024, False, cols=[IRN, IRL, IRD]); I.ball((0, 0, -.28), .07, IRD, 7, 5, .02); I.build("GForeMesh"+n, f)
        l = empty("GLeg"+n, g, (s*.12, 0, .62)); I = Ink(10+s); I.tube([(0, 0, .04), (0, -.01, -.28), (0, .01, -.52)], [.10, .085, .075], IRD, 7, .026, False, cols=[IRD, IRN, IRD]); I.chunk((0, -.05, -.62), (.17, .28, .12), IRD, 31+s, chops=3, chop=.2, tilt=.03, hatch=0, cracks=0, hull=.024); I.build("GLegMesh"+n, l)
    sp = empty("Spear", bpy.data.objects["GForeR"], (0, 0, -.28)); I = Ink(14)            # along -Y from the hand
    I.tube([(0, .85, 0), (0, 0, 0), (0, -1.10, 0)], [.022, .026, .024], WD, 6, .020, False, cols=[S("#7d6750"), WD, WDD]); I.tube([(0, -1.05, 0), (0, -1.18, 0), (0, -1.30, 0), (0, -1.62, 0)], [(.035, .035), (.03, .03), (.085, .022), (.004, .004)], IRL, 6, .022, False, cols=[IRL, IRN, IRL]); I.tube([(0, -.96, .0), (.02, -.92, -.13), (.05, -.80, -.24)], [(.05, .012), (.05, .012), (.01, .006)], TAB, 5, .014, False); I.build("SpearMesh", sp)
    sd = empty("Tower", bpy.data.objects["GForeL"], (0, -.10, -.22)); I = Ink(15)           # its face looks along -Y
    P = [(-.33, .50), (-.12, .58), (.12, .58), (.33, .50), (.35, .05), (.27, -.42), (0, -.66), (-.27, -.42), (-.35, .05)]; n = len(P); bow = lambda x: -.13*(1-(x/.36)**2)
    V = [(x, bow(x), z) for x, z in P]+[(x, bow(x)+.07, z) for x, z in P]+[(0, -.15, .06), (0, -.05, .06)]; I.mesh(V, [[k, (k+1) % n, 2*n] for k in range(n)][::1]+[[n+(k+1) % n, n+k, 2*n+1] for k in range(n)]+[[k, n+k, n+(k+1) % n, (k+1) % n] for k in range(n)], [shade(WD, 1.08 if k in (0, 1, 7, 8) else .86) for k in range(n)]+[WDD]*(2*n), hull=.04)
    rim = [(x*.93, bow(x*.93)-.022, z*.94) for x, z in P]; I.stroke(rim+[rim[0]], .055, .003, .02, color=IRL); I.stroke([(x*.80, bow(x*.8)-.026, z*.83) for x, z in P+[P[0]]], .016, .004, .05)
    for x in (-.16, 0, .16): I.stroke([(x, bow(x)-.03, .46), (x, bow(x)-.034, .06), (x*.8, bow(x)-.03, -.42)], .014, .004, .2, gap=.08)
    I.tube([(0, -.155, .22), (0, -.155, .14), (0, -.16, .00), (0, -.155, -.05)], [(.045, .02), (.09, .025), (.125, .03), (.14, .02)], EM, 8, .016, False); I.stroke([(0, -.19, -.07), (0, -.19, -.13)], .05, 0, .3, color=EM)          # a bell on it
    I.stroke([(.10, -.16, .40), (.18, -.15, .24), (.13, -.16, .12)], .022, .008, .5); I.stroke([(-.22, -.12, -.12), (-.10, -.15, -.24), (-.14, -.13, -.36)], .020, .008, .5); I.build("TowerMesh", sd); export(os.path.join(OUT, "guard.glb"))
props(); people(); guard(); warden(); harvest(); print("OK props")
