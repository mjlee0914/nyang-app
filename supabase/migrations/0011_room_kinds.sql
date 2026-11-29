-- 이웃집냥냥이 0011 — room versions: 💕 couple (2 residents) / 🐾 friends (up to 4 residents)
-- The app changes today's questions, labels and texts by version. Run after 0010_diary_deco.sql.
alter table public.rooms drop constraint if exists rooms_kind_check;
alter table public.rooms add constraint rooms_kind_check check (kind in ('couple','friends','club'));

create or replace function public.create_room(room_name text default '우리 방', room_kind text default 'couple')
returns public.rooms
language plpgsql security definer set search_path = public as $$
declare r rooms;
begin
  if room_kind not in ('couple','friends') then raise exception 'bad kind'; end if;
  insert into rooms(name, kind, max_residents, partner_code, invite_code, created_by)
  values (room_name, room_kind, case when room_kind = 'friends' then 4 else 2 end, gen_code(8), gen_code(6), auth.uid())
  returning * into r;
  insert into room_members(room_id, user_id, role) values (r.id, auth.uid(), 'resident');
  return r;
end $$;
