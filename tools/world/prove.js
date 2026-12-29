'use strict';
// node tools/world/prove.js world.json      plays the whole world on paper: every order of gifts and keys, every wind
const {GIFTS, GATE, DIR, OPP, NEEDS, PREVAILING} = require('./world.js');
const REACH = {leap: 3.5, downwind: 5.5, tether: 8}, SPEED = 4.9;         // tiles the hero can cross; run speed from scripts/hero.gd
const WINDS = Object.keys(DIR), CLOCK = {A: 0, B: 4};                    // spikes: down 3 s, warn 1 s, up 4 s
const up = (c, t) => (((t - CLOCK[c]) % 8) + 8) % 8 >= 4;

function moves(W, s) {                                                   // s: [room, wind, bits of gifts then keys]
	const [r, w, m] = s, has = g => m >> GIFTS.indexOf(g) & 1, out = [], keys = W.keys;
	const gain = (id, m) => { const q = W.rooms[id]; const i = GIFTS.indexOf(q.shrine); if (i >= 0) m |= 1 << i; if (q.holds !== undefined) m |= 1 << 4 + keys.indexOf(q.holds); return m; };
	if (W.rooms[r].vane && has('vane')) for (let i = 0; i < 4; i++) if (i !== w) out.push([r, i, m]);
	for (const e of W.edges) { const fwd = e.a === r; if (!fwd && e.b !== r) continue; const dir = fwd ? e.dir : OPP[e.dir], g = GATE[e.gate];
		if (e.gate === 'ledge' && !fwd) continue;
		if (g && !(g.needs.every(has) && (!g.wind || WINDS[w] === dir))) continue;
		if (fwd && e.lock && !((NEEDS[e.lock] || []).every(has) && (e.lock !== 'key' || m >> 4 + keys.indexOf(e.id) & 1))) continue;   // from behind, a lock simply opens
		const o = fwd ? e.b : e.a; out.push([o, w, gain(o, m)]); }
	return out;
}
function explore(W) {
	W.keys = W.rooms.filter(r => r.holds !== undefined).map(r => r.holds); const n = W.rooms.length, id = s => (s[2] * 4 + s[1]) * n + s[0], start = [0, WINDS.indexOf(PREVAILING), 0];
	const seen = new Map([[id(start), start]]), back = new Map(), q = [start]; while (q.length) { const s = q.pop(); for (const o of moves(W, s)) { const k = id(o); if (!back.has(k)) back.set(k, []); back.get(k).push(id(s)); if (!seen.has(k)) { seen.set(k, o); q.push(o); } } }
	const home = new Set(), h = [...seen].filter(([, s]) => s[0] === 0).map(([k]) => (home.add(k), k)); while (h.length) for (const p of back.get(h.pop()) || []) if (!home.has(p)) { home.add(p); h.push(p); }
	return {seen, stuck: [...seen].filter(([k]) => !home.has(k)).map(([, s]) => s)};
}
// push a block to the plate, one tile at a time, hero walking round it
function pushes(W, r, b, p, from) { const free = (x, y) => W.rows[y][x] === '.', K = (...a) => a.join(), q = [[b.x, b.y, ...from, 0]], seen = new Set();
	const walk = (bx, by, x, y) => { const s = new Set([K(x, y)]), l = [[x, y]]; while (l.length) { const [a, c] = l.pop(); for (const [dx, dy] of Object.values(DIR)) { const X = a + dx, Y = c + dy; if (Math.abs(X - r.cx) > r.w >> 1 || Math.abs(Y - r.cy) > r.h >> 1 || X === bx && Y === by || !free(X, Y) || s.has(K(X, Y))) continue; s.add(K(X, Y)); l.push([X, Y]); } } return s; };
	while (q.length) { const [x, y, hx, hy, n] = q.shift(); if (x === p.x && y === p.y) return n; const s = walk(x, y, hx, hy), k = K(x, y, [...s].sort()[0]); if (seen.has(k)) continue; seen.add(k);
		for (const [dx, dy] of Object.values(DIR)) if (s.has(K(x - dx, y - dy)) && free(x + dx, y + dy) && Math.abs(x + dx - r.cx) < r.w >> 1 && Math.abs(y + dy - r.cy) < r.h >> 1) q.push([x + dx, y + dy, x, y, n + 1]); } return null; }
