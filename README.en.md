# 🐾 NeighborNyang · 이웃집냥냥이

**English** | [한국어](README.md)

> _Same home, even miles apart — a pixel cat miniroom for long-distance couples._

Two cats share one room, and each cat mirrors **what its human is doing right now**.
Coding? The cat sits at the desk. Watching videos? It's in front of the TV. Away from the keyboard for 10 minutes? Off to bed it goes.
If one cat is sleeping, the other can curl up right next to it. 🛏️

A top-down, RPG Maker–style pixel room, wrapped in a diary UI inspired by 2000s Cyworld minihompy nostalgia.

**🎮 Demo:** https://claude.ai/artifact/LXLja52HtRipSAXZucA5KA

---

## ✨ Features

|                                |                                                                                                                          |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------ |
| 🐱 **Your cat**                | Pick one of 10 fur colors for free at sign-up. A chibi cat that walks on two legs, with swappable outfits and hats       |
| 🏠 **Couple room**             | One big room split into zones: bed, desk, kitchen, bathroom, home gym. Arrange the furniture yourself                    |
| 🔎 **Auto-detect**             | The Chrome extension only reports the _category_ of the site you're on (coding · video · social · music · reading). 10 minutes of no input = away |
| ✋ **What are you up to?**     | For everyday things the browser can't see (cooking · eating · shower · workout · sleep…), pick a status manually         |
| 🕐 **LDR clock**               | Both partners' local times side by side (e.g. Korea · Sweden), with a hint when the other person is probably asleep      |
| 💬 **Chat**                    | Speech bubbles above the cats + a chat window. Emotes like `/heart` and `/wave`                                          |
| 📖 **Guestbook**               | When friends leave a note, a letter appears in the mailbox outside. Supports private notes                               |
| 📔 **Diary · 📷 Photo album**  | A shared daily log for the two of you, plus miniroom snapshots                                                           |
| 🚪 **Visit friends**           | Drop by another couple's room with an invite code                                                                        |
| 🛍️ **Shop**                    | Spend coins on fur color changes, minihompy skins, and outfits. Limited seasonal items (🎄 Christmas)                    |
| 🌐 **KO / EN**                 | Switch between Korean and English                                                                                        |

## 🧱 Tech Stack

- **Web**: Vite + Vanilla JS, Canvas 2D (16px tilemap, BFS pathfinding, sprite sheet compositing)
- **Backend**: [Supabase](https://supabase.com) — Postgres + RLS, Auth, Realtime (postgres_changes · Broadcast · Presence), Storage
- **Extension**: Chrome Manifest V3 (`tabs`, `idle`)

```
[Chrome Extension] ──(category only)──▶ rpc set_auto ─┐
                                                       ▼
[Web app · canvas miniroom] ◀──Realtime──▶ [Supabase: Postgres · Auth · Storage]
   chat · guestbook · diary · status  → DB + postgres_changes
   cat movement · emotes              → Broadcast (not stored)
   who's online                       → Presence
```

## 📁 Project Structure

```
supabase/
  migrations/0001_init.sql   Schema · RLS · RPCs (joining rooms, shop, status)
  seed.sql                   Shop catalog (outfits · skins · seasonal items)
  tests/                     Security rule tests against a local Postgres
extension/                   Chrome extension (site category detection)
web/
  src/lib/api.js             Supabase data layer (the UI only calls these functions)
  public/assets/             Pixel assets (cat · room · activities · season)
  demo-reference.html        Single-file demo (being ported to the real app)
docs/
  ARCHITECTURE.md            Data model · security principles · roadmap
  ASSETS-V7.md               How to use the asset pack
```

## 🚀 Getting Started

### 1. Supabase project

1. Create a new project at [supabase.com](https://supabase.com)
2. In the **SQL Editor**, run `supabase/migrations/0001_init.sql`, then `supabase/seed.sql`
3. Enable Email (optionally Google) under **Authentication → Providers**
4. Add `http://localhost:5173` as the Site URL under **Authentication → URL Configuration**

### 2. Web app

```bash
cd web
cp .env.example .env    # fill in VITE_SUPABASE_URL, VITE_SUPABASE_ANON_KEY
npm install
npm run dev             # http://localhost:5173
```

### 3. Chrome extension

1. Run `cp extension/config.example.js extension/config.js`, then put your Supabase URL and anon key in `config.js`
2. Go to `chrome://extensions` → enable Developer mode → **Load unpacked** → select `extension/`
3. Copy the extension ID shown and set it as `VITE_EXTENSION_ID` in `web/.env`

> ⚠️ Never put the `service_role` key in client code or the repo. `.env` is already in `.gitignore`.

## 🔒 Security · Privacy

- **URLs never leave your browser.** The extension converts the site into a category like `coding` locally and sends only that. Turn detection off and the server stores nothing.
- Row Level Security on every table. If you're not a member of a room, you can't even tell it exists.
- Anything involving coins (changing fur color, buying, equipping) and joining rooms goes through server-side RPCs only, so it can't be tampered with from the client.
- Private guestbook notes are visible only to the room's residents and the author.

## 🧪 Tests

```bash
bash supabase/tests/run.sh
```

Spins up a temporary Postgres with Supabase stubs + migrations + seed data, then verifies RLS: blocking outsiders, private notes, forged coins, duplicate purchases, equipping unowned outfits, reusing a partner code, and nothing stored when detection is off → `ALL RLS TESTS PASSED`

## 🗺️ Roadmap

- [x] Demo: minihompy UI, couple room, status · chat · guestbook · diary · shop, LDR clock
- [x] Schema · RLS · RPCs · tests, extension skeleton, API layer
- [x] Pixel assets: cat v3 + 10 outfits, furniture · floors · walls, activity poses, Christmas season
- [ ] Sign-in · cat color selection · create a room / join with a code
- [ ] Port the demo canvas engine + wire up realtime
- [ ] Extension ↔ web session linking
- [ ] Earning coins (daily check-in · time spent online together)
- [ ] Deploy → 🎄 Christmas launch on 12/25

---

<sub>Made with 💕 for all the LDR couples</sub>
