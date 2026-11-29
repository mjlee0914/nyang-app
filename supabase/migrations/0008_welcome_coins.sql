-- 이웃집냥냥이 0008 — everyone starts with 🪙5000
-- Run after 0007_more_coins.sql (SQL Editor: paste + Run once; running it again changes nothing).

-- new sign-ups: 5000 coins (recorded in the ledger too, so the top-up below never pays them twice)
alter table public.profiles alter column coins set default 5000;
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, nickname)
  values (new.id, coalesce(new.raw_user_meta_data->>'nickname', '냥이'));
  insert into public.coin_ledger(user_id, delta, reason) values (new.id, 5000, 'welcome');
  return new;
end $$;

-- people who signed up before this get +5000 once
with granted as (
  insert into public.coin_ledger(user_id, delta, reason)
  select p.id, 5000, 'welcome' from public.profiles p
  where not exists(select 1 from public.coin_ledger l where l.user_id = p.id and l.reason = 'welcome')
  returning user_id
)
update public.profiles set coins = coins + 5000 where id in (select user_id from granted);
