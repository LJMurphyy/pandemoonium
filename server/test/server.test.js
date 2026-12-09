'use strict';
// End-to-end tests for the relay server: rooms, joining, roles, input, reconnecting,
// rate limits, meetings and voting. Uses REAL WebSocket connections against the real
// server on a random port. Run with:  npm test
const { test, describe, before, after } = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const WebSocket = require('ws');
const path = require('node:path');
const os = require('node:os');
// Which server to test. Default: the real repo's server/ folder (whatever branch you have checked out).
// Override with:  SERVER_DIR=/some/other/server node --test ...
const SERVER_DIR = process.env.SERVER_DIR || path.join(__dirname, '..');
console.log(`Testing server at: ${SERVER_DIR}`);
// Short host grace period so the 'room closes after the grace period' test runs fast (#3).
process.env.HOST_RECONNECT_MS ??= '400';
const { server, rooms } = require(path.join(SERVER_DIR, 'index.js'));

let port;
const sockets = new Set();

before(() => new Promise(res => server.listen(0, '127.0.0.1', () => { port = server.address().port; res(); })));
after(async () => {
  for (const ws of sockets) ws.terminate();
  await sleep(100); // let the server process those disconnects before clearing its timers
  for (const room of rooms.values()) { clearTimeout(room.hostTimer); for (const p of room.players.values()) clearTimeout(p.timer); }
  server.emit('close'); // stops heartbeat interval
  server.close();
});

// ---------- helpers ----------
const sleep = ms => new Promise(r => setTimeout(r, ms));

function client() {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(`ws://127.0.0.1:${port}/ws`);
    sockets.add(ws);
    ws.inbox = [];
    ws.waiters = [];
    ws.on('message', raw => {
      const msg = JSON.parse(raw.toString());
      ws.inbox.push(msg);
      ws.waiters = ws.waiters.filter(w => (w.match(msg) ? (w.resolve(msg), false) : true));
    });
    ws.sendJson = obj => ws.send(JSON.stringify(obj));
    // Wait for a message matching type (+ optional predicate). Checks already-received messages first.
    ws.next = (type, pred = () => true, timeout = 1000) => {
      const match = m => m.type === type && pred(m);
      const idx = ws.inbox.findIndex(match);
      if (idx !== -1) return Promise.resolve(ws.inbox.splice(idx, 1)[0]);
      return new Promise((res, rej) => {
        const t = setTimeout(() => rej(new Error(`timed out waiting for "${type}"`)), timeout);
        ws.waiters.push({ match: m => match(m) && ws.inbox.splice(ws.inbox.indexOf(m), 1), resolve: m => { clearTimeout(t); res(m); } });
      });
    };
    // Assert that NO message of this type arrives within `ms`.
    ws.none = async (type, ms = 150) => {
      await sleep(ms);
      assert.equal(ws.inbox.some(m => m.type === type), false, `unexpected "${type}" message`);
    };
    ws.clear = () => { ws.inbox.length = 0; };
    ws.on('open', () => resolve(ws));
    ws.on('error', reject);
  });
}

async function hostRoom() {
  const host = await client();
  host.sendJson({ type: 'create_room' });
  const { code } = await host.next('room_created');
  return { host, code };
}

async function join(code, extra = {}) {
  const phone = await client();
  phone.sendJson({ type: 'join_room', code, ...extra });
  const joined = await phone.next('joined');
  phone.id = joined.playerId; phone.number = joined.number; phone.token = joined.token;
  return phone;
}

// Room with N joined + ready players, game started.
async function startedGame(n = 2) {
  const { host, code } = await hostRoom();
  const phones = [];
  for (let i = 0; i < n; i++) phones.push(await join(code));
  for (const p of phones) p.sendJson({ type: 'ready', ready: true });
  await host.next('players', m => m.players.length === n && m.players.every(p => p.ready));
  host.sendJson({ type: 'start_game' });
  await host.next('game_started');
  return { host, code, phones };
}

function httpGet(path) {
  return new Promise((resolve, reject) => {
    http.get({ host: '127.0.0.1', port, path }, res => {
      let body = '';
      res.on('data', c => (body += c));
      res.on('end', () => resolve({ status: res.statusCode, body }));
    }).on('error', reject);
  });
}

