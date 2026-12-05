-- تصنيفان جديدان: أسئلة الأحكام التي نزلت في القرآن، وأسئلة أسباب النزول.
insert into public.categories (id, slug, name_ar) values
  (5, 'rulings', 'الأحكام'),
  (6, 'asbab_nuzool', 'أسباب النزول')
on conflict (id) do nothing;
