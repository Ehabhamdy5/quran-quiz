// يحوّل حساب اللاعب المجهول الحالي إلى حساب دائم ببريد وكلمة مرور، فتبقى مسيرته (المعرّف نفسه)
// ويستطيع الدخول بها من أي جهاز. يُنفَّذ بمفتاح الخدمة حتى لا يحتاج المشروع خادم بريد لتأكيد العنوان.
// لا يلمس app_metadata، فلا يصير اللاعب من فريق المحتوى.
import { createClient } from 'npm:@supabase/supabase-js@2';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const reply = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return reply(405, { error: 'طريقة غير مدعومة' });

  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const jwt = (req.headers.get('Authorization') ?? '').replace(/^Bearer\s+/i, '');
  const { data: who } = await admin.auth.getUser(jwt);
  const user = who?.user;
  if (!user) return reply(401, { error: 'انتهت الجلسة، أعد فتح التطبيق' });
  if (user.email) return reply(400, { error: 'هذا الحساب محفوظ ببريد من قبل' });

  let body: { email?: unknown; password?: unknown };
  try {
    body = await req.json();
  } catch {
    return reply(400, { error: 'طلب غير صالح' });
  }
  const email = String(body.email ?? '').trim().toLowerCase();
  const password = String(body.password ?? '');
  if (!EMAIL.test(email) || email.length > 254) return reply(400, { error: 'اكتب بريدًا إلكترونيًّا صحيحًا' });
  if (password.length < 8 || password.length > 72) return reply(400, { error: 'كلمة المرور من 8 أحرف على الأقل' });

  const { data: taken, error: takenError } = await admin.rpc('email_taken', { p_email: email });
  if (takenError) return reply(500, { error: 'تعذّر حفظ الحساب، حاول مرة أخرى' });
  if (taken) return reply(409, { error: 'هذا البريد مسجّل في حساب آخر؛ استخدم «لدي حساب» للدخول به' });

  const { error } = await admin.auth.admin.updateUserById(user.id, { email, password, email_confirm: true });
  if (error) {
    const taken = error.code === 'email_exists' || /already/i.test(error.message);
    return reply(taken ? 409 : 400, { error: taken ? 'هذا البريد مسجّل في حساب آخر؛ استخدم «لدي حساب» للدخول به' : 'تعذّر حفظ الحساب، حاول مرة أخرى' });
  }
  return reply(200, { ok: true });
});