function crossing(rows, t0) { const dt = 1 / SPEED, seq = [null, ...rows.map(c => c === '.' ? null : c), null]; let pos = new Set([0]); for (let k = 0; k * dt < 20; k++) { const t = t0 + k * dt; if (pos.has(seq.length - 1)) return t - t0; const n = new Set(); for (const p of pos) for (const q of [p, p + 1]) if (q < seq.length && (!seq[q] || ![0, 1, 2].some(i => up(seq[q], t + dt * i)))) n.add(q); pos = n; if (!pos.size) return null; } return null; }
// fire crosses to a brazier straight downwind, up to 6 tiles, with nothing in between
function burn(W, list, winds) { const lit = new Set(list.filter(o => o.lit)); for (let go = true; go;) { go = false; for (const a of lit) for (const b of list) if (!lit.has(b)) for (const d of winds) { const [dx, dy] = DIR[d], n = Math.abs(b.x - a.x) + Math.abs(b.y - a.y); if (n > 6 || a.x + dx * n !== b.x || a.y + dy * n !== b.y) continue; let ok = true; for (let i = 1; i < n; i++) if (W.rows[a.y + dy * i][a.x + dx * i] === '#') ok = false; if (ok && !lit.has(b)) { lit.add(b); go = true; } } } return lit.size === list.length; }

