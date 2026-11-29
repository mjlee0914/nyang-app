-- 이웃집냥냥이 0009 — guestbook decorations, cat care, today's question, mini-game reward, couple badges
-- Run after 0008_welcome_coins.sql (SQL Editor: paste + Run once).

-- ============================================================ ✍️ guestbook decorations (sticker · paper · small doodle)
alter table public.guestbook add column if not exists sticker text check (char_length(sticker) <= 16);
alter table public.guestbook add column if not exists paper text check (paper in ('pink','mint','sky','lemon','lavender'));
alter table public.guestbook add column if not exists doodle text
  check (doodle like 'data:image/png;base64,%' and char_length(doodle) <= 60000);

-- ============================================================ 🐾 cat care: feed (every 3h) · pet (every 30 min)
alter table public.profiles add column if not exists fed_at timestamptz;
alter table public.profiles add column if not exists petted_at timestamptz;

-- do two users share a room?
create or replace function public.shares_room(a uuid, b uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select a = b or exists(select 1 from room_members x join room_members y on x.room_id = y.room_id where x.user_id = a and y.user_id = b)
$$;

-- returns my coin balance if caring earned coins (+5 for someone else's cat, 3 times a day), else null
create or replace function public.care_cat(target uuid, act text) returns int
language plpgsql security definer set search_path = public as $$
declare last timestamptz; bal int;
begin
  if act not in ('feed','pet') then raise exception 'bad action'; end if;
  if not shares_room(auth.uid(), target) then raise exception 'not in your room'; end if;
  select case when act = 'feed' then fed_at else petted_at end into last from profiles where id = target for update;
  if last is not null and last > now() - (case when act = 'feed' then interval '3 hours' else interval '30 minutes' end) then
    raise exception 'too soon';
  end if;
  if act = 'feed' then update profiles set fed_at = now() where id = target;
  else update profiles set petted_at = now() where id = target; end if;
  if target <> auth.uid() and (select count(*) from coin_ledger where user_id = auth.uid() and reason like 'care:%'
      and local_day(auth.uid(), created_at) = local_day(auth.uid())) < 3 then
    bal := grant_coins(auth.uid(), 5, 'care:' || act);
  else
    insert into coin_ledger(user_id, delta, reason) values (auth.uid(), 0, 'care:' || act);   -- still counts for badges
  end if;
  return bal;
end $$;

-- ============================================================ 💬 today's question (answers show once you've answered too)
create table if not exists public.answers (
  room_id uuid not null references public.rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  day date not null default (now() at time zone 'UTC')::date,
  body text not null check (char_length(body) between 1 and 300),
  created_at timestamptz not null default now(),
  primary key (room_id, user_id, day)
);
alter table public.answers enable row level security;
grant select, insert on public.answers to authenticated;
drop policy if exists ans_read on public.answers;
create or replace function public.i_answered(r uuid, d date) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from answers where room_id = r and day = d and user_id = auth.uid())
$$;
create policy ans_read on public.answers for select to authenticated using (
  public.is_member(room_id) and (user_id = auth.uid() or public.i_answered(room_id, day)));
drop policy if exists ans_write on public.answers;
create policy ans_write on public.answers for insert to authenticated with check (
  public.is_resident(room_id) and user_id = auth.uid() and day = (now() at time zone 'UTC')::date);

create or replace function public.reward_answer() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not exists(select 1 from coin_ledger where user_id = new.user_id and reason = 'answer'
                and local_day(new.user_id, created_at) = local_day(new.user_id)) then
    perform grant_coins(new.user_id, 10, 'answer');
  end if;
  return null;
end $$;
drop trigger if exists answer_reward on public.answers;
create trigger answer_reward after insert on public.answers for each row execute function public.reward_answer();

do $$ begin
  alter publication supabase_realtime add table public.answers;
exception when duplicate_object or undefined_object then null; end $$;

-- ============================================================ 🎮 mini-game: +10 for the first game of the day
create or replace function public.claim_game() returns int
language plpgsql security definer set search_path = public as $$
begin
  if exists(select 1 from coin_ledger where user_id = auth.uid() and reason = 'game'
            and local_day(auth.uid(), created_at) = local_day(auth.uid())) then
    return null;
  end if;
  return grant_coins(auth.uid(), 10, 'game');
end $$;

-- ============================================================ 🏅 couple badges: numbers for the room (members only)
create or replace function public.room_stats(r uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare res uuid[];
begin
  if not is_member(r) then raise exception 'not a member'; end if;
  select array_agg(user_id) into res from room_members where room_id = r and role = 'resident';
  return jsonb_build_object(
    'days',     (select (now()::date - created_at::date) + 1 from rooms where id = r),
    'diary',    (select count(*) from diary where room_id = r),
    'photos',   (select count(*) from photos where room_id = r),
    'guests',   (select count(*) from guestbook where room_id = r and not (author_id = any(res))),
    'answers',  (select count(*) from (select day from answers where room_id = r group by day having count(*) >= 2) d),
    'care',     (select count(*) from coin_ledger where user_id = any(res) and reason like 'care:%'),
    'together', (select count(*) from coin_ledger where user_id = any(res) and reason = 'together'),
    'games',    (select count(*) from coin_ledger where user_id = any(res) and reason = 'game'),
    'streak',   daily_streak(),
    'coins',    (select coins from profiles where id = auth.uid())
  );
end $$;

revoke execute on function public.shares_room(uuid, uuid), public.reward_answer() from public, anon, authenticated;
grant execute on function public.i_answered(uuid, date), public.care_cat(uuid, text), public.claim_game(), public.room_stats(uuid) to authenticated;
