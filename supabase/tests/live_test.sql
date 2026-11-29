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
-- ===== 0007 more coins
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
do $$ declare c0 int; c1 int; c2 int; r uuid := (select v from t where k='room')::uuid; begin
  c0 := (select coins from public.profiles where id = auth.uid());
  insert into public.diary(room_id, mood, body) values (r, '🥰', 'one');   -- maybe already rewarded in rls tests today
  insert into public.diary(room_id, mood, body) values (r, '🥰', 'two');
  c1 := (select coins from public.profiles where id = auth.uid());
  if (select count(*) from public.coin_ledger where user_id = auth.uid() and reason = 'diary') <> 1 then raise exception 'FAIL diary reward once a day'; end if;
  insert into public.photos(room_id, path) values (r, r || '/a.png');
  insert into public.photos(room_id, path) values (r, r || '/b.png');
  c2 := (select coins from public.profiles where id = auth.uid());
  if c2 - c1 <> 5 then raise exception 'FAIL photo reward +5 once (% → %)', c1, c2; end if;
  -- own room guestbook: no visit reward
  insert into public.guestbook(room_id, body) values (r, '우리 방');
  if exists(select 1 from public.coin_ledger where user_id = auth.uid() and reason like 'visit:%') then raise exception 'FAIL visit reward in own room'; end if;
end $$;
-- friend: guestbook in our room → +5 once per room per day
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
do $$ declare r uuid := (select v from t where k='room')::uuid; begin
  insert into public.guestbook(room_id, body) values (r, '또 왔어');
  if (select count(*) from public.coin_ledger where user_id = auth.uid() and reason = 'visit:' || r) <> 1 then raise exception 'FAIL visit reward once per room per day'; end if;
end $$;
-- partner likes my diary → I get +3; liking your own gives nothing
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
insert into public.diary_likes(diary_id) select id from public.diary where author_id = '00000000-0000-0000-0000-00000000000a' and body = 'two';
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
insert into public.diary_likes(diary_id) select id from public.diary where author_id = auth.uid() and body = 'one';
do $$ begin if (select count(*) from public.coin_ledger where user_id = auth.uid() and reason = 'liked') <> 1 then raise exception 'FAIL like reward'; end if; end $$;
-- client can't call the payout helper
do $$ begin begin perform public.grant_coins(auth.uid(), 9999, 'hack'); raise exception 'FAIL grant_coins callable';
  exception when insufficient_privilege then null; end; end $$;
-- streak: 6 previous days checked in → today is day 7 → +50 +100
reset role;
insert into public.coin_ledger(user_id, delta, reason, created_at)
  select '00000000-0000-0000-0000-00000000000b', 50, 'daily', now() - (i || ' days')::interval from generate_series(1, 6) i;
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
do $$ declare c0 int; c1 int; begin
  c0 := (select coins from public.profiles where id = auth.uid());
  c1 := public.claim_daily();
  if c1 - c0 <> 150 then raise exception 'FAIL 7-day streak bonus (% → %)', c0, c1; end if;
  if public.daily_streak() <> 7 then raise exception 'FAIL streak count %', public.daily_streak(); end if;
end $$;
reset role;
-- 0008: new sign-up starts with 5000; re-running the top-up doesn't pay twice
insert into auth.users(id) values ('00000000-0000-0000-0000-0000000000ee');
do $$ begin if (select coins from public.profiles where id='00000000-0000-0000-0000-0000000000ee') <> 5000 then raise exception 'FAIL new user 5000'; end if; end $$;
do $$ declare c0 int; begin c0 := (select coins from public.profiles where id='00000000-0000-0000-0000-00000000000a');
  with granted as (insert into public.coin_ledger(user_id, delta, reason) select p.id, 5000, 'welcome' from public.profiles p
    where not exists(select 1 from public.coin_ledger l where l.user_id = p.id and l.reason = 'welcome') returning user_id)
  update public.profiles set coins = coins + 5000 where id in (select user_id from granted);
  if (select coins from public.profiles where id='00000000-0000-0000-0000-00000000000a') <> c0 then raise exception 'FAIL welcome paid twice'; end if; end $$;
-- ===== 0009 fun
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
-- guestbook decorations
insert into public.guestbook(room_id, body, sticker, paper, doodle) values ((select v from t where k='room')::uuid, '꾸민 글', '🐱', 'mint', 'data:image/png;base64,AAAA');
do $$ begin begin insert into public.guestbook(room_id, body, doodle) values ((select v from t where k='room')::uuid, 'x', 'javascript:alert(1)'); raise exception 'FAIL bad doodle';
  exception when check_violation then null; end; end $$;
