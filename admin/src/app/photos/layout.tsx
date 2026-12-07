import { notFound } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';
import { AppHeader } from '@/components/AppHeader';

// مراجعة صور اللاعبين: للمدير والمراجع العلمي.
export default async function PhotosLayout({ children }: { children: React.ReactNode }) {
  const supabase = await createClient();
  const { data: role } = await supabase.rpc('my_role');
  if (role !== 'admin' && role !== 'reviewer') notFound();

  return (
    <div className="mx-auto max-w-5xl p-6">
      <AppHeader />
      {children}
    </div>
  );
}
