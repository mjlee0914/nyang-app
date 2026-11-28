-- shop catalog (prices decided 2026-11-28)
insert into public.catalog (id, kind, price, starter, meta) values
  ('outfit:starter-blue-check','outfit',  0, true,  '{"ko":"하늘 체크 멜빵 원피스","en":"Sky check overall dress","group":"girly","sprite":"outfit-starter-blue-check.png"}'),
  ('outfit:starter-sailor',    'outfit',  0, true,  '{"ko":"남색 세일러 셔츠와 반바지","en":"Navy sailor top & shorts","group":"boyish","sprite":"outfit-starter-sailor.png"}'),
  ('outfit:cherry-gingham',    'outfit',200, false, '{"ko":"체리 깅엄 원피스","en":"Cherry gingham dress","group":"girly","sprite":"outfit-cherry-gingham.png"}'),
  ('outfit:lavender-star',     'outfit',200, false, '{"ko":"라벤더 별 원피스","en":"Lavender star dress","group":"girly","sprite":"outfit-lavender-star.png"}'),
  ('outfit:mint-cardigan',     'outfit',200, false, '{"ko":"민트 체크 카디건과 반바지","en":"Mint check cardigan & shorts","group":"boyish","sprite":"outfit-mint-cardigan.png"}'),
  ('outfit:cocoa-knit',        'outfit',250, false, '{"ko":"코코아 니트와 머플러","en":"Cocoa knit & muffler","group":"boyish","sprite":"outfit-cocoa-knit.png"}'),
  ('outfit:snow-hood',         'outfit',300, false, '{"ko":"하늘색 보송 후드 코트","en":"Fluffy sky hood coat","group":"unisex","sprite":"outfit-snow-hood.png"}'),
  ('outfit:frog-hood',         'outfit',300, false, '{"ko":"연두 개구리 후드","en":"Green frog hood","group":"unisex","sprite":"outfit-frog-hood.png"}'),
  ('outfit:santa-dress',      'season',300, false, '{"ko":"산타 원피스","en":"Santa dress","group":"season","sprite":"season/outfit-santa-dress.png"}'),
  ('outfit:reindeer-hood',     'season',350, false, '{"ko":"루돌프 후드","en":"Reindeer hood","group":"season","sprite":"season/outfit-reindeer-hood.png"}'),
  ('acc:santa-hat',            'season',150, false, '{"ko":"산타 모자","en":"Santa hat","slot":"acc","sprite":"season/acc-santa-hat.png"}'),
  ('skin:blue',     'skin',   0, true,  '{"ko":"하늘","en":"Sky"}'),
  ('skin:pink',     'skin', 200, false, '{"ko":"벚꽃","en":"Blossom"}'),
  ('skin:mint',     'skin', 200, false, '{"ko":"민트","en":"Mint"}'),
  ('skin:lavender', 'skin', 200, false, '{"ko":"라벤더","en":"Lavender"}'),
  ('skin:xmas',     'skin', 200, false, '{"ko":"크리스마스","en":"Christmas"}'),
  ('skin:night',    'skin', 200, false, '{"ko":"밤하늘","en":"Night sky"}')
on conflict (id) do update set price = excluded.price, starter = excluded.starter, meta = excluded.meta;
