// node tests/files-steps.test.js -- the file manager's rows on their way to a new order
// (plugins/aequalynfm/Steps.js): always the right end, never a walk that holds the shell.
const assert = require("assert");
const path = require("path");
const load = require("./jsload.js");
const S = load(path.join(__dirname, "../variants/hyprland/plugins/aequalynfm/Steps.js"));
let n = 0;
function go(now, want) {
  const steps = S.plan(now, want);
  if (steps === null) return null;
  const m = now.slice();
  for (const s of steps) {
    if (s.op === "remove") { assert(s.at >= 0 && s.at + s.count <= m.length); m.splice(s.at, s.count); }
    else if (s.op === "move") { assert(s.at < m.length && s.to < m.length && s.at !== s.to); m.splice(s.to, 0, m.splice(s.at, 1)[0]); }
    else { assert(s.at <= m.length); m.splice(s.at, 0, ...want.slice(s.from, s.from + s.count)); }
  }
  assert.deepStrictEqual(m, want); n++;
  return steps;
}
const ids = (k, f = "f") => Array.from({ length: k }, (_, i) => f + i);
const mix = a => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; } return a; };
for (let r = 0; r < 4000; r++) {
  const all = ids(1 + Math.floor(Math.random() * 14)), pick = () => mix(all).slice(Math.floor(Math.random() * all.length));
  assert(go(pick(), pick()) !== undefined);
}
assert.strictEqual(go([], ids(9)).length, 1); assert.strictEqual(go(ids(9), ids(9)).length, 0); assert.strictEqual(go([], []).length, 0);
// one file touched in a folder sorted by date, either way: a step or two, not one for each row
const big = ids(20000);
assert(go(big, big.slice(1).concat(big[0])).length <= 2); assert(go(big, [big[19999]].concat(big.slice(0, -1))).length <= 2);
assert(go(big, big.filter((_, i) => i !== 5000)).length === 1);
// the whole of it turned round, mixed up, or another folder altogether: a new list, at once
const t = Date.now();
for (const want of [big.slice().reverse(), mix(big), ids(20000, "g"), big.filter((_, i) => i % 2), big.concat(ids(400, "a")).sort()]) assert.strictEqual(S.plan(big, want), null), n++;
go(big, big.slice(0, 9000).concat(ids(5000, "h"), big.slice(9000)));
assert(Date.now() - t < 2000, "slow: " + (Date.now() - t) + " ms");
console.log("files steps: " + n + " checks passed");
