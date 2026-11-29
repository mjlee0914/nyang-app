-- 이웃집냥냥이 0012 — 테마 가구 12종 (🌹 로즈 레이스 · 🥐 코티지 베이커리 · 🌙 밤하늘 서재), 상시 판매
-- Run after 0011_room_kinds.sql (SQL Editor: paste + Run once).
insert into public.catalog (id, kind, price, starter, meta) values
  ('furniture:rose_bed','furniture',400,false,'{"ko":"다이아 퀼트 침대","en":"Diamond quilt bed","theme":"rose"}'),
  ('furniture:rose_vanity','furniture',250,false,'{"ko":"아치 거울 화장대","en":"Arched mirror vanity","theme":"rose"}'),
  ('furniture:rose_sofa','furniture',300,false,'{"ko":"장밋빛 소파","en":"Rosy sofa","theme":"rose"}'),
  ('furniture:rose_rug','furniture',150,false,'{"ko":"둥근 레이스 러그","en":"Round lace rug","theme":"rose"}'),
  ('furniture:cottage_cupboard','furniture',250,false,'{"ko":"찻잔 진열장","en":"Teacup cupboard","theme":"cottage"}'),
  ('furniture:cottage_table','furniture',300,false,'{"ko":"빵과 티타임 테이블","en":"Bread & teatime table","theme":"cottage"}'),
  ('furniture:cottage_planter','furniture',100,false,'{"ko":"창가 꽃상자","en":"Window flower box","theme":"cottage"}'),
  ('furniture:cottage_lamp','furniture',120,false,'{"ko":"크림 갓 스탠드","en":"Cream shade lamp","theme":"cottage"}'),
  ('furniture:midnight_cupboard','furniture',250,false,'{"ko":"별빛 책장","en":"Starlight bookcase","theme":"midnight"}'),
  ('furniture:midnight_sofa','furniture',300,false,'{"ko":"보랏빛 독서 소파","en":"Violet reading sofa","theme":"midnight"}'),
  ('furniture:midnight_lamp','furniture',120,false,'{"ko":"달빛 스탠드","en":"Moonlight lamp","theme":"midnight"}'),
  ('furniture:midnight_rug','furniture',150,false,'{"ko":"별자리 러그","en":"Constellation rug","theme":"midnight"}')
on conflict (id) do update set kind = excluded.kind, price = excluded.price, starter = excluded.starter, meta = excluded.meta;
