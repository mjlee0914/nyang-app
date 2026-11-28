-- 이웃집냥냥이: Supabase SQL Editor에 이 파일 전체를 붙여넣고 Run 한 번만 누르세요.
-- (migrations/0001_init.sql + seed.sql 합본)

-- 이웃집냥냥이 (LDR Crusher) — initial schema
-- Postgres 15+/Supabase. Run with `supabase db push` or paste into the SQL editor.
-- Principle: clients only write "free" fields directly; anything that costs coins,
-- joins a room, or touches another user goes through SECURITY DEFINER RPCs.

create extension if not exists pgcrypto;

-- ============================================================ catalog (shop)
create table public.catalog (
  id        text primary key,                 -- 'outfit:frog-hood', 'skin:pink', 'color:any', 'furniture:bed'
  kind      text not null check (kind in ('outfit','skin','color','furniture','season')),
  price     int  not null default 0 check (price >= 0),
  starter   boolean not null default false,   -- owned by everyone for free
  season    text,                             -- 'xmas-2026' etc. (null = always)
  available_from  timestamptz,
  available_until timestamptz,
  meta      jsonb not null default '{}'::jsonb -- names, sprite path, footprint …
);

-- ============================================================ profiles
create table public.profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  nickname   text not null default '냥이' check (char_length(nickname) between 1 and 20),
  cat_color  text check (cat_color in ('red','orange','yellow','green','blue','navy','purple','white','gray','black')),
  outfit_id  text references public.catalog(id),  -- null = no outfit (default)
  lang       text not null default 'ko' check (lang in ('ko','en')),
  timezone   text not null default 'Asia/Seoul',     -- IANA tz, e.g. 'Europe/Stockholm' → 롱디 시계
  coins      int  not null default 500 check (coins >= 0),
  tracking_enabled boolean not null default true,  -- Chrome extension site detection on/off
  created_at timestamptz not null default now()
);

-- Only these columns are client-writable. coins / cat_color(after first pick) / outfit_id go through RPCs.
revoke update on public.profiles from authenticated, anon;
grant  update (nickname, lang, timezone, tracking_enabled) on public.profiles to authenticated;

-- create a profile row automatically on sign-up
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, nickname)
  values (new.id, coalesce(new.raw_user_meta_data->>'nickname', '냥이'));
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- ============================================================ rooms
create table public.rooms (
  id           uuid primary key default gen_random_uuid(),
  kind         text not null default 'couple' check (kind in ('couple','club')),
  name         text not null default '우리 방' check (char_length(name) between 1 and 24),
  skin         text not null default 'blue',
  meet_date    date,
  max_residents int not null default 2 check (max_residents between 1 and 10),
  partner_code text unique,          -- one-time code: becomes a resident (couple pairing)
  invite_code  text unique,          -- reusable code: friends who can visit
  layout       jsonb not null default '[]'::jsonb,  -- [{uid,id,x,y}]
  created_by   uuid not null references auth.users(id),
  created_at   timestamptz not null default now()
);

create table public.room_members (
  room_id   uuid not null references public.rooms(id) on delete cascade,
  user_id   uuid not null references auth.users(id) on delete cascade,
  role      text not null check (role in ('resident','friend')),
  joined_at timestamptz not null default now(),
  primary key (room_id, user_id)
);
create index on public.room_members (user_id);

