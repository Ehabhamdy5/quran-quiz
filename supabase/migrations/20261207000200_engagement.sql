-- المرحلة الثانية من تطوير اللعبة: تحدي اليوم، وسلسلة الأيام، والشارات، وتحدي صديق، ودفتر الفوائد، والملف الشخصي.
-- اليوم يُحسب بتوقيت مكة كما في لوحة الأسبوع.

-- ١) الأعمدة الجديدة
alter table public.players
  add column day_streak integer not null default 0,
  add column best_day_streak integer not null default 0,
  add column last_play_day date;

alter table public.rounds
  add column kind text not null default 'normal' check (kind in ('normal', 'daily', 'challenge')),
  add column play_day date,
  add column challenge_of uuid references public.rounds (id) on delete set null;

-- جولة يومية واحدة لكل لاعب في اليوم، وتحدٍّ واحد لكل لاعب في كل جولة مصدر.
create unique index rounds_one_daily_idx on public.rounds (player_id, play_day) where kind = 'daily';
create unique index rounds_one_challenge_idx on public.rounds (player_id, challenge_of) where kind = 'challenge';

create table public.player_badges (
  player_id uuid not null references public.players (id) on delete cascade,
  badge text not null,
  earned_at timestamptz not null default now(),
  primary key (player_id, badge)
);
alter table public.player_badges enable row level security;
create policy player_badges_read_own on public.player_badges for select to authenticated using (player_id = auth.uid());

create function public.game_today() returns date
language sql stable as $$
  select (now() at time zone 'Asia/Riyadh')::date
$$;

-- قواعد إضافية (game_rule الأصلية ثابتة، فهذه منفصلة عنها).
create function public.engagement_rule(name text) returns integer
language sql immutable as $$
  select case name
    when 'daily_size' then 5        -- أسئلة تحدي اليوم
    when 'daily_multiplier' then 2  -- نقاط تحدي اليوم مضاعفة
    when 'master_correct' then 30   -- إجابات صحيحة في تصنيف لنيل شارة إتقانه
  end
$$;

-- السلسلة الفعلية: تنقطع إن مرّ يوم كامل بلا لعب.
create function public.effective_day_streak(p public.players) returns integer
language sql stable as $$
  select case when p.last_play_day >= public.game_today() - 1 then p.day_streak else 0 end
$$;

-- ٢) تحدي اليوم: الأسئلة نفسها لكل اللاعبين في اليوم الواحد.
create function public.start_daily_round() returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  p public.players := public.require_player();
  today date := public.game_today();
  r_id uuid;
  ids uuid[];
  n integer;
begin
  if exists (select 1 from public.rounds where player_id = p.id and kind = 'daily' and play_day = today) then
    raise exception 'خضت تحدي اليوم، عد غدًا لتحدٍّ جديد';
  end if;

  select array_agg(x.id) into ids from (
    select q.id from public.questions q
    where q.status = 'published' and q.difficulty in ('beginner', 'intermediate')
    order by md5(q.id::text || today::text)
    limit public.engagement_rule('daily_size')
  ) x;
  n := coalesce(array_length(ids, 1), 0);
  if n = 0 then
    raise exception 'لا توجد أسئلة منشورة بعد';
  end if;

  insert into public.rounds (player_id, category_id, level, question_count, kind, play_day)
  values (p.id, null, p.level, n, 'daily', today) returning id into r_id;
  insert into public.round_questions (round_id, position, question_id)
  select r_id, t.ord, t.id from unnest(ids) with ordinality as t(id, ord);

  return jsonb_build_object('round_id', r_id, 'question_count', n, 'level', p.level,
    'time_limit', public.game_rule('time_limit'), 'kind', 'daily');
end $$;

create function public.daily_status() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  p public.players := public.require_player();
  today date := public.game_today();
  r public.rounds;
begin
  select * into r from public.rounds where player_id = p.id and kind = 'daily' and play_day = today;
  return jsonb_build_object(
    'played', found and r.finished_at is not null,
    'in_progress', found and r.finished_at is null,
    'score', case when found and r.finished_at is not null then r.score end,
    'day_streak', public.effective_day_streak(p),
    'seconds_to_reset', greatest(0, extract(epoch from ((today + 1)::timestamp at time zone 'Asia/Riyadh') - now()))::integer
  );
