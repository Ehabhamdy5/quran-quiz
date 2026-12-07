begin;
create extension if not exists pgtap with schema extensions;
delete from public.questions;
select plan(16);

insert into auth.users (id, email, raw_app_meta_data) values
  ('00000000-0000-0000-0000-00000000000a', 'writer@test.local', '{"staff":true}'),
  ('00000000-0000-0000-0000-00000000000b', 'reviewer@test.local', '{"staff":true}');
update public.profiles set role = 'reviewer' where id = '00000000-0000-0000-0000-00000000000b';
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000f1', true),
  ('00000000-0000-0000-0000-0000000000f2', true);

insert into public.questions (id, prompt, type, category_id, difficulty, options, correct_answer, benefit, source_book, source_page, author_id)
select ('10000000-0000-0000-0000-00000000000' || i)::uuid, 'سؤال ' || i, 'mcq', 1, 'beginner', '["أ","ب","ج","د"]', '0',
       'فائدة', 'مصدر', '1', '00000000-0000-0000-0000-00000000000a'
from generate_series(1, 3) i;
select set_config('app.in_transition', 'on', true);
update public.questions set status = 'published';
select set_config('app.in_transition', 'off', true);

create function pg_temp.right_choice(shown jsonb) returns jsonb language sql as $$
  select to_jsonb(ord - 1) from jsonb_array_elements_text(shown -> 'options') with ordinality t(v, ord) where v = 'أ'
$$;

set local role authenticated;
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f1","role":"authenticated"}';
select public.register_player('الأول');

-- ١) الإعدادات
select throws_ok($$ select public.update_player_settings(p_time_limit => 25::smallint) $$, 'P0001', 'وقت السؤال 15 أو 20 أو 30 ثانية',
  'only 15, 20 or 30 seconds');
select throws_ok($$ select public.update_player_settings(p_avatar => 'x') $$, 'P0001', 'صورة غير معروفة', 'only known avatars');
select is((public.update_player_settings(p_time_limit => 30::smallint, p_avatar => 'p7')).time_limit, 30::smallint,
  'a player picks 30 seconds');
select is((public.my_profile() ->> 'avatar'), 'p7', 'and a ready-made avatar');

-- ٢) وقت اللاعب في الجولة
create temp table r1 as select (public.start_round(null) ->> 'round_id')::uuid as id;
create temp table s1 as select public.show_question((select id from r1), 1::smallint) as q;
select is((select (q ->> 'time_limit')::int from s1), 30, 'the question uses the player''s time');
reset role;
update public.round_questions set shown_at = now() - interval '25 seconds' where round_id = (select id from r1) and position = 1;
set local role authenticated;
create temp table a1 as select public.answer_question((select id from r1), 1::smallint, pg_temp.right_choice((select q from s1))) as res;
select is((select res ->> 'is_correct' from a1), 'true', 'an answer after 25 seconds still counts with 30 seconds');
select is((select (res ->> 'points')::int from a1), 10, 'but earns no speed bonus beyond the standard 20 seconds');

-- ٣) الصورة المرفوعة
select throws_ok($$ select public.set_player_photo('someone-else/x.png') $$, 'P0001', 'مسار الصورة غير صالح',
  'a photo must be in the player''s own folder');
select is((public.set_player_photo('00000000-0000-0000-0000-0000000000f1/a1.png')).photo_status, 'pending',
  'an uploaded photo waits for review');
select public.answer_question((select id from r1), i::smallint, pg_temp.right_choice(public.show_question((select id from r1), i::smallint)))
from generate_series(2, 3) i;
select public.finish_round((select id from r1));
select is((select photo_path from public.leaderboard('weekly') where is_me), '00000000-0000-0000-0000-0000000000f1/a1.png',
  'the player sees their own pending photo');

set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f2","role":"authenticated"}';
select public.register_player('الثاني');
select is((select photo_path from public.leaderboard('weekly') where display_name = 'الأول'), null,
  'others do not see a photo before review');
select is((select avatar from public.leaderboard('weekly') where display_name = 'الأول'), 'p7', 'they see the ready-made avatar');
select throws_ok($$ select public.pending_player_photos() $$, 'P0001', 'غير مسموح', 'players cannot list photos for review');

-- ٤) المراجعة
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}';
select throws_ok($$ select public.pending_player_photos() $$, 'P0001', 'غير مسموح', 'writers cannot review photos');
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}';
select is((select count(*)::int from public.pending_player_photos()), 1, 'a reviewer sees the pending photo');
select public.review_player_photo('00000000-0000-0000-0000-0000000000f1', true);
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f2","role":"authenticated"}';
select is((select photo_path from public.leaderboard('weekly') where display_name = 'الأول'),
  '00000000-0000-0000-0000-0000000000f1/a1.png', 'after approval everyone sees the photo');

select * from finish();
rollback;
