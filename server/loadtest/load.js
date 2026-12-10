'use strict';
// PandeMOOnium relay load test.
// Starts the real server as a separate process, connects 1 host + 4 phones, floods input,
// and measures throughput, drops, latency, button delivery, and abuse impact.
//
// Run:   node loadtest/load.js
// Other server copy:   SERVER_DIR=/path/to/server node loadtest/load.js
// Deployed server:      TARGET_URL=wss://pandemoonium.onrender.com/ws node loadtest/load.js   (no CPU numbers; lag includes internet round trip)
const path = require('node:path');
const os = require('node:os');
const { spawn, execSync } = require('node:child_process');
const WebSocket = require('ws');

const SERVER_DIR = process.env.SERVER_DIR || path.join(__dirname, '..');
const PORT = 3999;
const URL = process.env.TARGET_URL || `ws://127.0.0.1:${PORT}/ws`;
const REMOTE = !!process.env.TARGET_URL;
const sleep = ms => new Promise(r => setTimeout(r, ms));

function connect() {
  return new Promise((res, rej) => {
    const ws = new WebSocket(URL);
    ws.inbox = [];
    ws.handlers = [];
    ws.on('message', raw => { const m = JSON.parse(raw); for (const h of ws.handlers) h(m); ws.inbox.push(m); });
    ws.sendJson = o => ws.send(JSON.stringify(o));
    ws.waitFor = (type, pred = () => true) => new Promise(r => {
      const hit = ws.inbox.find(m => m.type === type && pred(m));
      if (hit) return r(hit);
      const h = m => { if (m.type === type && pred(m)) { ws.handlers.splice(ws.handlers.indexOf(h), 1); r(m); } };
      ws.handlers.push(h);
    });
    ws.on('open', () => res(ws)); ws.on('error', rej);
  });
}

function pct(arr, p) { if (!arr.length) return NaN; const s = [...arr].sort((a, b) => a - b); return s[Math.min(s.length - 1, Math.floor(p / 100 * s.length))]; }
const fmt = n => (Number.isFinite(n) ? n.toFixed(2) : '—');

function cpuOf(pid) { try { return parseFloat(execSync(`ps -o %cpu= -p ${pid}`).toString().trim()) || 0; } catch { return NaN; } }

async function setupRoom(nPhones, impostorIndex = -1) {
  const host = await connect();
  host.sendJson({ type: 'create_room' });
  const { code } = await host.waitFor('room_created');
  const phones = [];
  for (let i = 0; i < nPhones; i++) {
    const p = await connect();
    p.sendJson({ type: 'join_room', code });
    const j = await p.waitFor('joined');
    p.id = j.playerId; phones.push(p);
    p.sendJson({ type: 'ready', ready: true });
  }
  await host.waitFor('players', m => m.players.length === nPhones && m.players.every(x => x.ready));
  host.sendJson({ type: 'start_game' });
  await host.waitFor('game_started');
  const roles = {}; phones.forEach((p, i) => (roles[p.id] = i === impostorIndex ? 'impostor' : 'barista'));
  host.sendJson({ type: 'assign_roles', roles });
  await Promise.all(phones.map(p => p.waitFor('role')));
  return { host, phones };
}

// Each phone encodes a sequence number in x (x = seq / 1e7, stays < 1 so the server doesn't rescale it).
function startPhone(phone, { hz, buttonEveryMs = 0, toggleEveryMsg = false }) {
  const stats = { sent: 0, sendTimes: new Map(), buttonChangesSent: 0, action: false };
  let seq = 0, lastButton = Date.now();
  const tick = () => {
    seq++;
    let changed = false;
    if (toggleEveryMsg) { stats.action = !stats.action; changed = true; }
    else if (buttonEveryMs && Date.now() - lastButton >= buttonEveryMs) { stats.action = !stats.action; lastButton = Date.now(); changed = true; }
    if (changed) stats.buttonChangesSent++;
    stats.sendTimes.set(seq, process.hrtime.bigint());
    phone.sendJson({ type: 'input', x: seq / 1e7, y: 0, action: stats.action, sabotage: false });
    stats.sent++;
  };
  // Send in small bursts on a fast timer to hit high rates reliably.
  const intervalMs = 5;
  const perTick = hz * intervalMs / 1000;
  let carry = 0;
  stats.timer = setInterval(() => { carry += perTick; while (carry >= 1) { tick(); carry--; } }, intervalMs);
  return stats;
}

