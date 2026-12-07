import { createClient } from '@/lib/supabase/server';
import { ReviewButtons } from './ReviewButtons';

type Pending = { player_id: string; display_name: string; photo_path: string; uploaded_at: string };

export default async function PhotosPage() {
  const supabase = await createClient();
  const { data, error } = await supabase.rpc('pending_player_photos');
  const photos = (data ?? []) as Pending[];

  return (
    <div className="space-y-4">
      <h1 className="text-xl font-bold">صور اللاعبين بانتظار المراجعة</h1>
      <p className="text-sm text-brand-muted">
        لا تظهر الصورة المرفوعة لبقية اللاعبين في لوحة المتصدرين إلا بعد قبولها. اقبل الصور اللائقة، وارفض ما لا يناسب
        المحتوى القرآني أو صور الآخرين.
      </p>
      {error ? <p className="text-red-700">{error.message}</p> : null}
      {photos.length === 0 ? (
        <p className="rounded bg-brand-paper p-4">لا توجد صور بانتظار المراجعة.</p>
      ) : (
        <ul className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {photos.map((p) => (
            <li key={p.player_id} className="space-y-3 rounded border border-brand-gold/30 bg-brand-paper p-4">
              {/* eslint-disable-next-line @next/next/no-img-element -- صورة من حاوية Supabase العامة */}
              <img
                src={supabase.storage.from('avatars').getPublicUrl(p.photo_path).data.publicUrl}
                alt={`صورة ${p.display_name}`}
                className="mx-auto size-40 rounded-full object-cover"
              />
              <div className="text-center">
                <div className="font-bold">{p.display_name}</div>
                <div className="text-xs text-brand-muted">{new Date(p.uploaded_at).toLocaleString('ar')}</div>
              </div>
              <div className="flex justify-center">
                <ReviewButtons playerId={p.player_id} />
              </div>
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}
