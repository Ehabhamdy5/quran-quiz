begin;
create extension if not exists pgtap with schema extensions;
-- عزل الاختبار عن أي أسئلة في القاعدة المحلية (يُتراجع عنه في آخره).
delete from public.questions;
select plan(27);

-- كاتب، ولاعبان مجهولان.
insert into auth.users (id, email, raw_app_meta_data) values ('00000000-0000-0000-0000-00000000000a', 'writer@test.local', '{"staff":true}');
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000f1', true),
  ('00000000-0000-0000-0000-0000000000f2', true);

-- ستة أسئلة منشورة للمبتدئ في التفسير، إجابتها كلها «أ».
insert into public.questions (id, prompt, type, category_id, difficulty, options, correct_answer, benefit, source_book, source_page, author_id)
select ('10000000-0000-0000-0000-00000000000' || i)::uuid, 'سؤال ' || i, 'mcq', 1, 'beginner', '["أ","ب","ج","د"]', '0',
       'فائدة ' || i, 'مصدر', '1', '00000000-0000-0000-0000-00000000000a'
from generate_series(1, 6) i;
select set_config('app.in_transition', 'on', true);
update public.questions set status = 'published';
select set_config('app.in_transition', 'off', true);

create function pg_temp.right_choice(shown jsonb) returns jsonb language sql as $$
  select to_jsonb(ord - 1) from jsonb_array_elements_text(shown -> 'options') with ordinality t(v, ord) where v = 'أ'
$$;
create function pg_temp.wrong_choice(shown jsonb) returns jsonb language sql as $$
  select to_jsonb(ord - 1) from jsonb_array_elements_text(shown -> 'options') with ordinality t(v, ord) where v = 'ب'
$$;
-- يجيب عن كل أسئلة الجولة: صحيحًا إلا في المواضع المذكورة.
create function pg_temp.play(round uuid, n integer, wrong integer[] default '{}') returns void language sql as $$
  select public.answer_question(round, i::smallint, case when i = any(wrong)
    then pg_temp.wrong_choice(public.show_question(round, i::smallint))
    else pg_temp.right_choice(public.show_question(round, i::smallint)) end)
  from generate_series(1, n) i
$$;

-- اللاعب الأول
set local role authenticated;
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f1","role":"authenticated"}';
select public.register_player('الأول');

-- ١) تحدي اليوم
select is((public.daily_status() ->> 'played')::boolean, false, 'the daily challenge is open at first');
create temp table d1 as select public.start_daily_round() as res;
select is((select (res ->> 'question_count')::int from d1), 5, 'the daily challenge has five questions');
select is((select res ->> 'kind' from d1), 'daily', 'the round is marked as daily');
select throws_ok($$ select public.start_daily_round() $$, 'P0001', 'خضت تحدي اليوم، عد غدًا لتحدٍّ جديد',
  'only one daily challenge a day');
select is((public.daily_status() ->> 'in_progress')::boolean, true, 'an unfinished daily round shows as in progress');
select pg_temp.play((select (res ->> 'round_id')::uuid from d1), 5);
create temp table f1 as select public.finish_round((select (res ->> 'round_id')::uuid from d1)) as res;
reset role;
create temp table raw_points as select sum(points)::int as pts from public.round_questions
  where round_id = (select (res ->> 'round_id')::uuid from d1);
grant select on raw_points to authenticated;
set local role authenticated;
select is((select (res ->> 'score')::int from f1), 2 * (select pts from raw_points), 'daily points are doubled');
select is((public.daily_status() ->> 'played')::boolean, true, 'after finishing, the daily challenge shows as played');
select ok((public.daily_status() ->> 'seconds_to_reset')::int between 1 and 86400, 'the reset countdown is within a day');

-- ٢) الشارات وسلسلة الأيام
select is((select res -> 'new_badges' from f1), '["daily_player", "first_round", "perfect_round"]'::jsonb,
  'a perfect first daily round earns three badges');