do $$ begin begin insert into public.guestbook(room_id, body, paper) values ((select v from t where k='room')::uuid, 'x', 'red'); raise exception 'FAIL bad paper';
  exception when check_violation then null; end; end $$;
-- care: A feeds B's cat → +5; again too soon; stranger D can't
do $$ declare c0 int; c1 int; begin
  c0 := (select coins from public.profiles where id = auth.uid());
  c1 := public.care_cat('00000000-0000-0000-0000-00000000000b', 'feed');
  if c1 - c0 <> 5 then raise exception 'FAIL care reward (% → %)', c0, c1; end if;
  begin perform public.care_cat('00000000-0000-0000-0000-00000000000b', 'feed'); raise exception 'FAIL feed twice';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end;
  if public.care_cat(auth.uid(), 'pet') is not null then raise exception 'FAIL coins for petting own cat'; end if;
end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
do $$ begin begin perform public.care_cat('00000000-0000-0000-0000-00000000000b', 'pet'); raise exception 'FAIL stranger care';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;
-- today's question: B can't see A's answer until B answers; friend C can't answer
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
insert into public.answers(room_id, body) values ((select v from t where k='room')::uuid, '너랑 통화한 거');
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
do $$ begin if (select count(*) from public.answers) <> 0 then raise exception 'FAIL answer visible before answering'; end if; end $$;
do $$ declare c0 int; begin c0 := (select coins from public.profiles where id = auth.uid());
  insert into public.answers(room_id, body) values ((select v from t where k='room')::uuid, '산책');
  if (select count(*) from public.answers) <> 2 then raise exception 'FAIL answers not revealed'; end if;
  if (select coins from public.profiles where id = auth.uid()) - c0 <> 10 then raise exception 'FAIL answer reward'; end if; end $$;
do $$ begin begin insert into public.answers(room_id, body, day) values ((select v from t where k='room')::uuid, '어제', (now() at time zone 'UTC')::date - 1); raise exception 'FAIL backdated answer';
  exception when insufficient_privilege then null; end; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
do $$ begin begin insert into public.answers(room_id, body) values ((select v from t where k='room')::uuid, '친구'); raise exception 'FAIL friend answered';
  exception when insufficient_privilege then null; end; end $$;
-- game reward once a day, stats for members only
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000a';
do $$ begin if public.claim_game() is null or public.claim_game() is not null then raise exception 'FAIL game reward once'; end if; end $$;
do $$ declare s jsonb := public.room_stats((select v from t where k='room')::uuid); begin
  if (s->>'answers')::int <> 1 or (s->>'care')::int < 2 or (s->>'games')::int <> 1 or (s->>'guests')::int < 1 then raise exception 'FAIL stats %', s; end if; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000d';
do $$ begin begin perform public.room_stats((select v from t where k='room')::uuid); raise exception 'FAIL stranger stats';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;
reset role;
-- ===== 0010 diary decorations
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000b';
insert into public.diary(room_id, mood, body, sticker, paper, doodle) values ((select v from t where k='room')::uuid, '🎄', '꾸민 일기', '🎄', 'lemon', 'data:image/png;base64,AAAA');
do $$ begin begin insert into public.diary(room_id, body, doodle) values ((select v from t where k='room')::uuid, 'x', '<svg onload=alert(1)>'); raise exception 'FAIL bad diary doodle';
  exception when check_violation then null; end; end $$;
reset role;
-- ===== 0011 room kinds: friends room holds 4 residents, the 5th is refused; unknown kinds refused
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
insert into t values ('friends', (public.create_room('친구들 방', 'friends')).id);
do $$ declare r public.rooms; begin
  select * into r from public.rooms where id = (select v from t where k='friends')::uuid;
  if r.kind <> 'friends' or r.max_residents <> 4 then raise exception 'FAIL friends room %/%', r.kind, r.max_residents; end if;
  begin perform public.create_room('x', 'club'); raise exception 'FAIL club creatable';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;