function collect(host, phones, statsByPhone) {
  const r = new Map(phones.map(p => [p.id, { received: 0, lat: [], buttonChangesRecv: 0, lastAction: false }]));
  host.handlers.push(m => {
    if (m.type !== 'input') return;
    const rec = r.get(m.playerId); if (!rec) return;
    const st = statsByPhone.get(m.playerId);
    const seq = Math.round(m.x * 1e7);
    const t0 = st.sendTimes.get(seq);
    if (t0) rec.lat.push(Number(process.hrtime.bigint() - t0) / 1e6);
    rec.received++;
    if (m.action !== rec.lastAction) { rec.buttonChangesRecv++; rec.lastAction = m.action; }
  });
  return r;
}

async function scenario(name, phoneConfigs, seconds, serverPid) {
  console.log(`\n=== ${name} (${seconds}s) ===`);
  const { host, phones } = await setupRoom(phoneConfigs.length, -1);
  const statsByPhone = new Map();
  phones.forEach((p, i) => statsByPhone.set(p.id, startPhone(p, phoneConfigs[i])));
  const recv = collect(host, phones, statsByPhone);
  const cpu = [];
  const cpuTimer = setInterval(() => { if (serverPid) cpu.push(cpuOf(serverPid)); }, 500);
  await sleep(seconds * 1000);
  for (const s of statsByPhone.values()) clearInterval(s.timer);
  clearInterval(cpuTimer);
  await sleep(REMOTE ? 1500 : 300); // let in-flight messages land

  console.log('phone | role      | sent/s | fwd/s | dropped | btn changes sent→recv | lag p50 / p95 / max (ms)');
  phones.forEach((p, i) => {
    const s = statsByPhone.get(p.id), r = recv.get(p.id);
    const label = phoneConfigs[i].label || 'normal';
    const dropPct = 100 * (1 - r.received / s.sent);
    console.log(`  P${i + 1}  | ${label.padEnd(9)} | ${String(Math.round(s.sent / seconds)).padStart(6)} | ${String(Math.round(r.received / seconds)).padStart(5)} | ${fmt(dropPct).padStart(6)}% | ${String(s.buttonChangesSent).padStart(8)} → ${String(r.buttonChangesRecv).padEnd(8)} | ${fmt(pct(r.lat, 50))} / ${fmt(pct(r.lat, 95))} / ${fmt(Math.max(...r.lat))}`);
  });
  const avgCpu = cpu.filter(Number.isFinite);
  if (serverPid) console.log(`server CPU: avg ${fmt(avgCpu.reduce((a, b) => a + b, 0) / (avgCpu.length || 1))}%  peak ${fmt(Math.max(...avgCpu))}%`);
  host.close(); phones.forEach(p => p.close());
  await sleep(200);
}

(async () => {
  if (REMOTE) {
    console.log(`Server under test: ${URL} (remote)`);
    await scenario('Realistic: 4 phones, 30 msgs/s joystick, button every 300ms',
      Array.from({ length: 4 }, () => ({ hz: 30, buttonEveryMs: 300 })), 5, null);
    await scenario('Worst-case real phones: 4 phones, 120 msgs/s (fast touchscreen), button every 150ms',
      Array.from({ length: 4 }, () => ({ hz: 120, buttonEveryMs: 150 })), 5, null);
    await scenario('Abuse: 3 normal phones @60/s + 1 phone toggling INTERACT on every message @1000/s',
      [{ hz: 60, buttonEveryMs: 200 }, { hz: 60, buttonEveryMs: 200 }, { hz: 60, buttonEveryMs: 200 }, { hz: 1000, toggleEveryMsg: true, label: 'ABUSER' }], 5, null);
    process.exit(0);
  }
  console.log(`Server under test: ${SERVER_DIR}`);
  const server = spawn(process.execPath, ['index.js'], { cwd: SERVER_DIR, env: { ...process.env, PORT: String(PORT), HOST: '127.0.0.1' }, stdio: ['ignore', 'pipe', 'inherit'] });
  await new Promise((res, rej) => { server.stdout.on('data', d => { if (String(d).includes('PandeMOOnium')) res(); }); server.on('exit', c => rej(new Error('server exited ' + c))); });
  try {
    await scenario('Realistic: 4 phones, 30 msgs/s joystick, button every 300ms',
      Array.from({ length: 4 }, () => ({ hz: 30, buttonEveryMs: 300 })), 5, server.pid);
    await scenario('Worst-case real phones: 4 phones, 120 msgs/s (fast touchscreen), button every 150ms',
      Array.from({ length: 4 }, () => ({ hz: 120, buttonEveryMs: 150 })), 5, server.pid);
    await scenario('Abuse: 3 normal phones @60/s + 1 phone toggling INTERACT on every message @1000/s',
      [{ hz: 60, buttonEveryMs: 200 }, { hz: 60, buttonEveryMs: 200 }, { hz: 60, buttonEveryMs: 200 }, { hz: 1000, toggleEveryMsg: true, label: 'ABUSER' }], 5, server.pid);
  } finally {
    server.kill();
  }
})().catch(e => { console.error(e); process.exit(1); });
