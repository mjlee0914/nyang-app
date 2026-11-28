-- 이웃집냥냥이 0003 — 크리스마스 상점 확장 (견적서 B-1). Run after 0002 (SQL Editor: paste + Run once).
-- 판매 기간은 미정 → available_from/until 은 비워둠 (정해지면 아래 update 한 줄로 설정)
insert into public.catalog (id, kind, price, starter, meta) values
  ('furniture:sleigh','season',350,false,'{"ko":"산타 썰매","en":"Santa sleigh","season":"xmas"}'),
  ('furniture:gingerbread_house','season',120,false,'{"ko":"진저브레드 하우스","en":"Gingerbread house","season":"xmas"}'),
  ('furniture:candy_lamp','season',120,false,'{"ko":"캔디케인 램프","en":"Candy cane lamp","season":"xmas"}'),
  ('furniture:xmas_table','season',300,false,'{"ko":"크리스마스 식탁","en":"Christmas table","season":"xmas"}'),
  ('furniture:present_pile','season',150,false,'{"ko":"선물 더미","en":"Present pile","season":"xmas"}'),
  ('furniture:reindeer_plush','season',100,false,'{"ko":"루돌프 인형","en":"Reindeer plush","season":"xmas"}'),
  ('furniture:wreath_door','season',100,false,'{"ko":"리스 문 (벽)","en":"Wreath door (wall)","season":"xmas","wall":true}'),
  ('furniture:snow_globe','season',80,false,'{"ko":"스노우볼","en":"Snow globe","season":"xmas"}')
on conflict (id) do update set kind = excluded.kind, price = excluded.price, starter = excluded.starter, meta = excluded.meta;
-- 예: update public.catalog set available_until = '2027-01-07T00:00:00+09' where meta->>'season' = 'xmas';