select is((select (res ->> 'day_streak')::int from f1), 1, 'the first day starts a streak of one');
select is(public.finish_round((select (res ->> 'round_id')::uuid from d1)) -> 'new_badges', '[]'::jsonb,
  'finishing again awards nothing new');

reset role;
-- كأن آخر لعب كان أمس وقبله يومان متصلان.
update public.players set day_streak = 2, best_day_streak = 2, last_play_day = public.game_today() - 1
where id = '00000000-0000-0000-0000-0000000000f1';
set local role authenticated;
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f1","role":"authenticated"}';
create temp table n1 as select (public.start_round(null) ->> 'round_id')::uuid as id;
select pg_temp.play((select id from n1), 6, '{2}');
-- كل الإجابات في معاملة الاختبار بالوقت نفسه؛ نؤخر هذه الجولة ليكون ترتيب المحاولات ثابتًا.
reset role;
update public.round_questions set answered_at = answered_at + interval '1 minute' where round_id = (select id from n1);
set local role authenticated;
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f1","role":"authenticated"}';
create temp table f2 as select public.finish_round((select id from n1)) as res;
select is((select (res ->> 'day_streak')::int from f2), 3, 'playing on the next day extends the streak');
select is((select res -> 'new_badges' from f2), '["streak_3"]'::jsonb, 'three days in a row earn the streak badge');

reset role;
update public.players set last_play_day = public.game_today() - 3 where id = '00000000-0000-0000-0000-0000000000f1';
set local role authenticated;
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f1","role":"authenticated"}';
select is((public.my_profile() ->> 'day_streak')::int, 0, 'a missed day breaks the streak');
select is((public.my_profile() ->> 'best_day_streak')::int, 3, 'the best streak is kept');

-- ٣) دفتر الفوائد والملف الشخصي
select is(jsonb_array_length(public.my_notebook()), 1, 'the notebook holds the one missed question');
reset role;
create temp table missed as select 'فائدة ' || right(question_id::text, 1) as benefit from public.round_questions
  where round_id = (select id from n1) and position = 2;
grant select on missed to authenticated;
set local role authenticated;
select is(public.my_notebook() -> 0 ->> 'benefit', (select benefit from missed), 'with its benefit');
select is((public.my_profile() ->> 'rounds')::int, 2, 'the profile counts finished rounds');
select is((public.my_profile() ->> 'correct')::int, 10, 'and correct answers');
select is(jsonb_array_length(public.my_profile() -> 'badges'), 4, 'and lists the badges');

-- ٤) تحدي صديق
select throws_ok(format('select public.start_challenge(%L)', (select id from n1)), 'P0001', 'هذا تحديك أنت، أرسله لصديق',
  'a player cannot take their own challenge');

set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f2","role":"authenticated"}';
select public.register_player('الثاني');
select is(public.challenge_info((select id from n1)) ->> 'name', 'الأول', 'the challenge shows who sent it');
create temp table c1 as select (public.start_challenge((select id from n1)) ->> 'round_id')::uuid as id;
select is((select array_agg(question_id order by position) from public.round_questions where round_id = (select id from c1)),
  (select array_agg(question_id order by position) from public.round_questions where round_id = (select id from n1)),
  'the friend gets the same questions in the same order');
select pg_temp.play((select id from c1), 6);
create temp table f3 as select public.finish_round((select id from c1)) as res;
select is((select res -> 'challenge' ->> 'name' from f3), 'الأول', 'the result compares with the sender');
select is((select (res -> 'challenge' ->> 'correct')::int from f3), 5, 'including the sender''s correct answers');
select ok((select res -> 'new_badges' from f3) ? 'challenger', 'finishing a challenge earns its badge');
select throws_ok(format('select public.start_challenge(%L)', (select id from n1)), 'P0001', 'خضت هذا التحدي من قبل',
  'a challenge is taken once');

select * from finish();
rollback;