// ---------- tests ----------
describe('Rooms & joining', () => {
  test('create_room returns a 6-character code', async () => {
    const { code } = await hostRoom();
    assert.match(code, /^[A-F0-9]{6}$/);
  });

  test('a host cannot create a second room on the same connection', async () => {
    const { host } = await hostRoom();
    host.sendJson({ type: 'create_room' });
    assert.match((await host.next('error')).message, /Already in a room/);
  });

  test('joining a room that does not exist gives an error', async () => {
    const phone = await client();
    phone.sendJson({ type: 'join_room', code: 'ZZZZZZ' });
    assert.match((await phone.next('error')).message, /not found/);
  });

  test('room codes are case-insensitive and trimmed', async () => {
    const { host, code } = await hostRoom();
    await join(`  ${code.toLowerCase()} `);
    await host.next('player_joined');
  });

  test('host is told when a player joins', async () => {
    const { host, code } = await hostRoom();
    const phone = await join(code);
    const msg = await host.next('player_joined');
    assert.equal(msg.playerId, phone.id);
    assert.equal(msg.number, 1);
  });

  test('a 5th player is rejected', async () => {
    const { code } = await hostRoom();
    for (let i = 0; i < 4; i++) await join(code);
    const fifth = await client();
    fifth.sendJson({ type: 'join_room', code });
    assert.match((await fifth.next('error')).message, /full/);
  });

  test('player numbers 1-4 are unique and fill gaps after someone leaves', async () => {
    const { code } = await hostRoom();
    const [a, b, c] = [await join(code), await join(code), await join(code)];
    assert.deepEqual([a.number, b.number, c.number], [1, 2, 3]);
    b.sendJson({ type: 'leave_room' });
    await b.next('left_room');
    const d = await join(code);
    assert.equal(d.number, 2);
  });

  test('new players cannot join after the game starts', async () => {
    const { code } = await startedGame(2);
    const late = await client();
    late.sendJson({ type: 'join_room', code });
    assert.match((await late.next('error')).message, /Round started/);
  });
});

describe('Ready & start', () => {
  test('cannot start with fewer than 2 players', async () => {
    const { host, code } = await hostRoom();
    const p = await join(code);
    p.sendJson({ type: 'ready', ready: true });
    await host.next('players', m => m.players[0]?.ready);
    host.sendJson({ type: 'start_game' });
    assert.match((await host.next('error')).message, /Need 2/);
  });

  test('cannot start until everyone is ready', async () => {
    const { host, code } = await hostRoom();
    const a = await join(code); await join(code);
    a.sendJson({ type: 'ready', ready: true });
    await host.next('players', m => m.players.some(p => p.ready));
    host.sendJson({ type: 'start_game' });
    assert.match((await host.next('error')).message, /ready/);
  });

  test('starting the game tells host and updates phase for phones', async () => {
    const { phones } = await startedGame(2);
    await phones[0].next('players', m => m.phase === 'playing');
  });

  test('a phone cannot start the game (host-only command)', async () => {
    const { host, code } = await hostRoom();
    const a = await join(code), b = await join(code);
    a.sendJson({ type: 'ready', ready: true }); b.sendJson({ type: 'ready', ready: true });
    await host.next('players', m => m.players.length === 2 && m.players.every(p => p.ready));
    a.sendJson({ type: 'start_game' });
    await host.none('game_started');
  });
});

