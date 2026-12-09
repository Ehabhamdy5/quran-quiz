-- فيديوهات «غريب القرآن» تبدأ من الثانية العاشرة (بعد مقدمة البرنامج) لا من أولها.
update public.question_media m
set start_seconds = 10
from public.questions q
where q.id = m.question_id
  and q.category_id = 8
  and m.placement = 'answer'
  and m.kind = 'video'
  and m.start_seconds is null
  and (m.end_seconds is null or m.end_seconds > 10);
