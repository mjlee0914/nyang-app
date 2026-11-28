// Runs on the NeighborNyang web app. The page posts its Supabase session (window.postMessage) after login;
// we pass it to the background worker so it can report the site *category* for this account.
// After the extension is reloaded/updated, this old copy of the script stays in already-open tabs with a dead
// connection ("Extension context invalidated"). Guard every call; a page refresh loads the new copy.
const alive = () => { try { return !!chrome.runtime?.id; } catch { return false; } };
const send = (m) => { if (!alive()) return Promise.resolve(null); try { return chrome.runtime.sendMessage(m).catch(() => null); } catch { return Promise.resolve(null); } };
window.addEventListener('message', (e) => {
  if (e.source !== window || e.origin !== location.origin) return;
  const d = e.data;
  if (!d || d.source !== 'nyang-app') return;
  if (d.type === 'session' || d.type === 'signout') send(d);
});

// The extension and the page share one login. If the extension refreshed the token while the page was closed,
// copy the newer token into the page's storage so the page doesn't try the old (already rotated) one.
const authKey = () => Object.keys(localStorage).find((k) => /^sb-.+-auth-token$/.test(k));
function adopt(s) {
  try {
    const k = authKey(); if (!k || !s?.refresh_token) return false;
    const cur = JSON.parse(localStorage.getItem(k) || 'null');
    if (!cur || cur.refresh_token === s.refresh_token || (cur.expires_at || 0) >= (s.expires_at || 0)) return false;
    localStorage.setItem(k, JSON.stringify({ ...cur, access_token: s.access_token, refresh_token: s.refresh_token,
      expires_at: s.expires_at, expires_in: Math.max(0, s.expires_at - Math.floor(Date.now() / 1000)) }));
    return true;
  } catch { return false; }
}
send({ type: 'getSession' }).then((r) => { if (adopt(r?.session)) window.postMessage({ source: 'nyang-ext', type: 'session', session: r.session }, location.origin); });
if (alive()) chrome.runtime.onMessage.addListener((m) => { if (m?.type === 'session' && adopt(m.session)) window.postMessage({ source: 'nyang-ext', type: 'session', session: m.session }, location.origin); });

// let the page know the extension is installed (to show "connected" in the UI)
window.postMessage({ source: 'nyang-ext', type: 'hello' }, location.origin);
