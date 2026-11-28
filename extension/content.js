// Runs on the NeighborNyang web app. The page posts its Supabase session (window.postMessage) after login;
// we pass it to the background worker so it can report the site *category* for this account.
window.addEventListener('message', (e) => {
  if (e.source !== window || e.origin !== location.origin) return;
  const d = e.data;
  if (!d || d.source !== 'nyang-app') return;
  if (d.type === 'session' || d.type === 'signout') chrome.runtime.sendMessage(d);
});
// let the page know the extension is installed (to show "connected" in the UI)
window.postMessage({ source: 'nyang-ext', type: 'hello' }, location.origin);
