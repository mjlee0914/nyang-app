#!/bin/bash
# Spins up a throwaway Postgres, applies stubs + migration + seed, runs RLS tests.
set -e
D=$(mktemp -d); PGBIN=/usr/lib/postgresql/16/bin
$PGBIN/initdb -D $D -U postgres >/dev/null
$PGBIN/pg_ctl -D $D -o "-p 5499 -k $D -c listen_addresses=''" -l $D/log start >/dev/null
trap "$PGBIN/pg_ctl -D $D stop >/dev/null; rm -rf $D" EXIT
P="psql -h $D -p 5499 -U postgres -q -v ON_ERROR_STOP=1"
H=$(dirname "$0")
$P -f $H/stub_supabase.sql
$P -f $H/../migrations/0001_init.sql
$P -f $H/../seed.sql
$P -f $H/../migrations/0002_live.sql
$P -f $H/../migrations/0003_christmas2.sql
$P -f $H/../migrations/0004_xmas_sale_period.sql
$P -f $H/../migrations/0005_profile_bio_country.sql
$P -f $H/../migrations/0006_room_bgm.sql
$P -f $H/../migrations/0007_more_coins.sql
$P -f $H/../migrations/0008_welcome_coins.sql
$P -f $H/../migrations/0009_fun.sql
$P -f $H/../migrations/0010_diary_deco.sql
$P -f $H/../migrations/0011_room_kinds.sql
$P -f $H/../migrations/0012_theme_furniture.sql
$P -f $H/../migrations/0013_theme_costumes.sql
$P -f $H/../migrations/0014_room_deco.sql
$P -f $H/../migrations/0015_room_decor_paint.sql
$P -f $H/../migrations/0016_empty_rooms.sql
cat $H/rls_test.sql $H/live_test.sql > $D/all.sql
$P -f $D/all.sql
