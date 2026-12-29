"""Things that act: the thorn gate, the spitting bloom, shrine, brazier, heart, and the Bell Warden.
python art/blender/build_props.py   -> assets/models/props.glb, warden.glb"""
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
props(); warden(); print("OK props")
