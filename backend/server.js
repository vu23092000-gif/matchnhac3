'use strict';
// MatchNhac backend - khong can thu vien ngoai, chi can Node >= 18.
// Chay: node server.js   (PORT, DATA_FILE, SECRET la bien moi truong tuy chon)
const http = require('http');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { promisify } = require('util');
const scrypt = promisify(crypto.scrypt);

const PORT = Number(process.env.PORT) || 3000;
const DATA_FILE = process.env.DATA_FILE || path.join(__dirname, 'data', 'db.json');
const TOKEN_TTL_MS = 30 * 24 * 3600 * 1000;
const PRESENCE_TIMEOUT_MS = Number(process.env.PRESENCE_TIMEOUT_MS) || 90 * 1000;
const SWEEP_MS = Number(process.env.SWEEP_MS) || 15 * 1000;

// ------------------------------------------------------------------ storage
let db = { secret: crypto.randomBytes(32).toString('hex'), users: {}, invites: {}, counter: 0 };
try { db = Object.assign(db, JSON.parse(fs.readFileSync(DATA_FILE, 'utf8'))); } catch (_) {}
const secret = () => process.env.SECRET || db.secret;
let rev = Date.now(); // tang dan, ke ca khi server khoi dong lai
const presence = new Map(); // userId -> lan cuoi goi API
for (const inv of Object.values(db.invites)) {
  presence.set(inv.hostId, Date.now());
  if (inv.listenerId) presence.set(inv.listenerId, Date.now());
}

let saveTimer = null;
function saveSoon() {
  if (saveTimer) return;
  saveTimer = setTimeout(() => {
    saveTimer = null;
    try {
      fs.mkdirSync(path.dirname(DATA_FILE), { recursive: true });
      const tmp = DATA_FILE + '.tmp';
      fs.writeFileSync(tmp, JSON.stringify(db));
      fs.renameSync(tmp, DATA_FILE);
    } catch (e) { console.error('save failed:', e.message); }
  }, 300);
}
function bump() { rev = Math.max(rev + 1, Date.now()); saveSoon(); }

// --------------------------------------------------------------------- utils
class HttpError extends Error {
  constructor(status, code, message) { super(message); this.status = status; this.code = code; }
}
const bad = (code, msg, status = 400) => { throw new HttpError(status, code, msg); };
const str = (v, n) => String(v == null ? '' : v).trim().slice(0, n);

