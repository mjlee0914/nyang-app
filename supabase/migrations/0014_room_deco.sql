-- 이웃집냥냥이 0014 — 🧱 벽지 · 🪵 바닥재 (방마다 1개씩, 주민이 산 것만 적용)
-- Run after 0013_theme_costumes.sql (SQL Editor: paste + Run once).
alter table public.catalog drop constraint if exists catalog_kind_check;
alter table public.catalog add constraint catalog_kind_check check (kind in ('outfit','skin','color','furniture','season','wall','floor'));

alter table public.rooms add column if not exists wall  text not null default 'wp_peach';
alter table public.rooms add column if not exists floor text not null default 'fl_wood';
-- (no column grant: wall/floor change only through set_room_deco)

insert into public.catalog (id, kind, price, starter, meta) values
  ('wall:wp_peach','wall',0,true,'{"ko":"복숭아 도트","en":"Peach dots"}'),
  ('wall:wp_mint','wall',100,false,'{"ko":"민트 스트라이프","en":"Mint stripes"}'),
  ('wall:wp_sky','wall',100,false,'{"ko":"하늘 체크","en":"Sky check"}'),
  ('wall:wp_cream','wall',120,false,'{"ko":"크림 도트","en":"Cream dots"}'),
  ('wall:wp_lemon','wall',150,false,'{"ko":"레몬 도트","en":"Lemon dots"}'),
  ('wall:wp_lavender','wall',150,false,'{"ko":"라벤더 도트","en":"Lavender dots"}'),
  ('wall:wp_rose','wall',150,false,'{"ko":"로즈 스트라이프","en":"Rose stripes"}'),
  ('wall:wp_night','wall',200,false,'{"ko":"밤하늘 체크","en":"Night check"}'),
  ('floor:fl_wood','floor',0,true,'{"ko":"원목 마루","en":"Oak floor"}'),
  ('floor:fl_walnut','floor',100,false,'{"ko":"월넛 마루","en":"Walnut floor"}'),
  ('floor:fl_whiteoak','floor',150,false,'{"ko":"화이트 오크","en":"White oak"}'),
  ('floor:fl_gray','floor',150,false,'{"ko":"그레이 마루","en":"Gray wood"}'),
  ('floor:fl_pinkwood','floor',150,false,'{"ko":"핑크 마루","en":"Pink wood"}'),
  ('floor:fl_tile','floor',150,false,'{"ko":"하늘 타일","en":"Sky tiles"}'),
  ('floor:fl_check','floor',150,false,'{"ko":"레몬 체크","en":"Lemon check"}'),
  ('floor:fl_mintcheck','floor',150,false,'{"ko":"민트 체크","en":"Mint check"}'),
  ('floor:fl_carpet','floor',200,false,'{"ko":"핑크 카펫","en":"Pink carpet"}')
on conflict (id) do update set kind = excluded.kind, price = excluded.price, starter = excluded.starter, meta = excluded.meta;

-- a resident applies a wallpaper / floor they own (null = keep)
create or replace function public.set_room_deco(r uuid, w text default null, f text default null) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_resident(r) then raise exception 'not a resident'; end if;
  if w is not null and not exists(select 1 from catalog c where c.id = 'wall:' || w
      and (c.starter or exists(select 1 from inventory i where i.user_id = auth.uid() and i.item_id = c.id))) then
    raise exception 'not owned';
  end if;
  if f is not null and not exists(select 1 from catalog c where c.id = 'floor:' || f
      and (c.starter or exists(select 1 from inventory i where i.user_id = auth.uid() and i.item_id = c.id))) then
    raise exception 'not owned';
  end if;
  update rooms set wall = coalesce(w, wall), floor = coalesce(f, floor) where id = r;
end $$;
grant execute on function public.set_room_deco(uuid, text, text) to authenticated;