describe('Roles & privacy', () => {
  test('each phone receives only its own role', async () => {
    const { host, phones: [a, b, c] } = await startedGame(3);
    host.sendJson({ type: 'assign_roles', roles: { [a.id]: 'impostor', [b.id]: 'barista', [c.id]: 'barista' } });
    assert.equal((await a.next('role')).role, 'impostor');
    assert.equal((await b.next('role')).role, 'barista');
    assert.equal((await c.next('role')).role, 'barista');
    await a.none('role'); // nobody gets a second role message
  });

  test('roster updates never include anyone\'s role', async () => {
    const { host, phones: [a, b] } = await startedGame(2);
    host.sendJson({ type: 'assign_roles', roles: { [a.id]: 'impostor' } });
    await a.next('role');
    b.sendJson({ type: 'ready', ready: false }); // ignored in game, but trigger a roster via leave/rejoin instead:
    a.close();
    const roster = await b.next('players', m => m.players.some(p => !p.connected));
    for (const p of roster.players) assert.equal('role' in p, false);
  });

  test('a phone cannot assign roles (host-only command)', async () => {
    const { phones: [a, b] } = await startedGame(2);
    a.sendJson({ type: 'assign_roles', roles: { [a.id]: 'impostor', [b.id]: 'barista' } });
    await b.none('role');
  });

  test('unknown role values default to barista', async () => {
    const { host, phones: [a] } = await startedGame(2);
    host.sendJson({ type: 'assign_roles', roles: { [a.id]: 'admin' } });
    assert.equal((await a.next('role')).role, 'barista');
  });

  test('game_event messages go to every phone (broadcast)', async () => {
    const { host, phones: [a, b] } = await startedGame(2);
    host.sendJson({ type: 'game_event', event: 'Order up!' });
    assert.equal((await a.next('game_event')).event, 'Order up!');
    assert.equal((await b.next('game_event')).event, 'Order up!');
  });

  test('host can send a private message to ONE player (#2)', async () => {
    const { host, phones: [a, b] } = await startedGame(2);
    host.sendJson({ type: 'to_player', playerId: a.id, msg: { type: 'game_event', event: 'secret' } });
    assert.equal((await a.next('game_event')).event, 'secret');
    await b.none('game_event');
  });

  test('to_player also works in the lobby (#2)', async () => {
    const { host, code } = await hostRoom();
    const a = await join(code), b = await join(code);
    host.sendJson({ type: 'to_player', playerId: b.id, msg: { type: 'game_event', event: 'hi' } });
    assert.equal((await b.next('game_event')).event, 'hi');
    await a.none('game_event');
  });

  test('a phone cannot send to_player (#2)', async () => {
    const { phones: [a, b] } = await startedGame(2);
    a.sendJson({ type: 'to_player', playerId: b.id, msg: { type: 'role', role: 'impostor' } });
    await b.none('role');
  });

  test('to_player to an unknown or disconnected player is ignored (#2)', async () => {
    const { host, phones: [a, b] } = await startedGame(2);
    host.sendJson({ type: 'to_player', playerId: 'nobody', msg: { type: 'game_event', event: 'x' } });
    b.close();
    await host.next('player_left');
    host.sendJson({ type: 'to_player', playerId: b.id, msg: { type: 'game_event', event: 'x' } });
    await a.none('game_event');
    await host.none('error');
  });

  test('to_player with a bad msg is ignored (#2)', async () => {
    const { host, phones: [a] } = await startedGame(2);
    host.sendJson({ type: 'to_player', playerId: a.id, msg: 'not an object' });
    host.sendJson({ type: 'to_player', playerId: a.id, msg: [1, 2] });
    host.sendJson({ type: 'to_player', playerId: a.id, msg: { event: 'no type' } });
    await sleep(150);
    assert.equal(a.inbox.some(m => m.event === 'no type' || Array.isArray(m)), false);
  });
});

