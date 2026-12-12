begin;
create extension if not exists pgtap with schema extensions;
select plan(8);

-- s1: لعب آخر مرة قبل 400 يوم. s2: لعب قبل 10 أيام. s3: سجّل قبل 400 يوم ولم يلعب. s4: سجّل قبل 10 أيام ولم يلعب.
-- s5: فتح التطبيق مجهولًا قبل 400 يوم ولم يسجّل اسمًا. s6: مثله قبل 10 أيام. فريق: حساب كاتب قديم.
insert into auth.users (id, is_anonymous, created_at) values
  ('00000000-0000-0000-0000-0000000000d1', true, now() - interval '800 days'),
  ('00000000-0000-0000-0000-0000000000d2', true, now() - interval '800 days'),
  ('00000000-0000-0000-0000-0000000000d3', true, now() - interval '400 days'),
  ('00000000-0000-0000-0000-0000000000d4', true, now() - interval '10 days'),
  ('00000000-0000-0000-0000-0000000000d5', true, now() - interval '400 days'),
  ('00000000-0000-0000-0000-0000000000d6', true, now() - interval '10 days');
insert into auth.users (id, email, raw_app_meta_data, created_at)
values ('00000000-0000-0000-0000-0000000000da', 'old-writer@test.local', '{"staff":true}', now() - interval '800 days');

insert into public.players (id, display_name, created_at) values
  ('00000000-0000-0000-0000-0000000000d1', 'لاعب قديم', now() - interval '800 days'),
  ('00000000-0000-0000-0000-0000000000d2', 'لاعب نشط', now() - interval '800 days'),
  ('00000000-0000-0000-0000-0000000000d3', 'لم يلعب قديمًا', now() - interval '400 days'),
  ('00000000-0000-0000-0000-0000000000d4', 'لم يلعب حديثًا', now() - interval '10 days'),
  ('00000000-0000-0000-0000-0000000000da', 'كاتب يلعب', now() - interval '800 days');

insert into public.rounds (player_id, level, question_count, started_at, finished_at) values
  ('00000000-0000-0000-0000-0000000000d1', 'beginner', 10, now() - interval '700 days', now() - interval '700 days'),
  ('00000000-0000-0000-0000-0000000000d1', 'beginner', 10, now() - interval '400 days', now() - interval '400 days'),
  ('00000000-0000-0000-0000-0000000000d2', 'beginner', 10, now() - interval '700 days', now() - interval '700 days'),
  ('00000000-0000-0000-0000-0000000000d2', 'beginner', 10, now() - interval '10 days', now() - interval '10 days');
insert into public.player_badges (player_id, badge) values ('00000000-0000-0000-0000-0000000000d1', 'first_round');

select is(
  (select array_agg(player_id order by player_id) from public.inactive_players()),
  array['00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000d3', '00000000-0000-0000-0000-0000000000d5']::uuid[],
  'يُحذف آليًّا من مرّت سنة على آخر جولة له أو على تسجيله، والحساب المجهول القديم بلا اسم'
);
select ok(
  not exists (select 1 from public.inactive_players() where player_id = '00000000-0000-0000-0000-0000000000da'),
  'حسابات فريق المحتوى لا تُحذف آليًّا ولو كانت قديمة'
);
select is(
  (select last_active from public.inactive_players() where player_id = '00000000-0000-0000-0000-0000000000d1')::date,
  (now() - interval '400 days')::date,
  'آخر نشاط هو آخر جولة لا أولها'
);
select is((select count(*)::integer from public.inactive_players(1)), 1, 'الدفعة الواحدة محدودة بالعدد المطلوب');

select ok(
  not has_function_privilege('anon', 'public.inactive_players(integer)', 'execute')
  and not has_function_privilege('authenticated', 'public.inactive_players(integer)', 'execute'),
  'اللاعبون لا يرون قائمة الحسابات الخاملة'
);
select ok(has_function_privilege('service_role', 'public.inactive_players(integer)', 'execute'), 'مفتاح الخدمة يقرأ القائمة');

-- حذف الحساب يحذف بالتتابع كل ما يخص اللاعب.
delete from auth.users where id = '00000000-0000-0000-0000-0000000000d1';
select ok(
  not exists (select 1 from public.players where id = '00000000-0000-0000-0000-0000000000d1')
  and not exists (select 1 from public.rounds where player_id = '00000000-0000-0000-0000-0000000000d1')
  and not exists (select 1 from public.player_badges where player_id = '00000000-0000-0000-0000-0000000000d1'),
  'حذف الحساب يحذف اسم اللاعب وجولاته وشاراته'
);
select ok(
  exists (select 1 from public.rounds where player_id = '00000000-0000-0000-0000-0000000000d2'),
  'ولا يمس بيانات غيره'
);

select * from finish();
rollback;
