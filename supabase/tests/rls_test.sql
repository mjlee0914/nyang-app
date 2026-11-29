\set ON_ERROR_STOP on
-- users: A(myungji) B(eden) C(justin, friend) D(stranger)
insert into auth.users(id) values
 ('00000000-0000-0000-0000-00000000000a'),('00000000-0000-0000-0000-00000000000b'),
 ('00000000-0000-0000-0000-00000000000c'),('00000000-0000-0000-0000-00000000000d');
-- 0008 gives new users 5000; the price tests below were written for a 500 start
update public.profiles set coins = 500;
create temp table t(k text primary key, v text);
grant all on t to authenticated;

set role authenticated;
-- A creates room
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
insert into t select 'room', id::text from public.create_room('명지 & 이든의 방');
insert into t select 'pc', partner_code from public.rooms;
insert into t select 'ic', invite_code from public.rooms;
select public.pick_color('blue');           -- first pick free
-- B joins as partner
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
select (public.join_with_code((select v from t where k='pc'))).name;
-- C joins as friend
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select (public.join_with_code((select v from t where k='ic'))).name;
insert into public.guestbook(room_id, body, secret) values ((select v from t where k='room')::uuid, '비밀글이야', true);
insert into public.guestbook(room_id, body) values ((select v from t where k='room')::uuid, '놀러왔어');
insert into public.messages(room_id, body) values ((select v from t where k='room')::uuid, 'hi');
do $$ begin
  begin insert into public.diary(room_id, body) values ((select v from t where k='room')::uuid, 'x'); raise exception 'FAIL friend wrote diary';
  exception when insufficient_privilege then null; end;
end $$;
-- D (stranger) sees nothing, cannot write
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
do $$ begin
  if (select count(*) from public.rooms) <> 0 then raise exception 'FAIL stranger sees room'; end if;
  if (select count(*) from public.guestbook) <> 0 then raise exception 'FAIL stranger sees guestbook'; end if;
  begin insert into public.messages(room_id, body) values ((select v from t where k='room')::uuid, 'spam'); raise exception 'FAIL stranger chat';
  exception when insufficient_privilege then null; end;
  begin perform public.join_with_code((select v from t where k='pc')); raise exception 'FAIL partner code reused';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
end $$;
-- B (resident) sees secret post; can write diary; cannot edit coins
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
do $$ begin
  if (select count(*) from public.guestbook) <> 2 then raise exception 'FAIL resident should see 2 posts'; end if;
  insert into public.diary(room_id, mood, body) values ((select v from t where k='room')::uuid, '🥰', '영상통화 3시간');
  begin update public.profiles set coins = 99999 where id = auth.uid(); raise exception 'FAIL coins editable';
  exception when insufficient_privilege then null; end;
  update public.profiles set nickname = '이든', timezone = 'Europe/Stockholm' where id = auth.uid();
end $$;
-- shop: buy, equip, double-buy, not owned
select public.buy_item('outfit:frog-hood') as coins_after_buy;
select public.equip_outfit('outfit:frog-hood');
select public.equip_outfit(null);
do $$ begin
  begin perform public.buy_item('outfit:frog-hood'); raise exception 'FAIL double buy'; exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
  begin perform public.equip_outfit('outfit:snow-hood'); raise exception 'FAIL equip unowned'; exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
  perform public.equip_outfit('outfit:starter-sailor');
end $$;
select public.pick_color('red');  -- B first pick free
do $$ begin begin perform public.pick_color('navy'); raise exception 'FAIL color change with 200 coins'; exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;  -- costs 300, only 200 left
-- C (friend): secret post of own visible, but not others' secret; status visibility
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
select public.set_activity(null, 'coding');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
update public.profiles set tracking_enabled = false where id = auth.uid();
select public.set_activity('cook', 'video');
do $$ begin if (select auto from public.statuses where user_id = auth.uid()) <> 'other' then raise exception 'FAIL tracking off still stored'; end if; end $$;
select public.set_manual('eat');
update public.profiles set tracking_enabled = true where id = auth.uid();
select public.set_auto('coding');
do $$ begin
  if (select manual||'/'||auto from public.statuses where user_id = auth.uid()) <> 'eat/coding' then raise exception 'FAIL set_auto/set_manual'; end if;
  if (select count(*) from public.statuses) <> 2 then raise exception 'FAIL A should see own + C status'; end if;
end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
do $$ begin if (select count(*) from public.statuses) <> 0 then raise exception 'FAIL stranger sees statuses'; end if; end $$;
reset role;
select 'ALL RLS TESTS PASSED' as result, (select coins from public.profiles where id='00000000-0000-0000-0000-00000000000b') as eden_coins;
