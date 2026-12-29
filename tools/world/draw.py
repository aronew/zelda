"""python tools/world/draw.py world.json map.png [room ids to enlarge ...]      the world as an inked map"""
import json, math, random, sys
from PIL import Image, ImageDraw, ImageFont
W = json.load(open(sys.argv[1])); P = 14; INK = (18, 17, 16); random.seed(4)
FLOOR = [(134, 118, 88), (126, 88, 76), (116, 116, 104), (104, 122, 124), (92, 84, 104)]; EDGE = [tuple(int(c * .55) for c in f) for f in FLOOR]
F = lambda s: ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", s)
im = Image.new("RGB", (W["w"] * P, W["h"] * P), (26, 24, 23)); d = ImageDraw.Draw(im); rows = W["rows"]; rooms = W["rooms"]
owner = lambda x, y: min(rooms, key=lambda r: max(abs(r["cx"] - x) / 14, abs(r["cy"] - y) / 11))["stage"]
at = lambda x, y: rows[y][x] if 0 <= y < W["h"] and 0 <= x < W["w"] else "#"
RED = (156, 48, 46); CREAM = (232, 222, 192); GOLD = (240, 178, 62); CYAN = (122, 226, 222)
def leaf(x, y, r, c):
    a = random.random() * 6.3; p = [(x + math.cos(a + i * math.pi / 5) * r * (1 if i % 2 == 0 else .5), y + math.sin(a + i * math.pi / 5) * r * (1 if i % 2 == 0 else .5)) for i in range(10)]; d.polygon(p, fill=c, outline=INK)
cells = [(x, y, at(x, y)) for y in range(W["h"]) for x in range(W["w"]) if at(x, y) != "#"]
for x, y, c in cells: d.rectangle([x * P - 7, y * P - 5, x * P + P + 6, y * P + P + 9], fill=INK)                     # thick outline
for x, y, c in cells:
    s = owner(x, y); b = [x * P, y * P, x * P + P - 1, y * P + P - 1]
    if c == "o": d.rectangle(b, fill=(9, 9, 10)); at(x, y - 1) != "o" and d.rectangle([b[0], b[1], b[2], b[1] + 5], fill=EDGE[s]); continue
    k = .96 + .08 * random.random(); d.rectangle(b, fill=tuple(int(v * k) for v in FLOOR[s])); at(x, y + 1) in "#o" and d.rectangle([b[0], b[3] - 1, b[2], b[3] + 5], fill=EDGE[s])
    if random.random() < .10: q = random.randint(4, 12); d.line([b[0], b[1] + q, b[0] + 12, b[1] + q - 5], fill=EDGE[s], width=2)
    if random.random() < .05: d.line([b[0], b[1], b[0] + P * 2, b[1]], fill=INK, width=2)
    if c in "AB":
        for i in range(2): X = b[0] + 3 + i * 7; d.polygon([(X - 3, b[3] - 1), (X, b[1] + 1), (X + 3, b[3] - 1)], fill=CREAM if c == "A" else (150, 146, 140), outline=INK)
    if c == "x": d.rectangle([b[0] + 1, b[1] + 1, b[2] - 1, b[3] - 1], fill=(122, 80, 48), outline=INK, width=2); d.line([b[0] + 2, b[1] + 6, b[2] - 2, b[1] + 6], fill=INK)
C = lambda x, y: (x * P + P / 2, y * P + P / 2)
for r in rooms:                                                                                                          # ivy creeps over the rims
    for _ in range([10, 34, 8, 6, 3][r["stage"]]):
        a = random.random() * 6.3; X = r["cx"] + math.cos(a) * (r["w"] / 2 + .6); Y = r["cy"] + math.sin(a) * (r["h"] / 2 + .8); leaf(X * P, Y * P, random.randint(6, 11), random.choice([RED, (122, 38, 40), (96, 30, 34)]))
