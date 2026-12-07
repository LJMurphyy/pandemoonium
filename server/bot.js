#!/usr/bin/env node
'use strict';
// Dummy players for testing. Joins the room your Godot game is hosting and readies up.
//
//   cd server
//   npm run bot                  one bot, stands still
//   npm run bot -- 2 --wander    two bots that walk around during the round
//   npm run bot -- --code 3FA9C1 --server wss://pandemoonium.onrender.com/ws
//
// Bots always go to pandemoonium2 (the test server) unless you pass --server. With no
// --code it reads the room Godot last created (Godot saves it to user://current_room.json
// when you press Create Room). Ctrl+C makes the bots leave.

const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const WebSocket = require('ws');

const args = process.argv.slice(2);
const flag = name => { const i = args.indexOf(name); return i >= 0 ? args[i + 1] : undefined; };
const count = Math.min(3, Math.max(1, Number(args.find(a => /^\d+$/.test(a))) || 1));
const wander = args.includes('--wander');

// Godot's user:// folder for this project, per OS.
function godotRoomFile() {
  const app = path.join('Godot', 'app_userdata', 'PandeMOOnium', 'current_room.json');
  if (process.platform === 'darwin') return path.join(os.homedir(), 'Library', 'Application Support', app);
  if (process.platform === 'win32') return path.join(process.env.APPDATA || path.join(os.homedir(), 'AppData', 'Roaming'), app);
  return path.join(process.env.XDG_DATA_HOME || path.join(os.homedir(), '.local', 'share'), app.replace('Godot', 'godot'));
}

const TEST_SERVER = 'wss://pandemoonium2.onrender.com/ws';
let server = flag('--server') || TEST_SERVER;
let code = flag('--code');
if (!code) {
  const file = godotRoomFile();
  let saved;
  try { saved = JSON.parse(fs.readFileSync(file, 'utf8')); }
  catch {
    console.error(`No room found. Press Create Room in the game first (looked for ${file}),\nor pass --code ABC123`);
    process.exit(1);
  }
  code = saved.code;
  if (saved.server && saved.server !== server) console.warn(`(Godot made that room on ${saved.server}; the bots are going to ${server}. Set Godot's server to pandemoonium2 under Advanced if joining fails.)`);
  const ageMin = (Date.now() / 1000 - Number(saved.at || 0)) / 60;
  if (ageMin > 120) console.warn(`(That room was made ${Math.round(ageMin / 60)} h ago; if joining fails, make a new room.)`);
}
code = String(code).toUpperCase();
console.log(`Joining room ${code} on ${server} with ${count} bot${count > 1 ? 's' : ''}${wander ? ' (wandering)' : ''}…`);

const bots = [];
function startBot(n) {
  const ws = new WebSocket(server);
  const bot = { ws, n, name: `Bot ${n}`, number: 0, phase: 'lobby', dir: { x: 0, y: 0 } };
  bots.push(bot);
  const send = msg => { if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(msg)); };
  ws.on('open', () => send({ type: 'join_room', code, name: bot.name }));
  ws.on('message', raw => {
    let m; try { m = JSON.parse(raw); } catch { return; }
    if (m.type === 'joined') {
      bot.number = m.number; bot.phase = m.phase || 'lobby';
      console.log(`${bot.name}: joined as P${m.number}`);
      send({ type: 'ready', ready: true });
    } else if (m.type === 'players') {
      bot.phase = m.phase || bot.phase;
      // Back in the lobby after Play Again: ready up again.
      const me = (m.players || []).find(p => p.number === bot.number);
      if (bot.phase === 'lobby' && me && !me.ready) send({ type: 'ready', ready: true });
    } else if (m.type === 'role') {
      console.log(`${bot.name}: role ${m.role}`);
    } else if (m.type === 'room_closed') {
      console.log(`${bot.name}: host closed the room`); ws.close();
    } else if (m.type === 'error') {
      console.log(`${bot.name}: ${m.message}`);
    }
  });
  ws.on('close', () => { console.log(`${bot.name}: disconnected`); if (bots.every(b => b.ws.readyState === WebSocket.CLOSED)) process.exit(0); });
  ws.on('error', err => console.log(`${bot.name}: ${err.message}`));

  if (wander) {
    // New random heading now and then (sometimes stop), joystick updates 10x a second.
    setInterval(() => {
      if (Math.random() < 0.25) { bot.dir = { x: 0, y: 0 }; return; }
      const a = Math.random() * Math.PI * 2;
      bot.dir = { x: Math.cos(a), y: Math.sin(a) };
    }, 900);
    setInterval(() => {
      if (bot.phase === 'playing') send({ type: 'input', ...bot.dir, action: false, sabotage: false });
    }, 100);
  }
  return bot;
}

for (let i = 1; i <= count; i++) startBot(i);

process.on('SIGINT', () => {
  console.log('\nBots leaving…');
  for (const b of bots) { try { b.ws.send(JSON.stringify({ type: 'leave_room' })); } catch {} b.ws.close(); }
  setTimeout(() => process.exit(0), 300);
});
