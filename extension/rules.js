// hostname → category. Only the category ever leaves the browser.
export const RULES = [
  ['coding',  ['github.com','gitlab.com','stackoverflow.com','leetcode.com','programmers.co.kr','acmicpc.net','codepen.io','vercel.com','supabase.com','developer.mozilla.org','replit.com','claude.ai','chatgpt.com','notion.so','figma.com']],
  ['video',   ['youtube.com','netflix.com','tving.com','wavve.com','coupangplay.com','disneyplus.com','twitch.tv','chzzk.naver.com','laftel.net','watcha.com']],
  ['social',  ['instagram.com','x.com','twitter.com','facebook.com','tiktok.com','threads.net','reddit.com','discord.com','kakao.com','band.us']],
  ['music',   ['music.youtube.com','spotify.com','melon.com','genie.co.kr','music.apple.com','soundcloud.com','bugs.co.kr','vibe.naver.com']],
  ['reading', ['ridibooks.com','millie.co.kr','series.naver.com','comic.naver.com','page.kakao.com','medium.com','brunch.co.kr','wikipedia.org','namu.wiki']],
];
export function categorize(url) {
  let host;
  try { host = new URL(url).hostname.replace(/^www\./, ''); } catch { return 'other'; }
  // most specific match wins (music.youtube.com before youtube.com)
  let best = null, len = 0;
  for (const [cat, hosts] of RULES) for (const h of hosts)
    if ((host === h || host.endsWith('.' + h)) && h.length > len) { best = cat; len = h.length; }
  return best || 'other';
}
