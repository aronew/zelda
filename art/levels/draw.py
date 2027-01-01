"""Draws the plan of a place with everything in it: python3 art/levels/draw.py lowlight  ->  docs/lowlight_map.png (needs shapely and Pillow)"""
import importlib, os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); from tiles import parts
P = importlib.import_module(sys.argv[1] if len(sys.argv) > 1 else "lowlight"); S = 8; W, H = P.SIZE; M = P.MARK
im = Image.new("RGB", (W*S, H*S + 70), (24, 26, 31)); D = ImageDraw.Draw(im); F = ImageFont.load_default; INK, PALE = (16, 14, 13), (233, 220, 192)
for p in parts(P.WHOLE):
    D.polygon([(x*S, y*S) for x, y in p.exterior.coords], fill=(141, 130, 108))
    for h in p.interiors: D.polygon([(x*S, y*S) for x, y in h.coords], fill=(24, 26, 31))
for q, d in P.BRIDGES.values(): D.polygon([(x*S, y*S) for x, y in q], fill=(168, 150, 116))
def dot(p, r, c, o=INK): D.ellipse([p[0]*S-r, p[1]*S-r, p[0]*S+r, p[1]*S+r], fill=c, outline=o, width=2)
def gem(p, r, c): x, z = p[0]*S, p[1]*S; D.polygon([(x, z-r), (x+r, z), (x, z+r), (x-r, z)], fill=c, outline=INK)
for a in P.ARENAS: x, z = a["at"]; rx, rz = a["r"]; D.ellipse([(x-rx)*S, (z-rz)*S, (x+rx)*S, (z+rz)*S], outline=INK, width=4)
for s in P.SNAGS: D.line([(s["at"][0]*S, s["at"][1]*S), (s["to"][0]*S, s["to"][1]*S)], fill=(70, 52, 40), width=9)
for w in P.WEAK: x, z = w["at"]; a, b = (2.4, .5) if w["way"] == "z" else (.5, 2.4); D.rectangle([(x-a)*S, (z-b)*S, (x+a)*S, (z+b)*S], fill=(86, 80, 72), outline=INK, width=2)
for k in ([q for q in P.SETS if q[0] == "grave"] if "--all" in sys.argv else []): D.rectangle([k[1]*S-3, k[2]*S-4, k[1]*S+3, k[2]*S+2], fill=(96, 92, 84))
for g in P.GROUPS:
    for k, x, z in g["who"]: dot((x, z), 7 if k != "hermit" else 11, (110, 200, 240))
for c in P.CHESTS: gem(c["at"], 10, (240, 184, 72))
for f in P.FINDS: gem(f["at"], 10, (214, 62, 50))
gem(P.RAVEN["at"], 11, (20, 20, 22)); D.text((P.RAVEN["at"][0]*S+13, P.RAVEN["at"][1]*S-9), "raven", font=F(15), fill=(236, 226, 200), stroke_width=3, stroke_fill=(24, 26, 32))
for p, t in ((P.TRADER["at"], "shop"),): x0, y0, x1, y1 = P.SHOP(p).bounds; D.rectangle([x0*S, y0*S, x1*S, y1*S], fill=(170, 52, 44), outline=INK, width=2); D.text((p[0]*S-15 if t == "shop" else p[0]*S-36, p[1]*S-10), t, font=F(15), fill=PALE)
for q in P.DEAD: dot(q["at"], 7, (150, 220, 150))
for r in P.RESTS: dot(r["at"], 9, (222, 226, 232))
dot(P.HART["at"], 15, (120, 40, 40)); dot(M["spawn"], 8, (255, 255, 255))
x = 24
for c, t in [((255, 255, 255), "your grave"), ((222, 226, 232), "grindstone"), ((170, 52, 44), "the shop"), ((110, 200, 240), "creatures"), (INK, "ring that closes"), ((240, 184, 72), "chest"), ((214, 62, 50), "lies about"), ((70, 52, 40), "tree to bring down"), ((86, 80, 72), "weak wall"), ((120, 40, 40), "the Hart")]:
    D.ellipse([x, H*S+24, x+20, H*S+44], fill=c, outline=(200, 190, 170), width=2); D.text((x+30, H*S+20), t, font=F(24), fill=PALE); x += 56 + int(D.textlength(t, font=F(24)))
im.save(os.path.join(HERE, "../../docs/%s_map.png" % P.__name__), optimize=True); print(im.size)
