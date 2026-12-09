'use client';

import Link from 'next/link';
import { useActionState } from 'react';
import { changePassword } from './actions';

export function PasswordForm() {
  const [state, action, pending] = useActionState(changePassword, null);
  if (state?.ok)
    return (
      <div className="space-y-3">
        <p className="rounded border border-green-300 bg-green-50 p-3 text-sm text-green-900">{state.message}</p>
        <Link href="/questions" className="block text-center text-sm text-brand-deep hover:underline">
          إلى بنك الأسئلة
        </Link>
      </div>
    );
  return (
    <form action={action} className="space-y-3">
      <input
        name="password"
        type="password"
        required
        minLength={10}
        autoComplete="new-password"
        placeholder="كلمة المرور الجديدة"
        dir="ltr"
        className="w-full rounded border p-2"
      />
      <input
        name="confirm"
        type="password"
        required
        minLength={10}
        autoComplete="new-password"
        placeholder="أعد كتابتها"
        dir="ltr"
        className="w-full rounded border p-2"
      />
      <p className="text-xs text-gray-600">10 أحرف على الأقل.</p>
      {state && <p className="text-sm text-red-700">{state.message}</p>}
      <button disabled={pending} className="w-full rounded bg-brand-olive p-2 text-white disabled:opacity-50">
        احفظ كلمة المرور
      </button>
    </form>
  );
}
