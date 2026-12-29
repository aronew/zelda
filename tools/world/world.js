'use strict';
// node tools/world/world.js --seed 5 --rooms 30 --out build/world      one connected world, proved; draw it with draw.py
// The world graph (stages, ability gates, loops, one-way ways home) follows the bullet-hell-metroidvania kit.
// The rooms (one screen, one lock each, trick shown alone first) follow the tiered-coop-dungeon kit. Wind, fire and ivy are ours.
const fs = require('fs'), path = require('path');
const CW = 28, CH = 22;                                                   // one map cell in tiles; 1 tile = 1 game unit
const DIR = {E: [1, 0], W: [-1, 0], S: [0, 1], N: [0, -1]}, OPP = {E: 'W', W: 'E', N: 'S', S: 'N'};
const GIFTS = ['ember', 'leap', 'vane', 'tether'];                        // in the order they are found
const GATE = {ivy: {needs: ['ember'], len: 1}, drop: {needs: ['leap'], len: 3}, gale: {needs: ['leap'], len: 5, wind: true}, chasm: {needs: ['tether'], len: 7}};
const ENTER = [null, 'ivy', 'drop', 'gale', 'chasm'];                     // the gate into each area
const PREVAILING = 'E';                                                   // until the vane is found the wind always blows east
const AREAS = ['Emberfall', 'Ivy Cloister', 'Broken Viaduct', 'Weathervane Heights', 'The Still'];
const KINDS = [['plate', 'button', 'arena'], ['braziers', 'key', 'arena', 'button', 'plate'], ['clocks', 'remote', 'arena', 'key', 'braziers'], ['windfire', 'clocks', 'remote', 'arena', 'windfire'], ['twinplates', 'windfire', 'clocks', 'arena', 'twinplates']];
const NEEDS = {braziers: ['ember'], windfire: ['ember', 'vane'], twinplates: ['tether']};
const SIZE = {plate: [19, 13], arena: [19, 13], clocks: [19, 13], windfire: [19, 13], remote: [19, 13], key: [17, 11], braziers: [17, 13], button: [17, 11], twinplates: [19, 11], rest: [15, 11], quiet: [15, 11], guardian: [19, 13]};