describe('Input', () => {
  test('input is forwarded to host with the sender\'s real playerId', async () => {
    const { host, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'input', x: 0.5, y: 0, playerId: 'someone-else' }); // spoof attempt
    const msg = await host.next('input');
    assert.equal(msg.playerId, a.id);
  });

  test('large joystick values are normalized to length 1', async () => {
    const { host, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'input', x: 30, y: 40 });
    const { x, y } = await host.next('input');
    assert.ok(Math.abs(Math.hypot(x, y) - 1) < 1e-9);
    assert.ok(Math.abs(x - 0.6) < 1e-9 && Math.abs(y - 0.8) < 1e-9);
  });

  test('non-numeric input is dropped', async () => {
    const { host, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'input', x: 'left', y: null });
    await host.none('input');
  });

  test('input before the game starts is ignored', async () => {
    const { host, code } = await hostRoom();
    const a = await join(code);
    a.sendJson({ type: 'input', x: 1, y: 0 });
    await host.none('input');
  });

  test('sabotage from a barista is stripped; from the impostor it passes', async () => {
    const { host, phones: [a, b] } = await startedGame(2);
    host.sendJson({ type: 'assign_roles', roles: { [a.id]: 'impostor', [b.id]: 'barista' } });
    await a.next('role'); await b.next('role');
    b.sendJson({ type: 'input', x: 0, y: 0, sabotage: true });
    assert.equal((await host.next('input', m => m.playerId === b.id)).sabotage, false);
    a.sendJson({ type: 'input', x: 0, y: 0, sabotage: true });
    assert.equal((await host.next('input', m => m.playerId === a.id)).sabotage, true);
  });

  test('only literal true counts as action/sabotage', async () => {
    const { host, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'input', x: 0, y: 0, action: 'yes' });
    assert.equal((await host.next('input')).action, false);
  });

  test('messages faster than 12ms apart are rate-limited', async () => {
    const { host, phones: [a] } = await startedGame(2);
    for (let i = 0; i < 10; i++) a.sendJson({ type: 'input', x: 0, y: 0 });
    await sleep(150);
    const count = host.inbox.filter(m => m.type === 'input').length;
    assert.ok(count < 10, `expected some inputs dropped, got ${count}/10`);
  });

  test('a button release right after a press is not lost (#4)', async () => {
    const { host, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'input', x: 1, y: 0, action: true });
    a.sendJson({ type: 'input', x: 1, y: 0, action: false });
    await host.next('input', m => m.action === true, 300);
    await host.next('input', m => m.action === false, 300);
  });

  test('a press right after a joystick move is not lost (#4)', async () => {
    const { host, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'input', x: 0.5, y: 0 });
    a.sendJson({ type: 'input', x: 0.5, y: 0, action: true });
    await host.next('input', m => m.action === true, 300);
  });

  test('impostor sabotage press is never dropped (#4)', async () => {
    const { host, phones: [a, b] } = await startedGame(2);
    host.sendJson({ type: 'assign_roles', roles: { [a.id]: 'impostor', [b.id]: 'barista' } });
    await a.next('role');
    a.sendJson({ type: 'input', x: 1, y: 0 });
    a.sendJson({ type: 'input', x: 1, y: 0, sabotage: true });
    await host.next('input', m => m.sabotage === true, 300);
  });

  test('barista spamming sabotage does not bypass the rate limit (#4)', async () => {
    const { host, phones: [, b] } = await startedGame(2);
    host.sendJson({ type: 'assign_roles', roles: { [b.id]: 'barista' } });
    await b.next('role');
    for (let i = 0; i < 10; i++) b.sendJson({ type: 'input', x: 0, y: 0, sabotage: i % 2 === 0 });
    await sleep(150);
    const count = host.inbox.filter(m => m.type === 'input' && m.playerId === b.id).length;
    assert.ok(count < 10, `sabotage is stripped for baristas, so toggling it must not count as a button change (got ${count}/10)`);
  });

  test('after reconnecting, the first press still gets through (#4)', async () => {
    const { host, code, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'input', x: 0, y: 0, action: true });
    await host.next('input', m => m.action === true);
    a.close();
    await host.next('player_left');
    const back = await client();
    back.sendJson({ type: 'join_room', code, token: a.token });
    await back.next('joined');
    back.sendJson({ type: 'input', x: 0, y: 0, action: true });
    await host.next('input', m => m.playerId === a.id && m.action === true, 300);
  });
});

describe('Reconnecting', () => {
  test('rejoining with the saved token restores id, number and role', async () => {
    const { host, code, phones: [a] } = await startedGame(2);
    host.sendJson({ type: 'assign_roles', roles: { [a.id]: 'impostor' } });
    await a.next('role');
    a.close();
    await host.next('player_left');
    const back = await client();
    back.sendJson({ type: 'join_room', code, token: a.token });
    const joined = await back.next('joined');
    assert.equal(joined.playerId, a.id);
    assert.equal(joined.number, a.number);
    assert.equal(joined.role, 'impostor');
    await host.next('player_joined', m => m.playerId === a.id);
  });

  test('a wrong token mid-game cannot take over a slot', async () => {
    const { host, code, phones: [a] } = await startedGame(2);
    a.close();
    await host.next('player_left');
    const imposter = await client();
    imposter.sendJson({ type: 'join_room', code, token: 'x'.repeat(48) });
    assert.match((await imposter.next('error')).message, /Round started/);
  });

  test('rejoining with your token replaces a stale connection (iPhone killed the tab, server has not noticed yet)', async () => {
    const { host, code, phones: [a, b] } = await startedGame(2);
    const oldClosed = new Promise(r => a.on('close', r));
    const back = await client();
    back.sendJson({ type: 'join_room', code, token: a.token }); // a's old socket is still "connected"
    const j = await back.next('joined');
    assert.equal(j.playerId, a.id);
    assert.equal(j.number, a.number);
    await oldClosed; // server dropped the stale socket
    await sleep(50);
    const room = rooms.get(code);
    assert.equal(room.players.size, 2, 'no extra player was created');
    back.sendJson({ type: 'input', x: 1, y: 0, action: true });
    assert.equal((await host.next('input')).playerId, a.id);
    host.clear();
    await host.none('player_left', 100); // host keeps the character; no leave/rejoin flicker
  });

  test('a made-up token still cannot join mid-round', async () => {
    const { code } = await startedGame(2);
    const thief = await client();
    thief.sendJson({ type: 'join_room', code, token: 'f'.repeat(48) });
    assert.match((await thief.next('error')).message, /Round started/);
  });

  test('leave_room frees the slot immediately', async () => {
    const { host, code } = await hostRoom();
    const a = await join(code);
    a.sendJson({ type: 'leave_room' });
    await a.next('left_room');
    await host.next('players', m => m.players.length === 0);
  });
});

