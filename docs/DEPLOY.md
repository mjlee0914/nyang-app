# 배포 · 익스텐션 설치 가이드

## 0. DB 업데이트 (한 번만)

Supabase → **SQL Editor** → New query → `supabase/migrations/0002_live.sql` 전체 붙여넣기 → **Run**
(코인 출석·함께 접속 보너스, 산타 모자, 가구 소유 확인, 스킨 적용, 크리스마스 상품이 추가돼요)

## 1. 웹앱 배포 (Vercel, 무료)

1. https://vercel.com → **Sign up with GitHub**
2. **Add New → Project** → `nyang-app` 레포 **Import**
3. 설정
   - **Root Directory**: `web`
   - Framework Preset: **Vite** (자동)
   - **Environment Variables**
     - `VITE_SUPABASE_URL` = `https://byifdzzbxypwidhnmiqf.supabase.co`
     - `VITE_SUPABASE_ANON_KEY` = publishable key (`sb_publishable_…`)
4. **Deploy** → 1~2분 뒤 `https://nyang-app-xxxx.vercel.app` 같은 주소가 나와요
5. 이후엔 GitHub에 push할 때마다 자동으로 다시 배포돼요

## 2. Supabase에 배포 주소 등록

Supabase → **Authentication → URL Configuration**
- **Site URL**: 위 Vercel 주소
- **Redirect URLs**: Vercel 주소 + `http://localhost:5173`

## 3. 크롬 익스텐션 설치 (각자 컴퓨터에서)

1. `extension/config.example.js`를 복사해서 `extension/config.js` 만들고 Supabase 주소·키 입력 (레포엔 안 올라감)
2. 크롬 주소창 `chrome://extensions` → 오른쪽 위 **개발자 모드** 켜기
3. **압축해제된 확장 프로그램을 로드합니다** → `nyang-app/extension` 폴더 선택
4. 웹앱에 로그인하면 익스텐션이 자동으로 연결돼요 (아이콘 클릭 → "✅ 냥냥이 계정과 연결됨")
5. 유튜브를 켜면 내 고양이가 TV 앞으로, 깃허브를 켜면 책상으로 가요

> 익스텐션이 인식하는 웹앱 주소: `localhost:5173`, `*.vercel.app`, `nyang.zip`.
> 다른 도메인을 쓰면 `extension/manifest.json`의 `content_scripts.matches`에 추가하세요.
> 크롬 웹스토어 정식 등록은 오픈 후에 (심사 1~3일, 개발자 등록비 $5).

## 4. 베타 테스트 체크리스트

이든 · 친구에게 Vercel 주소를 보내고 아래를 같이 확인해요.

- [ ] 가입 → 고양이 색 → 명지가 보낸 **파트너 코드**로 들어오기
- [ ] 서로 고양이가 보이고, 상태 버튼·바닥 클릭·채팅이 바로 반영되는지
- [ ] 같이 자기 (한 명 "자러 감" → 다른 한 명 "같이 자기")
- [ ] 방명록 쓰면 상대 우편함에 편지 뜨는지, 비밀글이 친구에게 안 보이는지
- [ ] 다이어리 ♥, 사진 찍기 → 상대 사진첩에 보이는지
- [ ] 가구 옮기면 상대 방도 같이 바뀌는지
- [ ] 상점: 옷 사서 입기, 산타 모자, 스킨 바꾸면 상대에게도 보이는지
- [ ] 친구: **초대 코드**로 들어와서 방명록 남기기, 꾸미기 안 되는지
- [ ] 다음 날 접속 시 🪙 +50, 둘이 30분 같이 켜두면 🪙 +10
- [ ] 휴대폰으로 열었을 때 보기 전용 (버튼 숨김)
- [ ] 익스텐션: 유튜브/깃허브 이동 → 상대 화면에서 내 고양이 이동, 10분 방치 → 잠수
