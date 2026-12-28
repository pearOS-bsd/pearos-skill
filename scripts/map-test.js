// Checks for the code map page (site/index.html), no dependencies: node scripts/map-test.js
// Both scripts must parse; the worker (data and search) is run here against a tiny index.
'use strict';
const fs = require('fs'), path = require('path'), assert = require('assert'), vm = require('vm');
const html = fs.readFileSync(path.join(__dirname, '..', 'site', 'index.html'), 'utf8');
const worker = html.match(/<script type="text\/js-worker" id="wk">\n([\s\S]*?)<\/script>/)[1];
const app = html.match(/<\/script>\n<script>\n([\s\S]*?)<\/script>\n<\/body>/)[1];
new vm.Script(app); // syntax only: it needs a browser

const index = { updated: 1, nl: 1, repos: ['d', 'dyld'], files: ['d/src/launchd.c', 'dyld/src/loader.c', 'dyld/test/boot.sh'],
  x: [0, 1, 0, 0], y: [0, 0, 1, 0], z: [0, 0, 0, 1], r: [0, 0, 1, 1], f: [0, 0, 1, 2], l: [10, 40, 5, 1], e: [20, 50, 9, 3],
  t: ['int main(void)\n{\n  bootstrap();', 'static int x;', '/* used by launchd */\nint load(void);', '#!/bin/sh\necho bootstrap'], links: [[0, 2, 0.95]] };
let gets = 0, etag = 'a';
const out = [];
const ctx = vm.createContext({ postMessage: m => out.push(m), fetch: async (u, o) => {
  if (o.method !== 'HEAD') gets++;
  return { ok: true, status: 200, headers: { get: k => (k === 'etag' ? etag : null) }, json: async () => index };
} });
vm.runInContext(worker, ctx);
const call = async m => { out.length = 0; await ctx.onmessage({ data: m }); return out[0]; };
let id = 0;
const search = async (q, hidden = []) => { const r = await call({ type: 'search', id: ++id, q, hidden, n: 50 }); const names = Array.from(r.ids, i => index.files[i]); return { names, hits: r.hits }; };

(async () => {
  const data = await call({ type: 'load', url: 'points.json' });
  assert.strictEqual(data.files.length, 3);
  assert.strictEqual(data.dups.length, 1);
  assert.strictEqual((await call({ type: 'check' })).type, 'same');
  assert.strictEqual(gets, 1, 'unchanged index must not be downloaded again');
  etag = 'b';
  await call({ type: 'check' });
  assert.strictEqual(gets, 2);
  assert.deepStrictEqual((await search('launchd')).names, ['d/src/launchd.c', 'dyld/src/loader.c'], 'file name ranks before text');
  assert.deepStrictEqual((await search('launchd load')).names, ['dyld/src/loader.c'], 'all words must match');
  assert.deepStrictEqual((await search('repo:d')).names, ['d/src/launchd.c'], 'an exact repository name wins');
  assert.deepStrictEqual((await search('ext:sh bootstrap')).names, ['dyld/test/boot.sh']);
  assert.deepStrictEqual((await search('path:src ext:.c')).names.length, 2);
  assert.deepStrictEqual((await search('"int main"')).names, ['d/src/launchd.c']);
  assert.deepStrictEqual((await search('launchd', ['d'])).names, ['dyld/src/loader.c'], 'hidden repositories are not searched');
  assert.strictEqual((await search('bootstrap')).hits.find(h => h.i === 0).lines[0].l, 12, 'exact line number');
  assert.strictEqual((await call({ type: 'chunks', i: 0 })).ch.length, 2);
  console.log('map-test: ok');
})().catch(e => { console.error(e); process.exit(1); });
