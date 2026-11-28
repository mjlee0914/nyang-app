import { SUPABASE_URL, SUPABASE_ANON_KEY, IDLE_SECONDS } from './config.js';
import { categorize } from './rules.js';

// session comes from the web app (chrome.runtime.sendMessage(EXT_ID, {type:'session', ...}))
const get = (k) => chrome.storage.local.get(k).then((o) => o[k]);
const set = (o) => chrome.storage.local.set(o);

const onMsg = (msg, _sender, reply) => {
  if (msg?.type === 'session') { set({ session: msg.session }).then(() => { report(true); reply({ ok: true }); }); return true; }
  if (msg?.type === 'signout') { set({ session: null, last: null }).then(() => reply({ ok: true })); return true; }
  if (msg?.type === 'ping') { get('enabled').then((e) => reply({ ok: true, enabled: e !== false })); return true; }
};
chrome.runtime.onMessageExternal.addListener(onMsg);   // from the page (needs the extension ID)
chrome.runtime.onMessage.addListener(onMsg);           // from content.js (no ID needed)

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
  await set({ session: n });
  return n.access_token;
}

async function currentCategory() {
  const state = await chrome.idle.queryState(IDLE_SECONDS);
  if (state !== 'active') return 'idle';
  const [tab] = await chrome.tabs.query({ active: true, lastFocusedWindow: true });
  return tab?.url ? categorize(tab.url) : 'other';
}

async function report(force = false) {
  if ((await get('enabled')) === false) return;
  const cat = await currentCategory();
  if (!force && cat === (await get('last'))) return;
  const t = await token();
  if (!t) return;
  const r = await fetch(`${SUPABASE_URL}/rest/v1/rpc/set_auto`, {
    method: 'POST',
    headers: { apikey: SUPABASE_ANON_KEY, Authorization: `Bearer ${t}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ auto_status: cat }),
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
