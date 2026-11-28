# 🐾 이웃집냥냥이 · NeighborNyang

[English](README.en.md) | **한국어**

> 멀리 있어도 같은 집에 있는 느낌 — 장거리 커플을 위한 픽셀 고양이 미니룸
> _Same home, even miles apart — a pixel cat miniroom for long-distance couples._

두 사람의 고양이가 한 방에 살면서 **각자 지금 하고 있는 일**을 따라 해요.
코딩하면 책상에 앉고, 영상 보면 TV 앞에, 10분 동안 자리를 비우면 침대로 가서 잠수.
한 명이 자고 있으면 다른 한 명이 옆에 가서 같이 잘 수도 있어요. 🛏️

2000년대 싸이월드 미니홈피 감성의 다이어리 UI 안에 쯔꾸르 느낌 탑다운 픽셀 방이 들어 있어요.

**🎮 데모:** https://claude.ai/artifact/LXLja52HtRipSAXZucA5KA

---

## ✨ 기능

|                             |                                                                                                    |
| --------------------------- | -------------------------------------------------------------------------------------------------- |
| 🐱 **내 고양이**            | 가입할 때 10가지 털색 중 하나 무료 선택. 두 발로 걷는 치비 고양이, 옷·모자 갈아입기                |
| 🏠 **커플 방**              | 침대·책상·주방·욕실·홈짐이 구역별로 나뉜 큰 방 하나. 가구는 직접 배치                              |
| 🔎 **자동 감지**            | 크롬 익스텐션이 보고 있는 사이트의 _종류_(코딩·영상·SNS·음악·독서)만 알려줌. 10분 입력 없으면 잠수 |
| ✋ **지금 뭐 해?**          | 브라우저가 모르는 일상(요리·밥·샤워·운동·잠…)은 직접 선택                                          |
| 🕐 **롱디 시계**            | 두 사람 나라 시간을 나란히 (예: 한국 · 스웨덴), 상대가 자고 있을 시간 표시                         |
| 💬 **채팅**                 | 고양이 머리 위 말풍선 + 채팅창. `/하트` `/손인사` 이모트                                           |
| 📖 **방명록**               | 친구가 글을 남기면 집 밖 우편함에 편지가 꽂힘. 비밀글 지원                                         |
| 📔 **다이어리 · 📷 사진첩** | 둘만의 오늘 하루 기록, 미니룸 스냅샷                                                               |
| 🚪 **놀러가기**             | 초대코드로 친구 커플 방에 방문                                                                     |
| 🛍️ **상점**                 | 코인으로 털색 변경·미니홈피 스킨·옷 구매. 시즌 한정 아이템 (🎄 크리스마스)                         |
| 🌐 **KO / EN**              | 한국어·영어 전환                                                                                   |

## 🧱 기술 스택

- **Web**: Vite + Vanilla JS, Canvas 2D (16px 타일맵, BFS 길찾기, 스프라이트 시트 합성)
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

## 📁 구조

```
supabase/
  migrations/0001_init.sql   스키마 · RLS · RPC (방 참여, 상점, 상태)
  seed.sql                   상점 카탈로그 (옷 · 스킨 · 시즌 아이템)
  tests/                     로컬 Postgres로 보안 규칙 테스트
extension/                   크롬 익스텐션 (사이트 종류 감지)
web/
  src/lib/api.js             Supabase 데이터 레이어 (UI는 이 함수만 호출)
  public/assets/             픽셀 에셋 (cat · room · activities · season)
  demo-reference.html        단일 파일 데모 (실서비스로 이식 중)
docs/
  ARCHITECTURE.md            데이터 모델 · 보안 원칙 · 로드맵
  ASSETS-V7.md               에셋 팩 사용법
```

## 🚀 시작하기

### 1. Supabase 프로젝트

1. [supabase.com](https://supabase.com)에서 새 프로젝트 생성
2. **SQL Editor**에서 `supabase/migrations/0001_init.sql` → `supabase/seed.sql` 순서로 실행
3. **Authentication → Providers**에서 Email (선택: Google) 활성화
4. **Authentication → URL Configuration**의 Site URL에 `http://localhost:5173` 추가

### 2. 웹앱

```bash
cd web
cp .env.example .env    # VITE_SUPABASE_URL, VITE_SUPABASE_ANON_KEY 입력
npm install
npm run dev             # http://localhost:5173
```

### 3. 크롬 익스텐션

1. `extension/config.js`에 Supabase URL과 anon key 입력
2. `chrome://extensions` → 개발자 모드 → **압축해제된 확장 프로그램 로드** → `extension/` 선택
3. 표시된 확장 프로그램 ID를 `web/.env`의 `VITE_EXTENSION_ID`에 입력

> ⚠️ `service_role` 키는 절대 클라이언트 코드나 레포에 넣지 마세요. `.env`는 `.gitignore`에 포함돼 있어요.

## 🔒 보안 · 개인정보

- **URL은 브라우저 밖으로 나가지 않아요.** 익스텐션이 브라우저 안에서 `coding` 같은 종류로 바꾼 뒤 그것만 보내요. 감지를 끄면 서버도 기록하지 않아요.
- 모든 테이블에 Row Level Security. 방 멤버가 아니면 그 방의 존재 자체가 보이지 않아요.
- 코인이 걸린 동작(털색 변경·구매·착용)과 방 참여는 전부 서버 RPC로만 처리해서 클라이언트에서 조작할 수 없어요.
- 비밀 방명록은 방 주민과 작성자만 볼 수 있어요.

## 🧪 테스트

```bash
bash supabase/tests/run.sh
```

임시 Postgres에 Supabase 스텁 + 마이그레이션 + 시드를 올리고 RLS를 검증해요: 외부인 차단, 비밀글, 코인 위조, 중복 구매, 미보유 옷 착용, 파트너 코드 재사용, 감지 off 시 미저장 → `ALL RLS TESTS PASSED`

## 🗺️ 로드맵

- [x] 데모: 미니홈피 UI, 커플 방, 상태·채팅·방명록·다이어리·상점, 롱디 시계
- [x] 스키마 · RLS · RPC · 테스트, 익스텐션 골격, API 레이어
- [x] 픽셀 에셋: 고양이 v3 + 옷 10벌, 가구·바닥·벽, 활동 포즈, 크리스마스 시즌
- [ ] 로그인 · 고양이 색 선택 · 방 만들기 / 코드로 합류
- [ ] 데모 캔버스 엔진 이식 + 실시간 연결
- [ ] 익스텐션 ↔ 웹 세션 연동
- [ ] 코인 획득 (출석 · 함께 접속 시간)
- [ ] 배포 → 🎄 12/25 크리스마스 오픈

---

<sub>Made with 💕 for all the LDR couples and friends</sub>
