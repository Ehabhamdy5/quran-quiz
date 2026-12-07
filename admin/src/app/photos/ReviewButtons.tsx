'use client';

import { useState, useTransition } from 'react';
import { reviewPhoto } from './actions';

export function ReviewButtons({ playerId }: { playerId: string }) {
  const [pending, start] = useTransition();
  const [error, setError] = useState<string>();
  const act = (approve: boolean) =>
    start(async () => {
      const res = await reviewPhoto(playerId, approve);
      setError(res?.error);
    });
  return (
    <div className="flex flex-wrap items-center gap-2">
      <button disabled={pending} onClick={() => act(true)} className="rounded bg-brand-olive px-3 py-1.5 text-sm text-white disabled:opacity-50">
        قبول
      </button>
      <button
        disabled={pending}
        onClick={() => act(false)}
        className="rounded border border-red-700 px-3 py-1.5 text-sm text-red-800 disabled:opacity-50"
      >
        رفض
      </button>
      {error ? <span className="text-sm text-red-700">{error}</span> : null}
    </div>
  );
}
