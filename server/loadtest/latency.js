'use strict';
// PandeMOOnium latency probe.
// Measures what players feel: page load (shows Render cold starts), connect time,
// phone -> game delay for button presses, and game -> phone delay for private messages.
// Phone and "game" both run on this laptop, so each delay = laptop -> Render -> laptop.
//
// Run:   node loadtest/latency.js                      (tests the live Render server)
//        TARGET=http://127.0.0.1:3000 node loadtest/latency.js   (tests a local `npm start` server)
//        SECONDS=30 node loadtest/latency.js           (longer run)
const path = require('node:path');
const WebSocket = require('ws');

const TARGET = (process.env.TARGET || 'https://pandemoonium.onrender.com').replace(/\/$/, '');
const WS_URL = TARGET.replace(/^http/, 'ws') + '/ws';
const SECONDS = Number(process.env.SECONDS || 15);
const sleep = ms => new Promise(r => setTimeout(r, ms));
const now = () => Number(process.hrtime.bigint()) / 1e6;

function stats(name, arr) {
  if (!arr.length) return console.log(`  ${name}: no samples`);
  const s = [...arr].sort((a, b) => a - b);
  const at = p => s[Math.min(s.length - 1, Math.floor(p / 100 * s.length))];
  const spikes = s.filter(x => x > 150).length;
  console.log(`  ${name}: ${s.length} samples | fastest ${s[0].toFixed(0)} ms | typical ${at(50).toFixed(0)} ms | 95% under ${at(95).toFixed(0)} ms | slowest ${s[s.length - 1].toFixed(0)} ms | ${spikes} spikes over 150 ms`);
}

function connect() {
  return new Promise((res, rej) => {
    const t0 = now();
    const ws = new WebSocket(WS_URL);
    ws.handlers = [];
    ws.on('message', raw => { const m = JSON.parse(raw); for (const h of [...ws.handlers]) h(m); });
    ws.sendJson = o => ws.send(JSON.stringify(o));
    ws.once = (type, pred = () => true) => new Promise(r => {
      const h = m => { if (m.type === type && pred(m)) { ws.handlers.splice(ws.handlers.indexOf(h), 1); r(m); } };
      ws.handlers.push(h);
    });
    ws.on('open', () => { ws.connectMs = now() - t0; res(ws); });
    ws.on('error', rej);
  });
}

(async () => {
  console.log(`Target: ${TARGET}   (${new Date().toLocaleString()})\n`);

  console.log('1) Phone page load (a long first one = server was asleep and had to wake up)');
  for (let i = 1; i <= 3; i++) {
    const t0 = now();
    const r = await fetch(`${TARGET}/?probe=${Date.now()}`);
    await r.text();
    const ms = now() - t0;
    console.log(`  load ${i}: HTTP ${r.status} in ${ms.toFixed(0)} ms${ms > 5000 ? '   <-- cold start (server was asleep)' : ''}`);
  }

  console.log('\n2) Connecting (game + 2 phones)');
  const host = await connect();
  host.sendJson({ type: 'create_room' });
  const created = await host.once('room_created');
  const phones = [];
  for (let i = 0; i < 2; i++) {
    const p = await connect();
    p.sendJson({ type: 'join_room', code: created.code });
    p.info = await p.once('joined');
    phones.push(p);
  }
  console.log(`  game connect ${host.connectMs.toFixed(0)} ms | phone connects ${phones.map(p => p.connectMs.toFixed(0) + ' ms').join(', ')}`);

  for (const p of phones) p.sendJson({ type: 'ready', ready: true });
  await host.once('players', m => m.players.length === 2 && m.players.every(x => x.ready));
  host.sendJson({ type: 'start_game' });
  await host.once('game_started');

  console.log(`\n3) Playing for ${SECONDS}s: phone presses INTERACT every 100 ms, game pings a phone every 100 ms`);
  const toGame = [], toPhone = [];
  let sentAt = 0, action = false, pingAt = 0, sent = 0, received = 0;
  host.handlers.push(m => { if (m.type === 'input' && m.playerId === phones[0].info.playerId) received++; });
  // Timing sample only when the reply matches the press still in flight (a press slower than 100 ms is counted above but not timed).
  host.handlers.push(m => { if (m.type === 'input' && m.playerId === phones[0].info.playerId && m.action === action && sentAt) { toGame.push(now() - sentAt); sentAt = 0; } });
  phones[1].handlers.push(m => { if (m.type === 'ping' && pingAt) { toPhone.push(now() - pingAt); pingAt = 0; } });
  const end = now() + SECONDS * 1000;
  while (now() < end) {
    action = !action; sentAt = now(); sent++;
    phones[0].sendJson({ type: 'input', x: 0.5, y: 0, action, sabotage: false });
    pingAt = now();
    host.sendJson({ type: 'to_player', playerId: phones[1].info.playerId, msg: { type: 'ping' } });
    await sleep(100);
  }
  await sleep(500);

  stats('phone -> game (button press)', toGame);
  stats('game -> phone (private message)', toPhone);
  console.log(`  button presses: ${sent} sent, ${received} arrived at the game, ${sent - received} missing`);

  console.log('\nWhat the numbers mean: under ~80 ms feels instant; 100-150 ms is noticeable; spikes over 150 ms feel like a stutter.');
  for (const p of phones) p.close();
  host.close();
  setTimeout(() => process.exit(0), 300);
})().catch(e => { console.error('Probe failed:', e.message); process.exit(1); });
