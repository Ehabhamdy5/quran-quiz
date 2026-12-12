// الحذف الآلي: يحذف كل لاعب مرّت سنة كاملة على آخر جولة له (أو على تسجيله إن لم يلعب)، مع صوره وكل بياناته.
// يستدعيه مسار purge-inactive في GitHub Actions يوميًّا. لا يحمل المستدعي جلسة مستخدم، فيُنشر بلا فحص JWT
// ويتحقق بدلًا منه من السر PURGE_SECRET في الترويسة x-purge-secret.
import { createClient } from 'npm:@supabase/supabase-js@2';
import { removePlayer } from '../_shared/remove-player.ts';

const reply = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } });

function sameSecret(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a);
  const y = new TextEncoder().encode(b);
  if (x.length !== y.length) return false;
  let diff = 0;
  for (let i = 0; i < x.length; i++) diff |= x[i] ^ y[i];
  return diff === 0;
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return reply(405, { error: 'method not allowed' });

  const secret = Deno.env.get('PURGE_SECRET') ?? '';
  if (secret.length < 16) return reply(500, { error: 'PURGE_SECRET is not set' });
  if (!sameSecret(req.headers.get('x-purge-secret') ?? '', secret)) return reply(401, { error: 'unauthorized' });

  const admin = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data, error } = await admin.rpc('inactive_players', { p_limit: 500 });
  if (error) return reply(500, { error: `inactive_players: ${error.message}` });

  const rows = (data ?? []) as { player_id: string }[];
  let deleted = 0;
  const failed: string[] = [];
  for (const row of rows) {
    const failure = await removePlayer(admin, row.player_id);
    if (failure) {
      console.error('purge-inactive', row.player_id, failure);
      failed.push(row.player_id);
    } else {
      deleted++;
    }
  }

  return reply(failed.length ? 500 : 200, { found: rows.length, deleted, failed: failed.length });
});
