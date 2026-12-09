'use server';

import { createClient } from '@/lib/supabase/server';
import { parseNewPassword } from '@/lib/account';

export type PasswordState = { ok: boolean; message: string } | null;

export async function changePassword(_prev: PasswordState, fd: FormData): Promise<PasswordState> {
  const parsed = parseNewPassword(fd);
  if (!parsed.success)
    return {
      ok: false,
      message: parsed.error.issues.map((i) => i.message).join('، '),
    };

  const supabase = await createClient();
  const { error } = await supabase.auth.updateUser({
    password: parsed.data.password,
  });
  if (error) {
    if (error.code === 'same_password') return { ok: false, message: 'اختر كلمة مرور مختلفة عن الحالية' };
    if (error.code === 'weak_password') return { ok: false, message: 'كلمة المرور ضعيفة؛ اخلط حروفًا وأرقامًا' };
    return { ok: false, message: `تعذّر الحفظ: ${error.message}` };
  }
  return {
    ok: true,
    message: 'حُفظت كلمة المرور الجديدة. استعملها في الدخول القادم.',
  };
}
