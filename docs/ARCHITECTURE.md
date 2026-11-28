# 이웃집냥냥이 — 실서비스 구조 (v0.1, 2026-11-28)

## 한눈에

```
[크롬 익스텐션] --(종류만: coding/video/…/idle)--> rpc set_auto ─┐
                                                                 ▼
[웹앱 (Vite + 캔버스 미니룸)] <──Realtime──> [Supabase: Postgres + Auth + Realtime + Storage]
     │  채팅·방명록·다이어리·상태  = DB 저장 + postgres_changes
     │  고양이 걷기 목표·이모트     = Broadcast (저장 안 함, 빠름)
     └  누가 접속 중인지            = Presence
```

- **프론트**: Vite + 바닐라 JS. 데모의 캔버스 엔진(타일맵·BFS 길찾기·스프라이트·미니홈피 UI)을 그대로 옮기고, `localStorage` 부분만 `web/src/lib/api.js` 호출로 바꾼다.
- **배포**: Cloudflare Pages 또는 Vercel (정적). 도메인 예: `nyang.zip`
- **비용**: Supabase 무료 플랜으로 시작 (DB 500MB, Realtime 동시접속 200, Storage 1GB) → 사용자 늘면 Pro.

## 데이터 모델

| 테이블 | 내용 | 누가 볼 수 있나 |
|---|---|---|
| `profiles` | 닉네임, 고양이 색, 입은 옷, 언어, 시간대(롱디 시계), 코인, 사이트감지 on/off | 나 + 같은 방 사람 |
| `rooms` | 방 이름, 스킨, 만나는 날, 가구 배치(jsonb), 파트너코드, 초대코드 | 방 멤버 |
| `room_members` | resident(커플/클럽 주민) / friend(초대코드로 놀러오는 친구) | 방 멤버 |
| `statuses` | 지금 뭐 해(manual) + 자동감지(auto) + 언제부터 | 같은 방 사람 |
| `messages` | 채팅 (200자) | 방 멤버 |
| `guestbook` | 방명록 (300자, 비밀글) | 비밀글은 주민 + 쓴 사람만 |
| `guestbook_reads` | 마지막으로 방명록 본 시각 → 우편함 편지 개수 | 본인 |
| `diary`, `diary_likes` | 오늘 우리 하루 (주민만 작성, 친구는 구경) | 방 멤버 |
| `photos` + Storage `photos/<room>/` | 📸 방 찍기 | 방 멤버 |
| `catalog` | 상점: 옷 8 · 스킨 6 (+ 가구·시즌) 가격 | 모두 |
| `inventory`, `coin_ledger` | 산 물건, 코인 내역 | 본인 |

## 보안 원칙

- 모든 테이블 RLS. 남의 방은 멤버가 아니면 **존재 자체가 안 보임**.
- 클라이언트가 직접 고칠 수 있는 컬럼은 화이트리스트(닉네임·언어·감지 on/off, 방 이름·스킨·날짜·배치)만.
- **코인이 걸린 건 전부 서버 RPC**: `pick_color`(첫 색 무료, 이후 300), `buy_item`, `equip_outfit`(보유한 옷만).
- 방 참여도 RPC: `create_room` → 파트너코드(1회용, 주민 2명 차면 폐기) + 초대코드(친구용, `rotate_invite`로 교체).
- 익스텐션은 **URL을 절대 보내지 않음** — 브라우저 안에서 종류로 바꾼 뒤 `set_auto('coding')`만. 감지를 끄면 서버도 `other`로만 저장.
- `supabase/tests/run.sh`: 낯선 사람 접근 차단, 친구 다이어리 작성 차단, 비밀글, 코인 위조, 중복 구매, 미보유 옷 착용, 파트너코드 재사용, 감지 off 저장 차단 — 전부 통과.

## 데모 기능 → 실서비스 매핑

| 데모 | 실서비스 |
|---|---|
| 이든 봇 (`partnerNext`) | 실제 파트너의 `statuses` 실시간 구독 |
| 내 고양이 클릭 이동 | 로컬 이동 + `broadcast move` → 상대 화면에서도 걸어감 |
| 같이 자기 | 둘 다 `sleep`이면 자동 / 버튼은 내 상태만 바꿈 |
| 채팅 말풍선 | `messages` insert → 상대 화면 말풍선 |
| 우편함 편지 | `guestbook` insert 구독 + `guestbook_reads` 이후 개수 |
| 친구 방 놀러가기 (NYANG25) | `join_with_code(초대코드)` → friend 멤버 → 그 방 로드 |
| 상점 (색·스킨·옷) | `catalog` + `buy_item` / `pick_color` / `equip_outfit` |
| D-day, 방 이름, 스킨 | `rooms.meet_date / name / skin` |
| 가구 배치 | `rooms.layout` (주민만 수정) |
| KO/EN | `profiles.lang` |
| 롱디 시계 (한국 · 스웨덴) | `profiles.timezone` — 가입 때 브라우저 시간대로 자동 저장, 프로필에서 수정 |

## 로드맵

| 단계 | 내용 | 상태 |
|---|---|---|
| 0 | 스키마·RLS·RPC·테스트, 익스텐션 골격, API 레이어 | ✅ 완료 |
| 1 | Supabase 프로젝트 생성 → 스키마 적용 → 로그인/가입/고양이 색 고르기/방 만들기·코드로 합류 화면 | 프로젝트 키 받으면 시작 |
| 2 | 데모 캔버스 엔진 이식, 상태·채팅·방명록·다이어리 실시간 연결 | |
| 3 | 익스텐션 연결(세션 전달, 감지 on/off), 웹 단독일 땐 탭 visibility로 잠수만 감지 | |
| 4 | 상점 서버 연동, 코인 얻는 방법(출석·같이 접속 시간) | |
| 5 | GPT 가구·활동·크리스마스 에셋 교체, 시즌 상점 | 에셋 오면 |
| 6 | 배포 + 이든·친구 베타 테스트 → 12/25 크리스마스 오픈 | |

## 남은 결정

- ~~로그인 방식~~ → v1: **아이디 + 비밀번호** (내부적으로 `<id>@users.nyang.zip` 가짜 이메일, 메일 인증 끔). 정식 출시 전 진짜 이메일/Google로 교체
- 코인 얻는 방법: 매일 출석 +50, 둘이 동시에 접속 30분마다 +10 같은 식 (4단계에서 확정)
- 도메인 구매 여부
