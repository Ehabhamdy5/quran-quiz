'use server';

import { headers } from 'next/headers';
import { createClient } from '@/lib/supabase/server';
import { originFrom } from '@/lib/account';

export type ForgotState = { ok: boolean; message: string } | null;

export async function requestReset(_prev: ForgotState, fd: FormData): Promise<ForgotState> {
  const email = String(fd.get('email') ?? '')
    .trim()
    .toLowerCase();
  if (!email.includes('@')) return { ok: false, message: 'اكتب بريدًا إلكترونيًا صحيحًا' };

  const supabase = await createClient();
  const redirectTo = `${originFrom(await headers())}/auth/callback?next=/account/password`;
  const { error } = await supabase.auth.resetPasswordForEmail(email, {
    redirectTo,
  });
  if (error?.status === 429)
    return {
      ok: false,
      message: 'طلبات كثيرة في وقت قصير؛ انتظر قليلًا ثم أعد المحاولة',
    };
  // الرسالة واحدة سواء وُجد البريد أم لا، حتى لا تكشف الصفحة من هم أعضاء الفريق.
  return {
    ok: true,
    message: 'إن كان هذا البريد مسجلًا في الفريق فستصله رسالة فيها رابط لتعيين كلمة مرور جديدة. افتح الرابط في هذا المتصفح نفسه.',
  };
}