DV = {"E": (1, 0), "W": (-1, 0), "S": (0, 1), "N": (0, -1)}
for e in W["edges"]:
    dx, dy = DV[e["dir"]]; lane = [l[1] for l in e["lane"]]; mid = lane[len(lane) // 2]; X, Y = C(*mid)
    if e["gate"] == "ivy":
        for l in e["lane"]:
            for x, y in l:
                if at(x, y) == "i":
                    for _ in range(4): leaf(*[v + random.randint(-7, 7) for v in C(x, y)], random.randint(8, 12), random.choice([(196, 58, 52), RED]))
    if e["gate"] == "gale":
        for k in (-1, 0, 1): ox, oy = -dy * k * 12, dx * k * 12; d.line([X - dx * 34 + ox, Y - dy * 34 + oy, X + dx * 34 + ox, Y + dy * 34 + oy], fill=CREAM, width=3)
    if e["gate"] == "chasm":
        o = [C(*p) for p in lane if at(*p) == "o"]; X = sum(p[0] for p in o) / len(o); Y = sum(p[1] for p in o) / len(o); d.line([o[0], o[-1]], fill=GOLD, width=2); d.ellipse([X - 10, Y - 10, X + 10, Y + 10], fill=GOLD, outline=INK, width=3)
    if e["gate"] == "ledge":
        for i in (-1, 0, 1): cx, cy = X + dx * i * 14, Y + dy * i * 14; d.polygon([(cx + dx * 9, cy + dy * 9), (cx - dx * 5 - dy * 12, cy - dy * 5 - dx * 12), (cx - dx * 5 + dy * 12, cy - dy * 5 + dx * 12)], fill=(178, 166, 140), outline=INK)
    if e["lock"]:
        for x, y in e["lane"][0]: a, b = C(x, y); d.rectangle([a - 7, b - 7, a + 6, b + 6], fill=(40, 58, 62), outline=CYAN, width=2)
def icon(t, x, y, o):
    X, Y = C(x, y); R = lambda r, f, w=3: d.ellipse([X - r, Y - r, X + r, Y + r], fill=f, outline=INK, width=w); B = lambda r, f, w=3: d.rectangle([X - r, Y - r, X + r, Y + r], fill=f, outline=INK, width=w)
    if t == "enemy": d.polygon([(X - 9, Y + 6), (X, Y - 9), (X + 9, Y + 6)], fill=(70, 58, 72), outline=INK); d.ellipse([X - 2, Y - 1, X + 2, Y + 3], fill=(255, 70, 50))
    elif t == "guardian": R(24, (70, 58, 72)); [d.polygon([(X + math.cos(a) * 34, Y + math.sin(a) * 34), (X + math.cos(a + .3) * 22, Y + math.sin(a + .3) * 22), (X + math.cos(a - .3) * 22, Y + math.sin(a - .3) * 22)], fill=(190, 180, 160), outline=INK) for a in [i * .785 for i in range(8)]]; d.ellipse([X - 9, Y - 5, X - 3, Y + 1], fill=(255, 70, 50)); d.ellipse([X + 3, Y - 5, X + 9, Y + 1], fill=(255, 70, 50))
    elif t == "plate": B(11, (72, 54, 30)); d.polygon([(X, Y - 5), (X + 6, Y), (X, Y + 5), (X - 6, Y)], fill=GOLD)
    elif t == "block": B(12, (176, 160, 128)); d.line([X - 12, Y + 4, X + 12, Y + 4], fill=INK, width=2)
    elif t == "button": R(6, CYAN)
    elif t in ("brazier", "cold-brazier"): R(11, (96, 84, 68)); (o.get("lit")) and d.polygon([(X - 7, Y + 4), (X - 3, Y - 6), (X, Y - 18), (X + 5, Y - 5), (X + 7, Y + 4)], fill=(250, 140, 40), outline=INK)
    elif t == "rune": R(10, (30, 60, 62)); d.polygon([(X, Y - 6), (X + 5, Y), (X, Y + 6), (X - 5, Y)], fill=CYAN)
    elif t == "pot": R(6, (170, 104, 62))
    elif t == "key": d.ellipse([X - 9, Y - 6, X + 1, Y + 4], outline=GOLD, width=4); d.line([X, Y, X + 12, Y], fill=GOLD, width=4)
    elif t == "rest": R(13, (60, 44, 30)); d.polygon([(X - 7, Y + 4), (X, Y - 13), (X + 7, Y + 4)], fill=(255, 196, 80), outline=INK)
    elif t == "vane": d.line([X, Y + 12, X, Y - 10], fill=INK, width=4); d.polygon([(X - 15, Y - 10), (X + 5, Y - 15), (X + 16, Y - 9), (X + 5, Y - 4)], fill=CREAM, outline=INK)
    elif t == "secret": B(8, {"ember": (196, 58, 52), "leap": (150, 150, 150), "vane": CREAM, "tether": GOLD}[o["needs"]]); d.line([X - 8, Y - 1, X + 8, Y - 1], fill=INK, width=2)
    elif t == "shrine": [d.ellipse([X - r, Y - r, X + r, Y + r], outline=c, width=3) for r, c in ((26, INK), (23, CYAN), (17, INK), (14, CYAN))]
for o in W["objects"]: icon(o["type"], o["x"], o["y"], o)
def text(x, y, s, size, c=CREAM, anchor="mm", on=None): (on or d).text((x, y), s, font=F(size), fill=c, anchor=anchor, stroke_width=5, stroke_fill=INK)
for o in W["objects"]:
    if o["type"] == "shrine": text((o["x"] + .5) * P, (o["y"] + .5) * P + 46, {"ember": "EMBER", "leap": "GALE LEAP", "vane": "WIND VANE", "tether": "TETHER"}.get(o["gives"], "HEART OF THE WIND"), 26, CYAN)
plain = im.copy()
for s, n in enumerate(["Emberfall", "Ivy Cloister", "Broken Viaduct", "Weathervane Heights", "The Still"]):
    e = next(r for r in rooms if r["stage"] == s); text((e["cx"] + .5) * P, (e["cy"] - e["h"] / 2 - 1.9) * P, n, 38)
if len(sys.argv) > 3:
    crops = [plain.crop(((r["cx"] - 14) * P, (r["cy"] - 10) * P, (r["cx"] + 15) * P, (r["cy"] + 11) * P)) for r in (rooms[int(i)] for i in sys.argv[3:])]; n = 3; w, h = crops[0].size
    names = {"plate": "Push the stone", "windfire": "Carry the fire on the wind", "clocks": "Two spike clocks", "remote": "Reach across the drop", "twinplates": "Be in two places at once", "braziers": "Light all three", "button": "Find what is hidden", "key": "Bring the key", "arena": "Clear the room"}
    out = Image.new("RGB", (w * n, (h + 60) * math.ceil(len(crops) / n)), INK); D = ImageDraw.Draw(out)
    for i, c in enumerate(crops): x, y = i % n * w, i // n * (h + 60); out.paste(c, (x, y + 60)); text(x + w / 2, y + 32, names.get(rooms[int(sys.argv[3 + i])]["kind"], ""), 26, on=D)
    out.save(sys.argv[2].replace(".png", "_rooms.png"))
im.save(sys.argv[2])
