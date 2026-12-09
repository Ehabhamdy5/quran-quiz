begin;
create extension if not exists pgtap with schema extensions;
delete from public.questions;
select plan(15);

insert into auth.users (id, email, raw_app_meta_data) values
  ('00000000-0000-0000-0000-00000000000a', 'writer@test.local', '{"staff":true}'),
  ('00000000-0000-0000-0000-00000000000c', 'admin@test.local', '{"staff":true}');
update public.profiles set role = 'admin' where id = '00000000-0000-0000-0000-00000000000c';
insert into auth.users (id, is_anonymous) values
  ('00000000-0000-0000-0000-0000000000f1', true),
  ('00000000-0000-0000-0000-0000000000f2', true);

-- التصنيف 5: سؤالان للمبتدئ وثمانية متوسطة وثلاثة متقدمة؛ والتصنيف 6 لا أسئلة منشورة فيه.
insert into public.questions (id, prompt, type, category_id, difficulty, options, correct_answer, benefit, source_book, source_page,
                              surah, ayah, author_id)
select ('20000000-0000-0000-0000-0000000000' || lpad(i::text, 2, '0'))::uuid, 'سؤال ' || i, 'mcq', 5,
       (case when i <= 2 then 'beginner' when i <= 10 then 'intermediate' else 'advanced' end)::public.difficulty,
       '["أ","ب","ج","د"]', '0', 'فائدة ' || i, 'مصدر', '1', 2, i, '00000000-0000-0000-0000-00000000000a'
from generate_series(1, 13) i;
select set_config('app.in_transition', 'on', true);
update public.questions set status = 'published';
select set_config('app.in_transition', 'off', true);

set local role authenticated;
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f1","role":"authenticated"}';
select public.register_player('لاعب');

-- ١) الجولة تمتلئ بالأقرب لمستوى اللاعب
create temp table r1 as select public.start_round(5::smallint) as r;
reset role;
grant select on r1 to authenticated;
select is((select (r ->> 'question_count')::int from r1), 10, 'a beginner round fills to ten from nearby levels');
select is((select count(*)::int from public.round_questions rq join public.questions q on q.id = rq.question_id
           where rq.round_id = (select (r ->> 'round_id')::uuid from r1) and q.difficulty = 'advanced'), 0,
  'intermediate questions come before advanced ones');
select is((select count(*)::int from public.round_questions rq join public.questions q on q.id = rq.question_id
           where rq.round_id = (select (r ->> 'round_id')::uuid from r1) and q.difficulty = 'beginner'), 2,
  'every question at the player''s own level is used');
set local role authenticated;

-- ٢) السؤال يعيد تصنيفه وموضع آيته
create temp table s1 as select public.show_question((select (r ->> 'round_id')::uuid from r1), 1::smallint) as q;
select is((select (q ->> 'category_id')::int from s1), 5, 'the shown question carries its category');
select is((select (q ->> 'surah')::int from s1), 2, 'and its surah');
select ok((select (q ->> 'ayah') is not null from s1), 'and its ayah');

-- ٣) إحصاء التصنيفات
select is((select (e ->> 'available')::int from jsonb_array_elements(public.category_stats()) e where (e ->> 'id')::int = 5), 13,
  'stats count published questions per category');
select is((select (e ->> 'available')::int from jsonb_array_elements(public.category_stats()) e where (e ->> 'id')::int = 6), 0,
  'an empty category reports zero');
select public.answer_question((select (r ->> 'round_id')::uuid from r1), 1::smallint,
  (select to_jsonb(ord - 1) from jsonb_array_elements_text((select q -> 'options' from s1)) with ordinality t(v, ord) where v = 'أ'));
select is((select (e ->> 'mastered')::int from jsonb_array_elements(public.category_stats()) e where (e ->> 'id')::int = 5), 1,
  'a correct answer counts as mastered');

-- ٤) حفظ الفائدة في الدفتر
select is(public.save_benefit((select (q ->> 'question_id')::uuid from s1)), true, 'a player saves a benefit');
select is((select count(*)::int from jsonb_array_elements(public.my_notebook()) e where (e ->> 'saved')::boolean), 1,
  'the notebook includes a saved benefit even when answered correctly');
select public.save_benefit((select (q ->> 'question_id')::uuid from s1), false);
select is(jsonb_array_length(public.my_notebook()), 0, 'and drops it when unsaved');

-- ٥) إخفاء حسابات التجربة
select throws_ok($$ select public.set_player_hidden('00000000-0000-0000-0000-0000000000f1', true) $$, 'P0001', 'غير مسموح',
  'players cannot hide anyone');
reset role;
update public.rounds set finished_at = now(), score = 50 where player_id = '00000000-0000-0000-0000-0000000000f1';
set local role authenticated;
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-00000000000c","role":"authenticated"}';
select public.set_player_hidden('00000000-0000-0000-0000-0000000000f1', true);
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f2","role":"authenticated"}';
select public.register_player('آخر');
select is((select count(*)::int from public.leaderboard('weekly') where display_name = 'لاعب'), 0, 'a hidden player is off the board');
set local request.jwt.claims to '{"sub":"00000000-0000-0000-0000-0000000000f1","role":"authenticated"}';
select is((select count(*)::int from public.leaderboard('weekly') where is_me), 1, 'but still sees their own row');

select * from finish();
rollback;
