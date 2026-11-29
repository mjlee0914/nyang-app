export const T = {
  ko: {
    brand: '이웃집냥냥이', login: '로그인', signup: '가입하기', id: '아이디', pw: '비밀번호', nick: '닉네임',
    id_hint: '영문 소문자·숫자·_ 3~20자', pw_hint: '6자 이상', have: '이미 계정이 있어요', no: '처음이에요',
    pick: '나의 고양이를 골라주세요', pick_sub: '🪙5000 코인을 드려요! 첫 고양이는 무료예요 🎁 나중에 바꾸려면 🪙300', start: '이 고양이로 시작하기',
    rooms: '내 방', kind_q: '어떤 방을 만들까요?', kind_couple: '💕 연인 방', kind_couple_s: '둘만의 방 · 2명', kind_friends: '🐾 친구 방', kind_friends_s: '친구들과 같이 · 최대 4명', make: '🏠 우리 방 만들기', room_name: '방 이름', join: '🔑 코드로 들어가기', code: '파트너 코드 또는 초대 코드',
    enter: '들어가기', no_rooms: '아직 방이 없어요. 방을 만들거나 받은 코드로 들어가요.', resident: '주민', friend: '친구',
    partner_code: '💌 파트너 코드', invite_code: '🚪 친구 초대 코드', copy: '복사', copied: '복사했어요!',
    back: '← 방 목록', logout: '로그아웃', now: '지금 뭐 해?', clear: '해제', say: '말 걸기…', send: '보내기',
    online: '접속 중', offline: '오프라인', since: (m) => (m < 1 ? '방금' : m < 60 ? `${m}분째` : `${Math.floor(m / 60)}시간째`),
    waiting: '파트너를 기다리는 중… 위의 파트너 코드를 보내주세요 💌', coins: '코인',
    st: { cook: '🍳 요리 중', eat: '🍚 밥 먹는 중', dish: '🍽️ 설거지 중', shower: '🚿 샤워 중', bath: '🛁 목욕 중', workout: '🏋️ 운동 중', run: '🏃 러닝 중', dance: '💃 춤추는 중', read: '📖 책 읽는 중', groom: '🧼 그루밍 중', sleep: '😴 자러 감' },
    au: { coding: '💻 코딩', video: '📺 영상', social: '💬 SNS', music: '🎵 음악', reading: '📖 독서', other: '🐾 산책', idle: '💤 잠수' },
    err: { 'Invalid login credentials': '아이디나 비밀번호가 달라요', 'User already registered': '이미 있는 아이디예요', 'bad code': '코드가 맞지 않아요', 'room full': '이미 두 명이 다 찬 방이에요' },
    tz: '시간대', popup_blocked: '팝업이 막혔어요. 주소창 오른쪽에서 이 사이트 팝업을 허용해 주세요', daily: '🪙 +50 출석 체크!', streak: (n) => `🔥 ${n}일 연속 출석!`, streak_bonus: (n) => `🎉 ${n}일 연속 출석 보너스 🪙 +100!`, earned: (n, why) => `🪙 +${n} ${why}`, why: { postDiary: '📔 오늘의 다이어리', uploadPhoto: '📸 오늘의 사진', postGuestbook: '✍️ 친구 방 방명록', careCat: '🐾 고양이 돌보기', answerQuestion: '💬 오늘의 질문', claimGame: '🎮 오늘의 게임', liked: '💌 다이어리 좋아요 받음' }, together_bonus: '💕 함께 접속 보너스 🪙 +10',
  },
  en: {
    brand: 'NeighborNyang', login: 'Log in', signup: 'Sign up', id: 'ID', pw: 'Password', nick: 'Nickname',
    id_hint: 'lowercase letters, numbers, _ (3–20)', pw_hint: '6+ characters', have: 'I have an account', no: "I'm new",
    pick: 'Choose your cat', pick_sub: 'You start with 🪙5000! Your first cat is free 🎁 Changing later costs 🪙300', start: 'Start with this cat',
    rooms: 'My rooms', kind_q: 'What kind of room?', kind_couple: '💕 Couple room', kind_couple_s: 'Just the two of you · 2', kind_friends: '🐾 Friends room', kind_friends_s: 'With friends · up to 4', make: '🏠 Create our room', room_name: 'Room name', join: '🔑 Join with a code', code: 'Partner code or invite code',
    enter: 'Join', no_rooms: 'No rooms yet. Create one or join with a code.', resident: 'Resident', friend: 'Friend',
    partner_code: '💌 Partner code', invite_code: '🚪 Friend invite code', copy: 'Copy', copied: 'Copied!',
    back: '← Rooms', logout: 'Log out', now: 'What are you doing?', clear: 'Clear', say: 'Say something…', send: 'Send',
    online: 'online', offline: 'offline', since: (m) => (m < 1 ? 'just now' : m < 60 ? `${m} min` : `${Math.floor(m / 60)} h`),
    waiting: 'Waiting for your partner… send them the partner code above 💌', coins: 'Coins',
    st: { cook: '🍳 Cooking', eat: '🍚 Eating', dish: '🍽️ Dishes', shower: '🚿 Shower', bath: '🛁 Bath', workout: '🏋️ Workout', run: '🏃 Running', dance: '💃 Dancing', read: '📖 Reading', groom: '🧼 Grooming', sleep: '😴 Sleeping' },
    au: { coding: '💻 Coding', video: '📺 Video', social: '💬 Social', music: '🎵 Music', reading: '📖 Reading', other: '🐾 Wandering', idle: '💤 Away' },
    err: { 'Invalid login credentials': 'Wrong ID or password', 'User already registered': 'That ID is taken', 'bad code': "That code doesn't match", 'room full': 'That room already has two residents' },
    tz: 'Time zone', popup_blocked: 'Popup blocked — allow popups for this site', daily: '🪙 +50 daily check-in!', streak: (n) => `🔥 ${n}-day streak!`, streak_bonus: (n) => `🎉 ${n}-day streak bonus 🪙 +100!`, earned: (n, why) => `🪙 +${n} ${why}`, why: { postDiary: '📔 diary of the day', uploadPhoto: '📸 photo of the day', postGuestbook: '✍️ note in a friend\'s room', careCat: '🐾 cat care', answerQuestion: '💬 today\'s question', claimGame: '🎮 game of the day', liked: '💌 your diary got a like' }, together_bonus: '💕 Together bonus 🪙 +10',
  },
};
export let lang = localStorage.getItem('nyang-lang') || (navigator.language.startsWith('ko') ? 'ko' : 'en');
export const L = () => T[lang];
export const setLang = (l) => { lang = l; localStorage.setItem('nyang-lang', l); };
export const errText = (e) => { const m = e?.message || String(e); for (const k in L().err) if (m.includes(k)) return L().err[k]; return m; };
