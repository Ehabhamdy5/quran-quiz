'use client';

import { useActionState } from 'react';
import { requestReset } from './actions';

export function ForgotForm() {
  const [state, action, pending] = useActionState(requestReset, null);
  if (state?.ok) return <p className="rounded border border-green-300 bg-green-50 p-3 text-sm text-green-900">{state.message}</p>;
  return (
    <form action={action} className="space-y-3">
      <input name="email" type="email" required placeholder="البريد الإلكتروني" dir="ltr" className="w-full rounded border p-2" />
      {state && <p className="text-sm text-red-700">{state.message}</p>}
      <button disabled={pending} className="w-full rounded bg-brand-olive p-2 text-white disabled:opacity-50">
        أرسل رابط الاستعادة
      </button>
    </form>
  );
}
