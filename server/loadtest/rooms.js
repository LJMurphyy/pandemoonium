'use strict';
// PandeMOOnium multi-room test.
// Many rooms play at the same time: each has 1 game + 4 phones, every phone sends its joystick
// 10x/second and flips INTERACT every 300 ms (like real play). Checks:
//   - every room works at once
//   - nothing leaks between rooms (a game only ever hears its own players)
//   - no button presses lost, and how fast they arrive
//
// Run:   ROOMS=10 node loadtest/rooms.js                                   (local copy of the server, started for you)
//        ROOMS=10 TARGET=https://pandemoonium.onrender.com node loadtest/rooms.js   (live Render server)
//        SECONDS=20 to play longer.
const path = require('node:path');
const os = require('node:os');
const { spawn } = require('node:child_process');
const WebSocket = require('ws');

const SERVER_DIR = process.env.SERVER_DIR || path.join(__dirname, '..');
const PORT = 3998;
const TARGET = (process.env.TARGET || `http://127.0.0.1:${PORT}`).replace(/\/$/, '');
const WS_URL = TARGET.replace(/^http/, 'ws') + '/ws';
const ROOMS = Number(process.env.ROOMS || 10);
const SECONDS = Number(process.env.SECONDS || 15);
const sleep = ms => new Promise(r => setTimeout(r, ms));
const now = () => Number(process.hrtime.bigint()) / 1e6;

function connect() {
  return new Promise((res, rej) => {
    const ws = new WebSocket(WS_URL);
    ws.handlers = [];
    ws.on('message', raw => { const m = JSON.parse(raw); for (const h of [...ws.handlers]) h(m); });
    ws.sendJson = o => { if (ws.readyState === 1) ws.send(JSON.stringify(o)); };
    ws.once = (type, pred = () => true) => new Promise(r => {
      const h = m => { if (m.type === type && pred(m)) { ws.handlers.splice(ws.handlers.indexOf(h), 1); r(m); } };
      ws.handlers.push(h);
    });
    ws.on('open', () => res(ws));
    ws.on('error', rej);
  });
}

async function makeRoom() {
  const host = await connect();
  host.sendJson({ type: 'create_room' });
  const { code } = await host.once('room_created');
  const phones = [];
  for (let i = 0; i < 4; i++) {
    const p = await connect();
    p.sendJson({ type: 'join_room', code });
    p.info = await p.once('joined');
    phones.push(p);
  }
  for (const p of phones) p.sendJson({ type: 'ready', ready: true });
  await host.once('players', m => m.players.length === 4 && m.players.every(x => x.ready));
  host.sendJson({ type: 'start_game' });
  await host.once('game_started');
  return { code, host, phones, ids: new Set(phones.map(p => p.info.playerId)) };
}

function pct(s, p) { return s[Math.min(s.length - 1, Math.floor(p / 100 * s.length))]; }

(async () => {
  let server = null;
  if (!process.env.TARGET) {
    server = spawn(process.execPath, ['index.js'], { cwd: SERVER_DIR, env: { ...process.env, PORT: String(PORT), HOST: '127.0.0.1' }, stdio: 'ignore' });
    await sleep(700);
  }
  console.log(`Target: ${TARGET} | ${ROOMS} rooms x (1 game + 4 phones) = ${ROOMS * 5} connections | ${SECONDS}s of play\n`);

  const t0 = now();
  const rooms = [];
  for (let i = 0; i < ROOMS; i += 5) rooms.push(...await Promise.all(Array.from({ length: Math.min(5, ROOMS - i) }, makeRoom)));
  console.log(`All ${rooms.length} rooms created, filled and started in ${((now() - t0) / 1000).toFixed(1)}s. Codes: ${rooms.map(r => r.code).join(' ')}`);

  let leaks = 0, sent = 0, arrived = 0;
  const lag = [];
  for (const r of rooms) {
    r.host.handlers.push(m => {
      if (m.type !== 'input') return;
      if (!r.ids.has(m.playerId)) { leaks++; return; }
      const p = r.phones.find(x => x.info.playerId === m.playerId);
      if (p.pressAt && m.action === p.action) { lag.push(now() - p.pressAt); p.pressAt = 0; arrived++; }
    });
    for (const p of r.phones) { p.action = false; p.pressAt = 0; }
  }

  const end = now() + SECONDS * 1000;
  let tick = 0;
  while (now() < end) {
    tick++;
    for (const r of rooms) for (const p of r.phones) {
      const press = tick % 3 === 0 && !p.pressAt; // flip INTERACT about every 300 ms
      if (press) { p.action = !p.action; p.pressAt = now(); sent++; }
      p.sendJson({ type: 'input', x: Math.cos(tick / 5), y: Math.sin(tick / 5), action: p.action, sabotage: false });
    }
    await sleep(100);
  }
  await sleep(800);

  const s = [...lag].sort((a, b) => a - b);
  const msgs = Math.round(rooms.length * 4 * 10 * SECONDS);
  console.log(`\nMessages sent by phones: ~${msgs} (~${rooms.length * 40}/second)`);
  console.log(`Button presses: ${sent} sent, ${arrived} arrived at the right game, ${sent - arrived} missing`);
  console.log(`Leaks between rooms: ${leaks} ${leaks === 0 ? '(good: every game only heard its own players)' : '<-- PROBLEM'}`);
  if (s.length) console.log(`Press -> game delay: typical ${pct(s, 50).toFixed(0)} ms | 95% under ${pct(s, 95).toFixed(0)} ms | slowest ${s[s.length - 1].toFixed(0)} ms`);

  for (const r of rooms) { r.host.close(); for (const p of r.phones) p.close(); }
  if (server) server.kill();
  setTimeout(() => process.exit(leaks || sent - arrived > rooms.length * 4 ? 1 : 0), 300);
})().catch(e => { console.error('Test failed:', e.message); process.exit(1); });
