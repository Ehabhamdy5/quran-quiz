// زر «احذف بياناتي»: يحذف اللاعب صاحب الجلسة نهائيًّا، بحسابه المجهول أو المحفوظ ببريد،
// مع صوره المرفوعة وكل ما يخصه في قاعدة البيانات. يُنفَّذ بمفتاح الخدمة لأن حذف الحساب لا يملكه اللاعب نفسه.
// حسابات فريق المحتوى لا تُحذف من هنا.
import { createClient } from 'npm:@supabase/supabase-js@2';
import { removePlayer } from '../_shared/remove-player.ts';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const reply = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json' } });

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
  if (String(user.app_metadata?.staff ?? '') === 'true') {
    return reply(403, { error: 'حسابات فريق المحتوى لا تُحذف من التطبيق' });
  }

  const failure = await removePlayer(admin, user.id);
  if (failure) {
    console.error('delete-account', user.id, failure);
    return reply(500, { error: 'تعذّر حذف بياناتك الآن، حاول مرة أخرى' });
  }
  return reply(200, { ok: true });
});
