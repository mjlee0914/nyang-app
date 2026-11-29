// 이웃집냥냥이 — phase 1 app: 로그인 → 고양이 색 → 방 목록(만들기/코드로 들어가기) → 실시간 방
// The full canvas miniroom from demo-reference.html replaces the room "cards" view in phase 2.
import './style.css';
import './cursor.css';
import * as api from './lib/api.js';
import { COLORS, drawCat } from './lib/cat.js';
import { L, lang, setLang, errText } from './i18n.js';

const app = document.getElementById('app');
let me = null, profile = null, cleanup = null;

// ---------------------------------------------------------------- tiny DOM helper (text only, no innerHTML)
function h(tag, props = {}, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(props || {})) {
    if (k === 'class') el.className = v; else if (k.startsWith('on')) el.addEventListener(k.slice(2), v);
    else if (v === true) el.setAttribute(k, ''); else if (v !== false && v != null) el.setAttribute(k, v);
  }
  for (const c of kids.flat()) if (c != null && c !== false) el.append(c.nodeType ? c : String(c));
  return el;
}
const toast = (t) => { const el = h('div', { class: 'toast' }, t); document.body.append(el); setTimeout(() => el.remove(), 2000); };
const screen = (...kids) => { cleanup?.(); cleanup = null; app.replaceChildren(h('div', { class: 'book' }, ...kids)); };
const topbar = (extra = []) => h('div', { class: 'top' },
  h('div', { class: 'brand' }, '🐾 ', L().brand),
  h('div', { class: 'top-r' }, ...extra,
    h('button', { class: 'lang', onclick: () => { setLang(lang === 'ko' ? 'en' : 'ko'); route(); } }, lang === 'ko' ? 'English' : '한국어')));
const catCanvas = (color, pose, cls = 'cat') => { const c = h('canvas', { class: cls }); drawCat(c, color, pose); return c; };

// ---------------------------------------------------------------- 1. auth
function authScreen(mode = 'login') {
  const err = h('p', { class: 'err' });
  const id = h('input', { placeholder: L().id, autocomplete: 'username', maxlength: 20 });
  const pw = h('input', { type: 'password', placeholder: L().pw, autocomplete: mode === 'login' ? 'current-password' : 'new-password' });
  const nick = h('input', { placeholder: L().nick, maxlength: 20 });
  const btn = h('button', { class: 'primary', type: 'submit' }, mode === 'login' ? L().login : L().signup);
  const form = h('form', { class: 'card auth', onsubmit: async (e) => {
    e.preventDefault(); err.textContent = ''; btn.disabled = true;
    try {
      if (mode === 'signup') await api.signUp(id.value, pw.value, nick.value.trim());
      else await api.signIn(id.value, pw.value);
      await boot();
    } catch (x) { err.textContent = errText(x); btn.disabled = false; }
  } },
    h('div', { class: 'hero-cats' }, catCanvas('white', 'stand', 'cat big'), catCanvas('red', 'stand', 'cat big')),
    h('h2', {}, mode === 'login' ? L().login : L().signup),
    id, mode === 'signup' && h('small', {}, L().id_hint), pw, mode === 'signup' && h('small', {}, L().pw_hint), mode === 'signup' && nick,
    btn, err,
    h('a', { href: '#', onclick: (e) => { e.preventDefault(); authScreen(mode === 'login' ? 'signup' : 'login'); } }, mode === 'login' ? L().no : L().have));
  screen(topbar(), form);
  id.focus();
}

// ---------------------------------------------------------------- 2. pick a cat color (first pick is free)
function pickScreen() {
  let pick = 'white';
  const grid = h('div', { class: 'pick' });
  const draw = () => grid.replaceChildren(...COLORS.map(([k]) =>
    h('button', { class: k === pick ? 'on' : '', type: 'button', onclick: () => { pick = k; draw(); } }, catCanvas(k, 'stand'))));
  draw();
  screen(topbar(), h('div', { class: 'card center' },
    h('h2', {}, L().pick), h('p', {}, L().pick_sub), grid,
    h('button', { class: 'primary', onclick: async () => { try { await api.pickColor(pick); profile.cat_color = pick; route(); } catch (x) { toast(errText(x)); } } }, L().start)));
}

