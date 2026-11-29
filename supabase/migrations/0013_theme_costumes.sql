-- 이웃집냥냥이 0013 — 🎭 테마 의상 20벌 (팬메이드: 공개 오픈 전에 정리 필요 → 아래 마지막 줄 참고)
-- Run after 0012_theme_furniture.sql (SQL Editor: paste + Run once).
insert into public.catalog (id, kind, price, starter, meta) values
  ('outfit:jujutsu-uniform','outfit',300,false,'{"ko": "주술회전 · 유지", "en": "JJK · Yuji", "fanart": true}'),
  ('outfit:jujutsu-nobara','outfit',300,false,'{"ko": "주술회전 · 노바라", "en": "JJK · Nobara", "fanart": true}'),
  ('outfit:jujutsu-megumi','outfit',300,false,'{"ko": "주술회전 · 메구미", "en": "JJK · Megumi", "fanart": true}'),
  ('outfit:jujutsu-gojo','outfit',300,false,'{"ko": "주술회전 · 고죠", "en": "JJK · Gojo", "fanart": true}'),
  ('outfit:jujutsu-inumaki','outfit',300,false,'{"ko": "주술회전 · 이누마키", "en": "JJK · Inumaki", "fanart": true}'),
  ('outfit:jujutsu-nanami','outfit',300,false,'{"ko": "주술회전 · 나나미", "en": "JJK · Nanami", "fanart": true}'),
  ('outfit:goong-chaekyung','outfit',300,false,'{"ko": "궁 · 신채경 교복", "en": "Goong · Chaekyung uniform", "fanart": true}'),
  ('outfit:goong-shin','outfit',300,false,'{"ko": "궁 · 신군 교복", "en": "Goong · Shin uniform", "fanart": true}'),
  ('outfit:inuyasha-robe','outfit',300,false,'{"ko": "이누야샤 · 이누야샤 의상", "en": "Inuyasha · robe", "fanart": true}'),
  ('outfit:inuyasha-kagome','outfit',300,false,'{"ko": "이누야샤 · 가영 교복", "en": "Inuyasha · Kagome uniform", "fanart": true}'),
  ('outfit:bof-jandi','outfit',300,false,'{"ko": "꽃보다 남자 · 금잔디 교복과 단발", "en": "BOF · Jandi", "fanart": true}'),
  ('outfit:bof-junpyo','outfit',300,false,'{"ko": "꽃보다 남자 · 구준표 교복과 단발", "en": "BOF · Junpyo", "fanart": true}'),
  ('outfit:naruto-uzumaki','outfit',300,false,'{"ko": "나루토 · 나루토", "en": "Naruto · Naruto", "fanart": true}'),
  ('outfit:naruto-sasuke','outfit',300,false,'{"ko": "나루토 · 사스케", "en": "Naruto · Sasuke", "fanart": true}'),
  ('outfit:naruto-sakura','outfit',300,false,'{"ko": "나루토 · 사쿠라", "en": "Naruto · Sakura", "fanart": true}'),
  ('outfit:naruto-kakashi','outfit',300,false,'{"ko": "나루토 · 카카시", "en": "Naruto · Kakashi", "fanart": true}'),
  ('outfit:shugo-heart','outfit',300,false,'{"ko": "캐릭캐릭체인지 · 애뮬릿 하트", "en": "Shugo Chara · Heart", "fanart": true}'),
  ('outfit:shugo-spade','outfit',300,false,'{"ko": "캐릭캐릭체인지 · 애뮬릿 스페이드", "en": "Shugo Chara · Spade", "fanart": true}'),
  ('outfit:shugo-clover','outfit',300,false,'{"ko": "캐릭캐릭체인지 · 애뮬릿 클로버", "en": "Shugo Chara · Clover", "fanart": true}'),
  ('outfit:shugo-diamond','outfit',300,false,'{"ko": "캐릭캐릭체인지 · 애뮬릿 다이아", "en": "Shugo Chara · Diamond", "fanart": true}')
on conflict (id) do update set kind = excluded.kind, price = excluded.price, starter = excluded.starter, meta = excluded.meta;
-- 공개 오픈 전 판매 중지: update public.catalog set available_until = now() where meta->>'fanart' = 'true';