-- helpers (SECURITY DEFINER so RLS policies can call them without recursion)
create function public.is_resident(r uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from room_members where room_id = r and user_id = auth.uid() and role = 'resident')
$$;
create function public.is_member(r uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from room_members where room_id = r and user_id = auth.uid())
$$;
create function public.shares_room(other uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select other = auth.uid() or exists(
    select 1 from room_members a join room_members b on a.room_id = b.room_id
    where a.user_id = auth.uid() and b.user_id = other)
$$;

-- ============================================================ live status (what each cat is doing)
create table public.statuses (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  manual     text,                 -- 'cook','eat','dish','shower','bath','workout','run','dance','read','groom','sleep' | null
  auto       text not null default 'other' check (auto in ('coding','video','social','music','reading','other','idle')),
  since      timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
-- NOTE: only the *category* is stored. URLs/domains never leave the extension.

-- ============================================================ chat / guestbook / diary / photos
create table public.messages (
  id bigint generated always as identity primary key,
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  body text not null check (char_length(body) between 1 and 200),
  created_at timestamptz not null default now()
);
create index on public.messages (room_id, created_at desc);

create table public.guestbook (
  id bigint generated always as identity primary key,
  room_id uuid not null references public.rooms(id) on delete cascade,
  author_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  body text not null check (char_length(body) between 1 and 300),
  secret boolean not null default false,
  created_at timestamptz not null default now()
);
create index on public.guestbook (room_id, created_at desc);

-- unread letters in the mailbox: last time each resident opened the guestbook
create table public.guestbook_reads (
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  read_at timestamptz not null default now(),
  primary key (room_id, user_id)
);

create table public.diary (
  id bigint generated always as identity primary key,
  room_id uuid not null references public.rooms(id) on delete cascade,
  author_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  mood text check (char_length(mood) <= 8),
  body text not null check (char_length(body) between 1 and 500),
  created_at timestamptz not null default now()
);
create index on public.diary (room_id, created_at desc);

create table public.diary_likes (
  diary_id bigint not null references public.diary(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  primary key (diary_id, user_id)
);

create table public.photos (
  id bigint generated always as identity primary key,
  room_id uuid not null references public.rooms(id) on delete cascade,
  author_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  path text not null,               -- storage: photos/<room_id>/<uuid>.png
  created_at timestamptz not null default now()
);

-- ============================================================ economy
create table public.inventory (
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id text not null references public.catalog(id),
  acquired_at timestamptz not null default now(),
  primary key (user_id, item_id)
);
create table public.coin_ledger (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  delta int not null,
  reason text not null,
  created_at timestamptz not null default now()
);

-- ============================================================ table privileges
-- Explicit grants so this works even with "Grant API access to new tables automatically" turned OFF.
-- RLS policies below still decide which rows each user can touch.
grant usage on schema public to anon, authenticated;
grant select on public.catalog to anon, authenticated;
grant select on public.profiles, public.rooms, public.room_members, public.statuses, public.messages,
  public.guestbook, public.guestbook_reads, public.diary, public.diary_likes, public.photos,
  public.inventory, public.coin_ledger to authenticated;
grant insert on public.statuses, public.messages, public.guestbook, public.guestbook_reads,
  public.diary, public.diary_likes, public.photos to authenticated;
grant update on public.statuses, public.guestbook_reads to authenticated;
grant delete on public.room_members, public.guestbook, public.diary, public.diary_likes, public.photos to authenticated;

-- ============================================================ RLS
alter table public.catalog        enable row level security;
alter table public.profiles       enable row level security;
alter table public.rooms          enable row level security;
alter table public.room_members   enable row level security;
alter table public.statuses       enable row level security;
alter table public.messages       enable row level security;
alter table public.guestbook      enable row level security;
alter table public.guestbook_reads enable row level security;
alter table public.diary          enable row level security;
alter table public.diary_likes    enable row level security;
alter table public.photos         enable row level security;
alter table public.inventory      enable row level security;
alter table public.coin_ledger    enable row level security;

create policy catalog_read on public.catalog for select using (true);

create policy profiles_read on public.profiles for select to authenticated using (public.shares_room(id));
create policy profiles_update_self on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

create policy rooms_read on public.rooms for select to authenticated using (public.is_member(id));
create policy rooms_update on public.rooms for update to authenticated using (public.is_resident(id)) with check (public.is_resident(id));
-- (rooms are created / joined only via RPC)
revoke update on public.rooms from authenticated;
grant  update (name, skin, meet_date, layout) on public.rooms to authenticated;

create policy members_read on public.room_members for select to authenticated using (public.is_member(room_id));
create policy members_leave on public.room_members for delete to authenticated using (user_id = auth.uid());

create policy statuses_read on public.statuses for select to authenticated using (public.shares_room(user_id));
create policy statuses_upsert on public.statuses for insert to authenticated with check (user_id = auth.uid());
create policy statuses_update on public.statuses for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

-- chat: anyone in the room (residents + visiting friends)
create policy messages_read on public.messages for select to authenticated using (public.is_member(room_id));
create policy messages_write on public.messages for insert to authenticated with check (public.is_member(room_id) and user_id = auth.uid());

-- guestbook: members write; secret posts visible to residents + the author only
create policy gb_read on public.guestbook for select to authenticated
  using (public.is_member(room_id) and (not secret or author_id = auth.uid() or public.is_resident(room_id)));
create policy gb_write on public.guestbook for insert to authenticated with check (public.is_member(room_id) and author_id = auth.uid());
create policy gb_delete on public.guestbook for delete to authenticated using (author_id = auth.uid() or public.is_resident(room_id));

create policy gbr_self on public.guestbook_reads for all to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid() and public.is_resident(room_id));

-- diary: residents write; friends can read (demo: "구경만"), likes by members
create policy diary_read on public.diary for select to authenticated using (public.is_member(room_id));
create policy diary_write on public.diary for insert to authenticated with check (public.is_resident(room_id) and author_id = auth.uid());
create policy diary_delete on public.diary for delete to authenticated using (author_id = auth.uid());
create policy likes_read on public.diary_likes for select to authenticated
  using (exists(select 1 from public.diary d where d.id = diary_id and public.is_member(d.room_id)));
create policy likes_write on public.diary_likes for insert to authenticated
  with check (user_id = auth.uid() and exists(select 1 from public.diary d where d.id = diary_id and public.is_member(d.room_id)));
create policy likes_delete on public.diary_likes for delete to authenticated using (user_id = auth.uid());

create policy photos_read on public.photos for select to authenticated using (public.is_member(room_id));
create policy photos_write on public.photos for insert to authenticated with check (public.is_resident(room_id) and author_id = auth.uid());
create policy photos_delete on public.photos for delete to authenticated using (author_id = auth.uid());

create policy inventory_read on public.inventory for select to authenticated using (user_id = auth.uid());
create policy ledger_read on public.coin_ledger for select to authenticated using (user_id = auth.uid());

-- ============================================================ RPCs
create function public.gen_code(n int default 6) returns text language sql volatile as $$
  select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 1 + floor(random()*32)::int, 1), '')
  from generate_series(1, n)
