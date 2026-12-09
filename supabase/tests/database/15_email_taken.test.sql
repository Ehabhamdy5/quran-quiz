begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

insert into auth.users (id, email) values ('00000000-0000-0000-0000-0000000000e1', 'Taken@Example.com');

select ok(public.email_taken(' taken@example.com '), 'البريد المسجّل يُعرف دون اعتبار لحالة الأحرف');
select ok(not public.email_taken('free@example.com'), 'البريد غير المسجّل متاح');
select ok(
  not has_function_privilege('anon', 'public.email_taken(text)', 'execute')
  and not has_function_privilege('authenticated', 'public.email_taken(text)', 'execute'),
  'اللاعبون لا يستطيعون فحص وجود البريد'
);

select * from finish();
rollback;
