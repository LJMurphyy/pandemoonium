'use strict';
// Runs the REAL phone page code (server/public/controller.js)
// in a fake browser against the REAL server, to check rejoin-token storage (#5).
// Run:  node --test test/controller.test.js
const { test, before, after } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const os = require('node:os');
const WebSocket = require('ws');

const SERVER_DIR = process.env.SERVER_DIR || path.join(__dirname, '..');
process.env.HOST_RECONNECT_MS ??= '300'; // short host grace period so room_closed arrives fast
const { server, rooms } = require(path.join(SERVER_DIR, 'index.js'));
const CONTROLLER = fs.readFileSync(path.join(SERVER_DIR, 'public/controller.js'), 'utf8');
const sleep = ms => new Promise(r => setTimeout(r, ms));
let port;
const sockets = new Set();
const pages = [];

before(() => new Promise(r => server.listen(0, '127.0.0.1', () => { port = server.address().port; r(); })));
after(async () => {
  for (const p of pages) p.close();
  for (const ws of sockets) ws.terminate();
  await sleep(100);
  for (const room of rooms.values()) { clearTimeout(room.hostTimer); for (const p of room.players.values()) clearTimeout(p.timer); }
  server.emit('close'); server.close();
});

// A Storage that behaves like the browser's (shared across "reloads" when passed in).
function makeStorage(data = new Map(), { blocked = false } = {}) {
  const s = {
    getItem: k => { if (blocked) throw new Error('SecurityError'); return data.has(k) ? data.get(k) : null; },
    setItem: (k, v) => { if (blocked) throw new Error('QuotaExceededError'); data.set(k, String(v)); },
    removeItem: k => { if (blocked) throw new Error('SecurityError'); data.delete(k); },
  };
  return new Proxy(s, { ownKeys: () => [...data.keys()], getOwnPropertyDescriptor: (_, k) => (data.has(k) ? { enumerable: true, configurable: true, value: data.get(k) } : undefined) });
}

// Load controller.js into a fake page. Returns helpers to click buttons and read the screen.
function openPage({ local = makeStorage(), session = makeStorage() } = {}) {
  const els = {};
  // A fake element: enough of the DOM for both the old page and the PR #32 redesign.
  const fakeEl = (id = '') => ({
    id, hidden: false, value: '', textContent: '', innerHTML: '', src: '', disabled: false, offsetWidth: 76, listeners: {},
    style: { setProperty() {} }, classList: { add() {}, remove() {}, toggle() {} },
    setAttribute() {}, focus() {}, click() { this.onclick?.(); },
    addEventListener(type, fn) { (this.listeners[type] ??= []).push(fn); },
    dispatch(type) { for (const fn of this.listeners[type] || []) fn({ preventDefault() {} }); },
    replaceChildren(...c) { this.children = c; }, setPointerCapture() {},
    querySelector() { return fakeEl(); }, querySelectorAll() { return []; }, append() {}, appendChild() {}, remove() {}, children: [], dataset: {},
    getBoundingClientRect: () => ({ left: 0, top: 0, width: 200, height: 200 }),
  });
  const el = id => (els[id] ??= fakeEl(id));
  const timers = [];
  class PageSocket extends WebSocket { constructor(url) { super(url); sockets.add(this); page.ws = this; this.on('message', d => this.onmessage?.({ data: d.toString() })); this.on('open', () => this.onopen?.()); this.on('close', () => this.onclose?.()); this.on('error', () => this.onerror?.()); } }
  const ctx = {
    document: { getElementById: el, querySelectorAll: () => [], addEventListener() {}, createElement: () => fakeEl(), hidden: false, documentElement: fakeEl('html'), body: fakeEl('body') },
    window: { addEventListener() {}, confirm: () => true, matchMedia: () => ({ matches: false, addEventListener() {} }) },
    navigator: {},
    location: { protocol: 'http:', host: `127.0.0.1:${port}`, hash: '' },
    localStorage: local, sessionStorage: session, WebSocket: PageSocket, JSON, Object,
    setTimeout: (f, ms) => { const t = setTimeout(f, ms); timers.push(t); return t; },
    clearTimeout, setInterval: (f, ms) => { const t = setInterval(f, ms); timers.push(t); return t; },
  };
  const page = {
    el, local,
    // Tap Join: old page uses joinBtn.onclick, PR #32 page submits #joinForm.
    tapJoin() { if (el('joinForm').listeners.submit) el('joinForm').dispatch('submit'); else el('joinBtn').onclick(); },
    join(code) { el('roomCode').value = code; page.tapJoin(); },
    leave() { el('leaveBtn').onclick(); },
    async until(fn, what, ms = 2000) { const end = Date.now() + ms; while (!fn()) { if (Date.now() > end) throw new Error('timed out: ' + what); await sleep(10); } },
    close() { for (const t of timers) { clearTimeout(t); clearInterval(t); } if (page.ws) { page.ws.onclose = null; page.ws.terminate(); } },
  };
  vm.runInNewContext(CONTROLLER, ctx);
  pages.push(page);
  return page;
}

