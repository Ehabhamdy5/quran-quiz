// يحذف لاعبًا حذفًا نهائيًّا: صوره المرفوعة من حاوية avatars أولًا (لأنها عامة القراءة ولا تُحذف بالتتابع)،
// ثم حسابه من auth.users، فتُحذف معه بالتتابع بياناته كلها في قاعدة البيانات.
// يعيد رسالة الخطأ، أو null عند النجاح.
import type { SupabaseClient } from 'npm:@supabase/supabase-js@2';

export async function removePlayer(admin: SupabaseClient, id: string): Promise<string | null> {
  const bucket = admin.storage.from('avatars');
  for (;;) {
    const { data: files, error } = await bucket.list(id, { limit: 100 });
    if (error) return `storage list: ${error.message}`;
    if (!files || files.length === 0) break;
    const { error: removeError } = await bucket.remove(files.map((f) => `${id}/${f.name}`));
    if (removeError) return `storage remove: ${removeError.message}`;
    if (files.length < 100) break;
  }

  const { error } = await admin.auth.admin.deleteUser(id);
  return error ? `auth delete: ${error.message}` : null;
}