$$;

-- first color pick is free; later changes cost 300
create function public.pick_color(c text) returns int
language plpgsql security definer set search_path = public as $$
declare cur text; bal int;
begin
  select cat_color, coins into cur, bal from profiles where id = auth.uid() for update;
  if not found then raise exception 'no profile'; end if;
  if cur = c then return bal; end if;
  if cur is not null then
    if bal < 300 then raise exception 'not enough coins'; end if;
    update profiles set coins = coins - 300 where id = auth.uid();
    insert into coin_ledger(user_id, delta, reason) values (auth.uid(), -300, 'color:' || c);
  end if;
  update profiles set cat_color = c where id = auth.uid() returning coins into bal;
  return bal;
end $$;

create function public.buy_item(item text) returns int
language plpgsql security definer set search_path = public as $$
declare it catalog; bal int;
begin
  select * into it from catalog where id = item;
  if not found then raise exception 'unknown item'; end if;
  if it.starter or exists(select 1 from inventory where user_id = auth.uid() and item_id = item) then
    raise exception 'already owned';
  end if;
  if (it.available_from is not null and now() < it.available_from) or (it.available_until is not null and now() > it.available_until) then
    raise exception 'not on sale';
  end if;
  select coins into bal from profiles where id = auth.uid() for update;
  if bal < it.price then raise exception 'not enough coins'; end if;
  update profiles set coins = coins - it.price where id = auth.uid() returning coins into bal;
  insert into inventory(user_id, item_id) values (auth.uid(), item);
  insert into coin_ledger(user_id, delta, reason) values (auth.uid(), -it.price, 'buy:' || item);
  return bal;
end $$;