function send(res, status, body) {
  const data = JSON.stringify(body);
  res.writeHead(status, {
    'Content-Type': 'application/json; charset=utf-8',
    'Content-Length': Buffer.byteLength(data),
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Headers': 'Content-Type, Authorization',
    'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  });
  res.end(data);
}
function readBody(req) {
  return new Promise((resolve, reject) => {
    let size = 0; const chunks = [];
    req.on('data', (c) => {
      size += c.length;
      if (size > 20 * 1024) { reject(new HttpError(413, 'too_large', 'Dữ liệu quá lớn')); req.destroy(); return; }
      chunks.push(c);
    });
    req.on('end', () => {
      if (!chunks.length) return resolve({});
      try { const j = JSON.parse(Buffer.concat(chunks).toString('utf8')); resolve(j && typeof j === 'object' ? j : {}); }
      catch (_) { reject(new HttpError(400, 'bad_json', 'Dữ liệu không hợp lệ')); }
    });
    req.on('error', reject);
  });
}

// ---------------------------------------------------------------------- auth
async function hashPassword(password, salt) {
  return (await scrypt(password, salt, 64)).toString('hex');
}
function signToken(uid) {
  const body = Buffer.from(JSON.stringify({ uid, exp: Date.now() + TOKEN_TTL_MS })).toString('base64url');
  const sig = crypto.createHmac('sha256', secret()).update(body).digest('base64url');
  return body + '.' + sig;
}
function verifyToken(token) {
  const parts = String(token || '').split('.');
  if (parts.length !== 2) return null;
  const expect = crypto.createHmac('sha256', secret()).update(parts[0]).digest('base64url');
  const a = Buffer.from(parts[1]); const b = Buffer.from(expect);
  if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) return null;
  try {
    const p = JSON.parse(Buffer.from(parts[0], 'base64url').toString('utf8'));
    return p.exp > Date.now() ? p.uid : null;
  } catch (_) { return null; }
}
function authenticate(req) {
  const h = req.headers['authorization'] || '';
  const uid = h.startsWith('Bearer ') ? verifyToken(h.slice(7)) : null;
  const user = uid && db.users[uid];
  if (!user) bad('unauthorized', 'Phiên đăng nhập hết hạn, hãy đăng nhập lại', 401);
  presence.set(user.id, Date.now());
  return user;
}
const fails = new Map(); // chong do mat khau
function throttleKey(req, username) {
  const ip = String(req.headers['x-forwarded-for'] || req.socket.remoteAddress || '').split(',')[0].trim();
  return username + '|' + ip;
}
function checkThrottle(key) {
  const f = fails.get(key);
  if (f && f.until > Date.now() && f.count >= 8) bad('too_many', 'Sai quá nhiều lần, thử lại sau ít phút', 429);
}
function noteFail(key) {
  const f = fails.get(key);
  if (!f || f.until < Date.now()) fails.set(key, { count: 1, until: Date.now() + 10 * 60 * 1000 });
  else f.count++;
}

const AVATARS = { nam: ['🧑', '👨', '🧔', '🧑‍🎤'], nu: ['👩', '👧', '👩‍🎤', '🧕'], khac: ['🎧', '🎵', '🧑‍🎤', '🦄'] };
const publicUser = (u) => ({
  id: u.id, name: u.name, handle: '@' + u.username, avatarEmoji: u.avatarEmoji, bio: u.bio,
  gender: u.gender, genres: u.genres, anthem: u.anthem, city: u.city,
});

// -------------------------------------------------------------------- invites
function publicInvite(inv) {
  const host = db.users[inv.hostId]; if (!host) return null;
  const listener = inv.listenerId ? db.users[inv.listenerId] : null;
  return {
    id: inv.id, host: publicUser(host), listener: listener ? publicUser(listener) : null,
    song: inv.song, status: inv.status, playId: inv.playId, startedAt: inv.startedAt,
    changedBy: inv.changedBy || null,
  };
}
function stateFor(sinceRev) {
  const out = { rev, serverTime: Date.now() };
  if (sinceRev !== rev) {
    out.invites = Object.values(db.invites).sort((a, b) => b.createdAt - a.createdAt).map(publicInvite).filter(Boolean);
  }
  return out;
}
function cleanSong(s) {
  if (!s || typeof s !== 'object') bad('bad_song', 'Bài hát không hợp lệ');
  const id = String(s.id || '');
  if (!/^[A-Za-z0-9_-]{1,40}$/.test(id)) bad('bad_song', 'Bài hát không hợp lệ');
  return { id, title: str(s.title, 120) || 'Không tên', artist: str(s.artist, 80) || 'Không rõ', genre: str(s.genre, 30), mood: str(s.mood, 30) };
}
const hostedBy = (uid) => Object.values(db.invites).find((i) => i.hostId === uid);
const guestOf = (uid) => Object.values(db.invites).find((i) => i.listenerId === uid);
function kickListener(inv) {
  inv.listenerId = null; inv.status = 'waiting'; inv.startedAt = null; inv.changedBy = null; inv.playId = ++db.counter;
}

// --------------------------------------------------------------------- routes
async function route(req, res) {
  if (req.method === 'OPTIONS') return send(res, 204, {});
  const url = new URL(req.url, 'http://localhost');
  const p = url.pathname; const m = req.method;

  if (m === 'GET' && (p === '/' || p === '/health')) return send(res, 200, { ok: true, name: 'MatchNhac server' });

  if (m === 'POST' && p === '/api/register') {
    const b = await readBody(req);
    const username = str(b.username, 20).toLowerCase();
    const password = String(b.password || '');
    const name = str(b.name, 40);
    const gender = ['nam', 'nu', 'khac'].includes(b.gender) ? b.gender : 'khac';
    if (!/^[a-z0-9_]{3,20}$/.test(username)) bad('bad_username', 'Tên đăng nhập 3-20 ký tự: chữ thường, số hoặc _');
    if (password.length < 6 || password.length > 72) bad('bad_password', 'Mật khẩu từ 6 đến 72 ký tự');
    if (!name) bad('bad_name', 'Hãy nhập tên hiển thị');
    if (Object.values(db.users).some((u) => u.username === username)) bad('username_taken', 'Tên đăng nhập đã có người dùng', 409);
    const salt = crypto.randomBytes(16).toString('hex');
    const list = AVATARS[gender];
    const user = {
      id: 'u_' + crypto.randomBytes(8).toString('hex'), username, salt, passHash: await hashPassword(password, salt),
      name, gender, avatarEmoji: list[Math.floor(Math.random() * list.length)],
      bio: 'Nghe nhạc là để tìm người hợp gu.', genres: [], anthem: '', city: '', createdAt: Date.now(),
    };
    db.users[user.id] = user; saveSoon(); presence.set(user.id, Date.now());
    return send(res, 200, { token: signToken(user.id), user: publicUser(user) });
  }

  if (m === 'POST' && p === '/api/login') {
    const b = await readBody(req);
    const username = str(b.username, 20).toLowerCase();
    const key = throttleKey(req, username);
    checkThrottle(key);
    const user = Object.values(db.users).find((u) => u.username === username);
    const hash = user ? await hashPassword(String(b.password || ''), user.salt) : null;
    const ok = user && crypto.timingSafeEqual(Buffer.from(hash, 'hex'), Buffer.from(user.passHash, 'hex'));
    if (!ok) { noteFail(key); bad('bad_credentials', 'Sai tên đăng nhập hoặc mật khẩu', 401); }
    fails.delete(key); presence.set(user.id, Date.now());
    return send(res, 200, { token: signToken(user.id), user: publicUser(user) });
  }

  // ---- tu day can dang nhap ----
  const me = authenticate(req);

  if (m === 'GET' && p === '/api/me') return send(res, 200, { user: publicUser(me) });

  if (m === 'PUT' && p === '/api/me') {
    const b = await readBody(req);
    if (b.name !== undefined) { const n = str(b.name, 40); if (!n) bad('bad_name', 'Tên không được để trống'); me.name = n; }
    if (b.bio !== undefined) me.bio = str(b.bio, 200);
    if (b.city !== undefined) me.city = str(b.city, 40);
    if (b.anthem !== undefined) me.anthem = str(b.anthem, 100);
    if (b.avatarEmoji !== undefined && str(b.avatarEmoji, 8)) me.avatarEmoji = str(b.avatarEmoji, 8);
    if (Array.isArray(b.genres)) me.genres = b.genres.slice(0, 10).map((g) => str(g, 20)).filter(Boolean);
    bump();
    return send(res, 200, { user: publicUser(me) });
  }

  if (m === 'GET' && p === '/api/state') {
    const since = url.searchParams.get('rev');
    return send(res, 200, stateFor(since === null ? null : Number(since)));
  }

  if (m === 'POST' && p === '/api/invites') {
    const b = await readBody(req);
    const song = cleanSong(b.song);
    if (guestOf(me.id)) bad('is_guest', 'Bạn đang nghe cùng người khác, hãy thoát trước khi tạo lời mời', 409);
    const old = hostedBy(me.id); if (old) delete db.invites[old.id]; // 1 acc 1 loi moi: thay the
    const inv = {
      id: 'inv_' + crypto.randomBytes(6).toString('hex'), hostId: me.id, listenerId: null, song, status: 'waiting',
      playId: ++db.counter, startedAt: null, changedBy: null, createdAt: Date.now(),
    };
    db.invites[inv.id] = inv; bump();
    return send(res, 200, stateFor(null));
  }

  if (m === 'DELETE' && p === '/api/invites/mine') {
    const mine = hostedBy(me.id);
    if (mine) { delete db.invites[mine.id]; bump(); }
    return send(res, 200, stateFor(null));
  }

  const mt = p.match(/^\/api\/invites\/([\w-]+)\/(join|leave|song)$/);
  if (m === 'POST' && mt) {
    const inv = db.invites[mt[1]]; const action = mt[2];
    if (!inv) bad('not_found', 'Lời mời không còn tồn tại', 404);
    const b = await readBody(req);

    if (action === 'join') {
      if (inv.hostId === me.id) bad('own_invite', 'Đây là lời mời của bạn');
      if (inv.listenerId === me.id) return send(res, 200, stateFor(null));
      if (inv.listenerId) bad('full', 'Phòng này đã có người nghe cùng', 409);
      const mine = hostedBy(me.id); const cur = guestOf(me.id);
      if (mine && !b.force) bad('is_hosting', 'Bạn đang có lời mời, hãy hủy trước khi vào nghe người khác', 409);
      if (cur && !b.force) bad('is_guest', 'Bạn đang nghe cùng người khác', 409);
      if (mine) delete db.invites[mine.id];
      if (cur) kickListener(cur);
      inv.listenerId = me.id; inv.status = 'listening'; inv.startedAt = Date.now(); inv.changedBy = null; inv.playId = ++db.counter;
      bump(); return send(res, 200, stateFor(null));
    }
    if (action === 'leave') {
      if (inv.listenerId !== me.id) bad('not_listener', 'Bạn không ở trong phòng này');
      kickListener(inv); bump(); return send(res, 200, stateFor(null));
    }
    if (action === 'song') {
      if (inv.hostId !== me.id && inv.listenerId !== me.id) bad('forbidden', 'Bạn không ở trong phòng này', 403);
      inv.song = cleanSong(b.song);
      inv.playId = ++db.counter; inv.startedAt = inv.status === 'listening' ? Date.now() : null;
      inv.changedBy = { userId: me.id, name: me.name, at: Date.now() };
      bump(); return send(res, 200, stateFor(null));
    }
  }

  bad('not_found', 'Không tìm thấy', 404);
}

const server = http.createServer(async (req, res) => {
  try { await route(req, res); }
  catch (e) {
    if (e instanceof HttpError) return send(res, e.status, { error: e.code, message: e.message });
    console.error(e); send(res, 500, { error: 'server', message: 'Lỗi máy chủ' });
  }
});

// don dep phong cua nguoi da offline
setInterval(() => {
  const now = Date.now(); let changed = false;
  for (const inv of Object.values(db.invites)) {
    if (now - (presence.get(inv.hostId) || 0) > PRESENCE_TIMEOUT_MS) { delete db.invites[inv.id]; changed = true; continue; }
    if (inv.listenerId && now - (presence.get(inv.listenerId) || 0) > PRESENCE_TIMEOUT_MS) { kickListener(inv); changed = true; }
  }
  if (changed) bump();
}, SWEEP_MS).unref();

if (require.main === module) server.listen(PORT, () => console.log('MatchNhac server on ' + PORT));
module.exports = { server };