// ---------------------------------------------------------------- 3. lobby: my rooms / create / join
async function lobby() {
  const rows = await api.myRooms();
  const list = h('div', { class: 'rooms' });
  if (!rows.length) list.append(h('p', { class: 'muted' }, L().no_rooms));
  for (const r of rows) list.append(h('button', { class: 'room-btn', onclick: () => (location.hash = '#/room/' + r.rooms.id) },
    h('b', {}, r.rooms.kind === 'friends' ? '🐾 ' : '🏠 ', r.rooms.name), h('small', {}, r.role === 'resident' ? L().resident : L().friend)));
  const name = h('input', { placeholder: L().room_name, maxlength: 24, value: lang === 'ko' ? `${profile.nickname}의 방` : `${profile.nickname}'s room` });
  const code = h('input', { placeholder: L().code, maxlength: 12, class: 'code' });
  let kind = 'couple';
  const kindBtn = (k) => h('button', { type: 'button', class: 'kind' + (k === kind ? ' on' : ''), onclick: (e) => { kind = k; kinds.querySelectorAll('.kind').forEach((b) => b.classList.toggle('on', b === e.currentTarget)); } },
    h('b', {}, L()['kind_' + k]), h('small', {}, L()['kind_' + k + '_s']));
  const kinds = h('div', { class: 'kinds' }, kindBtn('couple'), kindBtn('friends'));
  screen(topbar([h('span', { class: 'coins' }, '🪙 ', profile.coins), h('button', { onclick: logout }, L().logout)]),
    h('div', { class: 'card' },
      h('div', { class: 'me-row' }, catCanvas(profile.cat_color, 'stand', 'cat big'), h('h2', {}, profile.nickname)),
      h('h3', {}, L().rooms), list,
      h('p', { class: 'muted' }, L().kind_q), kinds,
      h('form', { class: 'row', onsubmit: async (e) => { e.preventDefault(); try { const r = await api.createRoom(name.value.trim() || 'Our room', kind); location.hash = '#/room/' + r.id; } catch (x) { toast(errText(x)); } } },
        name, h('button', { class: 'primary' }, L().make)),
      h('form', { class: 'row', onsubmit: async (e) => { e.preventDefault(); try { const r = await api.joinWithCode(code.value.trim()); location.hash = '#/room/' + r.id; } catch (x) { toast(errText(x)); } } },
        code, h('button', {}, L().join))));
}

// ---------------------------------------------------------------- 4. room = the miniroom (public/room.html?live) + Supabase bridge
const localTime = (tz) => { try { return new Intl.DateTimeFormat(lang === 'ko' ? 'ko-KR' : 'en-GB', { timeZone: tz, hour: '2-digit', minute: '2-digit' }).format(new Date()); } catch { return ''; } };
const strip = (id, pre) => (id ? id.replace(pre, '') : null);
// functions the miniroom may ask the app to run (everything else is refused)
const CALLS = { postGuestbook: api.postGuestbook, markGuestbookRead: api.markGuestbookRead, postDiary: api.postDiary, likeDiary: api.likeDiary,
  uploadPhoto: api.uploadPhoto, updateRoom: api.updateRoom, setRoomSkin: api.setRoomSkin, buyItem: api.buyItem, pickColor: api.pickColor,
  equipOutfit: api.equipOutfit, equipAcc: api.equipAcc, joinWithCode: api.joinWithCode, updateProfile: api.updateProfile,
  setRoomDeco: api.setRoomDeco, careCat: api.careCat, loadAnswers: api.loadAnswers, answerQuestion: api.answerQuestion, claimGame: api.claimGame, roomStats: api.roomStats };

