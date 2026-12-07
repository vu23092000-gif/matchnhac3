const assert = require('assert');
const { spawn } = require('child_process');
const fs = require('fs');
const DATA = require('os').tmpdir() + '/mn_test_db.json'; try { fs.unlinkSync(DATA); } catch (_) {}
const PORT = 3911; const B = `http://127.0.0.1:${PORT}`;
function start() {
  return new Promise((resolve) => {
    const p = spawn('node', ['server.js'], { cwd: __dirname, env: { ...process.env, PORT, DATA_FILE: DATA, PRESENCE_TIMEOUT_MS: '1500', SWEEP_MS: '300' } });
    p.stdout.on('data', (d) => { if (String(d).includes('on ' + PORT)) resolve(p); });
    p.stderr.on('data', (d) => process.stderr.write(d));
  });
}
async function call(method, path, body, token) {
  const r = await fetch(B + path, { method, headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: 'Bearer ' + token } : {}) }, body: body ? JSON.stringify(body) : undefined });
  const j = await r.json().catch(() => ({})); return { s: r.status, j };
}
const song = (id, t) => ({ id, title: t, artist: 'Nghesi', genre: 'Electronic', mood: 'Chill' });
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
(async () => {
  let p = await start(); let n = 0; const ok = (m) => console.log('  ok', ++n, m);
  // --- dang ky / dang nhap
  let r = await call('POST', '/api/register', { username: 'ab', password: '123456', name: 'X' }); assert.equal(r.s, 400); ok('username ngan bi tu choi');
  r = await call('POST', '/api/register', { username: 'vu2000', password: '123', name: 'Vũ' }); assert.equal(r.s, 400); ok('mat khau ngan bi tu choi');
  const A = (await call('POST', '/api/register', { username: 'Vu2000', password: 'matkhau1', name: 'Vũ', gender: 'nam' })).j; assert(A.token); assert.equal(A.user.handle, '@vu2000'); ok('dang ky A');
  r = await call('POST', '/api/register', { username: 'vu2000', password: 'matkhau1', name: 'Khac' }); assert.equal(r.s, 409); ok('trung username 409');
  const Bu = (await call('POST', '/api/register', { username: 'minhanh', password: 'matkhau2', name: 'Minh Anh', gender: 'nu' })).j;
  const Cu = (await call('POST', '/api/register', { username: 'tuan', password: 'matkhau3', name: 'Tuấn', gender: 'nam' })).j; ok('dang ky B, C');
  r = await call('POST', '/api/login', { username: 'vu2000', password: 'sai' }); assert.equal(r.s, 401); ok('sai mat khau 401');
  r = await call('POST', '/api/login', { username: 'vu2000', password: 'matkhau1' }); assert.equal(r.s, 200); assert.equal(r.j.user.id, A.user.id); ok('dang nhap dung');
  r = await call('GET', '/api/me'); assert.equal(r.s, 401); r = await call('GET', '/api/me', null, 'abc.def'); assert.equal(r.s, 401); ok('khong token / token gia -> 401');
  const tokenFake = A.token.split('.')[0] + '.' + 'x'.repeat(43); r = await call('GET', '/api/me', null, tokenFake); assert.equal(r.s, 401); ok('token gia chu ky -> 401');
  r = await call('GET', '/api/me', null, A.token); assert.equal(r.j.user.name, 'Vũ'); ok('GET /me');
  r = await call('PUT', '/api/me', { bio: 'xin chao', city: 'Ha Noi' }, A.token); assert.equal(r.j.user.bio, 'xin chao'); ok('sua profile');
  // --- moi / vao nghe
  r = await call('POST', '/api/invites', { song: { id: 'bad id!', title: 'x' } }, A.token); assert.equal(r.s, 400); ok('song id xau bi tu choi');
  r = await call('POST', '/api/invites', { song: song('abc1', 'Bai 1') }, A.token); assert.equal(r.s, 200); assert.equal(r.j.invites.length, 1); ok('A tao loi moi');
  const inv1 = r.j.invites[0]; assert.equal(inv1.status, 'waiting');
  r = await call('POST', '/api/invites', { song: song('abc2', 'Bai 2') }, A.token); assert.equal(r.j.invites.length, 1); assert.equal(r.j.invites[0].song.id, 'abc2'); ok('A tao lan 2 -> thay the (1 acc 1 loi moi)');
  const invA = r.j.invites[0];
  r = await call('POST', `/api/invites/${invA.id}/join`, {}, A.token); assert.equal(r.s, 400); ok('khong tu vao phong cua minh');
  r = await call('POST', `/api/invites/${invA.id}/join`, {}, Bu.token); assert.equal(r.s, 200); const inv = r.j.invites[0]; assert.equal(inv.status, 'listening'); assert.equal(inv.listener.id, Bu.user.id); assert(inv.startedAt > 0); ok('B vao nghe cung A');
  r = await call('POST', `/api/invites/${invA.id}/join`, {}, Cu.token); assert.equal(r.s, 409); assert.equal(r.j.error, 'full'); ok('C vao phong day -> full (1vs1)');
  r = await call('POST', '/api/invites', { song: song('c1', 'C1') }, Bu.token); assert.equal(r.s, 409); assert.equal(r.j.error, 'is_guest'); ok('B dang nghe ke khong tao duoc loi moi');
  r = await call('POST', '/api/invites', { song: song('c1', 'C1') }, Cu.token); const invC = r.j.invites.find((i) => i.host.id === Cu.user.id); ok('C tao loi moi');
  r = await call('POST', `/api/invites/${invC.id}/join`, {}, Bu.token); assert.equal(r.s, 409); assert.equal(r.j.error, 'is_guest'); ok('B dang nghe voi A -> can xac nhan doi');
  r = await call('POST', `/api/invites/${invA.id}/join`, {}, Cu.token); assert.equal(r.s, 409); ok('C dang moi, vao phong khac bi chan (is_hosting hoac full)');
  const r1 = await call('POST', `/api/invites/${invC.id}/join`, { force: true }, Bu.token); assert.equal(r1.s, 200);
  let st = r1.j.invites; assert.equal(st.find((i) => i.id === invA.id).status, 'waiting'); assert.equal(st.find((i) => i.id === invC.id).listener.id, Bu.user.id); ok('B force-doi sang phong C, phong A ve waiting');
  r = await call('POST', `/api/invites/${invA.id}/song`, { song: song('zzz', 'Z') }, Bu.token); assert.equal(r.s, 403); ok('B khong doi bai phong A duoc');
  r = await call('POST', `/api/invites/${invC.id}/song`, { song: song('new9', 'Moi') }, Cu.token); const ci = r.j.invites.find((i) => i.id === invC.id); assert.equal(ci.song.id, 'new9'); assert.equal(ci.changedBy.name, 'Tuấn'); ok('host doi bai -> changedBy');
  const pid = ci.playId;
  r = await call('POST', `/api/invites/${invC.id}/song`, { song: song('new10', 'Moi2') }, Bu.token); assert.equal(r.s, 200); assert(r.j.invites.find((i) => i.id === invC.id).playId > pid); ok('guest cung doi bai duoc, playId tang');
  // rev / notModified
  r = await call('GET', '/api/state', null, A.token); const rev = r.j.rev; assert(r.j.invites);
  r = await call('GET', '/api/state?rev=' + rev, null, A.token); assert.equal(r.j.invites, undefined); assert(r.j.serverTime > 0); ok('state?rev= khong doi -> khong tra lai invites');
  // B roi phong
  r = await call('POST', `/api/invites/${invC.id}/leave`, {}, Bu.token); assert.equal(r.j.invites.find((i) => i.id === invC.id).status, 'waiting'); ok('B thoat nghe');
  // A (dang moi) vao phong C -> is_hosting, force huy loi moi cua A
  r = await call('POST', `/api/invites/${invC.id}/join`, {}, A.token); assert.equal(r.j.error, 'is_hosting'); ok('A dang moi vao phong khac -> is_hosting');
  r = await call('POST', `/api/invites/${invC.id}/join`, { force: true }, A.token); assert.equal(r.s, 200); assert(!r.j.invites.some((i) => i.host.id === A.user.id)); ok('A force: huy loi moi cu roi vao nghe');
  // host huy -> khach bi kick (phong bien mat)
  r = await call('DELETE', '/api/invites/mine', null, Cu.token); assert.equal(r.j.invites.length, 0); ok('C huy loi moi -> phong mat');
  // --- presence: A tao phong roi im lang -> bi don sau 1.5s
  await call('POST', '/api/invites', { song: song('p1', 'P') }, A.token);
  for (let i = 0; i < 5; i++) { await sleep(500); await call('GET', '/api/state', null, A.token); }
  r = await call('GET', '/api/state', null, Bu.token); assert.equal(r.j.invites.length, 1); ok('host con poll -> phong con');
  await sleep(2500); r = await call('GET', '/api/state', null, Bu.token); assert.equal(r.j.invites.length, 0); ok('host im lang -> phong tu don');
  // --- chong do mat khau
  for (let i = 0; i < 8; i++) await call('POST', '/api/login', { username: 'tuan', password: 'sai' });
  r = await call('POST', '/api/login', { username: 'tuan', password: 'matkhau3' }); assert.equal(r.s, 429); ok('sai 8 lan -> 429');
  // --- ben vung sau khi khoi dong lai
  await sleep(500); p.kill(); await sleep(300); p = await start();
  r = await call('POST', '/api/login', { username: 'minhanh', password: 'matkhau2' }); assert.equal(r.s, 200); ok('khoi dong lai van dang nhap duoc (du lieu luu file)');
  r = await call('GET', '/api/me', null, A.token); assert.equal(r.s, 200); ok('token cu van hop le sau restart');
  const raw = fs.readFileSync(DATA, 'utf8'); assert(!raw.includes('matkhau')); ok('mat khau khong luu dang ro');
  p.kill(); console.log('\nTAT CA ' + n + ' KIEM TRA DEU DAT');
})().catch((e) => { console.error('FAIL', e); process.exit(1); });
