-- 이웃집냥냥이 0016 — 새 방은 아무것도 없는 기본 방으로 시작 + 지금 있는 방도 전부 초기화
-- (산 가구·벽지·바닥재는 그대로 보유 — 꾸미기에서 다시 놓으면 돼요. 방명록·다이어리·사진은 지우지 않아요)
-- ⚠️ 한 번 실행하면 모든 방의 가구 배치 · 바닥 매트 · 태그 · 벽지 · 바닥재가 기본으로 돌아가요. Run after 0015.
alter table public.rooms alter column layout set default '[]'::jsonb;
alter table public.rooms alter column decor  set default '{"m":{},"t":[]}'::jsonb;
update public.rooms set layout = '[]'::jsonb, decor = '{"m":{},"t":[]}'::jsonb, wall = 'wp_peach', floor = 'fl_wood';
