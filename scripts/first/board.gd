class_name Board
## Your coat, seen from inside. The lining has squares, a patch covers some of them, and it does what it does for as long as it is sewn on.
## Nothing here opens a door. It decides how you fight and how you travel, and there is never room for everything.
const W := 6
const H := 5
const FIRST := [[2, 1], [3, 1], [2, 2], [3, 2], [2, 3], [3, 3]]           # what is open when you wake up
## Strong ones are big or awkward.
const PATCHES := {
	"long": {"name": "Long Blade", "does": "The sword reaches further.", "cells": [[0, 0], [0, 1], [0, 2]], "col": "#6b4a3a"},
	"wrist": {"name": "Quick Wrist", "does": "The great swing is ready much sooner.", "cells": [[0, 0], [1, 0]], "col": "#4f5a4c"},
	"throw": {"name": "Hard Throw", "does": "What you strike flies further, and off one more wall.", "cells": [[0, 0], [0, 1], [0, 2], [1, 2]], "col": "#7a3b33"},
	"burst": {"name": "Splinters", "does": "What you throw bursts, and the splinters hurt the others.", "cells": [[1, 0], [0, 1], [1, 1], [2, 1], [1, 2]], "col": "#8a5a34"},
	"split": {"name": "Three for One", "does": "A shot you strike back becomes three.", "cells": [[0, 0], [0, 1], [1, 1]], "col": "#4a5668"},
	"edge": {"name": "Keen Dash", "does": "Dash through them and they fly.", "cells": [[0, 0], [0, 1], [1, 1], [1, 2], [2, 2]], "col": "#5c4a66"},
	"thirst": {"name": "Thirst", "does": "Every blow draws more blood.", "cells": [[0, 0], [0, 1]], "col": "#7e2b30"},
	"draught": {"name": "Deep Draught", "does": "You drink in half the time.", "cells": [[0, 0], [1, 0], [0, 1]], "col": "#6d3a44"},
	"last": {"name": "Last Stand", "does": "With one heart left, every blow is a great one.", "cells": [[0, 0], [1, 0], [2, 0]], "col": "#3f3a46"},
	"spite": {"name": "Spite", "does": "Whoever hurts you is knocked over, and so are his friends.", "cells": [[0, 0], [1, 0], [1, 1]], "col": "#556043"},
	"raven": {"name": "The Raven", "does": "It stays with you. In a fight it drops on one of them now and then.", "cells": [[0, 0], [1, 0], [2, 0], [1, 1]], "col": "#2f2c33"},
	"greed": {"name": "Greed", "does": "A third more teeth in everything.", "cells": [[0, 0]], "col": "#8c7440"},
	"after": {"name": "Follow Through", "does": "The first blow out of a dash goes all the way round.", "cells": [[1, 0], [2, 0], [0, 1], [1, 1]], "col": "#4b5f63"},
	"spurs": {"name": "Spurs", "does": "You run faster.", "cells": [[0, 0], [1, 0]], "col": "#75603f"},
	"antler": {"name": "The Hart's Antler", "does": "Every dash carries further.", "cells": [[0, 0], [2, 0], [0, 1], [1, 1], [2, 1]], "col": "#3b4b57"}}
## What is drawn on them: brush lines, from -1 to 1.
const DRAWN := {
	"long": [[-.62, .78, .70, -.62], [.70, -.62, .82, -.86, .56, -.74], [-.62, .22, -.10, .74]],
	"wrist": [[-.62, .30, -.70, -.14, -.42, -.58, .06, -.72, .50, -.52, .70, -.08, .58, .38, .16, .66], [.16, .66, .44, .78], [.16, .66, .30, .38]],
	"throw": [[-.40, 0, .42, 0], [.10, -.34, .44, 0, .10, .34], [.76, -.72, .76, .72], [-.86, -.36, -.40, -.36], [-.86, .36, -.40, .36]],
	"burst": [[0, -.30, 0, -.88], [.22, -.22, .62, -.62], [.30, 0, .88, 0], [.22, .22, .62, .62], [0, .30, 0, .88], [-.22, .22, -.62, .62], [-.30, 0, -.88, 0], [-.22, -.22, -.62, -.62]],
	"split": [[0, .84, 0, -.82], [-.20, -.58, 0, -.84, .20, -.58], [0, .30, -.62, -.40], [-.66, -.10, -.64, -.42, -.34, -.38], [0, .30, .62, -.40], [.66, -.10, .64, -.42, .34, -.38]],
	"edge": [[-.80, .62, .80, -.42], [.80, -.42, .44, -.46], [-.82, .16, .16, -.50], [-.10, .74, .84, .10]],
	"thirst": [[0, -.84, .42, -.10, .50, .32, .28, .68, 0, .78, -.28, .68, -.50, .32, -.42, -.10, 0, -.84], [-.22, .30, -.08, .50]],
	"draught": [[-.20, -.80, -.20, -.30, -.58, .26, -.42, .76, .42, .76, .58, .26, .20, -.30, .20, -.80], [-.34, -.80, .34, -.80], [-.46, .20, .46, .20]],
	"last": [[0, .80, -.72, .02, -.74, -.44, -.42, -.66, 0, -.36, .42, -.66, .74, -.44, .72, .02, 0, .80], [0, -.34, -.18, -.02, .14, .14, -.04, .50]],
	"spite": [[.38, 0, .26, .28, 0, .38, -.28, .26, -.38, 0, -.26, -.28, 0, -.38, .28, -.26, .38, 0], [0, -.40, 0, -.86], [.30, -.28, .62, -.60], [.40, 0, .86, 0], [.28, .30, .60, .62], [0, .40, 0, .86], [-.30, .28, -.62, .60], [-.40, 0, -.86, 0], [-.28, -.30, -.60, -.62]],
	"raven": [[-.80, .72, -.66, .02, -.30, -.52, .12, -.60, .42, -.38, .90, -.02, .40, .04, .22, .30, .10, .74], [.06, -.26, .10, -.22]],
	"greed": [[-.44, -.62, 0, -.76, .48, -.60, .54, -.12, .34, .30, .18, .82, -.04, .30, -.22, .80, -.46, .16, -.56, -.26, -.44, -.62]],
	"after": [[-.82, .20, -.60, -.36, -.10, -.72, .46, -.74], [-.46, .78, -.02, .60, .50, .14, .82, -.40]],
	"spurs": [[-.44, -.84, -.40, .16, .40, .26, .66, .50, .62, .66, -.60, .66, -.56, -.84], [-.60, .36, -.88, .36]],
	"antler": [[0, .86, 0, .12], [0, .12, -.52, -.16, -.74, -.78], [-.34, -.06, -.30, -.72], [0, .12, .52, -.16, .74, -.78], [.34, -.06, .30, -.72]]}

