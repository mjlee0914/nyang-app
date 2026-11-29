// 이웃집냥냥이 — data layer over Supabase. The canvas/UI from the demo calls only these functions.
import { createClient } from '@supabase/supabase-js';

export const sb = createClient(import.meta.env.VITE_SUPABASE_URL, import.meta.env.VITE_SUPABASE_ANON_KEY);
const EXT_ID = import.meta.env.VITE_EXTENSION_ID;
const ok = ({ data, error }) => { if (error) throw error; return data; };

// ---------------------------------------------------------------- auth
// v1 (개발 단계): 아이디 + 비밀번호. 실제 메일은 안 쓰고 내부적으로 가짜 이메일로 바꿔서 Supabase Auth에 넣는다.
// Supabase 대시보드에서 Authentication → Email → "Confirm email" 을 꺼야 바로 로그인된다.
// TODO(정식 출시 전): 진짜 이메일 or Google 로그인으로 교체 (지금 방식은 비밀번호 찾기가 안 됨)
const FAKE_DOMAIN = 'users.nyang.zip';
const toEmail = (id) => `${String(id).trim().toLowerCase()}@${FAKE_DOMAIN}`;
export const ID_RULE = /^[a-z0-9_]{3,20}$/;   // 영문 소문자·숫자·밑줄 3~20자
export async function signUp(id, password, nickname) {
  if (!ID_RULE.test(String(id).trim().toLowerCase())) throw new Error('아이디는 영문 소문자·숫자·_ 3~20자');
  return ok(await sb.auth.signUp({ email: toEmail(id), password, options: { data: { nickname: nickname || id, login_id: id } } }));
}
export const signIn = async (id, password) => ok(await sb.auth.signInWithPassword({ email: toEmail(id), password }));
export const signOut = async () => { tellExtension({ type: 'signout' }); await sb.auth.signOut(); };
export const me = async () => (await sb.auth.getUser()).data.user;

// hand the session to the Chrome extension so it can report the site category
function tellExtension(msg) {
  try { window.postMessage({ source: 'nyang-app', ...msg }, location.origin); } catch {}
  if (!EXT_ID || !globalThis.chrome?.runtime?.sendMessage) return;
  try { chrome.runtime.sendMessage(EXT_ID, msg, () => void chrome.runtime.lastError); } catch {}
}
addEventListener('message', (e) => {
  const d = e.data;
  if (e.source !== window || e.origin !== location.origin || d?.source !== 'nyang-ext' || d.type !== 'session' || !d.session?.refresh_token) return;
  sb.auth.setSession({ access_token: d.session.access_token, refresh_token: d.session.refresh_token }).catch(() => {});
});
sb.auth.onAuthStateChange((_e, session) => {
  if (session) tellExtension({ type: 'session', session: {
    access_token: session.access_token, refresh_token: session.refresh_token, expires_at: session.expires_at } });
});

// ---------------------------------------------------------------- profile & shop
export const getProfile = async () => ok(await sb.from('profiles').select('*').eq('id', (await me()).id).single());
export const updateProfile = async (patch /* {nickname, lang, timezone, country, bio, tracking_enabled} */) =>
  ok(await sb.from('profiles').update(patch).eq('id', (await me()).id));
export const pickColor = (c) => sb.rpc('pick_color', { c }).then(ok);             // first pick free, then 🪙300
export const catalog = () => sb.from('catalog').select('*').then(ok);
export const inventory = () => sb.from('inventory').select('item_id').then(ok);
export const buyItem = (item) => sb.rpc('buy_item', { item }).then(ok);          // returns new coin balance
export const equipOutfit = (item /* 'outfit:<id>' | null */) => sb.rpc('equip_outfit', { item }).then(ok);
export const equipAcc = (item /* 'acc:santa-hat' | null */) => sb.rpc('equip_acc', { item }).then(ok);
export const myInventory = async () => (await inventory()).map((r) => r.item_id);
// coins
export const claimDaily = () => sb.rpc('claim_daily').then(ok);
export const dailyStreak = () => sb.rpc('daily_streak').then(ok);                // days in a row (every 7th day +100)
export const myCoins = async () => (await getProfile()).coins;                 // +50 once a day (null if already)
export const heartbeat = () => sb.rpc('heartbeat').then(ok);                    // call every minute while a room is open
export const claimTogether = (r) => sb.rpc('claim_together', { r }).then(ok);   // +10 per 30 min online together

