"""Draws the plan of a place with everything in it: python3 art/levels/draw.py lowlight  ->  docs/lowlight_map.png (needs shapely and Pillow)"""
import importlib, os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); from tiles import parts
P = importlib.import_module(sys.argv[1] if len(sys.argv) > 1 else "lowlight"); S = 9; W, H = P.SIZE
im = Image.new("RGB", (W*S, H*S + 70), (24, 26, 31)); D = ImageDraw.Draw(im); F = ImageFont.load_default
for p in parts(P.WHOLE):
    D.polygon([(x*S, y*S) for x, y in p.exterior.coords], fill=(141, 130, 108))
    for h in p.interiors: D.polygon([(x*S, y*S) for x, y in h.coords], fill=(34, 42, 54))
for q, d in P.BRIDGES.values(): D.polygon([(x*S, y*S) for x, y in q], fill=(168, 150, 116))
def dot(x, z, r, c, o=(16, 14, 13)): D.ellipse([x*S-r, z*S-r, x*S+r, z*S+r], fill=c, outline=o, width=2)
for a in P.ARENAS:
    x, z = a["at"]; rx, rz = a["r"]; D.ellipse([(x-rx)*S, (z-rz)*S, (x+rx)*S, (z+rz)*S], outline=(16, 14, 13), width=5)
for l in P.LAMPS: dot(*l["at"], 4, (240, 184, 72))
for g in P.GROUPS:
    for k, x, z in g["who"]: dot(x, z, 7, (110, 200, 240))
for f in P.FINDS: dot(*f["at"], 9, (214, 62, 50))
for w in P.WALLS_OF_THORNS:
    x, z = w["at"]; a, b = (4.9, .6) if w["way"] == "z" else (.6, 4.9); D.rectangle([(x-a)*S, (z-b)*S, (x+a)*S, (z+b)*S], fill=(60, 26, 24), outline=(16, 14, 13), width=2)
dot(*P.MARK["fire"], 13, (255, 150, 50)); dot(*P.MARK["hearth"], 13, (150, 96, 60)); dot(*P.MARK["spawn"], 9, (255, 255, 255))
x = 24
for c, t in [((255, 255, 255), "you wake up"), ((110, 200, 240), "creatures"), ((16, 14, 13), "ring that closes"), ((255, 150, 50), "the great fire"), ((150, 96, 60), "the hearth"), ((60, 26, 24), "thorns"), ((214, 62, 50), "something to find"), ((240, 184, 72), "lamp")]:
    D.ellipse([x, H*S+24, x+20, H*S+44], fill=c, outline=(200, 190, 170), width=2); D.text((x+30, H*S+20), t, font=F(24), fill=(233, 220, 192)); x += 60 + int(D.textlength(t, font=F(24)))
im.save(os.path.join(HERE, "../../docs/%s_map.png" % P.__name__), optimize=True)