async function room(id, popup = false) {
  const data = await api.loadRoom(id);
  const prof = Object.fromEntries(data.profiles.map((p) => [p.id, p]));
  const stat = Object.fromEntries(data.statuses.map((s) => [s.user_id, s]));
  const members = Object.fromEntries(data.members.map((m) => [m.user_id, m.role]));
  const residents = () => Object.keys(members).filter((u) => members[u] === 'resident');
  const iAmResident = members[me.id] === 'resident';
  const partnerId = () => residents().find((u) => u !== me.id) || null;
  let online = new Set([me.id]);
  const [owned, rooms] = await Promise.all([api.myInventory().catch(() => []), api.myRooms().catch(() => [])]);
  const homeRoom = rooms.find((r) => r.role === 'resident')?.rooms.id || null;
  const friendRooms = rooms.filter((r) => r.role === 'friend').map((r) => ({ id: r.rooms.id, name: r.rooms.name }));

  const frame = h('iframe', { class: 'miniroom popup', src: '/room.html?live' + (popup ? '&popup' : '') + '&v=' + Date.now(), title: data.room.name, allow: 'fullscreen; clipboard-write', allowfullscreen: true });
  const send = (msg) => frame.contentWindow?.postMessage({ nyang: 1, ...msg }, location.origin);
  const look = (uid) => { const p = prof[uid] || {}; const st = stat[uid];
    return { uid, role: members[uid], name: p.nickname || '…', color: p.cat_color, outfit: strip(p.outfit_id, /^outfit:/), acc: strip(p.acc_id, /^acc:/), tz: p.timezone, country: p.country, bio: p.bio, fed_at: p.fed_at, petted_at: p.petted_at,
      status: st ? { manual: st.manual, auto: st.auto } : null }; };
  // who else is drawn in the room: the residents always, friends while they are online
  const others = () => Object.keys(members).filter((u) => u !== me.id && (members[u] === 'resident' || online.has(u))).slice(0, 3).map(look);
  const nameOf = (uid) => prof[uid]?.nickname || '…';
  const withLikes = (rows) => rows.map((r) => ({ id: r.id, author: r.author_id, name: nameOf(r.author_id), color: prof[r.author_id]?.cat_color, mood: r.mood, body: r.body, sticker: r.sticker, paper: r.paper, doodle: r.doodle, created_at: r.created_at, likes: (r.diary_likes || []).map((l) => l.user_id) }));
  const withUrls = async (rows) => { const urls = await api.photoUrls(rows.map((r) => r.path)).catch(() => ({})); return rows.filter((r) => urls[r.path]).map((r) => ({ url: urls[r.path], created_at: r.created_at })); };
  const gbOut = (r) => ({ id: r.id, author: r.author_id, name: nameOf(r.author_id), color: prof[r.author_id]?.cat_color, body: r.body, secret: r.secret, sticker: r.sticker, paper: r.paper, doodle: r.doodle, created_at: r.created_at });

  // codes / back / logout now live in the minihompy's 설정 tab (room.html)
  const pdot = { className: '' };
  cleanup?.(); cleanup = null;
  document.body.classList.add('popup');
  document.title = data.room.name + ' · ' + L().brand;
  app.replaceChildren(frame);
  let lastAct = null; let seen = null;   // seen: who was online at the last presence sync (for the visitor bell)   // last coin-earning action, to label the reward toast
  const setCoins = (c, msg) => { if (c == null) return; profile.coins = c; const el = document.getElementById('coinsTop'); if (el) el.textContent = '🪙 ' + c; send({ type: 'coins', coins: c, toast: msg }); };

  // iframe → app
  const onMsg = async (e) => {
    if (e.origin !== location.origin || e.source !== frame.contentWindow || !e.data?.nyang) return;
    const d = e.data;
    try {
      if (d.type === 'ready') send({ type: 'init', lang, roomId: id, resident: iAmResident, me: look(me.id), others: others(), room: data.room,
        gb: data.guestbook.map(gbOut), gbReadAt: data.gbReadAt, diary: withLikes(data.diary), photos: await withUrls(data.photos),
        coins: profile.coins, codes: iAmResident ? { partner: data.room.partner_code, invite: data.room.invite_code } : {}, owned, homeRoom, friendRooms, history: data.messages.slice(-20).map((m) => ({ uid: m.user_id, text: m.body })) });
      else if (d.type === 'manual') { stat[me.id] = { ...(stat[me.id] || { auto: 'other' }), manual: d.v }; await api.setManual(d.v); }
      else if (d.type === 'auto') await api.setAuto(d.v);
      else if (d.type === 'chat') await api.sendChat(id, d.text);
      else if (d.type === 'move') sub.move(d.x, d.y);
      else if (d.type === 'emote') sub.emote(d.k);
      else if (d.type === 'game') sub.game(d.g);
      else if (d.type === 'nav') location.hash = '#/';
      else if (d.type === 'logout') await logout();
      else if (d.type === 'lang') setLang(d.v === 'en' ? 'en' : 'ko');
      else if (d.type === 'park') location.hash = '#/park';
      else if (d.type === 'goto') location.hash = '#/room/' + d.room + (popup ? '/popup' : '');
      else if (d.type === 'popup') { const w = open(location.origin + location.pathname + '#/room/' + id + '/popup', 'nyang-' + id, 'width=1180,height=840,menubar=no,toolbar=no,location=no,status=no,resizable=yes'); if (!w) toast(L().popup_blocked); else w.focus(); }
      else if (d.type === 'call') {
        const fn = CALLS[d.fn];
        try { if (!fn) throw new Error('not allowed'); if (L().why[d.fn]) lastAct = { fn: d.fn, t: Date.now() }; const value = await fn(...(d.args || []));
          if (['buyItem', 'pickColor'].includes(d.fn) && typeof value === 'number') profile.coins = value, setCoins(value);
          if (d.fn === 'equipOutfit') profile.outfit_id = d.args[0];
          if (L().why[d.fn]) api.myCoins().then((c) => { if (c > profile.coins) setCoins(c, L().earned(c - profile.coins, L().why[d.fn])); }).catch(() => {});
          if (d.fn === 'updateProfile') { Object.assign(profile, d.args[0]); Object.assign(prof[me.id] || {}, d.args[0]); }
          send({ type: 'result', id: d.id, ok: true, value });
        } catch (x) { send({ type: 'result', id: d.id, ok: false, error: errText(x) }); }
      }
    } catch (x) { toast(errText(x)); }
  };
  addEventListener('message', onMsg);

  // Supabase realtime → iframe
  const sub = api.subscribeRoom(id, Object.keys(members), {
    selfId: me.id,
    onChat: (m) => { if (m.user_id !== me.id) send({ type: 'chat', uid: m.user_id, text: m.body }); },
    onStatus: (s) => { const old = stat[s.user_id]; stat[s.user_id] = s;
      if (!old || old.manual !== s.manual || old.auto !== s.auto) send({ type: 'status', uid: s.user_id, manual: s.manual, auto: s.auto }); },
    onProfile: (p) => { prof[p.id] = { ...prof[p.id], ...p }; send({ type: 'profile', ...look(p.id) });
      if (p.id === me.id && typeof p.coins === 'number' && p.coins !== profile.coins) { const d = p.coins - profile.coins; const why = lastAct && Date.now() - lastAct.t < 8000 ? L().why[lastAct.fn] : d === 3 ? L().why.liked : null; setCoins(p.coins, d > 0 && why ? L().earned(d, why) : undefined); } },
    onMove: (p) => { if (p.user !== me.id) send({ type: 'move', uid: p.user, x: p.x, y: p.y }); },
    onEmote: (p) => { if (p.user !== me.id) send({ type: 'emote', uid: p.user, k: p.k }); },
    onGame: (p) => { if (p.user !== me.id) send({ type: 'game', uid: p.user, g: p.g }); },
    onAnswer: (a) => { if (a.user_id !== me.id) send({ type: 'answers' }); },
    onRoom: (r) => { data.room = r; send({ type: 'room', room: r }); },
    onGuestbook: (r) => send({ type: 'gb', row: gbOut(r) }),
    onDiary: async () => send({ type: 'diary', diary: withLikes(await api.loadDiary(id)) }),
    onDiaryLike: async () => send({ type: 'diary', diary: withLikes(await api.loadDiary(id)) }),
    onPhoto: async () => send({ type: 'photos', photos: await withUrls(await api.loadPhotos(id)) }),
    onMember: async (m) => { members[m.user_id] = m.role; const [p] = await api.loadProfiles([m.user_id]); if (p) prof[p.id] = p; if (m.role === 'resident' && iAmResident) route(); else send({ type: 'roster', others: others() }); },
    onPresence: (state) => { const before = [...online].sort().join();
      online = new Set(Object.values(state).flat().map((x) => x.user)); online.add(me.id);
      pdot.className = 'dot' + (online.has(partnerId()) ? ' on' : '');
      if ([...online].sort().join() !== before) send({ type: 'roster', others: others() });
      if (seen) for (const u of online) if (u !== me.id && !seen.has(u)) send({ type: 'bell', uid: u, name: nameOf(u) });
      seen = new Set(online); },
  });

  // coins: daily check-in now, heartbeat every minute, together bonus every 5 minutes
  const coins0 = profile.coins;
  api.claimDaily().then(async (c) => {
    if (c == null) return;
    const gained = c - coins0; const n = await api.dailyStreak().catch(() => 0);
    setCoins(c, gained >= 150 ? L().streak_bonus(n) : L().daily + (n > 1 ? ' ' + L().streak(n) : ''));
  }).catch(() => {});
  const hb = setInterval(() => api.heartbeat().catch(() => {}), 60000); api.heartbeat().catch(() => {});
  const tg = iAmResident && setInterval(() => api.claimTogether(id).then((c) => c != null && setCoins(c, L().together_bonus)).catch(() => {}), 300000);
  // web-only idle detection (extension does this better): no input for 10 min → idle
  let idleT, idle = stat[me.id]?.auto === 'idle'; const bump = () => { clearTimeout(idleT); if (idle) { idle = false; api.setAuto('other').catch(() => {}); } idleT = setTimeout(() => { idle = true; api.setAuto('idle').catch(() => {}); }, 600000); };
  frame.addEventListener('load', () => ['mousemove', 'keydown', 'pointerdown'].forEach((ev) => frame.contentWindow.addEventListener(ev, bump)));
  bump();
  cleanup = () => { sub.close(); clearInterval(hb); clearInterval(tg); clearTimeout(idleT); removeEventListener('message', onMsg); };
}

