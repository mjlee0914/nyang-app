// 이웃집냥냥이 — phase 1 app: 로그인 → 고양이 색 → 방 목록(만들기/코드로 들어가기) → 실시간 방
// The full canvas miniroom from demo-reference.html replaces the room "cards" view in phase 2.
import './style.css';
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
    h('b', {}, '🏠 ', r.rooms.name), h('small', {}, r.role === 'resident' ? L().resident : L().friend)));
  const name = h('input', { placeholder: L().room_name, maxlength: 24, value: lang === 'ko' ? `${profile.nickname}의 방` : `${profile.nickname}'s room` });
  const code = h('input', { placeholder: L().code, maxlength: 12, class: 'code' });
  screen(topbar([h('span', { class: 'coins' }, '🪙 ', profile.coins), h('button', { onclick: logout }, L().logout)]),
    h('div', { class: 'card' },
      h('div', { class: 'me-row' }, catCanvas(profile.cat_color, 'stand', 'cat big'), h('h2', {}, profile.nickname)),
      h('h3', {}, L().rooms), list,
      h('form', { class: 'row', onsubmit: async (e) => { e.preventDefault(); try { const r = await api.createRoom(name.value.trim() || 'Our room'); location.hash = '#/room/' + r.id; } catch (x) { toast(errText(x)); } } },
        name, h('button', { class: 'primary' }, L().make)),
      h('form', { class: 'row', onsubmit: async (e) => { e.preventDefault(); try { const r = await api.joinWithCode(code.value.trim()); location.hash = '#/room/' + r.id; } catch (x) { toast(errText(x)); } } },
        code, h('button', {}, L().join))));
}

// ---------------------------------------------------------------- 4. room = the miniroom (public/room.html?live) + Supabase bridge
const localTime = (tz) => { try { return new Intl.DateTimeFormat(lang === 'ko' ? 'ko-KR' : 'en-GB', { timeZone: tz, hour: '2-digit', minute: '2-digit' }).format(new Date()); } catch { return ''; } };

async function room(id) {
  const data = await api.loadRoom(id);
  const prof = Object.fromEntries(data.profiles.map((p) => [p.id, p]));
  const stat = Object.fromEntries(data.statuses.map((s) => [s.user_id, s]));
  const residents = data.members.filter((m) => m.role === 'resident').map((m) => m.user_id);
  const iAmResident = residents.includes(me.id);
  const partnerId = residents.find((u) => u !== me.id) || null;
  let online = new Set([me.id]);

  const frame = h('iframe', { class: 'miniroom', src: '/room.html?live', title: data.room.name });
  const send = (msg) => frame.contentWindow?.postMessage({ nyang: 1, ...msg }, location.origin);
  const who = (uid) => (uid === me.id ? 'me' : 'partner');
  const cat = (uid) => { const p = prof[uid] || {}; const st = stat[uid];
    return { name: p.nickname || '…', color: p.cat_color, outfit: p.outfit_id?.replace(/^outfit:/, '') || null, acc: null, tz: p.timezone,
      status: st ? { manual: st.manual, auto: st.auto } : null, online: online.has(uid) }; };

  const codeBox = (label, val) => val && h('div', { class: 'codebox' }, h('span', {}, label), h('code', {}, val),
    h('button', { onclick: () => navigator.clipboard?.writeText(val).then(() => toast(L().copied)) }, L().copy));
  const codes = iAmResident && h('div', { class: 'codes' }, !partnerId && h('b', {}, L().waiting),
    codeBox(L().partner_code, data.room.partner_code), codeBox(L().invite_code, data.room.invite_code));

  cleanup?.(); cleanup = null;
  app.replaceChildren(h('div', { class: 'roomwrap' },
    h('div', { class: 'roombar' }, h('button', { onclick: () => (location.hash = '#/') }, L().back),
      partnerId && h('span', { class: 'pt' }, h('i', { class: 'dot', id: 'pdot' }), (prof[partnerId]?.nickname || ''), ' · 🕐 ', localTime(prof[partnerId]?.timezone)),
      h('button', { onclick: logout }, L().logout)),
    codes, frame));

  // iframe → app
  const onMsg = async (e) => {
    if (e.origin !== location.origin || e.source !== frame.contentWindow || !e.data?.nyang) return;
    const d = e.data;
    try {
      if (d.type === 'ready') send({ type: 'init', lang, me: cat(me.id), partner: partnerId ? cat(partnerId) : null, room: data.room,
        history: data.messages.slice(-20).map((m) => ({ who: who(m.user_id), text: m.body })) });
      else if (d.type === 'manual') { stat[me.id] = { ...(stat[me.id] || { auto: 'other' }), manual: d.v }; await api.setManual(d.v); }
      else if (d.type === 'auto') await api.setAuto(d.v);
      else if (d.type === 'chat') await api.sendChat(id, d.text);
      else if (d.type === 'move') sub.move(d.x, d.y);
      else if (d.type === 'emote') sub.emote(d.k);
    } catch (x) { toast(errText(x)); }
  };
  addEventListener('message', onMsg);

  // Supabase realtime → iframe
  const sub = api.subscribeRoom(id, data.members.map((m) => m.user_id), {
    selfId: me.id,
    onChat: (m) => { if (m.user_id !== me.id && m.user_id === partnerId) send({ type: 'chat', who: 'partner', text: m.body }); },
    onStatus: (s) => { stat[s.user_id] = s; if (s.user_id === partnerId) send({ type: 'status', who: 'partner', manual: s.manual, auto: s.auto }); },
    onMove: (p) => { if (p.user === partnerId) send({ type: 'move', x: p.x, y: p.y }); },
    onEmote: (p) => { if (p.user === partnerId) send({ type: 'emote', k: p.k }); },
    onPresence: (state) => { online = new Set(Object.values(state).flat().map((x) => x.user)); const dot = document.getElementById('pdot'); if (dot) dot.className = 'dot' + (online.has(partnerId) ? ' on' : ''); },
  });
  // partner joined while we wait → reload the room
  const tick = !partnerId && setInterval(async () => { const f = await api.loadRoom(id).catch(() => null); if (f && f.members.filter((m) => m.role === 'resident').length > residents.length) route(); }, 15000);
  // web-only idle detection (extension does this better): no input for 10 min → idle
  let idleT, idle = false; const bump = () => { clearTimeout(idleT); if (idle) { idle = false; api.setAuto('other').catch(() => {}); } idleT = setTimeout(() => { idle = true; api.setAuto('idle').catch(() => {}); }, 600000); };
  frame.addEventListener('load', () => ['mousemove', 'keydown', 'pointerdown'].forEach((ev) => frame.contentWindow.addEventListener(ev, bump)));
  bump();
  cleanup = () => { sub.close(); clearInterval(tick); clearTimeout(idleT); removeEventListener('message', onMsg); };
}

// ---------------------------------------------------------------- boot / routing
async function logout() { cleanup?.(); await api.signOut(); me = profile = null; location.hash = '#/'; boot(); }
async function route() {
  if (!me) return authScreen();
  if (!profile.cat_color) return pickScreen();
  const m = location.hash.match(/^#\/room\/([0-9a-f-]{36})/);
  try { if (m) await room(m[1]); else await lobby(); } catch (x) { toast(errText(x)); if (m) location.hash = '#/'; }
}
async function boot() {
  me = await api.me();
  if (!me) return route();
  profile = await api.getProfile();
  const tz = Intl.DateTimeFormat().resolvedOptions().timeZone;
  if (tz && profile.timezone !== tz) api.updateProfile({ timezone: tz }).catch(() => {});
  route();
}
addEventListener('hashchange', () => me && route());
boot();
