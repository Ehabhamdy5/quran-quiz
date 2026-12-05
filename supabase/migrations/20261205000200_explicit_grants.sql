-- المشاريع الجديدة في Supabase لم تعد تمنح الأدوار anon و authenticated و service_role
-- صلاحيات تلقائية على جداول المخطط public ودواله؛ فظهر «permission denied for table questions».
-- نمنحها صراحةً كما كانت تُمنح افتراضيًا، والحماية الفعلية باقية في سياسات RLS.
-- في المشاريع القديمة والبيئة المحلية هذه المنح موجودة أصلًا، فلا تغيّر شيئًا.

grant usage on schema public to anon, authenticated, service_role;

grant all on all tables in schema public to anon, authenticated, service_role;
grant all on all sequences in schema public to anon, authenticated, service_role;
grant execute on all functions in schema public to anon, authenticated, service_role;

alter default privileges in schema public grant all on tables to anon, authenticated, service_role;
alter default privileges in schema public grant all on sequences to anon, authenticated, service_role;
alter default privileges in schema public grant execute on functions to anon, authenticated, service_role;

-- إعادة القيود التي وضعتها الترحيلات السابقة، لأن المنح العامة أعلاه تشملها.
revoke execute on function public.record_link_check(uuid, boolean, text) from public, anon, authenticated;
revoke execute on function public.set_user_role(uuid, public.user_role) from public, anon;
revoke execute on function public.require_player(), public.owned_round(uuid), public.media_json(uuid, public.media_placement),
  public.clip_seconds(uuid) from public, anon, authenticated;
revoke execute on function public.register_player(text), public.start_round(smallint), public.show_question(uuid, smallint),
  public.answer_question(uuid, smallint, jsonb), public.finish_round(uuid), public.leaderboard(text, smallint, integer),
  public.report_question(uuid, text), public.question_stats(uuid) from public, anon;