end $$;

-- ٣) تحدي صديق: جولة بالأسئلة نفسها لجولة منتهية للاعب آخر.
create function public.challenge_info(p_source uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  src public.rounds;
  mine public.rounds;
begin
  select * into src from public.rounds where id = p_source and finished_at is not null;
  if not found then
    raise exception 'رابط التحدي غير صالح';
  end if;
  select * into mine from public.rounds where player_id = auth.uid() and challenge_of = src.id;
  return jsonb_build_object(
    'round_id', src.id,
    'name', (select display_name from public.players where id = src.player_id),
    'score', src.score,
    'correct', src.correct_count,
    'total', src.question_count,
    'category_id', src.category_id,
    'is_mine', src.player_id = auth.uid(),
    'played', mine.finished_at is not null,
    'my_score', mine.score
  );
end $$;

create function public.start_challenge(p_source uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  p public.players := public.require_player();
  src public.rounds;
  r_id uuid;
begin
  select * into src from public.rounds where id = p_source and finished_at is not null;
  if not found then
    raise exception 'رابط التحدي غير صالح';
  end if;
  if src.player_id = p.id then
    raise exception 'هذا تحديك أنت، أرسله لصديق';
  end if;
  if exists (select 1 from public.rounds where player_id = p.id and challenge_of = src.id) then
    raise exception 'خضت هذا التحدي من قبل';
  end if;

  insert into public.rounds (player_id, category_id, level, question_count, kind, challenge_of)
  values (p.id, src.category_id, p.level, src.question_count, 'challenge', src.id) returning id into r_id;
  insert into public.round_questions (round_id, position, question_id)
  select r_id, position, question_id from public.round_questions where round_id = src.id;

  return jsonb_build_object('round_id', r_id, 'question_count', src.question_count, 'level', p.level,
    'time_limit', public.game_rule('time_limit'), 'kind', 'challenge');
end $$;

-- ٤) إنهاء الجولة: المضاعفة اليومية، والترقية (للجولات العادية فقط)، وسلسلة الأيام، والشارات.
create or replace function public.finish_round(p_round uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
declare
  r public.rounds := public.owned_round(p_round);
  p public.players := public.require_player();
  today date := public.game_today();
  promoted public.difficulty;
  qualifying integer;
  streak integer;
  earned text[] := '{}';
  opp public.rounds;
begin
  if r.finished_at is null then
    update public.round_questions set answered_at = now(), is_correct = false, timed_out = true, points = 0
    where round_id = r.id and answered_at is null;
    update public.rounds set
      finished_at = now(),
      score = case when kind = 'daily' then score * public.engagement_rule('daily_multiplier') else score end
    where id = r.id returning * into r;

    if r.kind = 'normal' and p.level <> 'advanced' and r.level = p.level then
      select count(*) into qualifying from (
        select correct_count::numeric / question_count >= 0.8 as good
        from public.rounds
        where player_id = p.id and level = p.level and kind = 'normal' and finished_at is not null
        order by finished_at desc
        limit public.game_rule('promote_rounds')
      ) last where good;
      if qualifying = public.game_rule('promote_rounds') then
        promoted := case p.level when 'beginner' then 'intermediate'::public.difficulty else 'advanced'::public.difficulty end;
        update public.players set level = promoted where id = p.id;
      end if;
    end if;

    -- سلسلة الأيام: تزيد بأول جولة في يوم جديد متصل، وتبدأ من واحد بعد انقطاع.
    streak := case
      when p.last_play_day = today then p.day_streak
      when p.last_play_day = today - 1 then p.day_streak + 1
      else 1 end;
    update public.players set day_streak = streak, best_day_streak = greatest(best_day_streak, streak), last_play_day = today
    where id = p.id;

    with candidates(badge) as (
      select 'first_round'
      union all select 'perfect_round' where r.question_count >= 5 and r.correct_count = r.question_count
      union all select 'daily_player' where r.kind = 'daily'
      union all select 'challenger' where r.kind = 'challenge'
      union all select 'streak_3' where streak >= 3
      union all select 'streak_7' where streak >= 7
      union all select 'streak_30' where streak >= 30
      union all select 'rounds_10' where (select count(*) from public.rounds where player_id = p.id and finished_at is not null) >= 10
      union all select 'rounds_50' where (select count(*) from public.rounds where player_id = p.id and finished_at is not null) >= 50
      union all
      select 'master_' || q.category_id
      from public.round_questions x
      join public.rounds y on y.id = x.round_id
      join public.questions q on q.id = x.question_id
      where y.player_id = p.id and x.is_correct
        and q.category_id in (select q2.category_id from public.round_questions x2 join public.questions q2 on q2.id = x2.question_id
                              where x2.round_id = r.id)
      group by q.category_id
      having count(*) >= public.engagement_rule('master_correct')
    ), inserted as (
      insert into public.player_badges (player_id, badge)
      select distinct p.id, badge from candidates
      on conflict do nothing
      returning badge
    )
    select coalesce(array_agg(badge order by badge), '{}') into earned from inserted;
  else
    streak := public.effective_day_streak(p);
  end if;

  if r.kind = 'challenge' then
    select * into opp from public.rounds where id = r.challenge_of;
  end if;

  return jsonb_build_object(
    'round_id', r.id,
    'kind', r.kind,
    'score', r.score,
    'correct', r.correct_count,
    'total', r.question_count,
    'promoted_to', promoted,
    'day_streak', streak,
    'new_badges', to_jsonb(earned),
    'challenge', case when opp.id is null then null else jsonb_build_object(
      'name', (select display_name from public.players where id = opp.player_id),
      'score', opp.score, 'correct', opp.correct_count, 'total', opp.question_count) end
  );
end $$;

-- ٥) الملف الشخصي: إحصاءات اللاعب وتقدّمه نحو المستوى التالي وشاراته.
create function public.my_profile() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
  p public.players := public.require_player();
  progress integer;
begin
  -- الجولات الجيدة المتتالية الأخيرة في المستوى الحالي (حتى عدد الترقية).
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

-- ٦) دفتر الفوائد: الأسئلة التي أخطأ فيها اللاعب في آخر محاولة لها، بفائدتها ومصدرها.
create function public.my_notebook(p_limit integer default 50) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform public.require_player();
  return coalesce((
    select jsonb_agg(item order by seen desc) from (
      select jsonb_build_object(
        'question_id', q.id, 'prompt', q.prompt, 'type', q.type, 'options', q.options, 'correct_answer', q.correct_answer,
        'benefit', q.benefit, 'category_id', q.category_id,
        'source', jsonb_build_object('book', q.source_book, 'volume', q.source_volume, 'page', q.source_page),
        'seen_at', last.answered_at) as item, last.answered_at as seen
      from (
        select distinct on (x.question_id) x.question_id, x.is_correct, x.answered_at
        from public.round_questions x join public.rounds y on y.id = x.round_id
        where y.player_id = auth.uid() and x.answered_at is not null
        order by x.question_id, x.answered_at desc
      ) last
      join public.questions q on q.id = last.question_id
      where not last.is_correct and q.status = 'published'
      order by last.answered_at desc
      limit least(greatest(p_limit, 1), 200)
    ) rows
  ), '[]'::jsonb);
end $$;

-- الدوال الداخلية لا تُستدعى من العميل، ودوال اللعب للاعبين المسجّلين فقط.
revoke execute on function public.game_today(), public.engagement_rule(text), public.effective_day_streak(public.players)
  from public, anon, authenticated;
revoke execute on function public.start_daily_round(), public.daily_status(), public.challenge_info(uuid), public.start_challenge(uuid),
  public.my_profile(), public.my_notebook(integer) from public, anon;
grant execute on function public.start_daily_round(), public.daily_status(), public.challenge_info(uuid), public.start_challenge(uuid),
  public.my_profile(), public.my_notebook(integer) to authenticated;
