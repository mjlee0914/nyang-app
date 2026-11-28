# 이웃집냥냥이 (LDR Crusher) — 실서비스 코드

```
supabase/   DB 스키마·보안 규칙(RLS)·RPC, 상점 카탈로그, 로컬 테스트
extension/  크롬 익스텐션 (사이트 '종류'만 감지 → 내 고양이 행동)
web/        웹앱 (Vite + supabase-js). demo-reference.html = 지금 데모(이걸 옮겨옴)
docs/       ARCHITECTURE.md — 전체 구조·로드맵
```

## 명지가 할 일 (10분)

1. https://supabase.com 가입 → **New project** (이름 `nyang`, 지역 **Northeast Asia (Seoul)**, DB 비밀번호는 따로 저장)
2. 프로젝트 → **SQL Editor** → `supabase/migrations/0001_init.sql` 전체 붙여넣고 Run → 이어서 `supabase/seed.sql` Run
3. **Authentication → Providers**: Email 켜기(기본). Google 로그인 쓰려면 Google 켜고 클라이언트 ID 입력(나중에 해도 됨)
4. **Authentication → URL Configuration**: Site URL `http://localhost:5173` (배포 후 실제 주소 추가)
5. **Project Settings → API**에서 `Project URL`과 `anon public` 키를 Claude에게 알려주기
   - ⚠️ `service_role` 키는 절대 공유·커밋하지 말기

## 로컬 실행 (Claude가 세팅)

```bash
cd web && cp .env.example .env   # URL·anon 키 채우기
npm install && npm run dev       # http://localhost:5173
```

익스텐션: `chrome://extensions` → 개발자 모드 → **압축해제된 확장 프로그램 로드** → `extension/` 선택 → 나온 ID를 `web/.env`의 `VITE_EXTENSION_ID`에, URL·키를 `extension/config.js`에.

## 테스트

```bash
bash supabase/tests/run.sh   # 임시 Postgres에 스키마 적용 + 보안 규칙 테스트 (ALL RLS TESTS PASSED)
```
