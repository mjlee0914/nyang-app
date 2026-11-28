-- 이웃집냥냥이 0004 — 크리스마스 시즌 상품 판매 기간: 지금 ~ 2027-01-07 23:59 (한국 시간)
-- 이미 산 아이템은 기간이 끝나도 계속 쓸 수 있고, 새로 사는 것만 막혀요 (buy_item이 확인).
update public.catalog
   set available_until = '2027-01-07 23:59:59+09'
 where meta->>'season' = 'xmas'
    or id in ('outfit:santa-dress', 'outfit:reindeer-hood', 'acc:santa-hat', 'skin:xmas');