reset role;
insert into t values ('fcode', (select partner_code from public.rooms where id = (select v from t where k='friends')::uuid));
insert into auth.users(id) values ('00000000-0000-0000-0000-0000000000f1'),('00000000-0000-0000-0000-0000000000f2'),('00000000-0000-0000-0000-0000000000f3'),('00000000-0000-0000-0000-0000000000f4');
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f1'; select public.join_with_code((select v from t where k='fcode'));
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f2'; select public.join_with_code((select v from t where k='fcode'));
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f3'; select public.join_with_code((select v from t where k='fcode'));
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f4';
do $$ begin begin perform public.join_with_code((select v from t where k='fcode')); raise exception 'FAIL 5th friend resident';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;
reset role;
do $$ begin if (select count(*) from public.room_members where room_id = (select v from t where k='friends')::uuid and role = 'resident') <> 4 then raise exception 'FAIL friends count'; end if; end $$;
-- ===== 0012 theme furniture: buy with coins, then it can be placed; unbought can't
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f1';
select public.buy_item('furniture:rose_bed');
update public.rooms set layout = '[["rose_bed",2,2]]' where id = (select v from t where k='friends')::uuid;
do $$ begin begin update public.rooms set layout = '[["midnight_sofa",2,2]]' where id = (select v from t where k='friends')::uuid; raise exception 'FAIL placed unbought theme sofa';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;
reset role;
-- ===== 0014 wallpaper / floor
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f1';
select public.set_room_deco((select v from t where k='friends')::uuid, 'wp_peach', 'fl_wood');   -- starters are free
do $$ begin begin perform public.set_room_deco((select v from t where k='friends')::uuid, 'wp_night', null); raise exception 'FAIL unowned wallpaper';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;
select public.buy_item('wall:wp_night'); select public.buy_item('floor:fl_carpet');
select public.set_room_deco((select v from t where k='friends')::uuid, 'wp_night', 'fl_carpet');
do $$ begin if (select wall||'/'||floor from public.rooms where id = (select v from t where k='friends')::uuid) <> 'wp_night/fl_carpet' then raise exception 'FAIL deco not applied'; end if;
  begin update public.rooms set wall = 'wp_rose' where id = (select v from t where k='friends')::uuid; raise exception 'FAIL direct wall update';
  exception when insufficient_privilege then null; end; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';   -- visiting friend
do $$ begin begin perform public.set_room_deco((select v from t where k='room')::uuid, 'wp_peach', null); raise exception 'FAIL friend changed wallpaper';
  exception when raise_exception then if sqlerrm like 'FAIL%' then raise; end if; end; end $$;
reset role;
-- ===== 0015 decor (painted mats + tags)
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f1';
update public.rooms set decor = '{"m":{"carpet":[[3,4],[4,4]]},"t":[["🎮 놀이방",10,8]]}' where id = (select v from t where k='friends')::uuid;
do $$ begin if (select decor->'t'->0->>0 from public.rooms where id = (select v from t where k='friends')::uuid) <> '🎮 놀이방' then raise exception 'FAIL decor save'; end if;
  begin update public.rooms set decor = jsonb_build_object('t', (select jsonb_agg(jsonb_build_array('x',1,1)) from generate_series(1,13))) where id = (select v from t where k='friends')::uuid; raise exception 'FAIL 13 tags';
  exception when check_violation then null; end; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-00000000000c';
update public.rooms set decor = '{"t":[]}' where id = (select v from t where k='room')::uuid;   -- friend → RLS 0 rows
reset role;
do $$ begin if (select decor from public.rooms where id = (select v from t where k='room')::uuid) is not distinct from '{"t":[]}'::jsonb then raise exception 'FAIL friend edited decor'; end if; end $$;
-- ===== 0016 empty rooms: re-apply the reset and check; a new room starts empty
update public.rooms set layout = '[]'::jsonb, decor = '{"m":{},"t":[]}'::jsonb, wall = 'wp_peach', floor = 'fl_wood';
do $$ begin if exists(select 1 from public.rooms where layout <> '[]'::jsonb or decor <> '{"m":{},"t":[]}'::jsonb or wall <> 'wp_peach') then raise exception 'FAIL rooms not reset'; end if; end $$;
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000f2';
do $$ declare r public.rooms; begin r := public.create_room('새 방', 'couple'); if r.layout <> '[]'::jsonb or r.decor <> '{"m":{},"t":[]}'::jsonb then raise exception 'FAIL new room not empty'; end if; end $$;
reset role;
select 'ALL LIVE TESTS PASSED' as result,
  (select skin from public.rooms limit 1) as skin,
  (select coins from public.profiles where id='00000000-0000-0000-0000-00000000000a') as myungji_coins;
