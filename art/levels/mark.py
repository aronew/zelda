"""Puts a plan's MARK (foes, waves, lamps, things) into the built level without rebuilding its stone: python3 art/levels/mark.py"""
import json, os, sys
sys.dont_write_bytecode = True; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
for name in ("viaduct", "harvest"):
    f = os.path.join(HERE, "..", "..", "assets", "models", name+".json"); d = json.load(open(f)); d["mark"] = __import__(name).MARK; json.dump(d, open(f, "w")); print(name, len(d["mark"]), "marks")
