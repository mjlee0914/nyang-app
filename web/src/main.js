// Entry: boots auth → room select → loads the room into the miniroom engine (ported from demo-reference.html in Phase 2)
import * as api from './lib/api.js';
window.nyang = api; // handy for console testing during Phase 1
const user = await api.me();
document.getElementById('app').textContent = user ? `로그인됨: ${user.email}` : '로그인이 필요해요';