describe('Host disconnect (#3: host grace period)', () => {
  async function hostWithPhone() {
    const host = await client();
    host.sendJson({ type: 'create_room' });
    const created = await host.next('room_created');
    const a = await join(created.code);
    return { host, a, code: created.code, hostToken: created.hostToken };
  }

  test('room_created includes a secret hostToken', async () => {
    const { hostToken } = await hostWithPhone();
    assert.equal(typeof hostToken, 'string');
    assert.ok(hostToken.length >= 32);
  });

  test('host gets a grace period to reconnect (like players do)', async () => {
    const { host, a, code } = await hostWithPhone();
    host.close();
    await a.next('host_disconnected');
    await a.none('room_closed', 200);
    assert.equal(rooms.has(code), true);
  });

  test('host can rejoin its room with the token; phones are told it is back', async () => {
    const { host, a, code, hostToken } = await hostWithPhone();
    host.close();
    await a.next('host_disconnected');
    const host2 = await client();
    host2.sendJson({ type: 'rejoin_room', code, hostToken });
    const back = await host2.next('room_rejoined');
    assert.equal(back.code, code);
    assert.equal(back.phase, 'lobby');
    await a.next('host_reconnected');
    // Rejoined host gets the player list and works as host again.
    const joined = await host2.next('player_joined');
    assert.equal(joined.playerId, a.id);
    await host2.next('players', m => m.players.length === 1);
    await sleep(500); // longer than the grace period: the room must NOT close now
    assert.equal(rooms.has(code), true);
    assert.equal(a.inbox.some(m => m.type === 'room_closed'), false);
  });

  test('game keeps going after host rejoins mid-round (inputs reach the new connection)', async () => {
    const { host, code, phones: [a] } = await startedGame(2);
    const { hostToken } = [...rooms.values()].find(r => r.code === code);
    host.close();
    await a.next('host_disconnected');
    const host2 = await client();
    host2.sendJson({ type: 'rejoin_room', code, hostToken });
    assert.equal((await host2.next('room_rejoined')).phase, 'playing');
    await a.next('host_reconnected');
    a.sendJson({ type: 'input', x: 1, y: 0, action: true });
    const input = await host2.next('input');
    assert.equal(input.playerId, a.id);
  });

  test('wrong or missing token cannot take over the room', async () => {
    const { host, a, code } = await hostWithPhone();
    host.close();
    await a.next('host_disconnected');
    for (const hostToken of ['x'.repeat(48), '', undefined]) {
      const thief = await client();
      thief.sendJson({ type: 'rejoin_room', code, hostToken });
      assert.match((await thief.next('error')).message, /Cannot rejoin/);
    }
  });

  test('new host connection with the token takes over even if the old one still looks alive', async () => {
    const { host, a, code, hostToken } = await hostWithPhone();
    const oldClosed = new Promise(r => host.on('close', r));
    const host2 = await client();
    host2.sendJson({ type: 'rejoin_room', code, hostToken });
    await host2.next('room_rejoined');
    await oldClosed;
    await sleep(100);
    assert.equal(rooms.has(code), true);
    a.sendJson({ type: 'ready', ready: true });
    await host2.next('players', m => m.players[0]?.ready);
  });

  test('phones are told when the room closes after the grace period runs out', async () => {
    const { host, a, code } = await hostWithPhone();
    host.close();
    await a.next('host_disconnected');
    await a.next('room_closed', () => true, 1500);
    assert.equal(rooms.has(code), false);
  });

  test('rejoining after the room closed fails', async () => {
    const { host, a, code, hostToken } = await hostWithPhone();
    host.close();
    await a.next('room_closed', () => true, 1500);
    const late = await client();
    late.sendJson({ type: 'rejoin_room', code, hostToken });
    assert.match((await late.next('error')).message, /Cannot rejoin/);
  });

  test('a phone reconnecting while the host is away is told the host is away', async () => {
    const { host, a, code } = await hostWithPhone();
    host.close();
    await a.next('host_disconnected');
    a.close();
    await sleep(50);
    const again = await client();
    again.sendJson({ type: 'join_room', code, token: a.token });
    const j = await again.next('joined');
    assert.equal(j.hostConnected, false);
  });
});

