\set ON_ERROR_STOP on
-- continues from rls_test.sql state (A=myungji, B=eden residents; C friend; D stranger)
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
-- daily: once per day
do $$ declare a int; b int; begin
  a := public.claim_daily(); b := public.claim_daily();
  if a is null or b is not null then raise exception 'FAIL daily once (% %)', a, b; end if; end $$;
-- layout: starter ok, unowned season furniture rejected, then buy → ok
update public.rooms set layout = '[["bed",3,4],["desk",14,4]]' where id = (select v from t where k='room')::uuid;
do $$ begin
  begin update public.rooms set layout = '[["bed",3,4],["fireplace",9,4]]' where id = (select v from t where k='room')::uuid; raise exception 'FAIL unowned furniture';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
  begin update public.rooms set layout = '[["hack",1,1]]' where id = (select v from t where k='room')::uuid; raise exception 'FAIL unknown furniture';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
end $$;
select public.buy_item('furniture:fireplace');
update public.rooms set layout = '[["bed",3,4],["fireplace",9,4]]' where id = (select v from t where k='room')::uuid;
-- skin: must own; direct update blocked
do $$ begin
  begin perform public.set_room_skin((select v from t where k='room')::uuid, 'pink'); raise exception 'FAIL unowned skin';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
  begin update public.rooms set skin = 'pink' where id = (select v from t where k='room')::uuid; raise exception 'FAIL direct skin update';
  exception when insufficient_privilege then null; end;
end $$;
select public.buy_item('skin:pink');
select public.set_room_skin((select v from t where k='room')::uuid, 'pink');
-- outfit equip cannot use furniture ids; hat needs ownership
do $$ begin
  begin perform public.equip_outfit('furniture:fireplace'); raise exception 'FAIL furniture as outfit';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
  begin perform public.equip_acc('acc:santa-hat'); raise exception 'FAIL unowned hat';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
end $$;
-- together coins: both need fresh heartbeat
select public.heartbeat();
do $$ begin if public.claim_together((select v from t where k='room')::uuid) is not null then raise exception 'FAIL together without partner online'; end if; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
select public.heartbeat();
do $$ declare a int; b int; begin
  a := public.claim_together((select v from t where k='room')::uuid); b := public.claim_together((select v from t where k='room')::uuid);
  if a is null or b is not null then raise exception 'FAIL together once per 30min (% %)', a, b; end if; end $$;
-- friend cannot claim together or set skin
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
do $$ begin
  begin perform public.claim_together((select v from t where k='room')::uuid); raise exception 'FAIL friend together';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
select public.claim_daily();
do $$ begin begin perform public.buy_item('furniture:sleigh'); raise exception 'FAIL sleigh without coins'; exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;
select public.buy_item('furniture:snow_globe');
update public.rooms set layout = '[["bed",3,4],["snow_globe",9,8]]' where id = (select v from t where k='room')::uuid;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
update public.rooms set bgm = 'floating' where id = (select v from t where k='room')::uuid;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
update public.rooms set bgm = 'ask' where id = (select v from t where k='room')::uuid;   -- friend: RLS → 0 rows
do $$ begin if (select bgm from public.rooms limit 1) <> 'floating' then raise exception 'FAIL friend changed bgm'; end if; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
update public.profiles set bio = '보고싶다 💕', country = 'SE', timezone = 'Europe/Stockholm' where id = auth.uid();
do $$ begin begin update public.profiles set bio = repeat('x', 41) where id = auth.uid(); raise exception 'FAIL bio too long';
  exception when check_violation then null; end; end $$;
reset role;
do $$ begin if (select count(*) from public.catalog where available_until = '2027-01-07 23:59:59+09') < 12 then raise exception 'FAIL sale period'; end if; end $$;
update public.catalog set available_until = now() - interval '1 day' where id = 'furniture:gift_blue';
set role authenticated;
do $$ begin begin perform public.buy_item('furniture:gift_blue'); raise exception 'FAIL bought after sale end'; exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;
reset role;
select 'ALL LIVE TESTS PASSED' as result,
  (select skin from public.rooms limit 1) as skin,
  (select coins from public.profiles where id='00000000-0000-0000-0000-00000000000a') as myungji_coins;
