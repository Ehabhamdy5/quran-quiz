import Link from 'next/link';
import { createClient } from '@/lib/supabase/server';
import { isQuestionStatus, type Role } from '@/lib/status';
import { BulkQuestionList, type ListRow } from '@/components/BulkQuestionList';

const LIMIT = 300;

export default async function QuestionsPage({
  searchParams,
}: {
  searchParams: Promise<{ status?: string; broken?: string; reported?: string; cat?: string }>;
}) {
  const { status, broken, reported, cat } = await searchParams;
  const catId = Number(cat) || null;
  const onlyBroken = broken === '1';
  const onlyReported = reported === '1';
  const supabase = await createClient();

  let query = supabase
    .from('questions')
    .select(
      `id, prompt, status, difficulty, origin, categories(name_ar), ${onlyBroken ? 'question_media!inner(broken_at)' : 'question_media(broken_at)'}${onlyReported ? ', question_reports!inner(resolved_at)' : ''}`,
    )
    .order('updated_at', { ascending: false })
    .limit(LIMIT);
  if (status && isQuestionStatus(status)) query = query.eq('status', status);
  if (catId) query = query.eq('category_id', catId);
  if (onlyBroken) query = query.not('question_media.broken_at', 'is', null);
  if (onlyReported) query = query.is('question_reports.resolved_at', null);

  const [{ data, error }, { data: categories }, { data: role }] = await Promise.all([
    query.returns<ListRow[]>(),
    supabase.from('categories').select('id, name_ar').order('id'),
    supabase.rpc('my_role'),
  ]);
  if (error) return <p className="text-red-700">{error.message}</p>;

  // روابط التصنيف تحفظ بقية التصفية (الحالة، المعطل، البلاغات).
  const hrefFor = (id: number | null) => {
    const p = new URLSearchParams();
    if (status) p.set('status', status);
    if (onlyBroken) p.set('broken', '1');
    if (onlyReported) p.set('reported', '1');
    if (id) p.set('cat', String(id));
    const q = p.toString();
    return q ? `/questions?${q}` : '/questions';
  };
  const chip = (on: boolean) =>
    `rounded-full border px-3 py-1 ${on ? 'border-brand-olive bg-brand-olive text-white' : 'hover:bg-gray-100'}`;

  return (
    <div className="space-y-3">
      <nav className="flex flex-wrap gap-2 text-sm" aria-label="التصنيف">
        <Link href={hrefFor(null)} className={chip(!catId)}>
          كل التصنيفات
        </Link>
        {(categories ?? []).map((c) => (
          <Link key={c.id} href={hrefFor(c.id)} className={chip(catId === c.id)}>
            {c.name_ar}
          </Link>
        ))}
      </nav>
      {onlyReported && (
        <p className="rounded border border-amber-200 bg-amber-50 p-3 text-sm text-amber-900">
          أسئلة عليها بلاغات من اللاعبين لم تُعالج بعد. يُوقف السؤال المنشور آليًا عند ثلاثة بلاغات.
        </p>
      )}
      {onlyBroken && (
        <p className="rounded border border-red-200 bg-red-50 p-3 text-sm text-red-900">
          أسئلة فيها رابط وسيط معطل. ما كان منها منشورًا أُوقف آليًا: أصلح الرابط ثم أرسل السؤال للمراجعة.
        </p>
      )}
      {!data || data.length === 0 ? (
        <p className="text-gray-600">لا توجد أسئلة في هذه القائمة.</p>
      ) : (
        <>
          <BulkQuestionList key={`${status}-${catId}-${broken}-${reported}`} rows={data} role={(role ?? 'writer') as Role} />
          {data.length === LIMIT && <p className="text-xs text-gray-600">تظهر أحدث {LIMIT} سؤال فقط؛ ضيّق التصفية لرؤية البقية.</p>}
        </>
      )}
    </div>
  );
}
