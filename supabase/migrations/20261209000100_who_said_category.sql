-- تصنيف جديد: «من القائل؟» — أقوال وردت في القرآن الكريم تُنسب إلى قائليها.
insert into public.categories (id, slug, name_ar) values
  (7, 'who_said', 'من القائل؟')
on conflict (id) do nothing;
