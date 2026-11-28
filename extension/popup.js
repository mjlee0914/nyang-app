const L = { coding: '💻 코딩', video: '📺 영상', social: '💬 SNS', music: '🎵 음악', reading: '📖 독서', other: '🐾 산책', idle: '💤 잠수' };
const st = await chrome.storage.local.get(['enabled', 'last', 'session']);
let enabled = st.enabled !== false;
const btn = document.getElementById('toggle');
const draw = () => { btn.textContent = enabled ? '켜짐' : '꺼짐'; document.getElementById('now').textContent = enabled ? (L[st.last] || '…') : '🙈 비공개'; };
btn.onclick = async () => { enabled = !enabled; await chrome.storage.local.set({ enabled, last: null }); draw(); };
document.getElementById('login').textContent = st.session ? '✅ 냥냥이 계정과 연결됨' : '⚠️ 웹에서 로그인하면 자동으로 연결돼요';
draw();
