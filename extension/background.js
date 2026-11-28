import { SUPABASE_URL, SUPABASE_ANON_KEY, IDLE_SECONDS } from './config.js';
import { categorize } from './rules.js';

// session comes from the web app (chrome.runtime.sendMessage(EXT_ID, {type:'session', ...}))
const get = (k) => chrome.storage.local.get(k).then((o) => o[k]);
const set = (o) => chrome.storage.local.set(o);

const onMsg = (msg, sender, reply) => {
  if (msg?.type === 'session') { rememberApp(sender); set({ session: msg.session }).then(() => { report(true); reply({ ok: true }); }); return true; }
  if (msg?.type === 'signout') { set({ session: null, last: null }).then(() => reply({ ok: true })); return true; }
  if (msg?.type === 'getSession') { get('session').then((s) => reply({ session: s || null })); return true; }
  if (msg?.type === 'ping') { get('enabled').then((e) => reply({ ok: true, enabled: e !== false })); return true; }
};
chrome.runtime.onMessageExternal.addListener(onMsg);   // from the page (needs the extension ID)
chrome.runtime.onMessage.addListener(onMsg);           // from content.js (no ID needed)

// the app's own tabs (where the session came from) are not a 'site' to report
async function rememberApp(sender) {
  const o = sender?.origin || (sender?.url && new URL(sender.url).origin);
  if (!o) return;
  const apps = (await get('apps')) || [];
  if (!apps.includes(o)) await set({ apps: [...apps, o].slice(-5) });
}
const isApp = async (url) => { try { return ((await get('apps')) || []).includes(new URL(url).origin); } catch { return false; } };

async function token() {
  const s = await get('session');
  if (!s) return null;
  if (s.expires_at && s.expires_at * 1000 > Date.now() + 60_000) return s.access_token;
  const r = await fetch(`${SUPABASE_URL}/auth/v1/token?grant_type=refresh_token`, {
    method: 'POST', headers: { apikey: SUPABASE_ANON_KEY, 'Content-Type': 'application/json' },
    body: JSON.stringify({ refresh_token: s.refresh_token }),
  });
  if (!r.ok) { await set({ session: null }); return null; }
  const n = await r.json();
  const fresh = { access_token: n.access_token, refresh_token: n.refresh_token, expires_at: n.expires_at };
  await set({ session: fresh });
  // Supabase rotates refresh tokens: hand the new one to any open app tab so the web app stays logged in
  for (const t of await chrome.tabs.query({})) if (t.id && await isApp(t.url || '')) chrome.tabs.sendMessage(t.id, { type: 'session', session: fresh }).catch(() => {});
  return n.access_token;
}

async function currentCategory() {
  const state = await chrome.idle.queryState(IDLE_SECONDS);
  if (state !== 'active') return 'idle';
  const [tab] = await chrome.tabs.query({ active: true, lastFocusedWindow: true });
  if (tab?.url && await isApp(tab.url)) return null;   // looking at the cat itself → keep the last category
  return tab?.url ? categorize(tab.url) : 'other';
}

const DETECTED = new Set(['coding', 'video', 'social', 'music', 'reading']);

async function report(force = false) {
  if ((await get('enabled')) === false) return;
  const cat = await currentCategory();
  if (cat == null) return;
  const changed = cat !== (await get('last'));
  if (!force && !changed) return;
  const t = await token();
  if (!t) return;
  // moving to a newly detected site (e.g. YouTube) means the old manual status ("운동 중") is over → clear it.
  // heartbeats re-send the same category and keep the manual status.
  const clearManual = changed && DETECTED.has(cat);
  const r = await fetch(`${SUPABASE_URL}/rest/v1/rpc/${clearManual ? 'set_activity' : 'set_auto'}`, {
    method: 'POST',
    headers: { apikey: SUPABASE_ANON_KEY, Authorization: `Bearer ${t}`, 'Content-Type': 'application/json' },
    body: JSON.stringify(clearManual ? { manual_status: null, auto_status: cat } : { auto_status: cat }),
  });
  if (r.ok) await set({ last: cat });
}

chrome.idle.setDetectionInterval(IDLE_SECONDS);
chrome.idle.onStateChanged.addListener(() => report());
chrome.tabs.onActivated.addListener(() => report());
chrome.tabs.onUpdated.addListener((_id, info, tab) => { if (info.url && tab.active) report(); });
chrome.windows.onFocusChanged.addListener(() => report());
chrome.alarms.create('heartbeat', { periodInMinutes: 5 });          // keeps "since" honest after SW sleeps
chrome.alarms.onAlarm.addListener((a) => { if (a.name === 'heartbeat') report(true); });