describe('Emergency meetings & voting (#22)', () => {
  test('a phone cannot call a meeting directly (only the in-game button can start one)', async () => {
    const { host, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'call_meeting' });
    await host.none('call_meeting');
  });

  test('a phone can vote for another player; host gets voter + target', async () => {
    const { host, phones: [a, b] } = await startedGame(2);
    a.sendJson({ type: 'vote', target: b.id });
    const v = await host.next('vote');
    assert.equal(v.playerId, a.id);
    assert.equal(v.target, b.id);
  });

  test('vote with target null = skip', async () => {
    const { host, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'vote', target: null });
    const v = await host.next('vote');
    assert.equal(v.playerId, a.id);
    assert.equal(v.target, null);
  });

  test('vote for someone not in the room is ignored', async () => {
    const { host, phones: [a] } = await startedGame(2);
    a.sendJson({ type: 'vote', target: 'not-a-player' });
    await host.none('vote');
  });

  test('meeting/vote messages are ignored in the lobby', async () => {
    const { host, code } = await hostRoom();
    const a = await join(code);
    a.sendJson({ type: 'call_meeting' });
    a.sendJson({ type: 'vote', target: null });
    await host.none('call_meeting');
    await host.none('vote');
  });

  test('button mashing is limited (2 votes within 250ms -> only the first is forwarded)', async () => {
    const { host, phones: [a, b] } = await startedGame(2);
    a.sendJson({ type: 'vote', target: b.id });
    a.sendJson({ type: 'vote', target: null });
    await host.next('vote');
    await host.none('vote', 150);
    await sleep(300);
    a.sendJson({ type: 'vote', target: null });
    assert.equal((await host.next('vote')).target, null);
  });

  test('the host cannot fake a vote (phone-only message)', async () => {
    const { host, phones: [a] } = await startedGame(2);
    host.sendJson({ type: 'vote', target: a.id });
    host.sendJson({ type: 'call_meeting' });
    await host.none('vote');
    await host.none('call_meeting');
  });
});

describe('Robustness & security', () => {
  test('invalid JSON gets an error and the connection survives', async () => {
    const ws = await client();
    ws.send('{not json');
    assert.match((await ws.next('error')).message, /Invalid JSON/);
    ws.sendJson({ type: 'create_room' });
    await ws.next('room_created');
  });

  test('arrays and non-objects are rejected', async () => {
    const ws = await client();
    ws.sendJson([1, 2, 3]);
    assert.match((await ws.next('error')).message, /Invalid message/);
  });

  test('commands before joining a room are rejected', async () => {
    const ws = await client();
    ws.sendJson({ type: 'input', x: 1, y: 0 });
    assert.match((await ws.next('error')).message, /Join or create/);
  });

  test('oversized messages (>2KB) close the connection', async () => {
    const ws = await client();
    const closed = new Promise(r => ws.on('close', r));
    ws.send(JSON.stringify({ type: 'join_room', code: 'x'.repeat(5000) }));
    await closed;
  });
});

describe('Static file server (phone page)', () => {
  test('GET / serves the controller page', async () => {
    const res = await httpGet('/');
    assert.equal(res.status, 200);
    assert.match(res.body, /PandeMOOnium Controller/);
  });

  test('controller.js and style.css are served', async () => {
    assert.equal((await httpGet('/controller.js')).status, 200);
    assert.equal((await httpGet('/style.css')).status, 200);
  });

  test('missing files return 404', async () => {
    assert.equal((await httpGet('/nope.html')).status, 404);
  });

  test('path traversal cannot read server source code', async () => {
    const res = await httpGet('/%2e%2e/index.js');
    assert.notEqual(res.status, 200);
    assert.doesNotMatch(res.body, /WebSocketServer/);
  });
});
