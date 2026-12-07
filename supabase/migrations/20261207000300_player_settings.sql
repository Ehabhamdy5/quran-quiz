-- إعدادات المتسابق المحفوظة في حسابه: وقت السؤال، والصورة الجاهزة، والصورة المرفوعة بعد مراجعتها.
-- (المظهر وحجم الخط يُحفظان على جهاز اللاعب فقط.)

alter table public.players
  add column time_limit smallint not null default 20 check (time_limit in (15, 20, 30)),
  add column avatar text check (avatar ~ '^p([1-9]|1[0-2])$'),
  add column photo_path text,
  add column photo_status text check (photo_status in ('pending', 'approved', 'rejected')),
  add column photo_updated_at timestamptz;

-- ١) عرض السؤال بوقت اللاعب نفسه.
create or replace function public.show_question(p_round uuid, p_position smallint) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  r public.rounds := public.owned_round(p_round);
  rq public.round_questions;
  q public.questions;
  next_pos smallint;
  opts jsonb;
begin
  if r.finished_at is not null then
    raise exception 'انتهت هذه الجولة';
  end if;
  select min(position) into next_pos from public.round_questions where round_id = r.id and answered_at is null;
  if next_pos is null or p_position <> next_pos then
    raise exception 'أجب عن السؤال الحالي أولًا';
  end if;

  select * into q from public.questions
  where id = (select question_id from public.round_questions where round_id = r.id and position = p_position);

  update public.round_questions set
    shown_at = coalesce(shown_at, now()),
    option_order = coalesce(option_order, case when q.options is not null and jsonb_typeof(q.options) = 'array' then
      (select array_agg(i::smallint order by random()) from generate_series(0, jsonb_array_length(q.options) - 1) i) end)
  where round_id = r.id and position = p_position returning * into rq;

  opts := case when rq.option_order is null then q.options
    else (select jsonb_agg(q.options -> o.i order by o.k) from unnest(rq.option_order) with ordinality as o(i, k)) end;

  return jsonb_build_object(
    'position', rq.position,
    'question_count', r.question_count,
    'question_id', q.id,
    'type', q.type,
    'prompt', q.prompt,
    'options', opts,
    'media', public.media_json(q.id, 'question'),
    'time_limit', (select time_limit from public.players where id = r.player_id),
    'timer_delay', public.clip_seconds(q.id),
    'score', r.score
  );
end $$;

