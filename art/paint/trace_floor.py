"""Traces the floor's ink lines out of the reference picture into strokes.

usage: trace_floor.py reference.png [debug.png]
Writes floor_strokes.json: [width_px, [[x, y], ...]] in reference pixels.
"""
import sys, os, json, math
import numpy as np, cv2
from skimage.morphology import skeletonize, remove_small_objects
im = cv2.imread(sys.argv[1]); H, W = im.shape[:2]; f = im.astype('f'); b, g, r = cv2.split(f); lum = cv2.cvtColor(im, cv2.COLOR_BGR2GRAY).astype('f')
# only the paving, minus everything standing or lying on it
area = np.zeros((H, W), np.uint8)
cv2.fillPoly(area, [np.array([(545,205),(700,185),(725,150),(865,150),(870,188),(1035,184),(1225,186),(1290,215),(1335,300),(1370,395),(1470,420),(1530,520),(1640,610),(1671,660),(1671,700),(1420,720),(1420,860),(1330,860),(1310,915),(1240,940),(560,940),(410,850),(330,735),(300,640),(300,560),(330,510),(340,450),(420,350),(540,335)])], 255)
hole = np.zeros_like(area)
for x0, y0, x1, y1 in [(822,212,1010,402),(1000,322,1210,350),(1195,300,1290,366),(690,825,985,941),(1418,690,1671,900),(1318,565,1430,660),(1098,436,1262,585),
    (325,585,425,640),(1170,640,1246,694),(1436,446,1532,540),(1464,578,1534,626),(1178,784,1214,830),(500,895,575,941),   # grass is modelled
    (470,408,602,492)]:   # branch shadow
    hole[y0:y1, x0:x1] = 255
cv2.fillPoly(hole, [np.array([(785,665),(815,625),(870,622),(945,640),(930,590),(815,600),(865,588),(960,600),(1012,640),(1000,680),(930,725),(905,745),(860,785),(785,775)])], 255)
red = ((r-g > 26) & (r-b > 20)).astype(np.uint8)*255; hole |= cv2.dilate(cv2.morphologyEx(red, cv2.MORPH_OPEN, np.ones((3, 3))), np.ones((9, 9)))
ok = (area > 0) & (hole == 0)
bh = cv2.morphologyEx(lum, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11)))-lum
local = cv2.GaussianBlur(lum, (0, 0), 14); hit = (bh > np.maximum(9, local*.20)) & ok
hit = remove_small_objects(hit, max_size=9); dist = cv2.distanceTransform(hit.astype(np.uint8), cv2.DIST_L2, 5); sk = skeletonize(hit)
P = set(zip(*np.nonzero(sk)[::-1])); N = [(1,0),(0,1),(-1,0),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)]
nb = lambda p: [(p[0]+a, p[1]+b) for a, b in N if (p[0]+a, p[1]+b) in P]
out = []
while P:
    p = min(P, key=lambda q: (len(nb(q)) != 1, q)) if len(P) < 400 else next((q for q in P if len(nb(q)) == 1), next(iter(P)))
    path = [p]; P.discard(p)
    while True:
        n = nb(path[-1])
        if not n: break
        if len(path) > 4:       # keep going straight through junctions
            d = np.subtract(path[-1], path[-5]); n.sort(key=lambda q: -np.dot(np.subtract(q, path[-1]), d))
            if np.dot(np.subtract(n[0], path[-1]), d) < -.2*np.linalg.norm(d): break
        path.append(n[0]); P.discard(n[0])
    L = len(path)
    if L < 6: continue
    w = float(np.median([dist[y, x] for x, y in path])*2); q = cv2.approxPolyDP(np.array(path, np.int32), 1.3, False)[:, 0].tolist()
    out.append([round(w, 2), q])
# join strokes that were only interrupted by a leaf or a dry patch
def ang(a, b): return math.atan2(b[1]-a[1], b[0]-a[0])
joined = True
while joined:
    joined = False
    for i in range(len(out)):
        for j in range(len(out)):
            if i == j or joined: continue
            for A in (out[i][1], out[i][1][::-1]):
                for B in (out[j][1], out[j][1][::-1]):
                    la, lb = math.dist(A[-2], A[-1]), math.dist(B[0], B[1]); gap = math.dist(A[-1], B[0])
                    if joined or min(la, lb) < 14 or gap > 46 or gap < 1: continue
                    d = lambda u, v: abs((u-v+math.pi) % (2*math.pi)-math.pi)
                    if d(ang(A[-2], A[-1]), ang(B[0], B[1])) < .12 and d(ang(A[-1], B[0]), ang(A[-2], A[-1])) < .16 and la+lb > gap*1.6:
                        out[i] = [max(out[i][0], out[j][0]), A+B]; out.pop(j); joined = True
            if joined: break
        if joined: break
json.dump(out, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "floor_strokes.json"), "w"), separators=(",", ":"))
# the tree's cast shadow, as an outline
z = np.zeros((H, W), np.uint8); z[352:492, 362:602] = 1
sh = ((cv2.GaussianBlur(lum, (0, 0), 1.5) < 62) & (z > 0) & (red == 0)).astype(np.uint8); sh = cv2.morphologyEx(cv2.morphologyEx(sh, cv2.MORPH_CLOSE, np.ones((7, 7))), cv2.MORPH_OPEN, np.ones((5, 5)))
c = max(cv2.findContours(sh, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=cv2.contourArea); c = cv2.approxPolyDP(c, 1.6, True)[:, 0].tolist()
json.dump(c, open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "tree_shadow.json"), "w"), separators=(",", ":"))
print("strokes", len(out), "shadow points", len(c))
if len(sys.argv) > 2:
    d = np.full((H, W, 3), 150, np.uint8); d[~ok] = 110
    cv2.fillPoly(d, [np.array(c, np.int32)], (60, 60, 60))
    for w, p in out: cv2.polylines(d, [np.array(p, np.int32)], False, (0, 0, 0), max(1, round(w)), cv2.LINE_AA)
    cv2.imwrite(sys.argv[2], d)