-- wear an outfit you own (or null = take it off)
create function public.equip_outfit(item text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if item is not null and not exists(
      select 1 from catalog c where c.id = item and c.kind in ('outfit','season')
        and (c.starter or exists(select 1 from inventory i where i.user_id = auth.uid() and i.item_id = item))) then
    raise exception 'not owned';
  end if;
  update profiles set outfit_id = item where id = auth.uid();
end $$;

-- couple room: creator becomes resident, gets a partner code + a friend invite code
create function public.create_room(room_name text default '우리 방', room_kind text default 'couple')
returns public.rooms
language plpgsql security definer set search_path = public as $$
declare r rooms;
begin
  insert into rooms(name, kind, max_residents, partner_code, invite_code, created_by)
  values (room_name, room_kind, case when room_kind = 'club' then 10 else 2 end, gen_code(8), gen_code(6), auth.uid())
  returning * into r;
  insert into room_members(room_id, user_id, role) values (r.id, auth.uid(), 'resident');
  return r;
end $$;

-- code entry: partner_code → resident (until full; then the code is burned), invite_code → friend (can visit)
create function public.join_with_code(code text) returns public.rooms
language plpgsql security definer set search_path = public as $$
declare r rooms; n int;
begin
  select * into r from rooms where partner_code = upper(code) for update;
  if found then
    select count(*) into n from room_members where room_id = r.id and role = 'resident';
    if n >= r.max_residents then raise exception 'room full'; end if;
    insert into room_members(room_id, user_id, role) values (r.id, auth.uid(), 'resident')
      on conflict (room_id, user_id) do update set role = 'resident';
    if n + 1 >= r.max_residents then update rooms set partner_code = null where id = r.id; end if;
    return r;
  end if;
  select * into r from rooms where invite_code = upper(code);
  if not found then raise exception 'bad code'; end if;
  insert into room_members(room_id, user_id, role) values (r.id, auth.uid(), 'friend')
    on conflict do nothing;
  return r;
end $$;

-- residents can rotate the friend invite code
create function public.rotate_invite(r uuid) returns text
language plpgsql security definer set search_path = public as $$
declare c text;
begin
  if not is_resident(r) then raise exception 'not a resident'; end if;
  c := gen_code(6);
  update rooms set invite_code = c where id = r;
  return c;
end $$;

-- extension / web set what I'm doing (category only)
create function public.set_activity(manual_status text, auto_status text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not (select tracking_enabled from profiles where id = auth.uid()) and auto_status not in ('idle','other') then
    auto_status := 'other';   -- tracking turned off: never store detected categories
  end if;
  insert into statuses(user_id, manual, auto, since, updated_at)
  values (auth.uid(), manual_status, coalesce(auto_status,'other'), now(), now())
  on conflict (user_id) do update
    set manual = excluded.manual, auto = excluded.auto, updated_at = now(),
        since = case when statuses.manual is distinct from excluded.manual or statuses.auto <> excluded.auto
                     then now() else statuses.since end;
end $$;

-- the extension only reports the auto category; the web app only sets the manual status
create function public.set_auto(auto_status text) returns void
language sql security definer set search_path = public as $$
  select public.set_activity((select manual from statuses where user_id = auth.uid()), auto_status)
$$;
create function public.set_manual(manual_status text) returns void
language sql security definer set search_path = public as $$
  select public.set_activity(manual_status, coalesce((select auto from statuses where user_id = auth.uid()), 'other'))
$$;

revoke execute on all functions in schema public from anon;
grant execute on function public.pick_color(text), public.buy_item(text), public.equip_outfit(text),
  public.create_room(text,text), public.join_with_code(text), public.rotate_invite(uuid),
  public.set_activity(text,text), public.set_auto(text), public.set_manual(text) to authenticated;

-- ============================================================ realtime
-- postgres_changes for persistent things; cat positions/emotes go over Broadcast channels (no table).
alter publication supabase_realtime add table public.messages, public.guestbook, public.statuses, public.rooms, public.diary;

-- ============================================================ storage (photos)
insert into storage.buckets (id, name, public) values ('photos', 'photos', false) on conflict do nothing;
create policy photos_obj_read on storage.objects for select to authenticated
  using (bucket_id = 'photos' and public.is_member(((storage.foldername(name))[1])::uuid));
create policy photos_obj_write on storage.objects for insert to authenticated
  with check (bucket_id = 'photos' and public.is_resident(((storage.foldername(name))[1])::uuid));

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
