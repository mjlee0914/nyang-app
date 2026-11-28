-- 이웃집냥냥이 0006 — 미니홈피 BGM (방 주민이 고른 곡을 방에 들어온 모두가 들음, 켜기/끄기는 각자)
alter table public.rooms add column if not exists bgm text not null default 'smooth' check (char_length(bgm) <= 24);
grant update (bgm) on public.rooms to authenticated;   -- RLS rooms_update: residents only
