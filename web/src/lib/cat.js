// v3 cat sprite sheet (96x320, 4 cols x 10 rows, 24x32 frames) recolored per fur color.
export const COLORS = [['red','#ff7a7a'],['orange','#ffad5c'],['yellow','#ffd84d'],['green','#74d68a'],['blue','#5fb2ff'],
  ['navy','#5a72e8'],['purple','#b48cf2'],['white','#fbf7f3'],['gray','#a99ea3'],['black','#3d3438']];
export const hexOf = (k) => (COLORS.find((c) => c[0] === k) || COLORS[8])[1];
const shade = (hex, f) => {
  const v = parseInt(hex.slice(1), 16); let r = v >> 16, g = (v >> 8) & 255, b = v & 255;
  if (f < 0) { r *= 1 + f; g *= 1 + f; b *= 1 + f } else { r += (255 - r) * f; g += (255 - g) * f; b += (255 - b) * f }
  return [r, g, b].map(Math.round);
};
const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
const FUR = [[0xff, 0xfa, 0xf5], [0xe7, 0xd8, 0xd3]];   // body + body shade in the sheet

let sheet = null;
export const loadCatSheet = () => sheet || (sheet = new Promise((res, rej) => {
  const im = new Image(); im.onload = () => res(im); im.onerror = rej; im.src = '/assets/cat/nyang-cat-v3-base.png';
}));

const cache = {};
async function recolored(color) {
  if (cache[color]) return cache[color];
  const im = await loadCatSheet();
  const c = document.createElement('canvas'); c.width = im.width; c.height = im.height;
  const x = c.getContext('2d'); x.drawImage(im, 0, 0);
  const d = x.getImageData(0, 0, c.width, c.height), a = d.data;
  const F = rgb(hexOf(color)), S = color === 'white' ? rgb('#ddd3d6') : shade(hexOf(color), -0.22), to = [F, S];
  for (let i = 0; i < a.length; i += 4) {
    if (!a[i + 3]) continue;
    for (let t = 0; t < 2; t++) if (a[i] === FUR[t][0] && a[i + 1] === FUR[t][1] && a[i + 2] === FUR[t][2]) { [a[i], a[i + 1], a[i + 2]] = to[t]; break; }
  }
  x.putImageData(d, 0, 0);
  return (cache[color] = c);
}

// rows: 0 walk down, 1 up, 2 left, 3 talk, 4 sit, 5 sit back, 6 sleep, 7 groom, 8 afk, 9 emotes
export const POSE_ROW = { stand: 0, back: 1, side: 2, talk: 3, sit: 4, sitb: 5, sleep: 6, groom: 7, afk: 8, emote: 9 };

/** Draw one frame into a canvas element (scaled with CSS, pixelated). */
export async function drawCat(canvas, color, pose = 'stand', col = 0) {
  const src = await recolored(color || 'gray');
  canvas.width = 24; canvas.height = 32;
  const x = canvas.getContext('2d'); x.imageSmoothingEnabled = false; x.clearRect(0, 0, 24, 32);
  x.drawImage(src, col * 24, (POSE_ROW[pose] ?? 0) * 32, 24, 32, 0, 0, 24, 32);
}

/** status → pose used on the lobby/room cards (full canvas engine comes in phase 2) */
export function poseFor(st) {
  if (!st) return 'stand';
  if (st.manual === 'sleep' || st.auto === 'idle') return st.manual === 'sleep' ? 'sleep' : 'afk';
  if (st.manual === 'groom') return 'groom';
  if (['eat', 'read'].includes(st.manual)) return 'sit';
  if (!st.manual && ['coding', 'video'].includes(st.auto)) return 'sitb';
  return 'stand';
}
