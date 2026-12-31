class_name Clerk extends Folk
## Everybody who dies has a line in his book. You have died five times and have none, and that spoils his whole page.
var page := 6.0
var peers := 0.0                   # he looks at you over his spectacles

func setup(w_: Lowlight, model: Node3D) -> void:
	who = "clerk"; high = 2.45; voice = 1.32; hears = 3.0; greets = "hello"; place(w_, model, w_.hell.data.mark.clerk, 0.55); spot = position + Vector3(0.75, 0, 1.6); girth = 1.15; var b := w.solid(position + Vector3(0, 0, 0.1), Vector3(2.5, 1.6, 1.6)); b.rotation.y = 0.55
func tells() -> Dictionary: return {
	"hello": ["Do not touch the book. The ink is wet.", "Everybody who dies gets a line in it. You have died five times and have none. You are ruining my column."],
	"open": ["The day you first came down, somebody else was due. He did not want to. He sent you instead.", "His line is still open. As long as it is open, nobody behind him gets in."],
	"queue": ["So they are all still up there. They hang, they sit in cages, they lie in their graves with open eyes.", "They are not wicked. They are waiting, and it has been a very long time.", "And they know that it began with you."],
	"way": ["The way up is over there, through the arch with the signs on it.", "It comes out in the graveyard. In your grave, to be exact."],
	"hart": ["One of the five. I have written it down, very small, in the margin."]}
func true_now(id: String) -> bool:
	match id:
		"way": return not w.is_done("climbed")
		"hart": return w.is_done("hart")
	return true
func idles() -> Array: return [["Next! ... No. Nobody."], ["I have been on this page since you first came."], ["If somebody up there should mention his name, spell it for me."], ["No hurry. The ink does not dry down here."]]
func ouches() -> Array: return ["Not the book!", "Do you know how long that line took me?", "I will make a note of that."]
func act(dt: float) -> void:
	if far > 26.0: return
	var talks_ := talks(); peers = move_toward(peers, 1.0 if far < 5.5 or mine() else 0.0, dt * 1.6); page -= dt; var s := sin(t * 7.0) * (1.0 - peers) * float(page > 0.7); var line_ := fmod(t * 0.33, 1.0)
	turn("ClerkArm", Vector3(0.05 * s - 0.10 * peers, lerpf(0.22, -0.30, line_) * (1.0 - peers) + 0.03 * s, 0.05 * sin(t * 11.0) * (1.0 - peers)), dt, 14.0)
	turn("ClerkHead", Vector3(lerpf(0.36, 0.02, peers) + (0.06 * sin(t * 12.0) if talks_ else 0.0), lerpf(lerpf(0.20, -0.20, line_), clampf(side(position), -1.1, 1.1), peers), 0.04 * sin(t * 0.9) + 0.05 * float(talks_) * sin(t * 6.0)), dt, 7.0)
	var g: Node3D = parts.get("ClerkPage"); if not g: return
	if page < 0.7 and page + dt >= 0.7 and far < 14.0: Sfx.play("page", -15.0 - far, 0.1)
	g.rotation.z = lerpf(0.0, 2.9, smoothstep(0.7, 0.0, page)) if page < 0.7 else 0.0; if page < 0.0: page = randf_range(8.0, 14.0)