static func has(id: String) -> bool: return Game.sewn.has(id)
static func open_() -> Array: return Game.squares if not Game.squares.is_empty() else FIRST.map(func(c: Array) -> int: return c[0] + c[1] * W)
static func is_open(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H and open_().any(func(i: Variant) -> bool: return int(i) == c.x + c.y * W)
## Its squares after so many quarter turns, always in the same order.
static func turned(id: String, turn: int) -> Array[Vector2i]:
	var r: Array[Vector2i] = []; var low := Vector2i(99, 99)
	for c in PATCHES[id].cells:
		var v := Vector2i(c[0], c[1]); for k in posmod(turn, 4): v = Vector2i(-v.y, v.x)
		r.append(v); low = Vector2i(mini(low.x, v.x), mini(low.y, v.y))
	for i in r.size(): r[i] -= low
	return r
static func on(id: String) -> Array[Vector2i]:
	var r: Array[Vector2i] = []; var s: Array = Game.sewn[id]; for c in turned(id, int(s[2])): r.append(c + Vector2i(int(s[0]), int(s[1])))
	return r
static func holder(c: Vector2i) -> String:
	for id: String in Game.sewn: if c in on(id): return id
	return ""
static func fits(id: String, at: Vector2i, turn: int) -> bool:
	for c in turned(id, turn):
		if not is_open(c + at): return false
		var h := holder(c + at); if h != "" and h != id: return false
	return true
## All of it on open lining, whatever is sewn there now?
static func on_lining(id: String, at: Vector2i, turn: int) -> bool: return turned(id, turn).all(func(c: Vector2i) -> bool: return is_open(c + at))
## What would have to come off for it.
static func under(id: String, at: Vector2i, turn: int) -> Array[String]:
	var r: Array[String] = []; for c in turned(id, turn): var h := holder(c + at); if h != "" and h != id and h not in r: r.append(h)
	return r
static func sew(id: String, at: Vector2i, turn: int) -> void: Game.sewn[id] = [at.x, at.y, posmod(turn, 4)]
static func unpick(id: String) -> void: Game.sewn.erase(id)
## New lining has to touch what is there.
static func can_open(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H or is_open(c): return false
	return [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)].any(func(v: Vector2i) -> bool: return is_open(c + v))
static func open(c: Vector2i) -> void: Game.squares = open_() + [c.x + c.y * W]
## A place for it as things lie now: [square, turn], or nothing. It takes the one that leaves the most room for others: a line of three, a corner, a pair.
static func room_for(id: String) -> Array:
	var best := []; var most := -1; var tried := {}
	for turn in 4:
		for y in H:
			for x in W:
				if not fits(id, Vector2i(x, y), turn): continue
				var mine := turned(id, turn).map(func(c: Vector2i) -> int: return c.x + x + (c.y + y) * W); mine.sort(); if tried.has(mine): continue
				tried[mine] = true; var free_ := open_().map(func(i: Variant) -> int: return int(i)).filter(func(i: int) -> bool: return i not in mine and holder(Vector2i(i % W, i / W)) == ""); var n := 0
				for i: int in free_:
					var r: bool = i % W < W - 1 and i + 1 in free_; var u: bool = i + W in free_; n += int(r) + int(u) + 2 * int(r and i % W < W - 2 and i + 2 in free_) * 2 + 2 * int(u and i + 2 * W in free_) * 2 + int(r and u)
				if n > most: most = n; best = [Vector2i(x, y), turn]
	return best

## The drawing, as strips of ink and bone that lie on a thing in the world. It faces +z.
static func sign_of(id: String, size: float) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		for l: Array in DRAWN[id]:
			for i in range(0, l.size() - 2, 2):
				var a := Vector2(l[i], -l[i + 1]) * size; var b := Vector2(l[i + 2], -l[i + 3]) * size; var v := (b - a).normalized(); var n := v.orthogonal() * size * (0.21 if k == 0 else 0.10); a -= v * size * (0.13 if k == 0 else 0.04); b += v * size * (0.13 if k == 0 else 0.04)
				for q: Vector2 in [a - n, a + n, b + n, a - n, b + n, b - n]: st.set_color(Color("#0d0b0a") if k == 0 else Color("#efe3c4")); st.add_vertex(Vector3(q.x, q.y, 0.004 * k))
	var m := MeshInstance3D.new(); m.mesh = st.commit(); var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.vertex_color_use_as_albedo = true; s.vertex_color_is_srgb = true; s.cull_mode = BaseMaterial3D.CULL_DISABLED; m.material_override = s; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
