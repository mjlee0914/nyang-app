-- 이웃집냥냥이 0002 — live features: accessories, furniture ownership, coins (daily + together), heartbeat
-- Run after 0001_init.sql (SQL Editor: paste + Run once).

-- ============================================================ outfits: only 'outfit:*' ids can be worn as outfits
create or replace function public.equip_outfit(item text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if item is not null and not exists(
      select 1 from catalog c where c.id = item and c.id like 'outfit:%'
        and (c.starter or exists(select 1 from inventory i where i.user_id = auth.uid() and i.item_id = item))) then
    raise exception 'not owned';
  end if;
  update profiles set outfit_id = item where id = auth.uid();
end $$;

-- ============================================================ accessories (santa hat …)
alter table public.profiles add column if not exists acc_id text references public.catalog(id);

create or replace function public.equip_acc(item text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if item is not null and not exists(
      select 1 from catalog c where c.id = item and (c.meta->>'slot') = 'acc'
        and (c.starter or exists(select 1 from inventory i where i.user_id = auth.uid() and i.item_id = item))) then
    raise exception 'not owned';
  end if;
  update profiles set acc_id = item where id = auth.uid();
end $$;

-- skins are bought per user, applied per room by a resident who owns it
create or replace function public.set_room_skin(r uuid, s text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not is_resident(r) then raise exception 'not a resident'; end if;
  if not exists(select 1 from catalog c where c.id = 'skin:' || s
      and (c.starter or exists(select 1 from inventory i where i.user_id = auth.uid() and i.item_id = c.id))) then
    raise exception 'not owned';
  end if;
  update rooms set skin = s where id = r;
end $$;
revoke update on public.rooms from authenticated;
grant  update (name, meet_date, layout) on public.rooms to authenticated;   -- skin only via set_room_skin

-- ============================================================ furniture: starter set is free, the rest must be owned by a resident
create or replace function public.check_layout() returns trigger
language plpgsql security definer set search_path = public as $$
declare bad text;
begin
  if jsonb_typeof(new.layout) <> 'array' or jsonb_array_length(new.layout) > 120 then raise exception 'bad layout'; end if;
  select x->>0 into bad
  from jsonb_array_elements(new.layout) x
  left join catalog c on c.id = 'furniture:' || (x->>0)
  where c.id is null
     or (not c.starter and not exists(
          select 1 from inventory i join room_members m on m.user_id = i.user_id
          where m.room_id = new.id and m.role = 'resident' and i.item_id = c.id))
  limit 1;
  if bad is not null then raise exception 'furniture not owned: %', bad; end if;
  return new;
end $$;
drop trigger if exists rooms_layout_check on public.rooms;
create trigger rooms_layout_check before update of layout on public.rooms
  for each row when (new.layout is distinct from old.layout) execute function public.check_layout();

-- ============================================================ coins
-- daily check-in: +50 once per local day (user's timezone)
create or replace function public.claim_daily() returns int
language plpgsql security definer set search_path = public as $$
declare tz text; bal int; today date;
begin
  select coalesce(timezone, 'Asia/Seoul') into tz from profiles where id = auth.uid();
  today := (now() at time zone tz)::date;
  if exists(select 1 from coin_ledger where user_id = auth.uid() and reason = 'daily'
            and (created_at at time zone tz)::date = today) then
    return null;                                   -- already claimed today
  end if;
  update profiles set coins = coins + 50 where id = auth.uid() returning coins into bal;
  insert into coin_ledger(user_id, delta, reason) values (auth.uid(), 50, 'daily');
  return bal;
end $$;

-- heartbeat: the app calls this every minute while the room is open (keeps statuses.updated_at fresh)
create or replace function public.heartbeat() returns void
language sql security definer set search_path = public as $$
  insert into statuses(user_id) values (auth.uid())
  on conflict (user_id) do update set updated_at = now();
$$;

-- together time: +10 per 30 minutes both residents were active in the same room (max 80/day)
create or replace function public.claim_together(r uuid) returns int
language plpgsql security definer set search_path = public as $$
declare partner uuid; bal int; today_sum int; tz text;
begin
  if not is_resident(r) then raise exception 'not a resident'; end if;
  select user_id into partner from room_members where room_id = r and role = 'resident' and user_id <> auth.uid() limit 1;
  if partner is null then return null; end if;
  if not exists(select 1 from statuses where user_id = partner and updated_at > now() - interval '3 minutes')
     or not exists(select 1 from statuses where user_id = auth.uid() and updated_at > now() - interval '3 minutes') then
    return null;                                   -- not online together right now
  end if;
  if exists(select 1 from coin_ledger where user_id = auth.uid() and reason = 'together' and created_at > now() - interval '30 minutes') then
    return null;                                   -- too soon
  end if;
  select coalesce(timezone, 'Asia/Seoul') into tz from profiles where id = auth.uid();
  select coalesce(sum(delta), 0) into today_sum from coin_ledger
   where user_id = auth.uid() and reason = 'together' and (created_at at time zone tz)::date = (now() at time zone tz)::date;
  if today_sum >= 80 then return null; end if;
  update profiles set coins = coins + 10 where id = auth.uid() returning coins into bal;
  insert into coin_ledger(user_id, delta, reason) values (auth.uid(), 10, 'together');
  return bal;
end $$;

grant execute on function public.equip_acc(text), public.set_room_skin(uuid, text), public.claim_daily(),
  public.heartbeat(), public.claim_together(uuid) to authenticated;
revoke execute on function public.check_layout() from public, anon, authenticated;

-- realtime: residents see each other's coin-free profile changes (color, outfit, hat, nickname)
do $$ begin
  alter publication supabase_realtime add table public.profiles, public.guestbook_reads, public.photos, public.diary_likes, public.room_members;
exception when duplicate_object then null; end $$;

-- ============================================================ catalog: furniture + accessory
insert into public.catalog (id, kind, price, starter, meta) values
  -- starter furniture (everyone gets these free)
  ('furniture:bed','furniture',0,true,'{"ko":"더블 침대","en":"Double bed"}'),
  ('furniture:desk','furniture',0,true,'{"ko":"책상","en":"Desk"}'),
  ('furniture:bookshelf','furniture',0,true,'{"ko":"책장","en":"Bookshelf"}'),
  ('furniture:tv','furniture',0,true,'{"ko":"TV","en":"TV"}'),
  ('furniture:rug','furniture',0,true,'{"ko":"러그","en":"Rug"}'),
  ('furniture:armchair','furniture',0,true,'{"ko":"1인 소파","en":"Armchair"}'),
  ('furniture:lamp','furniture',0,true,'{"ko":"스탠드","en":"Lamp"}'),
  ('furniture:plant','furniture',0,true,'{"ko":"화분","en":"Plant"}'),
  ('furniture:xmas','furniture',0,true,'{"ko":"작은 트리","en":"Mini tree"}'),
  ('furniture:fridge','furniture',0,true,'{"ko":"냉장고","en":"Fridge"}'),
  ('furniture:counter','furniture',0,true,'{"ko":"싱크대","en":"Sink counter"}'),
  ('furniture:stove','furniture',0,true,'{"ko":"가스레인지","en":"Stove"}'),
  ('furniture:table','furniture',0,true,'{"ko":"식탁","en":"Table"}'),
  ('furniture:shower','furniture',0,true,'{"ko":"샤워부스","en":"Shower"}'),
  ('furniture:bathtub','furniture',0,true,'{"ko":"욕조","en":"Bathtub"}'),
  ('furniture:treadmill','furniture',0,true,'{"ko":"러닝머신","en":"Treadmill"}'),
  ('furniture:squat','furniture',0,true,'{"ko":"스쿼트랙","en":"Squat rack"}'),
  ('furniture:lat','furniture',0,true,'{"ko":"랫풀다운","en":"Lat pulldown"}'),
  ('furniture:dumbbell','furniture',0,true,'{"ko":"덤벨 랙","en":"Dumbbells"}'),
  ('furniture:mat','furniture',0,true,'{"ko":"운동 매트","en":"Mat"}'),
  ('furniture:gym_mirror','furniture',0,true,'{"ko":"운동 거울","en":"Gym mirror"}'),
  -- christmas season furniture (shop)
  ('furniture:xmas_tree','season',200,false,'{"ko":"큰 트리","en":"Big tree","season":"xmas"}'),
  ('furniture:fireplace','season',250,false,'{"ko":"벽난로","en":"Fireplace","season":"xmas"}'),
  ('furniture:gift_red','season',60,false,'{"ko":"빨간 선물","en":"Red gift","season":"xmas"}'),
  ('furniture:gift_green','season',60,false,'{"ko":"초록 선물","en":"Green gift","season":"xmas"}'),
  ('furniture:gift_blue','season',60,false,'{"ko":"파란 선물","en":"Blue gift","season":"xmas"}'),
  ('furniture:snowman','season',120,false,'{"ko":"눈사람","en":"Snowman","season":"xmas"}'),
  ('furniture:xmas_rug','season',150,false,'{"ko":"체크 러그","en":"Check rug","season":"xmas"}'),
  ('acc:santa-hat','season',150,false,'{"ko":"산타 모자","en":"Santa hat","slot":"acc","season":"xmas"}')
on conflict (id) do update set kind = excluded.kind, price = excluded.price, starter = excluded.starter, meta = excluded.meta;
