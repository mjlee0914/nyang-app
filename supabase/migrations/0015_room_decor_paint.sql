-- 이웃집냥냥이 0015 — 🧩 바닥 매트를 한 칸씩 칠하기 + 🏷️ 구역 태그를 자유롭게 (이름 바꾸기 · 삭제 · 추가 · 이동)
-- rooms.decor = {"m": {"carpet": [[x,y],…], …}, "t": [["🛏️ 잠", x, y], …]} — 주민만 수정 (기존 rooms_update RLS)
-- Run after 0014_room_deco.sql (SQL Editor: paste + Run once).
alter table public.rooms add column if not exists decor jsonb
  check (decor is null or (jsonb_typeof(decor) = 'object' and pg_column_size(decor) < 24000
         and coalesce(jsonb_array_length(decor->'t'), 0) <= 12));
grant update (decor) on public.rooms to authenticated;
