-- 이웃집냥냥이 0007 — more ways to earn coins (all granted on the server; the client can't fake them)
--   🔥 check-in streak : every 7 days in a row  +100 (on top of the daily +50)
--   📔 diary          : first diary post of the day  +10
--   📸 photo          : first room snapshot of the day  +5
--   ✍️ friend visit   : guestbook note in a friend's room  +5 (once per room per day, max 3 rooms/day)
--   💌 diary like     : your partner likes your diary  +3 (max 5/day)
-- Run after 0006_room_bgm.sql (SQL Editor: paste + Run once).

-- local "today" for a user (same rule as claim_daily)
create or replace function public.local_day(u uuid, t timestamptz default now()) returns date
language sql stable security definer set search_path = public as $$
  select (t at time zone coalesce((select timezone from profiles where id = u), 'Asia/Seoul'))::date
$$;

create or replace function public.grant_coins(u uuid, amount int, why text) returns int
language plpgsql security definer set search_path = public as $$
declare bal int;
begin
  update profiles set coins = coins + amount where id = u returning coins into bal;
  insert into coin_ledger(user_id, delta, reason) values (u, amount, why);
  return bal;
end $$;

-- how many days in a row (ending today, or yesterday if not checked in yet) the user checked in
create or replace function public.daily_streak() returns int
language plpgsql stable security definer set search_path = public as $$
declare d date := local_day(auth.uid()); n int := 0;
begin
  if not exists(select 1 from coin_ledger where user_id = auth.uid() and reason = 'daily' and local_day(auth.uid(), created_at) = d) then
    d := d - 1;
  end if;
  while n < 400 and exists(select 1 from coin_ledger where user_id = auth.uid() and reason = 'daily' and local_day(auth.uid(), created_at) = d - n) loop
    n := n + 1;
  end loop;
  return n;
end $$;

-- daily check-in: +50, and +100 more on every 7th day in a row
create or replace function public.claim_daily() returns int
language plpgsql security definer set search_path = public as $$
declare bal int; s int;
begin
  if exists(select 1 from coin_ledger where user_id = auth.uid() and reason = 'daily'
            and local_day(auth.uid(), created_at) = local_day(auth.uid())) then
    return null;                                   -- already claimed today
  end if;
  bal := grant_coins(auth.uid(), 50, 'daily');
  s := daily_streak();
  if s > 0 and s % 7 = 0 then bal := grant_coins(auth.uid(), 100, 'streak:' || s); end if;
  return bal;
end $$;

-- 📔 first diary of the day
create or replace function public.reward_diary() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not exists(select 1 from coin_ledger where user_id = new.author_id and reason = 'diary'
                and local_day(new.author_id, created_at) = local_day(new.author_id)) then
    perform grant_coins(new.author_id, 10, 'diary');
  end if;
  return null;
end $$;
drop trigger if exists diary_reward on public.diary;
create trigger diary_reward after insert on public.diary for each row execute function public.reward_diary();

-- 📸 first photo of the day
create or replace function public.reward_photo() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not exists(select 1 from coin_ledger where user_id = new.author_id and reason = 'photo'
                and local_day(new.author_id, created_at) = local_day(new.author_id)) then
    perform grant_coins(new.author_id, 5, 'photo');
  end if;
  return null;
end $$;
drop trigger if exists photo_reward on public.photos;
create trigger photo_reward after insert on public.photos for each row execute function public.reward_photo();

-- ✍️ guestbook in a friend's room (not your own): once per room per day, 3 rooms a day
create or replace function public.reward_visit() returns trigger
language plpgsql security definer set search_path = public as $$
declare why text := 'visit:' || new.room_id;
begin
  if exists(select 1 from room_members where room_id = new.room_id and user_id = new.author_id and role = 'resident') then
    return null;
  end if;
  if exists(select 1 from coin_ledger where user_id = new.author_id and reason = why
            and local_day(new.author_id, created_at) = local_day(new.author_id)) then
    return null;
  end if;
  if (select count(*) from coin_ledger where user_id = new.author_id and reason like 'visit:%'
      and local_day(new.author_id, created_at) = local_day(new.author_id)) >= 3 then
    return null;
  end if;
  perform grant_coins(new.author_id, 5, why);
  return null;
end $$;
drop trigger if exists guestbook_reward on public.guestbook;
create trigger guestbook_reward after insert on public.guestbook for each row execute function public.reward_visit();

-- 💌 the diary author gets +3 when someone else likes it (max 5 a day)
create or replace function public.reward_like() returns trigger
language plpgsql security definer set search_path = public as $$
declare author uuid;
begin
  select author_id into author from diary where id = new.diary_id;
  if author is null or author = new.user_id then return null; end if;
  if (select count(*) from coin_ledger where user_id = author and reason = 'liked'
      and local_day(author, created_at) = local_day(author)) >= 5 then
    return null;
  end if;
  perform grant_coins(author, 3, 'liked');
  return null;
end $$;
drop trigger if exists diary_like_reward on public.diary_likes;
create trigger diary_like_reward after insert on public.diary_likes for each row execute function public.reward_like();

revoke execute on function public.grant_coins(uuid, int, text), public.local_day(uuid, timestamptz),
  public.reward_diary(), public.reward_photo(), public.reward_visit(), public.reward_like() from public, anon, authenticated;
grant execute on function public.daily_streak() to authenticated;
