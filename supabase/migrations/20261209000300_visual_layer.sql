-- الطبقة البصرية وتجربة اللعب (تقرير 9 ديسمبر):
-- ١) الجولة تمتلئ إلى عشرة أسئلة: مستوى اللاعب أولًا ثم الأقرب إليه، فلا يبدو تصنيف فارغًا لأن أسئلته من مستوى آخر.
-- ٢) السؤال يعيد تصنيفه وسورته وآيته (لشارة التصنيف وإطار الآية).
-- ٣) إحصاء التصنيفات للرئيسية: المتاح، وما أتقنه اللاعب.
-- ٤) «أضف إلى دفتري» لفائدة أي سؤال، لا الخطأ وحده.
-- ٥) إخفاء حسابات التجربة من لوحة المتصدرين بيد المدير.
-- ٦) الملف الشخصي يعيد الإجابات الصحيحة لكل تصنيف لتقدّم شارات الإتقان.

create or replace function public.difficulty_rank(d public.difficulty) returns integer
language sql immutable set search_path = public as $$
  select array_position(enum_range(null::public.difficulty), d)
$$;

create or replace function public.start_round(p_category smallint default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  p public.players := public.require_player();
  r_id uuid;
  ids uuid[];
  n integer;
begin
  if p_category is not null and not exists (select 1 from public.categories where id = p_category) then
    raise exception 'تصنيف غير معروف';
  end if;

  -- مستوى اللاعب أولًا، ثم الأقرب (الأسهل قبل الأصعب عند التساوي)، وما لم يره في آخر 30 يومًا قبل ما رآه.
  select array_agg(x.id) into ids from (
    select q.id
    from public.questions q
    where q.status = 'published'
      and (p_category is null or q.category_id = p_category)
    order by abs(public.difficulty_rank(q.difficulty) - public.difficulty_rank(p.level)),
      public.difficulty_rank(q.difficulty),
      exists (
        select 1 from public.round_questions rq join public.rounds r on r.id = rq.round_id
        where rq.question_id = q.id and r.player_id = p.id and r.started_at > now() - interval '30 days'
      ), random()
    limit public.game_rule('round_size')
  ) x;

  n := coalesce(array_length(ids, 1), 0);
  if n = 0 then
    raise exception 'لا توجد أسئلة منشورة بعد في هذا الاختيار';
  end if;

  insert into public.rounds (player_id, category_id, level, question_count)
  values (p.id, p_category, p.level, n) returning id into r_id;
  insert into public.round_questions (round_id, position, question_id)
  select r_id, t.ord, t.id from unnest(ids) with ordinality as t(id, ord);

  return jsonb_build_object('round_id', r_id, 'question_count', n, 'level', p.level, 'time_limit', public.game_rule('time_limit'));
end $$;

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
    'category_id', q.category_id,
    'surah', q.surah,
    'ayah', q.ayah,
    'options', opts,
    'media', public.media_json(q.id, 'question'),
    'time_limit', (select time_limit from public.players where id = r.player_id),
    'timer_delay', public.clip_seconds(q.id),
    'score', r.score
  );
end $$;

create function public.category_stats() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', c.id, 'name', c.name_ar, 'available', coalesce(a.n, 0), 'mastered', coalesce(m.n, 0)) order by c.id)
    from public.categories c
    left join (select category_id, count(*) as n from public.questions where status = 'published' group by category_id) a on a.category_id = c.id
    left join (
      select q.category_id, count(distinct q.id) as n
      from public.round_questions x join public.rounds y on y.id = x.round_id join public.questions q on q.id = x.question_id
      where y.player_id = auth.uid() and x.is_correct and q.status = 'published'
      group by q.category_id
    ) m on m.category_id = c.id
  ), '[]'::jsonb);
end $$;

create table public.saved_benefits (
  player_id uuid not null references public.players (id) on delete cascade,
  question_id uuid not null references public.questions (id) on delete cascade,
  saved_at timestamptz not null default now(),
  primary key (player_id, question_id)
);
alter table public.saved_benefits enable row level security;
revoke all on public.saved_benefits from public, anon, authenticated;

create function public.save_benefit(p_question uuid, p_saved boolean default true) returns boolean
language plpgsql security definer set search_path = public as $$
declare
  p public.players := public.require_player();
begin
  if p_saved then
    if not exists (select 1 from public.questions where id = p_question and status = 'published') then
      raise exception 'السؤال غير موجود';
    end if;
    insert into public.saved_benefits (player_id, question_id) values (p.id, p_question) on conflict do nothing;
  else
    delete from public.saved_benefits where player_id = p.id and question_id = p_question;
  end if;
  return p_saved;