function prove(W) {
	const bad = [], say = s => bad.push(s), {seen, stuck} = explore(W), first = {}, full = 15, F = {};
	for (const s of seen.values()) for (const r of [s[0]]) (first[r] = first[r] || new Set()).add(s[2] & 15);
	for (const r of W.rooms) { if (!first[r.id]) { say(`room ${r.id} can never be reached`); continue; } const must = (1 << r.stage) - 1; for (const m of first[r.id]) if ((m & must) !== must) { say(`room ${r.id} (${r.area}) can be entered too early`); break; } }
	if (stuck.length) say(`${stuck.length} situations with no way home, e.g. room ${stuck[0][0]} with wind ${WINDS[stuck[0][1]]}`);
	const lost = W.edges.filter(e => e.gate === 'ledge' && W.rooms[e.b].stage > W.rooms[e.a].stage); if (lost.length) say('a ledge leads forward');
	// tiles
	for (const e of W.edges) { const n = e.lane.filter(c => c.every(([x, y]) => W.rows[y][x] === 'o')).length, lim = {drop: [0, REACH.leap], gale: [REACH.leap, REACH.downwind], chasm: [REACH.downwind, REACH.tether]}[e.gate]; if (lim ? n <= lim[0] || n > lim[1] : n) say(`way ${e.id} (${e.gate}) has a gap of ${n}`);
		if (e.gate === 'ivy' && !e.lane.some(c => c.every(([x, y]) => W.rows[y][x] === 'i'))) say(`way ${e.id} has no ivy`); if (e.lock && !e.lane[0].every(([x, y]) => W.rows[y][x] === 'D')) say(`way ${e.id} has no door`); }
	for (const r of W.rooms) { const O = W.objects.filter(o => o.room === r.id), exit = W.edges.find(e => e.lock && e.a === r.id), X = r.w >> 1, Y = r.h >> 1, seen = new Set([r.cx + ',' + r.cy]), q = [[r.cx, r.cy]]; if ('#o'.includes(W.rows[r.cy][r.cx])) say(`room ${r.id} has no middle`);
		while (q.length) { const [x, y] = q.pop(); for (const [dx, dy] of Object.values(DIR)) { const a = x + dx, b = y + dy, k = a + ',' + b; if (Math.abs(a - r.cx) > X || Math.abs(b - r.cy) > Y || seen.has(k) || '#o'.includes(W.rows[b][a])) continue; seen.add(k); q.push([a, b]); } }
		for (const e of W.edges) if (e.a === r.id || e.b === r.id) { const [dx, dy] = DIR[e.a === r.id ? e.dir : OPP[e.dir]]; if (!seen.has(r.cx + dx * X + ',' + (r.cy + dy * Y))) say(`room ${r.id} is cut off from way ${e.id}`); }
		for (const o of O) if (o.type !== 'rune' && !seen.has(o.x + ',' + o.y)) say(`${o.type} in room ${r.id} cannot be reached`);
		const get = t => O.filter(o => o.type === t && (t === 'block' || o.opens !== undefined)); if (r.vane && !O.some(o => o.type === 'vane')) say(`room ${r.id} has no vane`); if (r.holds !== undefined && !O.some(o => o.type === 'key')) say(`room ${r.id} lost its key`);
		if (!exit) continue; const k = exit.lock;
		if (k === 'plate') { const [b] = get('block'), [p] = get('plate'), n = b && p && pushes(W, r, b, p, [r.cx, r.cy]); if (!n) say(`block in room ${r.id} cannot reach the plate`); else r.pushes = n; }
		if (k === 'button' && !get('button').length) say(`room ${r.id} has no button`); if (k === 'braziers' && get('brazier').length !== 3 || k === 'twinplates' && get('plate').length !== 2) say(`room ${r.id} misses a part`);
		if (k === 'remote') { const [o] = get('rune'); if (!o || seen.has(o.x + ',' + o.y) || ![...seen].some(s => { const [x, y] = s.split(',').map(Number); return Math.hypot(x - o.x, y - o.y) < 6; })) say(`rune in room ${r.id} is wrong`); }
		if (k === 'arena' && !O.some(o => o.type === 'enemy')) say(`arena ${r.id} is empty`);
		if (k === 'windfire') { const l = get('cold-brazier'); if (l.length !== 4 || !burn(W, l, WINDS)) say(`fire in room ${r.id} cannot spread`); else if (WINDS.some(d => burn(W, l, [d]))) say(`fire in room ${r.id} needs only one wind`); }
		if (k === 'clocks') { const [dx, dy] = DIR[exit.dir], h = dx ? X : Y, rows = [4, 3, 2, 1, 0].map(i => W.rows[r.cy + dy * (h - i)][r.cx + dx * (h - i)]); let worst = 0; for (let t = 0; t < 8; t += .25) { const c = crossing(rows, t); worst = Math.max(worst, c === null ? 99 : c); } r.wait = +worst.toFixed(1); if (worst > 11) say(`spikes in room ${r.id} cannot be crossed`); if (rows.join('') !== 'BB.AA') say(`spikes in room ${r.id} are ${rows.join('')}`); }
	}
	const two = W.edges.filter(e => e.gate !== 'ledge'), deg = W.rooms.map(r => W.edges.filter(e => e.a === r.id || e.b === r.id).length), kinds = {}; W.rooms.forEach(r => kinds[r.kind] = (kinds[r.kind] || 0) + 1);
	const facts = {rooms: W.rooms.length, ways: two.length, oneWayHome: W.edges.length - two.length, linksPerRoom: +(W.edges.length / W.rooms.length).toFixed(2), deadEnds: deg.filter(d => d < 2).length, waysIntoCourtyard: deg[0], gates: two.reduce((m, e) => (m[e.gate || 'open'] = (m[e.gate || 'open'] || 0) + 1, m), {}), kinds, secretsForLater: W.rooms.filter(r => r.secret && GIFTS.indexOf(r.secret) >= r.stage).length, situationsChecked: seen.size};
	return {bad, facts};
}
module.exports = {prove, explore};
if (require.main === module) { const {bad} = prove(JSON.parse(require('fs').readFileSync(process.argv[2]))); console.log(bad.length ? bad.join('\n') : 'proved'); process.exitCode = bad.length ? 1 : 0; }
