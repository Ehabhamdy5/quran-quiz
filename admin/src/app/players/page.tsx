import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { setHidden } from './actions';

type Row = { id: string; display_name: string; hidden: boolean; rounds: number; points: number; last_played: string | null };

// إخفاء حسابات التجربة والأسماء غير اللائقة من لوحة المتصدرين؛ صاحب الحساب يبقى يرى نفسه.
export default async function PlayersPage({ searchParams }: { searchParams: Promise<{ q?: string }> }) {
  const { q } = await searchParams;
  const supabase = await createClient();
  const { data: role } = await supabase.rpc('my_role');
  if (role !== 'admin') redirect('/questions');
  const { data, error } = await supabase.rpc('admin_players', { p_search: q?.trim() || null });
  const rows = (data ?? []) as Row[];

  return (
    <div className="space-y-4">
      <h1 className="text-xl font-bold">اللاعبون</h1>
      <p className="text-sm text-brand-muted">
        أخفِ حسابات التجربة (مثل «تجربة» و«زائر») أو أي اسم غير لائق من لوحة المتصدرين. المخفي يستمر في اللعب ويرى ترتيبه لنفسه فقط، ولا
        يزاحم غيره.
      </p>
      <form className="flex gap-2">
        <input name="q" defaultValue={q ?? ''} placeholder="ابحث بالاسم" className="w-64 rounded border p-2" />
        <button className="rounded border border-gray-400 px-3 py-1.5 hover:bg-gray-100">بحث</button>
      </form>
      {error ? <p className="text-red-700">{error.message}</p> : null}
      <table className="w-full border-collapse bg-brand-paper text-sm">
        <thead>
          <tr className="border-b">
            <th className="p-2 text-start">الاسم</th>
            <th className="p-2 text-start">الجولات</th>
            <th className="p-2 text-start">النقاط</th>
            <th className="p-2 text-start">آخر لعب</th>
            <th className="p-2 text-start">في لوحة المتصدرين</th>
          </tr>
        </thead>
        <tbody>
          {rows.map((p) => (
            <tr key={p.id} className={`border-b ${p.hidden ? 'text-gray-400' : ''}`}>
              <td className="p-2 font-medium">{p.display_name}</td>
              <td className="p-2">{p.rounds}</td>
              <td className="p-2">{p.points}</td>
              <td className="p-2">{p.last_played ? new Date(p.last_played).toLocaleDateString('ar') : '—'}</td>
              <td className="p-2">
                <form action={setHidden.bind(null, p.id, !p.hidden)}>
                  <button
                    className={`rounded px-3 py-1 ${p.hidden ? 'border border-brand-olive text-brand-olive' : 'bg-red-50 text-red-800 hover:bg-red-100'}`}
                  >
                    {p.hidden ? 'إظهار' : 'إخفاء'}
                  </button>
                </form>
              </td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