end $$;

-- الدفتر: ما أخطأ فيه في آخر محاولة، وما حفظه بنفسه.
create or replace function public.my_notebook(p_limit integer default 50) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform public.require_player();
  return coalesce((
    select jsonb_agg(item order by seen desc) from (
      select jsonb_build_object(
        'question_id', q.id, 'prompt', q.prompt, 'type', q.type, 'options', q.options, 'correct_answer', q.correct_answer,
        'benefit', q.benefit, 'category_id', q.category_id,
        'source', jsonb_build_object('book', q.source_book, 'volume', q.source_volume, 'page', q.source_page),
        'saved', e.saved, 'seen_at', e.seen) as item, e.seen
      from (
        select question_id, max(seen) as seen, bool_or(saved) as saved from (
          select last.question_id, last.answered_at as seen, false as saved
          from (
            select distinct on (x.question_id) x.question_id, x.is_correct, x.answered_at
            from public.round_questions x join public.rounds y on y.id = x.round_id
            where y.player_id = auth.uid() and x.answered_at is not null
            order by x.question_id, x.answered_at desc
          ) last
          where not last.is_correct
          union all
          select s.question_id, s.saved_at, true from public.saved_benefits s where s.player_id = auth.uid()
        ) u group by question_id
      ) e
      join public.questions q on q.id = e.question_id
      where q.status = 'published'
      order by e.seen desc
      limit least(greatest(p_limit, 1), 200)
    ) rows
  ), '[]'::jsonb);
end $$;

alter table public.players add column hidden boolean not null default false;

create or replace function public.leaderboard(p_kind text default 'weekly', p_category smallint default null, p_limit integer default 50)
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
    -- الحساب المخفي لا يُرى إلا لصاحبه، ولا يزاحم غيره في الترتيب.
    select rank() over (order by t.pts desc) as rnk, pl.display_name as name, t.pts, t.player_id = auth.uid() as me,
           pl.avatar as av,
           case when pl.photo_status = 'approved' or pl.id = auth.uid() then pl.photo_path end as photo
    from totals t join public.players pl on pl.id = t.player_id
    where not pl.hidden or pl.id = auth.uid()
  )
  select rnk, name, pts, me, av, photo from ranked
  where rnk <= least(greatest(p_limit, 1), 100) or me
  order by rnk, name;
end $$;

create function public.admin_players(p_search text default null)
returns table (id uuid, display_name text, hidden boolean, rounds bigint, points bigint, last_played timestamptz)
language plpgsql stable security definer set search_path = public as $$
begin
  if public.my_role() is distinct from 'admin' then
    raise exception 'غير مسموح';
  end if;
  return query
  select p.id, p.display_name, p.hidden, count(r.id), coalesce(sum(r.score), 0)::bigint, max(r.finished_at)
  from public.players p left join public.rounds r on r.player_id = p.id and r.finished_at is not null
  where p_search is null or p.display_name ilike '%' || p_search || '%'
  group by p.id
  order by coalesce(sum(r.score), 0) desc
  limit 200;
end $$;

create function public.set_player_hidden(p_player uuid, p_hidden boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if public.my_role() is distinct from 'admin' then
    raise exception 'غير مسموح';
  end if;
  update public.players set hidden = p_hidden where id = p_player;
end $$;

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
    'correct_by_category', coalesce((select jsonb_object_agg(cat, n) from (
                    select q.category_id::text as cat, count(*) as n
                    from public.round_questions x join public.rounds y on y.id = x.round_id join public.questions q on q.id = x.question_id
                    where y.player_id = p.id and x.is_correct group by q.category_id) c), '{}'::jsonb),
    'master_needed', public.engagement_rule('master_correct'),
    'badges', coalesce((select jsonb_agg(jsonb_build_object('badge', badge, 'earned_at', earned_at) order by earned_at)
                        from public.player_badges where player_id = p.id), '[]'::jsonb)
  );
end $$;

revoke execute on function public.difficulty_rank(public.difficulty) from public, anon, authenticated;
revoke execute on function public.category_stats(), public.save_benefit(uuid, boolean), public.admin_players(text),
  public.set_player_hidden(uuid, boolean) from public, anon;
grant execute on function public.category_stats(), public.save_benefit(uuid, boolean), public.admin_players(text),
  public.set_player_hidden(uuid, boolean) to authenticated;
