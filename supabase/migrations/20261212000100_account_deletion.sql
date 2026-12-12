-- حذف بيانات اللاعب، كما تَعِد سياسة الخصوصية: بزر «احذف بياناتي» في التطبيق، وآليًّا بعد سنة كاملة دون أي جولة.
-- الحذف نفسه في دالتي delete-account و purge-inactive: تحذفان صور اللاعب من التخزين ثم حسابه من auth.users،
-- فيُحذف معه بالتتابع كل ما يخصه: اسمه ومستواه وجولاته وإجاباته وبلاغاته وشاراته وفوائده المحفوظة.
-- هذه الدالة تختار من يُحذف آليًّا فقط، وحسابات الفريق لا تدخل فيها أبدًا.

create function public.player_retention_days() returns integer
language sql immutable as $$
  select 365
$$;

-- آخر نشاط للاعب: آخر جولة بدأها، أو تسجيله إن لم يلعب قط.
-- ويدخل معهم الحساب المجهول الذي فُتح به التطبيق ولم يسجّل اسمًا، إن مرّت عليه السنة نفسها.
create function public.inactive_players(p_limit integer default 500)
returns table (player_id uuid, last_active timestamptz)
language sql stable security definer set search_path = '' as $$
  with candidates as (
    select p.id, coalesce(max(r.started_at), p.created_at) as last_active
    from public.players p
    left join public.rounds r on r.player_id = p.id
    group by p.id
    union all
    select u.id, u.created_at
    from auth.users u
    where u.is_anonymous and not exists (select 1 from public.players p where p.id = u.id)
  )
  select c.id, c.last_active
  from candidates c
  join auth.users u on u.id = c.id
  where c.last_active < now() - make_interval(days => public.player_retention_days())
    and coalesce(u.raw_app_meta_data ->> 'staff', '') <> 'true'
    and not exists (select 1 from public.profiles f where f.id = c.id)
  order by c.last_active
  limit least(greatest(coalesce(p_limit, 500), 1), 1000)
$$;

revoke all on function public.player_retention_days() from public, anon, authenticated;
revoke all on function public.inactive_players(integer) from public, anon, authenticated;
grant execute on function public.player_retention_days() to service_role;
grant execute on function public.inactive_players(integer) to service_role;