// ---------------------------------------------------------------- rooms
export const createRoom = (room_name, room_kind = 'couple') => sb.rpc('create_room', { room_name, room_kind }).then(ok);
export const joinWithCode = (code) => sb.rpc('join_with_code', { code }).then(ok); // partner code → resident, invite code → friend
export const rotateInvite = (r) => sb.rpc('rotate_invite', { r }).then(ok);
export const myRooms = async () =>
  ok(await sb.from('room_members').select('role, rooms(*)').eq('user_id', (await me()).id));
export const updateRoom = (id, patch /* {name, meet_date, layout} */) => sb.from('rooms').update(patch).eq('id', id).then(ok);
export const setRoomSkin = (r, s) => sb.rpc('set_room_skin', { r, s }).then(ok);
export const setRoomDeco = (r, w, f) => sb.rpc('set_room_deco', { r, w, f }).then(ok);   // wallpaper / floor you own

// everything needed to draw a room in one go
export async function loadRoom(roomId) {
  const [room, members, messages, guestbook, diary, photos] = await Promise.all([
    sb.from('rooms').select('*').eq('id', roomId).single().then(ok),
    sb.from('room_members').select('role, user_id').eq('room_id', roomId).then(ok),
    sb.from('messages').select('*').eq('room_id', roomId).order('created_at', { ascending: false }).limit(50).then(ok),
    sb.from('guestbook').select('*').eq('room_id', roomId).order('created_at', { ascending: false }).limit(100).then(ok),
    sb.from('diary').select('*, diary_likes(user_id)').eq('room_id', roomId).order('created_at', { ascending: false }).limit(100).then(ok),
    sb.from('photos').select('*').eq('room_id', roomId).order('created_at', { ascending: false }).limit(60).then(ok),
  ]);
  const ids = members.map((m) => m.user_id);
  const [profiles, statuses] = await Promise.all([
    sb.from('profiles').select('id, nickname, cat_color, outfit_id, acc_id, lang, timezone, country, bio, fed_at, petted_at').in('id', ids).then(ok),
    sb.from('statuses').select('*').in('user_id', ids).then(ok),
  ]);
  const reads = await sb.from('guestbook_reads').select('read_at').eq('room_id', roomId).maybeSingle().then(ok);
  return { room, members, profiles, statuses, messages: messages.reverse(), guestbook, diary, photos, gbReadAt: reads?.read_at || null };
}

// ---------------------------------------------------------------- writes
export const setManual = (status /* null clears */) => sb.rpc('set_manual', { manual_status: status }).then(ok);
export const setAuto = (cat) => sb.rpc('set_auto', { auto_status: cat }).then(ok);  // web fallback when no extension
export const sendChat = (room_id, body) => sb.from('messages').insert({ room_id, body }).then(ok);
export const postGuestbook = (room_id, body, secret = false, deco = {}) => sb.from('guestbook').insert({ room_id, body, secret,
  sticker: deco.sticker || null, paper: deco.paper || null, doodle: deco.doodle || null }).then(ok);
// 0009: cat care · today's question · mini-game · badges
export const careCat = (target, act) => sb.rpc('care_cat', { target, act }).then(ok);
export const todayUTC = () => new Date().toISOString().slice(0, 10);
export const loadAnswers = (roomId) => sb.from('answers').select('user_id, body, day').eq('room_id', roomId).eq('day', todayUTC()).then(ok);
export const answerQuestion = (room_id, body) => sb.from('answers').insert({ room_id, body }).then(ok);
export const claimGame = () => sb.rpc('claim_game').then(ok);
export const roomStats = (r) => sb.rpc('room_stats', { r }).then(ok);
export const markGuestbookRead = (room_id) => sb.from('guestbook_reads').upsert({ room_id, read_at: new Date().toISOString() }).then(ok);
export const postDiary = (room_id, mood, body, deco = {}) => sb.from('diary').insert({ room_id, mood, body,
  sticker: deco.sticker || null, paper: deco.paper || null, doodle: deco.doodle || null }).then(ok);
