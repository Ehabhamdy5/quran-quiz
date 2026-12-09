-- نشر الأسئلة المستوردة يوم 2026-12-09 لاستكمال الأقسام 2-6 إلى 100 سؤال، بطلب مالك المشروع.
-- يقتصر على ما استُورد في نافذة الاستيراد ولم يُنشر بعد، فلا يمس مسودات أخرى.
select set_config('app.in_transition', 'on', true);

update public.questions
set status = 'published',
    approved_at = coalesce(approved_at, now()),
    published_at = now()
where category_id in (2, 3, 4, 5, 6)
  and status in ('draft', 'in_review', 'approved')
  and created_at >= timestamptz '2026-12-09 19:00:00+00'
  and created_at <  timestamptz '2026-12-09 21:30:00+00';

select set_config('app.in_transition', 'off', true);
