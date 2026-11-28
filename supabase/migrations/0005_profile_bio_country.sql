-- 이웃집냥냥이 0005 — 한 줄 소개(왼쪽 프로필 문구) + 나라 선택 (Run once in SQL Editor)
alter table public.profiles add column if not exists bio text check (char_length(bio) <= 40);
alter table public.profiles add column if not exists country text check (char_length(country) <= 8);
grant update (bio, country) on public.profiles to authenticated;