export const likeDiary = (diary_id) => sb.from('diary_likes').insert({ diary_id }).then(ok);
export async function uploadPhoto(room_id, blob) {
  const path = `${room_id}/${crypto.randomUUID()}.png`;
  ok(await sb.storage.from('photos').upload(path, blob, { contentType: 'image/png' }));
  return ok(await sb.from('photos').insert({ room_id, path }).select().single());
}
export const photoUrl = (path) => sb.storage.from('photos').createSignedUrl(path, 3600).then(ok);
export async function photoUrls(paths) {
  if (!paths.length) return {};
  const r = ok(await sb.storage.from('photos').createSignedUrls(paths, 3600));
  return Object.fromEntries(r.filter((x) => x.signedUrl).map((x) => [x.path, x.signedUrl]));
}
export const loadDiary = (roomId) => sb.from('diary').select('*, diary_likes(user_id)').eq('room_id', roomId).order('created_at', { ascending: false }).limit(100).then(ok);
export const loadPhotos = (roomId) => sb.from('photos').select('*').eq('room_id', roomId).order('created_at', { ascending: false }).limit(60).then(ok);
export const loadProfiles = (ids) => sb.from('profiles').select('id, nickname, cat_color, outfit_id, acc_id, lang, timezone, country, bio, fed_at, petted_at').in('id', ids).then(ok);

// ---------------------------------------------------------------- 🌳 park: one shared presence + broadcast channel for everyone (nothing stored)
export function parkChannel(selfId, h) {
  const ch = sb.channel('park:main', { config: { presence: { key: selfId }, broadcast: { self: false } } });
  let ready = false, pending = null;
  ch.on('presence', { event: 'sync' }, () => { const st = ch.presenceState(); h.onSync?.(Object.values(st).map((a) => a[a.length - 1]).filter((p) => p && p.id)); })
    .on('broadcast', { event: 'chat' }, ({ payload }) => h.onChat?.(payload))
    .subscribe(async (s) => { if (s === 'SUBSCRIBED') { ready = true; if (pending) await ch.track(pending); } });
  return {
    track: (st) => { pending = st; if (ready) ch.track(st); },
    chat: (text) => ch.send({ type: 'broadcast', event: 'chat', payload: { id: selfId, text } }),
    close: () => sb.removeChannel(ch),
  };
}

// ---------------------------------------------------------------- realtime
// h = { onChat, onGuestbook, onStatus, onRoom, onDiary, onMove, onEmote, onPresence }
export function subscribeRoom(roomId, memberIds, h) {
  const ch = sb.channel(`room:${roomId}`, { config: { presence: { key: roomId }, broadcast: { self: false } } });
  const f = `room_id=eq.${roomId}`;
  ch.on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'messages', filter: f }, (p) => h.onChat?.(p.new))
    .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'guestbook', filter: f }, (p) => h.onGuestbook?.(p.new)) // → mailbox letter
    .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'diary', filter: f }, (p) => h.onDiary?.(p.new))
    .on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'rooms', filter: `id=eq.${roomId}` }, (p) => h.onRoom?.(p.new))
    .on('postgres_changes', { event: '*', schema: 'public', table: 'statuses', filter: `user_id=in.(${memberIds.join(',')})` }, (p) => h.onStatus?.(p.new))
    .on('postgres_changes', { event: 'UPDATE', schema: 'public', table: 'profiles', filter: `id=in.(${memberIds.join(',')})` }, (p) => h.onProfile?.(p.new))
    .on('postgres_changes', { event: '*', schema: 'public', table: 'diary_likes' }, () => h.onDiaryLike?.())
    .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'photos', filter: f }, (p) => h.onPhoto?.(p.new))
    .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'room_members', filter: f }, (p) => h.onMember?.(p.new))
    .on('postgres_changes', { event: 'INSERT', schema: 'public', table: 'answers', filter: f }, (p) => h.onAnswer?.(p.new))
    // ephemeral: cat walking target + emotes (no DB writes)
    .on('broadcast', { event: 'move' }, ({ payload }) => h.onMove?.(payload))
    .on('broadcast', { event: 'emote' }, ({ payload }) => h.onEmote?.(payload))
    .on('broadcast', { event: 'game' }, ({ payload }) => h.onGame?.(payload))
    .on('presence', { event: 'sync' }, () => h.onPresence?.(ch.presenceState()))
    .subscribe(async (s) => { if (s === 'SUBSCRIBED') await ch.track({ user: (await me())?.id, at: Date.now() }); });
  return {
    move: (x, y) => ch.send({ type: 'broadcast', event: 'move', payload: { user: h.selfId, x, y } }),
    emote: (k) => ch.send({ type: 'broadcast', event: 'emote', payload: { user: h.selfId, k } }),
    game: (g) => ch.send({ type: 'broadcast', event: 'game', payload: { user: h.selfId, g } }),
    close: () => sb.removeChannel(ch),
  };
}
