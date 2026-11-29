-- 이웃집냥냥이 0010 — diary decorations (sticker · paper · small doodle), same rules as the guestbook
-- Run after 0009_fun.sql (SQL Editor: paste + Run once).
alter table public.diary add column if not exists sticker text check (char_length(sticker) <= 16);
alter table public.diary add column if not exists paper text check (paper in ('pink','mint','sky','lemon','lavender'));
alter table public.diary add column if not exists doodle text
  check (doodle like 'data:image/png;base64,%' and char_length(doodle) <= 60000);
