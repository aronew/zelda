import sys, os, math, random
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from inkkit import *
OUT = os.path.join(HERE, "../../assets/models")
# Characters face -Y here (= +Z in Godot). Each joint is a node; Godot animates the joints.
SKIN, HAIR, HAIRD = hexc("#d9b08c"), hexc("#efe6d0"), hexc("#d2c7b2")
CAPE, CAPED = hexc("#8a3036"), hexc("#5e2229"); TUNIC, TUNICD = hexc("#4a5560"), hexc("#333b45"); PANTS = hexc("#33343c"); BOOT = hexc("#4a3528")
LEATHER, BRONZE, STEEL = hexc("#6d4a31"), hexc("#a47a45"), hexc("#e4e6e2")
def hero():
    reset(); root = empty("Hero"); hips = empty("Hips", root, (0, 0, .74)); torso = empty("Torso", hips, (0, 0, .06)); head = empty("Head", torso, (0, 0, .50))
    I = Ink(1)
    I.tube([(0, 0, -.12), (0, 0, .02), (0, 0, .12)], [(.19, .14), (.18, .135), (.165, .12)], PANTS, 10)
    I.tube([(0, 0, -.30), (0, 0, -.14), (0, 0, .06)], [(.265, .215), (.225, .175), (.175, .13)], TUNICD, 10, cols=[TUNICD, TUNIC, TUNICD, TUNICD, TUNIC])
    I.tube([(0, 0, .02), (0, 0, .09)], [(.19, .145)]*2, LEATHER, 10); I.ball((0, -.15, .055), (.045, .02, .04), BRONZE, 6, 4, .012); I.build("HipsMesh", hips)
    I = Ink(2)
    I.tube([(0, 0, 0), (0, -.01, .16), (0, 0, .34), (0, 0, .46)], [(.165, .12), (.19, .14), (.215, .145), (.10, .09)], TUNIC, 10, cols=[TUNIC, TUNIC, TUNICD, TUNICD, TUNIC])
    I.stroke([(-.16, -.13, .38), (0, -.165, .2), (.13, -.13, .06)], .03, .004, .1, color=LEATHER)
    # wrapped scarf / cape collar
    I.tube([(0, .0, .31), (0, 0, .39), (0, .01, .475), (0, .015, .53)], [(.265, .20), (.27, .205), (.215, .18), (.15, .135)], CAPE, 11, .03, cols=[CAPE, CAPE, CAPED, CAPE, CAPED])
    for a in (-2.3, -1.2, -.4): I.stroke([(math.cos(a)*.275, math.sin(a)*.21, .35), (math.cos(a+.35)*.25, math.sin(a+.35)*.2, .44), (math.cos(a+.6)*.19, math.sin(a+.6)*.17, .51)], .014, .004, .6)
    I.build("TorsoMesh", torso)
    I = Ink(3)
    I.ball((0, -.005, .17), (.185, .18, .20), SKIN, 12, 8, .026)
    I.ball((0, .035, .215), (.215, .205, .205), HAIR, 12, 8, .028)
    for x in (-.072, .072):      # eyes and brows
        I.mesh([(x-.026, -.196, .125), (x+.026, -.196, .125), (x+.026, -.194, .185), (x-.026, -.194, .185)], [[0, 1, 2, 3]], INK, hull=0)
        I.stroke([(x-.045, -.200, .215-.012*(x > 0)), (x+.045, -.200, .215-.012*(x < 0))], .02, 0, .3)
    r = random.Random(4)
    # swept spikes: (azimuth, elevation, length)
    locks = [(-90, 34, .17), (-52, 30, .20), (-128, 30, .20), (-10, 24, .24), (190, 24, .24), (-70, 66, .26), (-125, 62, .26), (0, 52, .30), (180, 52, .30),
             (40, 30, .34), (90, 40, .38), (140, 30, .34), (62, 2, .30), (118, 2, .30), (90, 74, .30), (22, 0, .24), (158, 0, .24)]
    for i, (az, el, L) in enumerate(locks):
        a, e = math.radians(az), math.radians(el); d = Vector((math.cos(a)*math.cos(e), math.sin(a)*math.cos(e), math.sin(e)))
        c = Vector((0, .03, .22)); b = c+Vector((d.x*.165, d.y*.16, d.z*.165)); front = az < -20 and az > -160
        sweep = Vector((r.uniform(-.05, .05), .10, -.12 if front else -.05)) if el < 45 else Vector((r.uniform(-.08, .08), .16, .02))
        tip = b+d*L*(.62 if front else .8)+sweep*(1 if not front else .7)
        I.spike(b, tip, .145, HAIR, d*.06, 6, .015, .55, True, cols=[HAIR, HAIR, HAIR, HAIRD, HAIRD])
    I.ball((.185, 0, .15), (.03, .04, .055), SKIN, 6, 5, .012); I.ball((-.185, 0, .15), (.03, .04, .055), SKIN, 6, 5, .012)
    I.build("HeadMesh", head)
    for s, n in ((-1, "R"), (1, "L")):      # facing -Y, the right hand is at -X
        up = empty("Arm"+n, torso, (s*.225, 0, .36)); lo = empty("Fore"+n, up, (0, 0, -.225)); hand = empty("Hand"+n, lo, (0, 0, -.22))
        I = Ink(10+s); I.tube([(0, 0, .04), (0, 0, -.10), (0, 0, -.235)], [.082, .074, .06], TUNIC, 8, cols=[TUNIC, TUNICD, TUNIC, TUNIC]); I.build("ArmMesh"+n, up)
        I = Ink(12+s); I.tube([(0, 0, .02), (0, 0, -.06), (0, 0, -.17)], [.062, .066, .052], LEATHER, 8); I.stroke([(-.06, -.045, -.05), (.06, -.045, -.07)], .012, .002, .3); I.stroke([(-.055, -.045, -.12), (.055, -.045, -.13)], .012, .002, .3); I.ball((0, 0, -.22), .064, SKIN, 8, 6, .02); I.build("ForeMesh"+n, lo)
        th = empty("Leg"+n, hips, (s*.105, 0, -.06)); sh = empty("Shin"+n, th, (0, 0, -.32))
        I = Ink(14+s); I.tube([(0, 0, .05), (0, 0, -.14), (0, 0, -.33)], [.105, .092, .07], PANTS, 8); I.build("LegMesh"+n, th)
        I = Ink(16+s); I.tube([(0, 0, .03), (0, 0, -.05)], [.07, .066], PANTS, 8); I.tube([(0, 0, -.04), (0, 0, -.09), (0, .0, -.28)], [.088, .078, .066], BOOT, 8, cols=[BOOT, shade(BOOT, .75), BOOT, BOOT])
        I.tube([(0, .07, -.315), (0, -.03, -.305), (0, -.17, -.325)], [(.066, .05), (.075, .058), (.05, .035)], BOOT, 8); I.build("ShinMesh"+n, sh)
    # sword points along -Z of the hand's local frame when the arm hangs; Godot turns the wrist
    hr = bpy.data.objects["HandR"]; sw = empty("Sword", hr); I = Ink(30)
    I.tube([(0, .11, 0), (0, -.09, 0)], [.024, .024], LEATHER, 6, .016); I.ball((0, .135, 0), .036, BRONZE, 6, 5, .014)
    I.tube([(-.15, -.10, 0), (0, -.085, 0), (.15, -.10, 0)], [.024, .034, .024], BRONZE, 6, .018)
    V = [(-.052, -.12, 0), (0, -.12, .017), (.052, -.12, 0), (0, -.12, -.017), (-.048, -.84, 0), (0, -.84, .015), (.048, -.84, 0), (0, -.84, -.015), (0, -1.0, 0)]
    dk = hexc("#a9b0b2"); I.mesh(V, [[0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0], [4, 8, 5], [5, 8, 6], [6, 8, 7], [7, 8, 4], [0, 1, 2, 3]], [STEEL, dk, STEEL, dk, STEEL, dk, STEEL, dk, dk], hull=.02)
    empty("SwordTip", sw, (0, -1.0, 0)); empty("SwordBase", sw, (0, -.15, 0)); I.build("SwordMesh", sw)
    sd = empty("Shield", root); I = Ink(31)   # disc facing -Y
    def disc(y0, y1, r0, r1, col, hull): I.tube([(0, y0, 0), (0, y1, 0)], [r0, r1], col, 18, hull, False)
    disc(.02, -.02, .29, .29, hexc("#6f5230"), .026); disc(-.015, -.035, .245, .235, hexc("#94713f"), 0); disc(-.03, -.055, .10, .085, hexc("#7a5a34"), .012); disc(-.05, -.085, .055, .03, BRONZE, .012)
    def circ(r, y, w): I.stroke([(math.cos(a)*r, y, math.sin(a)*r) for a in [k*math.pi/12 for k in range(25)]], w, .001, .01, .05)
    circ(.245, -.04, .015); circ(.10, -.06, .012)
    for k in range(4): a = k*math.pi/2+.5; I.stroke([(math.cos(a)*.12, -.045, math.sin(a)*.12), (math.cos(a)*.235, -.045, math.sin(a)*.235)], .012, .002, .1)
    I.build("ShieldMesh", sd)
    ln = empty("Lantern", hips, (.27, .06, -.02)); I = Ink(32); IR = hexc("#5a4a3a")
    I.tube([(0, 0, 0), (0, 0, -.06)], [.012, .012], INK, 5, 0); I.tube([(0, 0, -.055), (0, 0, -.12)], [.03, .098], IR, 6, .016, False); I.tube([(0, 0, -.12), (0, 0, -.27)], [.072, .072], (1.0, .66, .20), 6, 0, False, mat="glow")
    I.tube([(0, 0, -.27), (0, 0, -.31)], [.094, .085], IR, 6, .016, False)
    for k in range(6): a = 2*math.pi*(k+.5)/6; I.tube([(math.cos(a)*.08, math.sin(a)*.08, -.11), (math.cos(a)*.08, math.sin(a)*.08, -.28)], [.012, .012], INK, 4, 0)
    I.build("LanternMesh", ln); export(os.path.join(OUT, "hero.glb"))