function rng(seed) { let a = (seed * 2654435761) >>> 0 || 1; const f = () => { a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
	f.int = (a, b) => a + Math.floor(f() * (b - a + 1)); f.pick = l => l[Math.floor(f() * l.length)]; f.chance = p => f() < p;
	f.shuffle = l => { l = [...l]; for (let i = l.length - 1; i > 0; i--) { const j = f.int(0, i); [l[i], l[j]] = [l[j], l[i]]; } return l; }; return f; }

// ---------------------------------------------------------------- the graph
function plan(n, R) {
	const rooms = [], edges = [], cell = new Map(), key = (x, y) => x + ',' + y;
	const add = (x, y, stage, parent) => { const r = {id: rooms.length, x, y, stage, area: AREAS[stage], parent, kind: 'quiet', enemies: 0}; rooms.push(r); cell.set(key(x, y), r); return r; };
	const free = r => Object.keys(DIR).filter(d => !cell.has(key(r.x + DIR[d][0], r.y + DIR[d][1])));
	const room = (x, y) => Object.values(DIR).filter(([a, b]) => !cell.has(key(x + a, y + b))).length;
	const join = (a, b, dir, gate, tree) => { const e = {id: edges.length, a: a.id, b: b.id, dir, gate: gate || null, lock: null, tree: !!tree}; edges.push(e); return e; };
	const linked = (a, b) => edges.some(e => e.a === a.id && e.b === b.id || e.a === b.id && e.b === a.id);
	const share = [.15, .2, .21, .22, .22]; let shrine = null;
	for (let s = 0; s < 5; s++) {
		const want = Math.max(4, Math.round(n * share[s])), mine = []; let entry;
		if (!s) { entry = add(0, 0, 0, null); const up = add(0, -1, 0, 0); join(entry, up, 'N', null, true); mine.push(entry, up); }       // room 0 is the courtyard as built: its rune door is in the north
		else {
			// never beside the gift that opens it: you walk past the gate first, find the gift, and come back. Close to the courtyard, so it stays the hub
			const opts = rooms.filter(r => r.stage < s && !r.shrine).flatMap(r => free(r).filter(d => ENTER[s] !== 'gale' || d !== PREVAILING).map(d => [r, d, (Math.abs(r.x) + Math.abs(r.y)) + .4 * (Math.abs(r.x - shrine.x) + Math.abs(r.y - shrine.y)) + (r.stage < s - 1 ? .8 : 0) - room(r.x + DIR[d][0], r.y + DIR[d][1]) * .4])).sort((p, q) => p[2] - q[2]);
			if (!opts.length) return null; const [r, d] = opts[0]; entry = add(r.x + DIR[d][0], r.y + DIR[d][1], s, r.id); join(r, entry, d, ENTER[s], true); mine.push(entry);
		}
		for (let g = 0; mine.length < want && g < 400; g++) {
			const from = R.pick(R.chance(.5) ? mine.slice(-2) : mine), f = free(from).filter(d => room(from.x + DIR[d][0], from.y + DIR[d][1]) > 0); if (!f.length || from.id === 0) continue;
			const near = d => Object.values(DIR).filter(([a, b]) => { const q = cell.get(key(from.x + DIR[d][0] + a, from.y + DIR[d][1] + b)); return q; }).length;
			const d = R.chance(.88) ? R.shuffle(f).sort((p, q) => near(q) - near(p))[0] : R.pick(f), r = add(from.x + DIR[d][0], from.y + DIR[d][1], s, from.id);
			join(from, r, d, s >= 2 && R.chance(.25) ? 'drop' : s >= 1 && R.chance(.15) ? 'ivy' : null, true); mine.push(r);
		}
		if (mine.length < want) return null;
		const depth = r => { let k = 0; while (r !== entry) { r = rooms[r.parent]; k++; } return k; };
		const leaf = r => !rooms.some(q => q.parent === r.id && q.stage === s);
		shrine = mine.filter(r => r !== entry && leaf(r)).sort((a, b) => depth(b) - depth(a))[0]; if (!shrine || depth(shrine) < 2) return null;
		shrine.shrine = GIFTS[s] || 'heart of the wind'; shrine.kind = s ? 'guardian' : 'quiet'; if (s) { entry.kind = 'rest'; entry.vane = true; }
		mine.forEach(r => r.depth = depth(r));
	}
	// loops inside an area, shortcuts between areas, and one-way ledges that only ever lead home
	for (const a of rooms) for (const d of ['E', 'S', 'W', 'N']) {
		const b = cell.get(key(a.x + DIR[d][0], a.y + DIR[d][1])); if (!b || linked(a, b) || a.shrine || b.shrine) continue;
		if (a.stage === b.stage && a.id < b.id && R.chance(.9)) join(a, b, d, a.stage === 3 ? R.pick(['gale', 'gale', 'drop']) : a.stage === 4 ? R.pick(['chasm', 'gale']) : a.stage === 2 ? 'drop' : null);
		else if (a.stage < b.stage) { const g = ENTER[b.stage]; if ((a.id === 0 || R.chance(.7)) && !(g === 'gale' && d === PREVAILING)) join(a, b, d, g); else if (R.chance(.7)) join(b, a, OPP[d], 'ledge'); }
	}
	// a rest with a wind vane within three rooms of everywhere
	const nb = id => edges.filter(e => e.gate !== 'ledge' && (e.a === id || e.b === id)).map(e => e.a === id ? e.b : e.a);
	for (;;) { const D = {}, q = rooms.filter(r => r.kind === 'rest').map(r => (D[r.id] = 0, r.id)); while (q.length) { const c = q.shift(); for (const o of nb(c)) if (!(o in D)) { D[o] = D[c] + 1; q.push(o); } }
		const far = rooms.filter(r => r.id && r.kind === 'quiet' && !r.shrine).sort((a, b) => (D[b.id] ?? 99) - (D[a.id] ?? 99))[0]; if (!far || (D[far.id] ?? 99) <= 3) break; far.kind = 'rest'; far.vane = true; }
	// one lock per room, on the way that leads deeper
	const met = new Set(), last = {}; let bag = [];
	for (const r of [...rooms].sort((a, b) => a.stage - b.stage || a.depth - b.depth)) {
		const deeper = edges.filter(e => e.tree && e.a === r.id && rooms[e.b].stage === r.stage); if (r.kind !== 'quiet' || r.shrine) continue;
		if (!deeper.length) { if (R.chance(.5)) { r.kind = 'arena'; r.optional = true; } continue; }
		bag = bag.filter(k => KINDS[r.stage].includes(k)); if (!bag.length) bag = R.shuffle(KINDS[r.stage]);
		let k = r.id === 0 ? 'plate' : R.shuffle(KINDS[r.stage]).find(k => !met.has(k)) || bag.pop(); if (r.id && k === last.k) k = KINDS[r.stage].find(q => q !== k); last.k = k;
		const e = r.id === 0 ? edges[0] : R.pick(deeper); 
		if (k === 'key') { const seen = new Set([r.id]), q = [r.id]; while (q.length) { const c = q.pop(); for (const g of edges) if (g !== e && g.tree && (g.a === c || g.b === c)) { const o = g.a === c ? g.b : g.a; if (!seen.has(o) && rooms[o].stage === r.stage) { seen.add(o); q.push(o); } } }
			const at = [...seen].map(i => rooms[i]).filter(q => q !== r && !q.shrine && !q.holds).sort((a, b) => (nb(a.id).length - nb(b.id).length) || b.depth - a.depth)[0]; if (at) at.holds = e.id; else k = 'arena'; }
		r.kind = k; r.first = !met.has(k); met.add(k); e.lock = k;
	}
	// things you see early and can only take later: the reason to come back
	for (const r of rooms) if (r.stage < 4 && r.id && !r.shrine && R.chance(.6)) { const later = GIFTS.slice(r.stage); r.secret = R.pick(later); }
	for (const r of rooms) r.enemies = ['rest'].includes(r.kind) || r.shrine === 'ember' || r.first && r.kind !== 'arena' || r.id === 0 && false ? 0 : r.kind === 'guardian' ? 1 : r.kind === 'arena' ? R.int(4, 5 + r.stage) : R.int(1, 2 + (r.stage >> 1));
	rooms[0].enemies = 2; return {rooms, edges};
}

// ---------------------------------------------------------------- the tiles
// '#' rock  '.' floor  'o' drop  'i' ivy curtain  'D' locked door  '>' ledge (one way)  'A' 'B' spikes on opposite clocks  'x' breakable
function paint(W, R) {
	const {rooms, edges} = W, mx = Math.min(...rooms.map(r => r.x)), my = Math.min(...rooms.map(r => r.y)); W.w = (Math.max(...rooms.map(r => r.x)) - mx + 1) * CW + 2; W.h = (Math.max(...rooms.map(r => r.y)) - my + 1) * CH + 2;
	const g = Array.from({length: W.h}, () => Array(W.w).fill('#')); W.objects = [];
	for (const r of rooms) { [r.w, r.h] = SIZE[r.kind]; r.cx = (r.x - mx) * CW + (CW >> 1); r.cy = (r.y - my) * CH + (CH >> 1);
		const X = r.w >> 1, Y = r.h >> 1; for (let y = -Y; y <= Y; y++) for (let x = -X; x <= X; x++) { const c = X - Math.abs(x) + Y - Math.abs(y); if (c > 2 || c === 2 && R.chance(.5)) g[r.cy + y][r.cx + x] = '.'; } }
	const half = (r, d) => DIR[d][0] ? r.w >> 1 : r.h >> 1;
	for (const e of edges) { const a = rooms[e.a], b = rooms[e.b], [dx, dy] = DIR[e.dir], from = half(a, e.dir) + 1, len = (dx ? CW : CH) - half(a, e.dir) - half(b, e.dir) - 1, gate = GATE[e.gate], n = gate ? gate.len : e.gate === 'ledge' ? 1 : 0, s0 = (len - n + 1) >> 1; e.lane = [];
		for (let t = 0; t < len; t++) { const cells = []; for (let k = -1; k <= 1; k++) { const x = a.cx + dx * (from + t) + (dy ? k : 0), y = a.cy + dy * (from + t) + (dx ? k : 0); const c = t === 0 && e.lock ? 'D' : t >= s0 && t < s0 + n ? (e.gate === 'ivy' ? 'i' : e.gate === 'ledge' ? '>' : 'o') : '.'; g[y][x] = c; cells.push([x, y]); } e.lane.push(cells); } }
	for (const r of rooms) dress(r, edges.find(e => e.lock && e.a === r.id), W, g, R);
	W.rows = g.map(l => l.join(''));
}
function dress(r, exit, W, g, R) {
	const X = r.w >> 1, Y = r.h >> 1, mine = [], put = (type, x, y, m = {}) => { const o = {type, room: r.id, x, y, ...m}; W.objects.push(o); mine.push(o); return o; };
	const spot = (gap = 2, off = 2) => { for (let t = 0; t < 400; t++) { const x = r.cx + R.int(-X + 2, X - 2), y = r.cy + R.int(-Y + 2, Y - 2); if (g[y][x] !== '.' || t < 300 && (Math.abs(x - r.cx) < off || Math.abs(y - r.cy) < off) || mine.some(o => Math.hypot(o.x - x, o.y - y) < gap)) continue; return [x, y]; } return null; };
	const some = (type, m, gap, off) => { const p = spot(gap, off); return p && put(type, p[0], p[1], m); };
	if (r.kind === 'clocks' && exit) { const [dx, dy] = DIR[exit.dir], h = dx ? X : Y; ['A', 'A', '.', 'B', 'B'].forEach((c, i) => { for (let k = -2; k <= 2; k++) g[r.cy + dy * (h - i) + (dx ? k : 0)][r.cx + dx * (h - i) + (dy ? k : 0)] = Math.abs(k) === 2 ? '#' : c; }); }
	if (r.kind === 'remote') { const sx = R.pick([-1, 1]) * (X - 4), sy = R.pick([-1, 1]) * (Y - 3); for (let y = -1; y <= 1; y++) for (let x = -2; x <= 2; x++) g[r.cy + sy + y][r.cx + sx + x] = 'o'; put('rune', r.cx + sx, r.cy + sy, {opens: exit.id}); for (let i = 0; i < 3; i++) some('pot'); }
	if (r.kind === 'plate') { some('plate', {opens: exit.id}, 3); some('block', {}, 4); }
	if (r.kind === 'button') { const b = some('button', {opens: exit.id}); if (b) for (const [a, c] of [[0, 0], [1, 0], [-1, 0], [0, 1]]) if (g[b.y + c][b.x + a] === '.') g[b.y + c][b.x + a] = 'x'; for (let k = 0; k < 3; k++) { const p = spot(3); if (p) for (const [a, c] of [[0, 0], [1, 0], [0, 1]]) if (g[p[1] + c][p[0] + a] === '.') g[p[1] + c][p[0] + a] = 'x'; } }
	if (r.kind === 'braziers') for (let i = 0; i < 3; i++) some('brazier', {opens: exit.id}, 5);
	if (r.kind === 'twinplates') { const a = put('plate', r.cx - X + 3, r.cy + R.pick([-3, 3]), {opens: exit.id}); put('plate', r.cx + X - 3, 2 * r.cy - a.y, {opens: exit.id}); }
	if (r.kind === 'windfire') { r.vane = true;                                 // one burning brazier, and a trail that turns: each stretch needs another wind
		for (let t = 0; t < 300; t++) { let x = r.cx + R.int(-X + 2, X - 2), y = r.cy + R.int(-Y + 2, Y - 2), last = null; const p = [[x, y]]; for (let i = 0; i < 40 && p.length < 4; i++) { const d = R.pick(Object.keys(DIR)), l = R.int(3, 6), nx = x + DIR[d][0] * l, ny = y + DIR[d][1] * l; if (d === last || last && d === OPP[last] || Math.abs(nx - r.cx) > X - 2 || Math.abs(ny - r.cy) > Y - 2 || g[ny][nx] !== '.' || p.some(q => Math.hypot(q[0] - nx, q[1] - ny) < 2.5)) continue; p.push([x = nx, y = ny]); last = d; }
			if (p.length === 4 && !p.some(q => q[0] === r.cx && q[1] === r.cy)) { p.forEach((q, i) => put('cold-brazier', q[0], q[1], {opens: exit.id, lit: !i})); break; } } }
	if (r.holds !== undefined) some('key', {opens: r.holds}, 3, 1);
	if (r.kind === 'rest') put('rest', r.cx + 2, r.cy - 2); if (r.vane) { const p = r.kind === 'rest' ? [r.cx - 2, r.cy - 2] : spot(2); if (p) put('vane', p[0], p[1]); }
	if (r.shrine) put('shrine', r.cx, r.cy - (r.kind === 'guardian' ? 3 : 0), {gives: r.shrine}); if (r.kind === 'guardian') put('guardian', r.cx, r.cy);
	if (r.secret) some('secret', {needs: r.secret});
	const reserved = (x, y) => mine.some(o => Math.abs(o.x - x) < 2 && Math.abs(o.y - y) < 2) || r.kind === 'windfire' && mine.some(o => Math.abs(o.x - x) < 1 || Math.abs(o.y - y) < 1);
	if (r.kind !== 'rest') for (let i = R.int(1, 4); i > 0; i--) { const p = spot(3); if (p && !reserved(...p)) g[p[1]][p[0]] = r.stage === 2 && R.chance(.6) ? 'o' : '#'; }
	for (let i = 0; i < r.enemies && r.kind !== 'guardian'; i++) some('enemy', {}, 2);
}
function generate(o = {}) { const {prove} = require('./prove.js'); let last = [];
	for (let k = 0; k < 400; k++) { const R = rng((o.seed || 1) * 1000 + k), W = plan(o.rooms || 30, R); if (!W) continue; W.seed = o.seed || 1; W.tries = k + 1; paint(W, R); last = prove(W).bad; if (!last.length) return W; }
	throw new Error('no world for seed ' + o.seed + ': ' + last.slice(0, 4).join('; ')); }
module.exports = {generate, GIFTS, GATE, DIR, OPP, NEEDS, PREVAILING, AREAS};
if (require.main === module) { const a = {}; process.argv.slice(2).forEach((v, i, l) => { if (v.startsWith('--')) a[v.slice(2)] = l[i + 1]; }); const t = Date.now(), W = generate({seed: +a.seed || 1, rooms: +a.rooms || 30}), {facts} = require('./prove.js').prove(W);
	if (a.out) { fs.mkdirSync(path.dirname(a.out), {recursive: true}); fs.writeFileSync(a.out + '.json', JSON.stringify(W)); } console.log(JSON.stringify(facts, null, 1), Date.now() - t + ' ms, layout ' + W.tries); }