function hostClient() {
  return new Promise(res => {
    const ws = new WebSocket(`ws://127.0.0.1:${port}/ws`); sockets.add(ws); ws.inbox = [];
    ws.on('message', d => ws.inbox.push(JSON.parse(d)));
    ws.sendJson = o => ws.send(JSON.stringify(o));
    ws.on('open', () => { ws.sendJson({ type: 'create_room' }); });
    const t = setInterval(() => { const m = ws.inbox.find(x => x.type === 'room_created'); if (m) { clearInterval(t); ws.code = m.code; res(ws); } }, 5);
  });
}
const joined = page => page.el('controller').hidden === false; // both page versions show #controller once in a room

test('token is saved in localStorage (not sessionStorage) after joining', async () => {
  const host = await hostClient();
  const session = makeStorage();
  const page = openPage({ session });
  page.join(host.code);
  await page.until(() => joined(page), 'join');
  assert.ok(page.local.getItem(`pandemoonium:${host.code}`)?.length >= 32);
  assert.equal(page.local.getItem('pandemoonium:last'), host.code);
  assert.equal(session.getItem(`pandemoonium:${host.code}`), null);
});

test('after Safari reloads the tab mid-round, the player gets the SAME slot back', async () => {
  const host = await hostClient();
  const local = makeStorage();
  const a = openPage({ local }); a.join(host.code); await a.until(() => joined(a), 'a join');
  const b = openPage(); b.join(host.code); await b.until(() => joined(b), 'b join');
  a.el('readyBtn').onclick(); b.el('readyBtn').onclick();
  await sleep(100);
  host.sendJson({ type: 'start_game' });
  await a.until(() => a.el('playPanel').hidden === false, 'round start');
  const before = a.el('playerLabel').textContent;

  // Safari kills the tab: page is gone, sessionStorage is wiped, localStorage survives.
  a.close();
  await sleep(100);
  const reloaded = openPage({ local, session: makeStorage() });
  assert.equal(reloaded.el('roomCode').value, host.code, 'room code should be pre-filled');
  reloaded.tapJoin();
  await reloaded.until(() => joined(reloaded), 'rejoin');
  assert.equal(reloaded.el('playerLabel').textContent, before);
  assert.equal(reloaded.el('playPanel').hidden, false);
});

test('Leave room deletes the token', async () => {
  const host = await hostClient();
  const page = openPage(); page.join(host.code); await page.until(() => joined(page), 'join');
  page.leave();
  assert.equal(page.local.getItem(`pandemoonium:${host.code}`), null);
  assert.equal(page.local.getItem('pandemoonium:last'), null);
});

test('room_closed deletes the token and returns to the join screen', async () => {
  const host = await hostClient();
  const page = openPage(); page.join(host.code); await page.until(() => joined(page), 'join');
  host.close(); // host leaves and never comes back: room closes after the (shortened) grace period
  await page.until(() => page.el('joinPanel').hidden === false, 'back to join screen');
  assert.equal(page.local.getItem(`pandemoonium:${host.code}`), null);
});

test('old rooms\' tokens are cleaned up when joining a new room', async () => {
  const local = makeStorage(new Map([['pandemoonium:AAAAAA', 'x'.repeat(48)], ['other-site-key', 'keep']]));
  const host = await hostClient();
  const page = openPage({ local }); page.join(host.code); await page.until(() => joined(page), 'join');
  assert.equal(local.getItem('pandemoonium:AAAAAA'), null);
  assert.equal(local.getItem('other-site-key'), 'keep');
});

test('blocked storage (private browsing) does not break joining', async () => {
  const host = await hostClient();
  const page = openPage({ local: makeStorage(new Map(), { blocked: true }) });
  page.join(host.code);
  await page.until(() => joined(page), 'join with blocked storage');
});