-- ٢) الإجابة: المهلة بوقت اللاعب، ومكافأة السرعة دائمًا على أساس الوقت القياسي (20 ثانية)،
-- فالوقت الأطول يمنح فرصة للتفكير لا نقاطًا إضافية.
create or replace function public.answer_question(p_round uuid, p_position smallint, p_answer jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  r public.rounds := public.owned_round(p_round);
  rq public.round_questions;
  q public.questions;
  elapsed numeric;
  standard integer := public.game_rule('time_limit');
  limit_s integer := (select time_limit from public.players where id = r.player_id);
  late boolean;
  correct boolean;
  streak integer := 0;
  pts integer := 0;
  base integer;
begin
  if r.finished_at is not null then
    raise exception 'انتهت هذه الجولة';
  end if;
  select * into rq from public.round_questions where round_id = r.id and position = p_position for update;
  if not found or rq.shown_at is null then
    raise exception 'لم يُعرض هذا السؤال بعد';
  end if;
  if rq.answered_at is not null then
    raise exception 'أُجيب عن هذا السؤال من قبل';
  end if;
  select * into q from public.questions where id = rq.question_id;

  elapsed := greatest(0, extract(epoch from now() - rq.shown_at) - public.clip_seconds(q.id));
  late := elapsed > coalesce(limit_s, standard) + public.game_rule('grace');

  correct := not late and p_answer is not null and case
    when q.type = 'ordering' then p_answer = q.options
    when q.type in ('mcq', 'visual') then
      jsonb_typeof(p_answer) = 'number'
      and (p_answer #>> '{}')::numeric between 0 and coalesce(array_length(rq.option_order, 1), 0) - 1
      and to_jsonb(rq.option_order[(p_answer #>> '{}')::integer + 1]) = q.correct_answer
    else p_answer = q.correct_answer
  end;

  if correct then
    select count(*) + 1 into streak from public.round_questions x
    where x.round_id = r.id and x.position < p_position
      and x.position > coalesce((select max(y.position) from public.round_questions y
                                 where y.round_id = r.id and y.position < p_position and y.is_correct is not true), 0);
    base := public.base_points(q.difficulty);
    pts := base
      + floor(base * 0.5 * greatest(0, standard - elapsed) / standard)::integer
      + case when streak >= public.game_rule('streak_from') then public.game_rule('streak_bonus') else 0 end;
  end if;

  update public.round_questions set answered_at = now(), answer = p_answer, is_correct = correct,
    timed_out = late or p_answer is null, points = pts
  where round_id = r.id and position = p_position;
  update public.rounds set score = score + pts, correct_count = correct_count + case when correct then 1 else 0 end
  where id = r.id returning * into r;

  return jsonb_build_object(
    'is_correct', correct,
    'timed_out', late or p_answer is null,
    'points', pts,
    'streak', streak,
    'score', r.score,
    'correct_answer', case when rq.option_order is not null and q.type in ('mcq', 'visual')
      then to_jsonb(array_position(rq.option_order, (q.correct_answer #>> '{}')::smallint) - 1)
      else q.correct_answer end,
    'options', case when rq.option_order is null or q.type not in ('mcq', 'visual') then q.options
      else (select jsonb_agg(q.options -> o.i order by o.k) from unnest(rq.option_order) with ordinality as o(i, k)) end,
    'benefit', q.benefit,
    'source', jsonb_build_object('book', q.source_book, 'volume', q.source_volume, 'page', q.source_page),
    'media', public.media_json(q.id, 'answer'),
    'is_last', p_position = r.question_count
  );
end $$;

-- ٣) حفظ الإعدادات.
create function public.update_player_settings(p_time_limit smallint default null, p_avatar text default null, p_clear_avatar boolean default false)
returns public.players
language plpgsql security definer set search_path = public as $$
declare p public.players := public.require_player();
begin
  if p_time_limit is not null and p_time_limit not in (15, 20, 30) then
    raise exception 'وقت السؤال 15 أو 20 أو 30 ثانية';
  end if;
  if p_avatar is not null and p_avatar !~ '^p([1-9]|1[0-2])$' then
    raise exception 'صورة غير معروفة';
  end if;
  update public.players set
    time_limit = coalesce(p_time_limit, time_limit),
    avatar = case when p_clear_avatar then null else coalesce(p_avatar, avatar) end
  where id = p.id returning * into p;
  return p;
end $$;

-- ٤) الصورة المرفوعة: تُحفظ في مجلد اللاعب، وتنتظر المراجعة قبل ظهورها في اللوحات.
create function public.set_player_photo(p_path text) returns public.players
language plpgsql security definer set search_path = public as $$
declare p public.players := public.require_player();
begin
  if p_path is null or p_path !~ ('^' || p.id::text || '/[A-Za-z0-9_-]+\.(png|jpg|jpeg|webp)$') then
    raise exception 'مسار الصورة غير صالح';
  end if;
  update public.players set photo_path = p_path, photo_status = 'pending', photo_updated_at = now()
  where id = p.id returning * into p;
  return p;
end $$;

create function public.clear_player_photo() returns public.players
language plpgsql security definer set search_path = public as $$
declare p public.players := public.require_player();
begin
  update public.players set photo_path = null, photo_status = null, photo_updated_at = now()
  where id = p.id returning * into p;
  return p;
end $$;

-- مراجعة الصور: للمدير والمراجع العلمي.
create function public.pending_player_photos() returns table (player_id uuid, display_name text, photo_path text, uploaded_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
begin
  if public.my_role() is null or public.my_role() = 'writer' then
    raise exception 'غير مسموح';
  end if;
  return query
  select p.id, p.display_name, p.photo_path, p.photo_updated_at from public.players p
  where p.photo_status = 'pending' order by p.photo_updated_at;
end $$;

create function public.review_player_photo(p_player uuid, p_approve boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if public.my_role() is null or public.my_role() = 'writer' then
    raise exception 'غير مسموح';
  end if;
  update public.players set photo_status = case when p_approve then 'approved' else 'rejected' end
  where id = p_player and photo_status = 'pending';
  if not found then
    raise exception 'لا توجد صورة بانتظار المراجعة لهذا اللاعب';
  end if;
end $$;

-- ٥) لوحة المتصدرين تعيد الصورة: المرفوعة إن قُبلت (أو للاعب نفسه)، وإلا الجاهزة.
drop function public.leaderboard(text, smallint, integer);
create function public.leaderboard(p_kind text default 'weekly', p_category smallint default null, p_limit integer default 50)
returns table (rank bigint, display_name text, points bigint, is_me boolean, avatar text, photo_path text)
language plpgsql stable security definer set search_path = public as $$
begin
  if p_kind not in ('weekly', 'all_time') then
    raise exception 'نوع لوحة غير معروف';
  end if;
  return query
  with totals as (
    select r.player_id, sum(r.score)::bigint as pts
    from public.rounds r
    where r.finished_at is not null
      and (p_kind = 'all_time' or r.finished_at >= public.week_start())
      and (p_category is null or r.category_id = p_category)
    group by r.player_id
    having sum(r.score) > 0
  ), ranked as (
    select rank() over (order by t.pts desc) as rnk, pl.display_name as name, t.pts, t.player_id = auth.uid() as me,
           pl.avatar as av,
           case when pl.photo_status = 'approved' or pl.id = auth.uid() then pl.photo_path end as photo
    from totals t join public.players pl on pl.id = t.player_id
  )
  select rnk, name, pts, me, av, photo from ranked
  where rnk <= least(greatest(p_limit, 1), 100) or me
  order by rnk, name;
end $$;

-- ٦) الملف الشخصي يعيد الإعدادات أيضًا.
create or replace function public.my_profile() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  p public.players := public.require_player();
  progress integer;
begin
  select coalesce(min(rn) filter (where not good) - 1, count(*))::integer into progress from (
    select correct_count::numeric / question_count >= 0.8 as good, row_number() over (order by finished_at desc) as rn
    from public.rounds
    where player_id = p.id and level = p.level and kind = 'normal' and finished_at is not null
    order by finished_at desc
    limit public.game_rule('promote_rounds')
  ) last;

  return jsonb_build_object(
    'name', p.display_name,
    'level', p.level,
    'time_limit', p.time_limit,
    'avatar', p.avatar,
    'photo_path', p.photo_path,
    'photo_status', p.photo_status,
    'promote_progress', case when p.level = 'advanced' then null else progress end,
    'promote_needed', public.game_rule('promote_rounds'),
    'day_streak', public.effective_day_streak(p),
    'best_day_streak', p.best_day_streak,
    'rounds', (select count(*) from public.rounds where player_id = p.id and finished_at is not null),
    'best_score', (select max(score) from public.rounds where player_id = p.id and finished_at is not null and kind = 'normal'),
    'answered', (select count(*) from public.round_questions x join public.rounds y on y.id = x.round_id
                 where y.player_id = p.id and x.answer is not null),
    'correct', (select count(*) from public.round_questions x join public.rounds y on y.id = x.round_id
                where y.player_id = p.id and x.is_correct),
    'avg_seconds', (select round(avg(extract(epoch from x.answered_at - x.shown_at))::numeric, 1)
                    from public.round_questions x join public.rounds y on y.id = x.round_id
                    where y.player_id = p.id and x.is_correct),
    'badges', coalesce((select jsonb_agg(jsonb_build_object('badge', badge, 'earned_at', earned_at) order by earned_at)
                        from public.player_badges where player_id = p.id), '[]'::jsonb)
  );
end $$;

revoke execute on function public.update_player_settings(smallint, text, boolean), public.set_player_photo(text),
  public.clear_player_photo(), public.pending_player_photos(), public.review_player_photo(uuid, boolean),
  public.leaderboard(text, smallint, integer) from public, anon;
grant execute on function public.update_player_settings(smallint, text, boolean), public.set_player_photo(text),
  public.clear_player_photo(), public.pending_player_photos(), public.review_player_photo(uuid, boolean),
  public.leaderboard(text, smallint, integer) to authenticated;

-- ٧) حاوية الصور: عامة القراءة (الملف باسم عشوائي، ولا يظهر في اللوحات قبل القبول)،
-- ويكتب كل لاعب في مجلده فقط، بحد نصف ميجابايت وصيغ الصور فقط.
-- (تُتخطى حيث لا توجد خدمة التخزين، كما في بيئة الاختبار.)
do $$
begin
  if to_regclass('storage.buckets') is null then
    return;
  end if;
  insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  values ('avatars', 'avatars', true, 524288, array['image/png', 'image/jpeg', 'image/webp'])
  on conflict (id) do update set public = true, file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

  execute $p$create policy avatars_insert_own on storage.objects for insert to authenticated
    with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text)$p$;
  execute $p$create policy avatars_update_own on storage.objects for update to authenticated
    using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text)$p$;
  execute $p$create policy avatars_delete_own on storage.objects for delete to authenticated
    using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text)$p$;
end $$;
