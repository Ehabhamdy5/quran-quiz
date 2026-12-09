-- لدالة claim-account: هل البريد مستخدم في حساب آخر؟ لمفتاح الخدمة وحده، فلا يكشف للاعبين وجود حسابات.
create function public.email_taken(p_email text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from auth.users where lower(email) = lower(trim(p_email)))
$$;

revoke all on function public.email_taken(text) from public, anon, authenticated;
grant execute on function public.email_taken(text) to service_role;
