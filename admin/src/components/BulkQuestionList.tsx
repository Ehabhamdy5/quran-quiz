'use client';

import Link from 'next/link';
import { useActionState, useState } from 'react';
import { bulkTransition } from '@/app/questions/actions';
import { ACTION_LABELS, STATUS_LABELS, type QuestionStatus, type Role } from '@/lib/status';
import { DIFFICULTY_LABELS, type Difficulty } from '@/lib/question-schema';

export type ListRow = {
  id: string;
  prompt: string;
  status: QuestionStatus;
  difficulty: Difficulty;
  origin: 'human' | 'ai';
  categories: { name_ar: string } | null;
  question_media: { broken_at: string | null }[];
};

function targetsFor(role: Role): QuestionStatus[] {
  if (role === 'admin') return ['in_review', 'approved', 'needs_changes', 'published'];
  if (role === 'reviewer') return ['in_review', 'approved', 'needs_changes'];
  return ['in_review'];
}

export function BulkQuestionList({ rows, role }: { rows: ListRow[]; role: Role }) {
  const [selected, setSelected] = useState<Set<string>>(new Set());
  const [state, action, pending] = useActionState(bulkTransition, null);
  const allOn = rows.length > 0 && rows.every((r) => selected.has(r.id));
  const toggle = (id: string) =>
    setSelected((s) => {
      const n = new Set(s);
      if (n.has(id)) n.delete(id);
      else n.add(id);
      return n;
    });
  const targets = targetsFor(role);

  return (
    <form
      action={(fd) => {
        action(fd);
        setSelected(new Set());
      }}
      className="space-y-3"
    >
      <div className="sticky top-0 z-10 flex flex-wrap items-center gap-2 rounded border bg-brand-paper p-3 text-sm">
        <span className="font-medium">المحدد: {selected.size}</span>
        {targets.map((t) => (
          <button
            key={t}
            name="target"
            value={t}
            disabled={pending || selected.size === 0}
            onClick={(e) => {
              if (!confirm(`${ACTION_LABELS[t]} لـ ${selected.size} سؤال؟`)) e.preventDefault();
            }}
            className="rounded border border-gray-400 px-3 py-1 hover:bg-gray-100 disabled:opacity-40"
          >
            {ACTION_LABELS[t]}
          </button>
        ))}
        {targets.includes('needs_changes') && (
          <input name="notes" placeholder="ملاحظات (مطلوبة للإعادة للتعديل)" className="min-w-60 flex-1 rounded border p-1.5" />
        )}
        {pending && <span className="text-gray-600">جارٍ التنفيذ…</span>}
      </div>
      {state && (
        <div className="space-y-1 rounded border bg-white p-3 text-sm">
          {state.done > 0 && <p className="text-green-800">تم تنفيذ الإجراء على {state.done} سؤال.</p>}
          {state.failures.map((f) => (
            <p key={f.reason} className="text-red-700">
              لم يُنفذ على {f.count}: {f.reason}
            </p>
          ))}
        </div>
      )}
      <table className="w-full border-collapse bg-brand-paper text-sm">
        <thead>
          <tr className="border-b">
            <th className="w-8 p-2">
              <input
                type="checkbox"
                aria-label="تحديد الكل"
                checked={allOn}
                onChange={() => setSelected(allOn ? new Set() : new Set(rows.map((r) => r.id)))}
              />
            </th>
            <th className="p-2 text-start">السؤال</th>
            <th className="p-2 text-start">التصنيف</th>
            <th className="p-2 text-start">المستوى</th>
            <th className="p-2 text-start">الحالة</th>
          </tr>
        </thead>
        <tbody>
          {rows.map((q) => (
            <tr key={q.id} className="border-b hover:bg-gray-50">
              <td className="p-2 text-center">
                <input type="checkbox" name="ids" value={q.id} checked={selected.has(q.id)} onChange={() => toggle(q.id)} />
              </td>
              <td className="p-2">
                <Link href={`/questions/${q.id}`} className="text-brand-deep hover:underline">
                  {q.prompt}
                </Link>
                {q.origin === 'ai' && <span className="ms-2 rounded bg-amber-100 px-1.5 text-xs text-amber-900">آلي</span>}
                {q.question_media.some((m) => m.broken_at) && (
                  <span className="ms-2 rounded bg-red-100 px-1.5 text-xs text-red-900">رابط معطل</span>
                )}
              </td>
              <td className="p-2">{q.categories?.name_ar}</td>
              <td className="p-2">{DIFFICULTY_LABELS[q.difficulty]}</td>
              <td className="p-2">{STATUS_LABELS[q.status]}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </form>
  );
}