// ---------------------------------------------------------------- 🌳 park (public/park.html?live): everyone's cats in one place
async function park() {
  cleanup?.(); cleanup = null;
  const rooms = await api.myRooms().catch(() => []);
  const home = rooms.find((r) => r.role === 'resident')?.rooms.id || null;
  const frame = h('iframe', { class: 'miniroom popup', src: '/park.html?live&v=' + Date.now(), title: '🌳', allow: 'fullscreen' });
  document.body.classList.add('popup'); document.title = '🌳 ' + L().brand;
  app.replaceChildren(frame);
  const send = (msg) => frame.contentWindow?.postMessage({ nyang: 1, ...msg }, location.origin);
  const self = { id: me.id, name: profile.nickname, color: profile.cat_color, outfit: strip(profile.outfit_id, /^outfit:/), acc: strip(profile.acc_id, /^acc:/) };
  let state = { ...self }, lastChat = 0;
  const ch = api.parkChannel(me.id, {
    onSync: (list) => send({ type: 'peers', peers: list.filter((p) => p.id !== me.id).slice(0, 40) }),
    onChat: (p) => { if (p?.id && p.id !== me.id) send({ type: 'pchat', id: p.id, text: String(p.text || '').slice(0, 120) }); },
  });
  const onMsg = (e) => {
    if (e.origin !== location.origin || e.source !== frame.contentWindow || !e.data?.nyang) return;
    const d = e.data;
    if (d.type === 'ready') send({ type: 'init', lang, me: self });
    else if (d.type === 'pstate') { state = { ...self, x: d.x, y: d.y, spot: d.spot || null, pose: d.pose || null, at: Date.now() }; ch.track(state); }
    else if (d.type === 'pchat') { if (Date.now() - lastChat < 1200) return; lastChat = Date.now(); ch.chat(String(d.text || '').slice(0, 120)); }
    else if (d.type === 'phome') location.hash = home ? '#/room/' + home : '#/';
  };
  addEventListener('message', onMsg);
  cleanup = () => { ch.close(); removeEventListener('message', onMsg); };
}

// ---------------------------------------------------------------- boot / routing
async function logout() { cleanup?.(); await api.signOut(); me = profile = null; location.hash = '#/'; boot(); }
async function route() {
  if (!me) return authScreen();
  if (!profile.cat_color) return pickScreen();
  const m = location.hash.match(/^#\/room\/([0-9a-f-]{36})(\/popup)?/);
  if (location.hash === '#/park') { try { await park(); } catch (x) { toast(errText(x)); location.hash = '#/'; } return; }
  try { if (m) await room(m[1], !!m[2]); else { cleanup?.(); cleanup = null; document.body.classList.remove('popup'); await lobby(); } } catch (x) { toast(errText(x)); if (m) location.hash = '#/'; }
}
async function boot() {
  me = await api.me();
  if (!me) return route();
  profile = await api.getProfile();
  const tz = Intl.DateTimeFormat().resolvedOptions().timeZone;
  if (tz && !profile.country && profile.timezone !== tz) api.updateProfile({ timezone: tz }).catch(() => {});   // auto only until a country is picked
  route();
}
addEventListener('hashchange', () => me && route());
boot();
