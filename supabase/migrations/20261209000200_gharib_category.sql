-- تصنيف جديد: «غريب القرآن» — معاني الكلمات الغريبة كما في برنامج د. عبدالرحمن الشهري،
-- ويظهر بعد الإجابة مقطع الحلقة التي تشرح الكلمة.
insert into public.categories (id, slug, name_ar) values
  (8, 'gharib', 'غريب القرآن')
on conflict (id) do nothing;