def beast():
    reset(); FUR, FURD, FURL, BONE = hexc("#5a4c50"), hexc("#3d3338"), hexc("#75646a"), hexc("#cfc3a6"); root = empty("Beast"); body = empty("Body", root, (0, 0, .50)); fur = [FURL, FUR, FURD, FURD, FUR]
    I = Ink(1); I.tube([(0, .50, .02), (0, .34, .05), (0, .08, .04), (0, -.18, .09), (0, -.38, .10), (0, -.52, .06)], [.06, (.135, .15), (.15, .165), (.19, .215), (.165, .19), (.10, .11)], FUR, 10, .03, cols=[FUR, FURL, FURL, FUR, FURD, FURD, FURD, FURD])
    r = random.Random(6)
    for i, (y, h, l) in enumerate([(-.36, .26, .28), (-.14, .25, .52), (.10, .20, .38), (.32, .17, .24)]):
        I.spike((0, y, h-.06), (r.uniform(-.03, .03), y+l*.62, h+l*.78), .062, BONE, (0, -.02, .03), 5, .02, .7, cols=[BONE, shade(BONE, .72), BONE, shade(BONE, .8), BONE])
    for s in (-1, 1):
        for y, h, l in ((-.24, .17, .26), (.06, .14, .26)): I.spike((s*.12, y, h), (s*(.17+l*.35), y+l*.65, h+l*.6), .042, BONE, (0, 0, .02), 5, .018, .7, cols=[BONE, shade(BONE, .72), BONE])
        for k in range(4): y = -.35+k*.18; I.stroke([(s*.185, y, .10), (s*.19, y+.07, .02), (s*.17, y+.12, -.04)], .014, .006, .6)
    I.build("BodyMesh", body)
    hd = empty("Head", body, (0, -.47, .12)); I = Ink(2)
    I.tube([(0, .10, .02), (0, -.06, .03), (0, -.20, .0), (0, -.36, -.045), (0, -.42, -.05)], [(.11, .11), (.15, .135), (.115, .10), (.065, .058), (.04, .035)], FUR, 9, .026, cols=[FUR, FURL, FURL, FUR, FURD, FURD, FURD])
    I.ball((0, -.425, -.03), .03, INK, 6, 4, 0)
    for s in (-1, 1):
        I.spike((s*.10, .0, .10), (s*.19, .16, .27), .06, FUR, (0, 0, .02), 5, .02, .5, cols=[FUR, FURD])
        I.mesh([(s*.045, -.235, .083), (s*.128, -.13, .125), (s*.142, -.155, .055), (s*.095, -.235, .040)], [[0, 1, 2, 3] if s < 0 else [3, 2, 1, 0]], (1, .20, .10), hull=0, mat="glow"); I.stroke([(s*.03, -.255, .095), (s*.14, -.12, .145)], .028, .002, .3)
        I.spike((s*.07, .05, .12), (s*.10, .25, .32), .04, BONE, (0, 0, .02), 5, .018, .7)
    I.build("HeadMesh", hd); jw = empty("Jaw", hd, (0, -.05, -.05)); I = Ink(3); I.tube([(0, .02, 0), (0, -.16, -.035), (0, -.30, -.03)], [(.085, .035), (.065, .03), (.03, .02)], FURD, 7, .02)
    for s in (-1, 1): I.spike((s*.035, -.25, -.01), (s*.04, -.27, .06), .015, BONE, hull=.008)
    I.build("JawMesh", jw)
    for n, x, y in (("FR", -.13, -.27), ("FL", .13, -.27), ("BR", -.12, .34), ("BL", .12, .34)):
        u = empty("Leg"+n, body, (x, y, .0)); l = empty("Shin"+n, u, (0, 0, -.24)); I = Ink(5); I.tube([(0, 0, .07), (0, 0, -.08), (0, 0, -.25)], [.095, .08, .05], FUR, 7, .024, cols=[FUR, FURD, FURD]); I.build("LegMesh"+n, u)
        I = Ink(6); I.tube([(0, 0, .02), (0, 0, -.13), (0, 0, -.23)], [.05, .036, .042], FURD, 6, .022); I.ball((0, -.03, -.235), (.055, .075, .035), FURD, 7, 4, .02); I.build("ShinMesh"+n, l)
    t = empty("Tail", body, (0, .48, .04)); I = Ink(7); I.tube([(0, 0, 0), (0, .16, .05), (0, .32, .03), (0, .44, .10)], [.05, .035, .022, .006], FURD, 6, .02); I.build("TailMesh", t); export(os.path.join(OUT, "beast.glb"))
hero(); beast(); print("OK characters")
